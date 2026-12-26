import Foundation
import Testing
@testable import MenubarTimer

/// The tests run inside the built app, so `Bundle.main` is Menubar Timer.
struct AppConfigurationTests {
    @Test func staysOutOfTheDock() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true)
    }

    @Test func requiresMacOS27() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "LSMinimumSystemVersion") as? String == "27.0")
    }

    @Test func hasItsPermanentIdentifier() {
        #expect(Bundle.main.bundleIdentifier == "com.jahntech.MenubarTimer")
    }

    @Test func testsDoNotTouchTheRealTimers() {
        #expect(TimerStore.forThisLaunch.defaults !== UserDefaults.standard)
    }

    @Test func hasAnIcon() throws {
        let name = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleIconFile") as? String)
        #expect(Bundle.main.url(forResource: name, withExtension: "icns") != nil)
    }
}
