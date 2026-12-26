import Foundation
import Testing
@testable import MenubarTimer

struct DurationTextTests {
    @Test(arguments: [
        (0, "0:00"),
        (1499, "24:59"),
        (3600, "1:00:00"),
        (359_999, "99:59:59"),
        // A started second counts, so 0:00 only appears when the time is up.
        (59.2, "1:00"),
        // A tiny rounding error must not add a second.
        (40.000_001, "0:40"),
    ] as [(TimeInterval, String)])
    func countdownText(seconds: TimeInterval, text: String) {
        #expect(formatCountdown(seconds) == text)
    }

    @Test(arguments: [(300, "5m"), (5400, "1h30m"), (90, "1m30s"), (3600, "1h")] as [(TimeInterval, String)])
    func inputTextCanBeReadBack(seconds: TimeInterval, text: String) {
        #expect(durationInput(for: seconds) == text)
        #expect(parseDuration(text) == seconds)
    }
}
