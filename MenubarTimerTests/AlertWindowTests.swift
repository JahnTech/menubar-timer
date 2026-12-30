import AppKit
import Testing
@testable import MenubarTimer

/// Tests with real windows run one after the other, because one of them hides the
/// whole app.
@Suite(.serialized)
enum WindowTests {}

extension WindowTests {
    /// Uses the real window, without sound.
    struct AlertWindowTests {
        @Test func staysWhenTheAppIsHidden() async throws {
            let before = NSApp.windows
            let alert = AlertWindow(timers: TimerList())
            let window = try #require(NSApp.windows.first { !before.contains($0) })
            defer {
                alert.update(isVisible: false, isRinging: false)
                NSApp.unhideWithoutActivation()
            }

            alert.update(isVisible: true, isRinging: false)
            #expect(window.isVisible)
            NSApp.hide(nil)
            try await Task.sleep(for: .milliseconds(300))
            #expect(NSApp.isHidden)
            #expect(window.isVisible)
        }

        @Test func endShowsTheDateFromTheNextDayOn() throws {
            let end = try Date("2026-12-24T12:00:00Z", strategy: .iso8601)
            let sameDay = endText(end, now: end + 60)
            let nextDay = endText(end, now: end + 24 * 3600)
            #expect(!sameDay.contains("24"))
            #expect(nextDay.contains("24"))
            #expect(nextDay.contains(sameDay))
        }
    }
}
