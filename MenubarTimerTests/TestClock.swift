import Foundation

/// A clock that only moves when a test tells it to, so no test has to wait.
final class TestClock {
    var now = Date(timeIntervalSinceReferenceDate: 0)

    func advance(_ seconds: TimeInterval) {
        now += seconds
    }
}
