import Foundation
import Observation

/// The durations offered as buttons, shortest first. Every change is saved.
@Observable
final class PresetList {
    private static let key = "presets"

    private(set) var durations: [TimeInterval]
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        durations = defaults.array(forKey: Self.key) as? [TimeInterval] ?? [5, 10, 25, 60].map { $0 * 60 }
    }

    func add(_ duration: TimeInterval) {
        save(durations + [duration])
    }

    func replace(_ old: TimeInterval, with new: TimeInterval) {
        save(durations.filter { $0 != old } + [new])
    }

    func remove(_ duration: TimeInterval) {
        save(durations.filter { $0 != duration })
    }

    private func save(_ changed: [TimeInterval]) {
        durations = Set(changed).sorted()
        defaults.set(durations, forKey: Self.key)
    }
}
