import AppKit
import SwiftUI

@MainActor
final class AppController: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let settings = Settings()
    private let cat = DesktopCat()
    private let popover = NSPopover()
    private var item: NSStatusItem!
    private var window: NSWindow?
    private var asleep = false
    private var lastIconState: Bool?

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.target = self
            button.action = #selector(openMenu)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.setAccessibilityLabel("KuroPaw")
        }
        popover.behavior = .transient
        popover.delegate = self
        popover.animates = false
        cat.excludedFrame = { [weak self] in
            guard let self else { return nil }
            if let window, window.isVisible { return window.frame }
            return popover.isShown ? popover.contentViewController?.view.window?.frame : nil
        }
        let events = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            events.addObserver(self, selector: #selector(rest), name: name, object: nil)
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            events.addObserver(self, selector: #selector(wake), name: name, object: nil)
        }
        settings.paused = CommandLine.arguments.contains("--paused")
        settings.onChange = { [weak self] in self?.update() }
        settings.previewSound = { [weak self] in self?.cat.previewSound() }
        update()
        if !UserDefaults.standard.bool(forKey: "introduced") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                self?.showSettings()
                UserDefaults.standard.set(true, forKey: "introduced")
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        if item != nil { update() }
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        cat.stop()
        if let item { NSStatusBar.system.removeStatusItem(item) }
    }

    @objc private func rest() { asleep = true; update() }
    @objc private func wake() { asleep = false; update() }

    private func update() {
        cat.apply(settings.options, enabled: !settings.paused && !asleep)
        if lastIconState != settings.paused {
            lastIconState = settings.paused
            item.button?.image = Self.icon(paused: settings.paused)
            item.button?.toolTip = settings.paused ? "右クリックで再開" : "右クリックで一時停止"
        }
    }

    @objc private func openMenu() {
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            settings.paused.toggle()
        } else if popover.isShown {
            popover.performClose(nil)
        } else if let window, window.isVisible {
            window.orderOut(nil)
        } else {
            showSettings()
        }
    }

    private func showSettings() {
        guard !popover.isShown else { return }
        NSApp.activate(ignoringOtherApps: true)
        let controller = NSHostingController(rootView: SettingsView(settings: settings) {
            NSApp.terminate(nil)
        })
        // If a crowded menu bar hides the icon, reopening the app still gives access to Quit.
        if let button = item.button, let statusWindow = button.window,
           statusWindow.isVisible, statusWindow.frame.width > 0,
           NSScreen.screens.contains(where: { $0.frame.intersects(statusWindow.frame) }) {
            window?.orderOut(nil)
            window = nil
            popover.contentViewController = controller
            popover.contentSize = controller.view.fittingSize
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            if popover.isShown { return }
        }
        popover.contentViewController = nil
        if window == nil {
            let panel = NSWindow(contentViewController: controller)
            panel.styleMask = [.titled, .closable]
            panel.isReleasedWhenClosed = false
            panel.title = "設定"
            panel.center()
            window = panel
        }
        window?.makeKeyAndOrderFront(nil)
    }

    func popoverDidClose(_ notification: Notification) {
        popover.contentViewController = nil
    }

    static func icon(paused: Bool) -> NSImage {
        let image = NSImage(size: CGSize(width: 21, height: 19), flipped: true) { _ in
            guard let c = NSGraphicsContext.current?.cgContext else { return false }
            c.setLineCap(.round)
            let cat = shape { p in
                p.move(2, 9)
                p.quad(1.3, 1, 2.5, 1.4)
                p.quad(3.4, 1.1, 7.5, 4.7)
                p.quad(10.5, 4.1, 13.5, 4.7)
                p.quad(17.9, 1.1, 18.5, 1.4)
                p.quad(19.7, 1, 19, 9)
                p.curve(21.5, 20.6, -0.5, 20.6, 2, 9)
            }
            c.paint(cat, 0x000000)
            c.setBlendMode(.clear)
            for x in [6.8, 14.2] {
                if paused {
                    c.stroke(shape { p in p.move(x - 1.5, 10.6); p.quad(x, 12.4, x + 1.5, 10.6) },
                             0x000000, 1.25)
                } else {
                    c.paint(oval(x, 10.6, 1.34, 1.85), 0)
                }
            }
            c.paint(oval(10.5, 12.7, 1.05, 0.7), 0)
            return true
        }
        image.isTemplate = true
        return image
    }
}
