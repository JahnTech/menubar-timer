import AppKit
import SwiftUI

/// Shows finished timers in a window above all other apps and plays the sound.
///
/// This is a window of the app and not a macOS notification, because a Focus
/// can silence notifications and the user can switch them off.
final class AlertWindow: FinishAlert {
    private let panel: NSPanel
    private let sound = NSSound(named: "Glass")

    init(timers: TimerList) {
        // A non-activating panel leaves the keyboard with the app in front, so
        // that typing there cannot dismiss the alert by accident.
        panel = NSPanel(
            contentRect: .zero,
            styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        panel.title = String(localized: "Time is up")
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        // Otherwise "Hide Others" in another app would hide the alert.
        panel.canHide = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = FirstClickHostingView(rootView: AlertView(timers: timers))
        sound?.loops = true
    }

    func update(isVisible: Bool, isRinging: Bool) {
        if isVisible, !panel.isVisible {
            panel.layoutIfNeeded()
            panel.center()
            panel.orderFrontRegardless()
        } else if !isVisible {
            panel.orderOut(nil)
        }

        if isRinging, sound?.isPlaying == false {
            sound?.play()
        } else if !isRinging {
            sound?.stop()
        }
    }
}

/// Lets the first click press a button, although the window is not active.
private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
