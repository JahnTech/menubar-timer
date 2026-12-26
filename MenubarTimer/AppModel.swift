import Foundation
import Observation

/// Connects the timers to the interface and keeps the menu bar up to date.
@Observable
final class AppModel {
    /// The sound stops by itself after this time. The alert window stays.
    private static let ringingLimit: TimeInterval = 60

    let timers: TimerList
    let presets: PresetList
    private(set) var status = TimerList.Status.idle

    @ObservationIgnored var alert: FinishAlert? {
        didSet { refresh() }
    }
    @ObservationIgnored private var ringsUntil: Date?
    @ObservationIgnored private var sleepStart: Date?
    @ObservationIgnored private var nextRefresh: Task<Void, Never>?
    private let keepAwake: (Bool) -> Void
    private let now: () -> Date

    init(
        presets: PresetList = PresetList(),
        store: TimerStore = TimerStore(),
        keepAwake: @escaping (Bool) -> Void,
        now: @escaping () -> Date = { Date() }
    ) {
        self.presets = presets
        self.keepAwake = keepAwake
        self.now = now
        timers = TimerList(timers: store.load(), now: now)
        timers.onChange = { [weak self] in
            guard let self else { return }
            store.save(timers.timers)
            refresh()
        }
        refresh()
    }

    func macWillSleep() {
        sleepStart = now()
    }

    /// Rings for timers that ended during sleep, even if the sound has already
    /// played: a sleeping Mac wakes up briefly by itself, and nobody hears it.
    func macDidWake() {
        refresh()
        guard let start = sleepStart else { return }
        sleepStart = nil
        if timers.finishedTimers.contains(where: { $0.endedAt.map { $0 >= start } ?? false }) {
            ringsUntil = now() + Self.ringingLimit
            refresh()
        }
    }

    func refresh() {
        if !timers.finishDueTimers().isEmpty {
            ringsUntil = now() + Self.ringingLimit
        }
        let hasFinishedTimers = !timers.finishedTimers.isEmpty
        if let end = ringsUntil, !hasFinishedTimers || now() >= end {
            ringsUntil = nil
        }
        alert?.update(isVisible: hasFinishedTimers, isRinging: ringsUntil != nil)
        status = timers.status
        if case .running = status { keepAwake(true) } else { keepAwake(false) }
        scheduleNextRefresh()
    }

    /// Wakes up exactly when the shown time changes or the sound has to stop,
    /// and not at all while neither is pending.
    private func scheduleNextRefresh() {
        nextRefresh?.cancel()
        var delays: [TimeInterval] = []
        if case .running(let remaining) = status {
            delays.append(remaining - Double(max(displayedSeconds(remaining), 1) - 1))
        }
        if let ringsUntil {
            delays.append(ringsUntil.timeIntervalSince(now()))
        }
        guard let delay = delays.min() else { return }
        nextRefresh = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            self?.refresh()
        }
    }
}
