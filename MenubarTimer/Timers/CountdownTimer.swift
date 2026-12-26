import Foundation

/// One countdown.
struct CountdownTimer: Identifiable, Codable, Equatable {
    enum State: Codable, Equatable {
        /// Stores the end time instead of a decreasing counter. A counter would
        /// drift, and it would be wrong after the Mac was asleep.
        case running(endsAt: Date)
        case paused(remaining: TimeInterval)
        case finished(at: Date)
    }

    let id: UUID
    let label: String?
    /// The duration it was started with. "Repeat" uses it again.
    let duration: TimeInterval
    var state: State

    /// The label, or the duration for a timer without one.
    var name: String { label ?? durationName(duration) }

    var endedAt: Date? {
        if case .finished(let end) = state { end } else { nil }
    }

    func remaining(at now: Date) -> TimeInterval {
        switch state {
        case .running(let end): max(0, end.timeIntervalSince(now))
        case .paused(let remaining): remaining
        case .finished: 0
        }
    }
}
