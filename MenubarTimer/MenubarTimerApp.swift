import SwiftUI

/// The entry point. The app has no main window, only an item in the menu bar.
@main
struct MenubarTimerApp: App {
    @State private var model: AppModel
    @State private var launchAtLogin: LaunchAtLogin
    @State private var updateCheck: UpdateCheck

    init() {
        let sleepBlocker = SleepBlocker()
        let model = AppModel(
            presets: PresetList(defaults: TimerStore.forThisLaunch.defaults),
            store: .forThisLaunch,
            keepAwake: sleepBlocker.update
        )
        model.alert = AlertWindow(timers: model.timers)
        Self.on(NSWorkspace.willSleepNotification, model.macWillSleep)
        Self.on(NSWorkspace.didWakeNotification, model.macDidWake)
        _model = State(initialValue: model)

        let launchAtLogin = LaunchAtLogin()
        #if !DEBUG
        // Test builds started from Xcode must not add themselves.
        launchAtLogin.enableOnFirstLaunch()
        #endif
        _launchAtLogin = State(initialValue: launchAtLogin)

        let updateCheck = UpdateCheck(defaults: TimerStore.forThisLaunch.defaults)
        updateCheck.start()
        _updateCheck = State(initialValue: updateCheck)
    }

    private static func on(_ name: Notification.Name, _ action: @escaping @MainActor @Sendable () -> Void) {
        NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated(action)
        }
    }

    var body: some Scene {
        MenuBarExtra {
            TimerPanel(timers: model.timers, presets: model.presets, newVersion: updateCheck.newVersion)
        } label: {
            MenuBarLabel(status: model.status)
        }
        .menuBarExtraStyle(.window)

        Window("About Menubar Timer", id: AboutView.windowID) {
            AboutView(version: updateCheck.installedVersion, installation: updateCheck.installation)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        .commands { AppMenus() }

        Settings {
            SettingsView(presets: model.presets, launchAtLogin: launchAtLogin, updateCheck: updateCheck)
        }
    }
}

/// The menus at the top of the screen, visible while a window is open.
private struct AppMenus: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        // The usual item opens a window that macOS makes itself.
        CommandGroup(replacing: .appInfo) {
            Button("About Menubar Timer") { openWindow(id: AboutView.windowID) }
        }
        // There are no help pages. `CmdTabListing` hides the empty menu.
        CommandGroup(replacing: .help) {}
    }
}

private struct MenuBarLabel: View {
    let status: TimerList.Status

    var body: some View {
        switch status {
        case .idle:
            Image(systemName: "hourglass")
                .accessibilityLabel("Menubar Timer")
        case .running(let remaining):
            HStack {
                Image(systemName: "hourglass")
                Text(verbatim: formatCountdown(remaining))
                    .monospacedDigit()
            }
        case .paused:
            Image(systemName: "pause.circle")
                .accessibilityLabel("Paused")
        }
    }
}
