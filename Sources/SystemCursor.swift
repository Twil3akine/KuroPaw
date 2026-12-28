import AppKit

/// A hide belongs to this process. Repeated frames must never stack hides or undo
/// a hide owned by a different application.
@MainActor
final class SystemCursor {
    private typealias Connection = @convention(c) () -> Int32
    private typealias SetProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32
    private typealias IsVisible = @convention(c) () -> UInt32

    private let connection: Int32
    private let setProperty: SetProperty
    private let isVisible: IsVisible
    private var ownsHide = false
    private var checkAfter = -Double.infinity

    init?() {
        // The background opt-in is private and limited to KuroPaw's own
        // WindowServer connection. Keep the system cursor if it is unavailable.
        let handle = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        guard let getID = dlsym(handle, "CGSMainConnectionID"),
              let set = dlsym(handle, "CGSSetConnectionProperty"),
              let visible = dlsym(handle, "CGCursorIsVisible") else { return nil }
        connection = unsafeBitCast(getID, to: Connection.self)()
        guard connection != 0 else { return nil }
        setProperty = unsafeBitCast(set, to: SetProperty.self)
        isVisible = unsafeBitCast(visible, to: IsVisible.self)
    }

    private func allowBackground(_ allow: Bool) -> Bool {
        setProperty(connection, connection, "SetsCursorInBackground" as CFString,
                    allow ? kCFBooleanTrue : kCFBooleanFalse) == 0
    }

    func hide(at now: Double) {
        guard now >= checkAfter else { return }
        checkAfter = now + 0.2
        if ownsHide {
            // An application switch or a display change can reveal the cursor.
            guard isVisible() != 0 else { return }
            releaseHide()
            guard !ownsHide else { return }
        }
        guard allowBackground(true) else { return }
        if CGDisplayHideCursor(CGMainDisplayID()) == .success {
            ownsHide = true
        } else {
            _ = allowBackground(false)
        }
    }

    func restore() {
        checkAfter = -.infinity
        if ownsHide { releaseHide() }
    }

    private func releaseHide() {
        guard CGDisplayShowCursor(CGMainDisplayID()) == .success else { return }
        ownsHide = false
        _ = allowBackground(false)
    }
}
