import SwiftUI

/// The content of the alert window: one entry for each finished timer.
struct AlertView: View {
    let timers: TimerList

    private static let visibleEntries = 4
    private static let entryHeight: CGFloat = 90

    var body: some View {
        let finished = timers.finishedTimers
        ScrollView {
            VStack(spacing: 0) {
                ForEach(finished) { timer in
                    AlertEntry(timer: timer, timers: timers)
                        .frame(height: Self.entryHeight)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: 380, height: Self.entryHeight * CGFloat(min(finished.count, Self.visibleEntries)))
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .ignoresSafeArea()
    }
}

private struct AlertEntry: View {
    let timer: CountdownTimer
    let timers: TimerList

    private static let extraTime: TimeInterval = 5 * 60

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "hourglass.bottomhalf.filled")
                .font(.largeTitle)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(timer.name)
                    .font(.title2.bold())
                    .lineLimit(1)
                if let end = timer.endedAt {
                    // The alert may still be open on the next day.
                    TimelineView(.everyMinute) { context in
                        Text("Ended: \(endText(end, now: context.date))")
                            .foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Button("Dismiss") { timers.remove(timer.id) }
                        .buttonStyle(.borderedProminent)
                    Button("Repeat") { timers.repeatTimer(timer.id) }
                    Button("+5 Minutes") { timers.extend(timer.id, by: Self.extraTime) }
                }
                .padding(.top, 4)
            }
            Spacer(minLength: 0)
        }
    }
}

/// Only the time for today, and the date as well for an earlier day.
func endText(_ end: Date, now: Date) -> String {
    end.formatted(date: Calendar.current.isDate(end, inSameDayAs: now) ? .omitted : .abbreviated, time: .shortened)
}
