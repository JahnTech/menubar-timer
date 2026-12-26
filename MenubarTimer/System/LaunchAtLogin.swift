import Foundation
import Observation
import ServiceManagement

/// The app's entry in the login items of macOS.
protocol LoginItem {
    var isEnabled: Bool { get }
    func register() throws
    func unregister() throws
}

extension SMAppService: LoginItem {
    var isEnabled: Bool { status == .enabled }
}

/// The "Launch at login" switch. macOS keeps the actual setting, because it can
/// be changed in System Settings as well.
@Observable
final class LaunchAtLogin {
    private static let key = "didEnableLaunchAtLogin"

    private(set) var isEnabled: Bool
    /// macOS did not switch it on, so the user has to do it in System Settings.
    private(set) var needsApproval = false

    private let item: LoginItem
    private let defaults: UserDefaults

    init(item: LoginItem = SMAppService.mainApp, defaults: UserDefaults = .standard) {
        self.item = item
        self.defaults = defaults
        isEnabled = item.isEnabled
    }

    /// Happens only once, so that it stays off after the user switched it off.
    func enableOnFirstLaunch() {
        guard !defaults.bool(forKey: Self.key) else { return }
        defaults.set(true, forKey: Self.key)
        set(true)
    }

    func set(_ enabled: Bool) {
        // The result is read back from macOS below, so an error needs no
        // handling of its own.
        try? enabled ? item.register() : item.unregister()
        isEnabled = item.isEnabled
        needsApproval = enabled && !isEnabled
    }

    /// Picks up a change made in System Settings.
    func refresh() {
        isEnabled = item.isEnabled
        if isEnabled { needsApproval = false }
    }
}
