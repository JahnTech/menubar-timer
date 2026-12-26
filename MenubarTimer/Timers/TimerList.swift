import Foundation
import Observation

/// All timers, and everything that can be done with them.
///
/// It knows nothing about the interface. The clock is passed in, so that tests
/// can move the time forward instead of waiting.
@Observable
final class TimerList {
    /// What the menu bar shows.
    enum Status: Equatable {
        case idle
        /// The remaining time of the running timer that ends next.
        case running(remaining: TimeInterval)
        case paused
    }

    private(set) var timers: [CountdownTimer] {
        didSet { onChange?() }
    }

    /// Called after every change to the timers.
    @ObservationIgnored var onChange: (() -> Void)?

    private let now: () -> Date

    init(timers: [CountdownTimer] = [], now: @escaping () -> Date = { Date() }) {
        self.timers = timers
        self.now = now
    }

    var status: Status {
        let current = now()
        var remaining: [TimeInterval] = []
        var hasPausedTimer = false
        for timer in timers {
            switch timer.state {
            case .running: remaining.append(timer.remaining(at: current))
            case .paused: hasPausedTimer = true
            case .finished: break
            }
        }
        if let next = remaining.min() { return .running(remaining: next) }
        return hasPausedTimer ? .paused : .idle
    }

    /// The timers waiting to be dismissed, in the order they ended.
    var finishedTimers: [CountdownTimer] {
        timers
            .compactMap { timer in timer.endedAt.map { (end: $0, timer: timer) } }
            .sorted { $0.end < $1.end }
            .map(\.timer)
    }

    @discardableResult
    func start(duration: TimeInterval, label: String? = nil) -> UUID {
        let trimmed = label?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let timer = CountdownTimer(
            id: UUID(),
            label: trimmed.isEmpty ? nil : trimmed,
            duration: duration,
            state: .running(endsAt: now() + duration)
        )
        timers.append(timer)
        return timer.id
    }

    /// Does nothing if the time is already up, so that the alert is not lost.
    func pause(_ id: UUID) {
        update(id) { timer in
            let remaining = timer.remaining(at: now())
            guard case .running = timer.state, remaining > 0 else { return }
            timer.state = .paused(remaining: remaining)
        }
    }

    func resume(_ id: UUID) {
        update(id) { timer in
            guard case .paused(let remaining) = timer.state else { return }
            timer.state = .running(endsAt: now() + remaining)
        }
    }

    /// Starts a finished timer again with its full duration.
    func repeatTimer(_ id: UUID) {
        restart(id) { $0.duration }
    }

    /// Lets a finished timer run on for the given time.
    func extend(_ id: UUID, by seconds: TimeInterval) {
        restart(id) { _ in seconds }
    }

    /// Cancels a timer, or dismisses a finished one.
    func remove(_ id: UUID) {
        timers.removeAll { $0.id == id }
    }

    /// Marks every timer whose time is up as finished and returns those timers,
    /// the earliest first. Each timer is returned only once.
    func finishDueTimers() -> [CountdownTimer] {
        let current = now()
        var updated = timers
        var finished: Set<UUID> = []
        for index in updated.indices {
            guard case .running(let end) = updated[index].state, end <= current else { continue }
            updated[index].state = .finished(at: end)
            finished.insert(updated[index].id)
        }
        if !finished.isEmpty { timers = updated }
        return finishedTimers.filter { finished.contains($0.id) }
    }

    private func restart(_ id: UUID, for seconds: (CountdownTimer) -> TimeInterval) {
        update(id) { timer in
            guard case .finished = timer.state else { return }
            timer.state = .running(endsAt: now() + seconds(timer))
        }
    }

    private func update(_ id: UUID, _ change: (inout CountdownTimer) -> Void) {
        guard let index = timers.firstIndex(where: { $0.id == id }) else { return }
        change(&timers[index])
    }
}
