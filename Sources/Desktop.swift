import AppKit
import QuartzCore

@MainActor
final class Settings: ObservableObject {
    private static let key = "catPreferences"
    private let storage: UserDefaults
    var onChange: (() -> Void)?
    var previewSound: (() -> Void)?

    @Published var options: Options {
        didSet {
            guard options != oldValue else { return }
            if let data = try? JSONEncoder().encode(options) {
                storage.set(data, forKey: Self.key)
            }
            onChange?()
        }
    }
    @Published var paused = false {
        didSet { if paused != oldValue { onChange?() } }
    }

    init(storage: UserDefaults = .standard) {
        self.storage = storage
        if let data = storage.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode(Options.self, from: data),
           Options.sizes.contains(saved.size), Options.distances.contains(saved.gap),
           Options.napDelays.contains(saved.napDelay), Options.volumes.contains(saved.volume) {
            options = saved
        } else {
            var initial = Options()
            initial.quiet = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            options = initial
        }
    }
}

private final class CatView: NSView {
    var pose = Pose(time: 0)
    var coat = Appearance()
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.clear(bounds)
        CatArt(c: context, coat: coat, pose: pose).draw(in: bounds)
    }
}

private final class CompanionPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

@MainActor
final class DesktopCat {
    private let view = CatView()
    private let marker = PointerView()
    private let thread = PointerView()
    private var yarn = YarnMotion()
    private let systemCursor = SystemCursor()
    private let effects = Effects()
    private var panel: NSPanel
    private var pointerPanel: NSPanel
    private var threadPanel: NSPanel
    private var motion = Motion(now: CACurrentMediaTime())
    private var options = Options()
    private var monitors: [Any] = []
    private var timer: Timer?
    private var fps = 0.0
    private var enabled = false
    private var screens: [(frame: CGRect, visible: CGRect)] = []
    var excludedFrame: (() -> CGRect?)?

    init() {
        panel = Self.overlay("cat", view: view, capture: options.includeInScreenshots)
        pointerPanel = Self.overlay("pointer", view: marker, capture: options.includeInScreenshots)
        threadPanel = Self.overlay("thread", view: thread, capture: options.includeInScreenshots)
        thread.isThread = true
    }

    private static func overlay(_ id: String, view: NSView, capture: Bool) -> NSPanel {
        let panel = CompanionPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                   backing: .buffered, defer: false)
        panel.identifier = NSUserInterfaceItemIdentifier(id)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isExcludedFromWindowsMenu = true
        panel.isReleasedWhenClosed = false
        panel.isRestorable = false
        // Keep all three overlays out of Mission Control's window layout, but visible.
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .canJoinAllApplications,
                                    .stationary, .ignoresCycle]
        // Keep the click point above menus, but pass the loose yarn behind the cat.
        switch id {
        case "pointer": panel.level = .init(rawValue: Int(CGWindowLevelForKey(.cursorWindow)) - 1)
        case "thread": panel.level = .init(rawValue: NSWindow.Level.statusBar.rawValue - 1)
        default: panel.level = .statusBar
        }
        panel.sharingType = capture ? .readOnly : .none
        panel.animationBehavior = .none
        panel.contentView = view
        view.setAccessibilityElement(false)
        panel.setAccessibilityElement(false)
        return panel
    }

    func apply(_ newOptions: Options, enabled: Bool) {
        if options.includeInScreenshots != newOptions.includeInScreenshots {
            // On macOS 26, toggling a panel back to .none can leave it shared.
            // Set sharing on fresh windows before their first display.
            for old in [panel, pointerPanel, threadPanel] {
                old.orderOut(nil)
                old.contentView = nil
                old.close()
            }
            panel = Self.overlay("cat", view: view, capture: newOptions.includeInScreenshots)
            pointerPanel = Self.overlay("pointer", view: marker, capture: newOptions.includeInScreenshots)
            threadPanel = Self.overlay("thread", view: thread, capture: newOptions.includeInScreenshots)
        }
        if newOptions.pointer != options.pointer || newOptions.quiet != options.quiet {
            yarn = YarnMotion()
            marker.yarn = YarnPose()
        }
        options = newOptions
        guard enabled else { stop(); return }
        effects.setVolume(options.playbackVolume)
        marker.mark = options.pointer
        marker.tint = options.pointerColor
        thread.tint = options.pointerColor
        if options.pointer != .yarn && threadPanel.isVisible { threadPanel.orderOut(nil) }
        if !self.enabled {
            self.enabled = true
            motion = Motion(now: CACurrentMediaTime())
            startObserving()
        }
        screens = NSScreen.screens.map { ($0.frame, $0.visibleFrame) }
        tick()
    }

    func previewSound() {
        if enabled { effects.preview() }
    }

    func stop() {
        enabled = false
        yarn = YarnMotion()
        systemCursor?.restore()
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
        timer?.invalidate()
        timer = nil
        fps = 0
        panel.orderOut(nil)
        pointerPanel.orderOut(nil)
        threadPanel.orderOut(nil)
        effects.stop()
    }

    private func startObserving() {
        let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
            .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp, .otherMouseDown,
            .otherMouseUp, .scrollWheel]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: events, handler: { [weak self] event in
            self?.observe(event)
        }) {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: events, handler: { [weak self] event in
            self?.observe(event)
            return event
        }) {
            monitors.append(local)
        }
    }

    private func observe(_ event: NSEvent) {
        guard enabled else { return }
        let now = CACurrentMediaTime()
        switch event.type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            updateButtons(motion.pressed | ((1 << event.buttonNumber) & 7), at: now)
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            updateButtons(motion.pressed & ~(1 << event.buttonNumber), at: now)
        case .scrollWheel:
            if event.momentumPhase.isEmpty {
                let value = event.scrollingDeltaY == 0 ? event.scrollingDeltaX : event.scrollingDeltaY
                motion.scroll(value, at: now)
            }
        default: break
        }
        if fps < 60 {
            tick()
        } else if options.pointer != .standard {
            updatePointer(at: NSEvent.mouseLocation, now: now)
        }
    }

    private func updateButtons(_ mask: Int, at now: Double) {
        guard let cue = motion.buttons(mask, at: now),
              excludedFrame?()?.contains(NSEvent.mouseLocation) != true else { return }
        effects.play(cue, at: now)
    }

    private func updatePointer(at point: CGPoint, now: Double) {
        guard options.pointer != .standard, !screens.isEmpty else {
            systemCursor?.restore()
            if pointerPanel.isVisible { pointerPanel.orderOut(nil) }
            if threadPanel.isVisible { threadPanel.orderOut(nil) }
            return
        }
        if options.pointer == .yarn && !options.quiet {
            marker.yarn = yarn.sample(at: now, point: point)
        }
        let frame = PointerView.frame(at: point, mark: options.pointer)
        if pointerPanel.frame != frame {
            pointerPanel.setFrame(frame, display: false, animate: false)
        }
        marker.offset = CGPoint(x: point.x - pointerPanel.frame.midX, y: pointerPanel.frame.midY - point.y)
        if options.pointer == .yarn {
            thread.yarn = marker.yarn
            thread.offset = marker.offset
            if threadPanel.frame != frame {
                threadPanel.setFrame(frame, display: false, animate: false)
            }
            if !threadPanel.isVisible { threadPanel.orderFrontRegardless() }
        }
        if !pointerPanel.isVisible {
            pointerPanel.orderFrontRegardless()
            pointerPanel.displayIfNeeded()
        }
        // Occlusion notifications lag behind a newly ordered panel. Check the
        // active Space and the actual hotspot before hiding the hardware cursor.
        if pointerPanel.isVisible && pointerPanel.isOnActiveSpace && pointerPanel.frame.contains(point) {
            systemCursor?.hide(at: now)
        } else {
            systemCursor?.restore()
        }
    }

    private func schedule(fps target: Double) {
        guard fps != target else { return }
        fps = target
        timer?.invalidate()
        let next = Timer(timeInterval: 1 / fps, target: self, selector: #selector(tick),
                         userInfo: nil, repeats: true)
        next.tolerance = 0.1 / fps
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    @objc private func tick() {
        guard enabled else { return }
        let now = CACurrentMediaTime()
        let point = NSEvent.mouseLocation
        guard let screen = screens.first(where: { NSMouseInRect(point, $0.frame, false) })
                ?? screens.first else {
            systemCursor?.restore()
            panel.orderOut(nil)
            pointerPanel.orderOut(nil)
            threadPanel.orderOut(nil)
            schedule(fps: 6)
            return
        }
        updateButtons(NSEvent.pressedMouseButtons & 7, at: now)
        let placement = motion.sample(at: now, pointer: point, within: screen.visible, options: options)
        schedule(fps: motion.frameRate(at: now))
        let excluded = excludedFrame?()
        updatePointer(at: point, now: now)

        // Keep the desktop cat clear of the settings controls.
        if let excluded, excluded.contains(point) || excluded.intersects(placement.frame) {
            if panel.isVisible { panel.orderOut(nil) }
            return
        }
        if let sound = placement.sound { effects.play(sound, at: now) }
        if panel.frame.size != placement.frame.size {
            panel.setFrame(placement.frame, display: false, animate: false)
        } else if panel.frame.origin != placement.frame.origin {
            panel.setFrameOrigin(placement.frame.origin)
        }
        view.coat = options.appearance
        view.pose = placement.pose
        view.needsDisplay = true
        if !panel.isVisible { panel.orderFrontRegardless() }
    }
}
