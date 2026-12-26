import SwiftUI

/// One timer in the panel, with its controls.
struct TimerRow: View {
    let timer: CountdownTimer
    let timers: TimerList

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(timer.name)
                    .lineLimit(1)
                time
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Spacer()
            controls
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
        }
    }

    @ViewBuilder private var time: some View {
        switch timer.state {
        case .running(let end):
            // The start lies in the past and a whole number of seconds before
            // the end, so the text changes exactly on this timer's seconds.
            TimelineView(.periodic(from: end - 400_000, by: 1)) { context in
                Text(verbatim: formatCountdown(timer.remaining(at: context.date)))
            }
        case .paused(let remaining):
            Text("\(formatCountdown(remaining)), paused")
        case .finished:
            Text("Time is up")
        }
    }

    @ViewBuilder private var controls: some View {
        switch timer.state {
        case .running:
            button("Pause", "pause.fill") { timers.pause(timer.id) }
            button("Cancel", "xmark") { timers.remove(timer.id) }
        case .paused:
            button("Resume", "play.fill") { timers.resume(timer.id) }
            button("Cancel", "xmark") { timers.remove(timer.id) }
        case .finished:
            button("Dismiss", "checkmark") { timers.remove(timer.id) }
        }
    }

    private func button(_ title: LocalizedStringKey, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Label(title, systemImage: icon) }
            .help(title)
    }
}
