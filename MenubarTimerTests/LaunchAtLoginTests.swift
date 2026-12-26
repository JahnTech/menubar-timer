import Foundation
import Testing
@testable import MenubarTimer

/// Stands in for macOS, so that the tests do not change the real login items.
private final class LoginItemStub: LoginItem {
    struct Refused: Error {}

    var isEnabled = false
    var refuses = false

    func register() throws {
        if refuses { throw Refused() }
        isEnabled = true
    }

    func unregister() throws {
        isEnabled = false
    }
}

struct LaunchAtLoginTests {
    private let defaults = TestDefaults()
    private let item = LoginItemStub()

    private func launch() -> LaunchAtLogin {
        let launchAtLogin = LaunchAtLogin(item: item, defaults: defaults.store)
        launchAtLogin.enableOnFirstLaunch()
        return launchAtLogin
    }

    @Test func isOnAfterTheFirstLaunch() {
        #expect(launch().isEnabled)
        #expect(item.isEnabled)
    }

    @Test func staysOffOnceSwitchedOff() {
        launch().set(false)
        #expect(!item.isEnabled)
        #expect(!launch().isEnabled)
        #expect(!item.isEnabled)
    }

    @Test func canBeSwitchedOnAgain() {
        let launchAtLogin = launch()
        launchAtLogin.set(false)
        launchAtLogin.set(true)
        #expect(launchAtLogin.isEnabled)
        #expect(item.isEnabled)
    }

    @Test func followsAChangeInSystemSettings() {
        let launchAtLogin = launch()
        item.isEnabled = false
        launchAtLogin.refresh()
        #expect(!launchAtLogin.isEnabled)
    }

    @Test func saysWhenMacOSRefuses() {
        let launchAtLogin = launch()
        launchAtLogin.set(false)
        item.refuses = true
        launchAtLogin.set(true)
        #expect(!launchAtLogin.isEnabled)
        #expect(launchAtLogin.needsApproval)
    }
}
