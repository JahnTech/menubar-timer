import Foundation

/// Keeps the Mac from going to sleep by itself. The display may still turn off,
/// and closing the lid still puts the Mac to sleep.
final class SleepBlocker {
    private var activity: NSObjectProtocol?

    func update(isNeeded: Bool) {
        if isNeeded, activity == nil {
            // `userInitiated` also keeps macOS from slowing down the app in the
            // background, which could delay the alert.
            activity = ProcessInfo.processInfo.beginActivity(options: .userInitiated, reason: "A timer is running")
        } else if !isNeeded, let activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }
    }
}
