import SwiftUI

/// The entry point. The app has no main window, only an item in the menu bar.
@main
struct MenubarTimerApp: App {
    @State private var model: AppModel
    @State private var launchAtLogin: LaunchAtLogin

    init() {
        let sleepBlocker = SleepBlocker()
        let model = AppModel(store: .forThisLaunch, keepAwake: sleepBlocker.update)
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
    }

    private static func on(_ name: Notification.Name, _ action: @escaping @MainActor @Sendable () -> Void) {
        NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated(action)
        }
    }

    var body: some Scene {
        MenuBarExtra {
            TimerPanel(timers: model.timers, presets: model.presets)
        } label: {
            MenuBarLabel(status: model.status)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(presets: model.presets, launchAtLogin: launchAtLogin)
        }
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
