import Foundation
import Testing
@testable import MenubarTimer

struct DurationParserTests {
    @Test(arguments: [
        ("25", 25 * 60),
        ("90s", 90),
        ("1h30", 90 * 60),
        ("1h30m", 90 * 60),
        ("2m30", 150),
        ("1h 15m 10s", 4510),
        (" 5 M ", 300),
        ("99h59m59s", 359_999),
        ("3h", 3 * 3600),
    ])
    func acceptsDuration(input: String, seconds: Int) {
        #expect(parseDuration(input) == TimeInterval(seconds))
    }

    @Test(arguments: ["", "  ", "0", "0s", "abc", "-5", "1.5", "1m2h", "5x", "30s10", "100h", "99999999999999999999"])
    func rejectsInvalidInput(input: String) {
        #expect(parseDuration(input) == nil)
    }
}
