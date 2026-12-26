import Foundation

/// A settings store of its own for each test, so that the timers and settings of
/// the real app stay untouched.
final class TestDefaults {
    let store: UserDefaults
    private let suiteName = "MenubarTimerTests-\(UUID().uuidString)"

    init() {
        store = UserDefaults(suiteName: suiteName)!
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }
}
