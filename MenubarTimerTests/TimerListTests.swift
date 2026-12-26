import Foundation
import Testing
@testable import MenubarTimer

struct TimerListTests {
    private let clock = TestClock()
    private let list: TimerList

    init() {
        list = TimerList(now: { [clock] in clock.now })
    }

    private func timer(_ id: UUID) throws -> CountdownTimer {
        try #require(list.timers.first { $0.id == id })
    }

    @Test func startedTimerCountsDown() throws {
        let id = list.start(duration: 60)
        clock.advance(20)
        #expect(try timer(id).remaining(at: clock.now) == 40)
    }

    @Test func pausedTimerKeepsItsRemainingTime() throws {
        let id = list.start(duration: 60)
        clock.advance(20)
        list.pause(id)
        clock.advance(100)
        #expect(try timer(id).state == .paused(remaining: 40))
        #expect(list.finishDueTimers().isEmpty)
    }

    @Test func resumedTimerContinuesWhereItStopped() throws {
        let id = list.start(duration: 60)
        clock.advance(20)
        list.pause(id)
        clock.advance(100)
        list.resume(id)
        clock.advance(10)
        #expect(try timer(id).remaining(at: clock.now) == 30)
    }

    @Test func timerThatIsAlreadyDueCannotBePaused() throws {
        let id = list.start(duration: 60)
        clock.advance(60)
        list.pause(id)
        #expect(list.finishDueTimers().map(\.id) == [id])
    }

    @Test func statusShowsTheRunningTimerThatEndsNext() {
        #expect(list.status == .idle)

        let short = list.start(duration: 60)
        _ = list.start(duration: 300)
        #expect(list.status == .running(remaining: 60))

        list.pause(short)
        #expect(list.status == .running(remaining: 300))
    }

    @Test func statusIsPausedWhenNoTimerRuns() {
        let id = list.start(duration: 60)
        list.pause(id)
        #expect(list.status == .paused)
    }

    @Test func finishedTimerIsReportedOnce() {
        let id = list.start(duration: 60)
        clock.advance(59)
        #expect(list.finishDueTimers().isEmpty)
        clock.advance(1)
        #expect(list.finishDueTimers().map(\.id) == [id])
        #expect(list.finishDueTimers().isEmpty)
        #expect(list.status == .idle)
    }

    @Test func timersThatEndedAreReportedInTheOrderTheyEnded() {
        let late = list.start(duration: 120)
        let early = list.start(duration: 60)
        clock.advance(500)
        #expect(list.finishDueTimers().map(\.id) == [early, late])
    }

    @Test func finishedTimersAreListedInTheOrderTheyEnded() {
        let late = list.start(duration: 120)
        let early = list.start(duration: 60)
        list.start(duration: 900)
        clock.advance(500)
        _ = list.finishDueTimers()
        #expect(list.finishedTimers.map(\.id) == [early, late])
    }

    @Test func lateReportStatesWhenTheTimerReallyEnded() throws {
        let end = clock.now + 60
        let id = list.start(duration: 60)
        clock.advance(3600)
        _ = list.finishDueTimers()
        #expect(try timer(id).state == .finished(at: end))
    }

    @Test func repeatStartsTheFullDurationAgain() throws {
        let id = list.start(duration: 60, label: "Tea")
        clock.advance(90)
        _ = list.finishDueTimers()
        list.repeatTimer(id)
        #expect(try timer(id).state == .running(endsAt: clock.now + 60))
        #expect(try timer(id).label == "Tea")
    }

    @Test func extendingAddsTimeButKeepsTheOriginalDuration() throws {
        let id = list.start(duration: 60)
        clock.advance(90)
        _ = list.finishDueTimers()
        list.extend(id, by: 300)
        #expect(try timer(id).state == .running(endsAt: clock.now + 300))
        #expect(try timer(id).duration == 60)
    }

    @Test func removedTimerIsGone() {
        let first = list.start(duration: 60)
        let second = list.start(duration: 120)
        list.remove(first)
        #expect(list.timers.map(\.id) == [second])
    }

    @Test(arguments: [("  Tea ", "Tea"), ("   ", nil), (nil, nil)] as [(String?, String?)])
    func labelIsTrimmedAndOptional(input: String?, expected: String?) throws {
        let id = list.start(duration: 60, label: input)
        #expect(try timer(id).label == expected)
    }

    @Test func savedTimersContinueInANewList() throws {
        let running = list.start(duration: 60, label: "Tea")
        let paused = list.start(duration: 120)
        list.pause(paused)

        let data = try JSONEncoder().encode(list.timers)
        clock.advance(500)
        let saved = try JSONDecoder().decode([CountdownTimer].self, from: data)
        let restored = TimerList(timers: saved, now: { [clock] in clock.now })

        #expect(restored.finishDueTimers().map(\.id) == [running])
        #expect(restored.timers.first { $0.id == paused }?.state == .paused(remaining: 120))
    }
}
