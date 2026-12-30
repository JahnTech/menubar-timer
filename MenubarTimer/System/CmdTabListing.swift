import SwiftUI

/// Lists the app in Cmd-Tab while one of its windows is open, so that a window
/// behind other apps can be found again. macOS does this only for apps that
/// are in the Dock as well.
enum CmdTabListing {
    private static var openWindows: Set<String> = []
    private static weak var panel: NSWindow?
    private static var resignObserver: (any NSObjectProtocol)?

    /// Opens a window from the timer panel and brings it to the front.
    static func open(_ openWindow: () -> Void) {
        panel = NSApplication.shared.keyWindow
        // Before the app comes to the front. Afterwards, macOS would put it at
        // the end of Cmd-Tab, and not next to the app used before.
        list()
        openWindow()
        NSApplication.shared.activate()
    }

    fileprivate static func windowAppeared(_ window: String) {
        openWindows.insert(window)
        list()
    }

    fileprivate static func windowDisappeared(_ window: String) {
        openWindows.remove(window)
        guard openWindows.isEmpty else { return }
        returnKeyboardToPanel()
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    private static func list() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        // Otherwise Cmd-Tab can show a gray stand-in.
        app.applicationIconImage = NSImage(named: "AppIcon")
        // SwiftUI can only empty the Help menu. It would stay at the top of the
        // screen.
        if let help = app.helpMenu {
            app.mainMenu?.items.first { $0.submenu === help }?.isHidden = true
        }
    }

    /// An app that leaves the Dock loses the keyboard to the app used before.
    /// The panel can take it back only after that.
    private static func returnKeyboardToPanel() {
        guard NSApplication.shared.isActive, resignObserver == nil else { return }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                resignObserver.map(NotificationCenter.default.removeObserver)
                resignObserver = nil
                if openWindows.isEmpty, let panel, panel.isVisible { panel.makeKey() }
            }
        }
    }
}

extension View {
    /// Goes on the content of a window. Each window needs a name of its own.
    func listsAppInCmdTab(window: String) -> some View {
        onAppear { CmdTabListing.windowAppeared(window) }
            .onDisappear { CmdTabListing.windowDisappeared(window) }
    }
}
