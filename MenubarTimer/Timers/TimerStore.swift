import Foundation

/// Keeps the timers for the next launch.
struct TimerStore {
    private static let key = "timers"

    var defaults = UserDefaults.standard

    /// The tests run inside the real app. They get an empty store, so that they
    /// cannot use up the alert of a saved timer.
    static var forThisLaunch: TimerStore {
        let isTestRun = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        return isTestRun ? TimerStore(defaults: UserDefaults(suiteName: "MenubarTimerTestRun")!) : TimerStore()
    }

    func load() -> [CountdownTimer] {
        guard let data = defaults.data(forKey: Self.key) else { return [] }
        return (try? JSONDecoder().decode([CountdownTimer].self, from: data)) ?? []
    }

    func save(_ timers: [CountdownTimer]) {
        defaults.set(try? JSONEncoder().encode(timers), forKey: Self.key)
    }
}
