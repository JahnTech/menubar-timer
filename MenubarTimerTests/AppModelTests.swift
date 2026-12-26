import Foundation
import Testing
@testable import MenubarTimer

/// Stands in for the alert window and remembers what it was told.
private final class AlertSpy: FinishAlert {
    var isVisible = false
    var isRinging = false

    func update(isVisible: Bool, isRinging: Bool) {
        self.isVisible = isVisible
        self.isRinging = isRinging
    }
}

/// Remembers whether the Mac was told to stay awake.
private final class AwakeSpy {
    var isAwake = false
}

struct AppModelTests {
    private let clock = TestClock()
    private let defaults = TestDefaults()
    private let awake = AwakeSpy()
    private let alert = AlertSpy()
    private let model: AppModel

    init() {
        model = Self.launch(clock, defaults, awake)
        model.alert = alert
    }

    private static func launch(_ clock: TestClock, _ defaults: TestDefaults, _ awake: AwakeSpy) -> AppModel {
        AppModel(
            store: TimerStore(defaults: defaults.store),
            keepAwake: { awake.isAwake = $0 },
            now: { clock.now }
        )
    }

    /// Starts the app a second time with what the first run has saved.
    private func relaunch() -> (model: AppModel, alert: AlertSpy) {
        let model = Self.launch(clock, defaults, awake)
        let alert = AlertSpy()
        model.alert = alert
        return (model, alert)
    }

    private func advance(_ seconds: TimeInterval) {
        clock.advance(seconds)
        model.refresh()
    }

    @Test func statusFollowsEveryChangeToTheTimers() {
        #expect(model.status == .idle)
        let id = model.timers.start(duration: 60)
        #expect(model.status == .running(remaining: 60))
        model.timers.pause(id)
        #expect(model.status == .paused)
        model.timers.remove(id)
        #expect(model.status == .idle)
    }

    @Test func refreshCountsDownAndFinishesDueTimers() throws {
        model.timers.start(duration: 60)
        clock.advance(20)
        model.refresh()
        #expect(model.status == .running(remaining: 40))

        clock.advance(40)
        model.refresh()
        #expect(model.status == .idle)
        #expect(try #require(model.timers.timers.first).state == .finished(at: clock.now))
    }

    @Test func alertAppearsAndRingsWhenATimerEnds() {
        model.timers.start(duration: 60)
        advance(59)
        #expect(!alert.isVisible)
        advance(1)
        #expect(alert.isVisible)
        #expect(alert.isRinging)
    }

    @Test func ringingStopsAfterOneMinuteButTheAlertStays() {
        model.timers.start(duration: 60)
        advance(60)
        advance(59)
        #expect(alert.isRinging)
        advance(1)
        #expect(!alert.isRinging)
        #expect(alert.isVisible)
    }

    @Test func anotherEndingTimerRingsForAFullMinuteAgain() {
        model.timers.start(duration: 60)
        model.timers.start(duration: 90)
        advance(60)
        advance(30)
        advance(59)
        #expect(alert.isRinging)
        advance(1)
        #expect(!alert.isRinging)
    }

    @Test func alertStaysUntilTheLastTimerIsDismissed() {
        let first = model.timers.start(duration: 60)
        let second = model.timers.start(duration: 60)
        advance(60)
        model.timers.remove(first)
        #expect(alert.isVisible)
        model.timers.remove(second)
        #expect(!alert.isVisible)
        #expect(!alert.isRinging)
    }

    @Test func repeatingAndExtendingCloseTheAlert() {
        let first = model.timers.start(duration: 60)
        let second = model.timers.start(duration: 60)
        advance(60)
        #expect(alert.isVisible)
        model.timers.repeatTimer(first)
        model.timers.extend(second, by: 300)
        #expect(!alert.isVisible)
        #expect(!alert.isRinging)
        #expect(model.status == .running(remaining: 60))
    }

    @Test func timersSurviveARelaunch() {
        model.timers.start(duration: 600, label: "Tea")
        let paused = model.timers.start(duration: 300)
        clock.advance(100)
        model.timers.pause(paused)

        clock.advance(50)
        let second = relaunch()
        #expect(second.model.timers.timers == model.timers.timers)
        #expect(second.model.status == .running(remaining: 450))
        #expect(!second.alert.isVisible)
    }

    @Test func timerThatEndedWhileTheAppWasClosedAlertsAtLaunch() {
        model.timers.start(duration: 60)
        let end = clock.now + 60
        clock.advance(500)
        let second = relaunch()
        #expect(second.alert.isVisible)
        #expect(second.alert.isRinging)
        #expect(second.model.timers.finishedTimers.map(\.endedAt) == [end])
    }

    @Test func onlyDismissedTimersAreForgotten() {
        let first = model.timers.start(duration: 60)
        model.timers.start(duration: 60, label: "Tea")
        advance(60)
        model.timers.remove(first)
        let second = relaunch()
        #expect(second.model.timers.timers.map(\.label) == ["Tea"])
        #expect(second.alert.isVisible)
    }

    @Test func macStaysAwakeOnlyWhileATimerRuns() {
        #expect(!awake.isAwake)
        let id = model.timers.start(duration: 60)
        #expect(awake.isAwake)
        model.timers.pause(id)
        #expect(!awake.isAwake)
        model.timers.resume(id)
        #expect(awake.isAwake)
        advance(60)
        #expect(!awake.isAwake)
    }

    /// A sleeping Mac wakes up briefly by itself, with the display off. The
    /// minute of ringing can pass then without anybody hearing it.
    @Test func timerThatEndedDuringSleepRingsOnWake() {
        model.timers.start(duration: 60)
        model.macWillSleep()
        advance(100)
        advance(60)
        #expect(!alert.isRinging)
        model.macDidWake()
        #expect(alert.isVisible)
        #expect(alert.isRinging)
    }

    @Test func timerThatEndedBeforeSleepDoesNotRingAgain() {
        model.timers.start(duration: 60)
        advance(60)
        advance(60)
        model.macWillSleep()
        clock.advance(100)
        model.macDidWake()
        #expect(alert.isVisible)
        #expect(!alert.isRinging)
    }
}
