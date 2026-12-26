import Foundation

/// The whole seconds to show for a remaining time. A started second counts, so
/// zero only appears when the time is up. The small tolerance keeps rounding
/// errors of the clock from adding a second.
func displayedSeconds(_ seconds: TimeInterval) -> Int {
    max(0, Int((seconds - 0.01).rounded(.up)))
}

/// A remaining time such as `24:59` or `1:00:00`.
func formatCountdown(_ seconds: TimeInterval) -> String {
    let total = displayedSeconds(seconds)
    let hours = total / 3600
    let minutesAndSeconds = (total / 60 % 60, total % 60)
    return hours > 0
        ? String(format: "%d:%02d:%02d", hours, minutesAndSeconds.0, minutesAndSeconds.1)
        : String(format: "%d:%02d", minutesAndSeconds.0, minutesAndSeconds.1)
}

/// A duration in the form the user can type, such as `1h30m`.
func durationInput(for seconds: TimeInterval) -> String {
    let total = Int(seconds)
    return [(total / 3600, "h"), (total / 60 % 60, "m"), (total % 60, "s")]
        .filter { $0.0 > 0 }
        .map { "\($0.0)\($0.1)" }
        .joined()
}

/// A duration in the user's language, such as "1 hr, 30 min".
func durationName(_ seconds: TimeInterval) -> String {
    Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated))
}
