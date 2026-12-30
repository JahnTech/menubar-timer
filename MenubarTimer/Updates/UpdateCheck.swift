import Foundation
import Observation

/// Looks for a newer version of the app: once a day if the user wants that, and
/// whenever they ask for it.
@Observable
final class UpdateCheck {
    enum Answer {
        case newVersion
        case upToDate
        case failed
    }

    private static let isOnKey = "checksForUpdates"
    private static let newVersionKey = "newVersion"
    private static let nextCheckKey = "nextUpdateCheck"
    private static let hour: TimeInterval = 60 * 60
    private static let day = 24 * hour

    let installation: Installation
    let installedVersion: String
    private(set) var isOn: Bool
    /// Stays until it is installed, also after a relaunch.
    private(set) var newVersion: String?

    @ObservationIgnored private var schedule: Task<Void, Never>?
    private let defaults: UserDefaults
    private let now: () -> Date
    private let load: (URL) async throws -> Data

    init(
        installation: Installation = Installation(),
        installedVersion: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as! String,
        defaults: UserDefaults = .standard,
        now: @escaping () -> Date = { Date() },
        load: @escaping (URL) async throws -> Data = UpdateCheck.download
    ) {
        self.installation = installation
        self.installedVersion = installedVersion
        self.defaults = defaults
        self.now = now
        self.load = load
        isOn = defaults.bool(forKey: Self.isOnKey)
        remember(defaults.string(forKey: Self.newVersionKey))
    }

    func set(_ on: Bool) {
        isOn = on
        defaults.set(on, forKey: Self.isOnKey)
        defaults.removeObject(forKey: Self.nextCheckKey)
        if !on { remember(nil) }
        start()
    }

    /// Checks whenever a day has passed, for as long as the app is open.
    func start() {
        schedule?.cancel()
        schedule = Task { [weak self] in
            while !Task.isCancelled, let delay = self?.timeUntilNextCheck {
                if delay > 0 {
                    // Also counts the time that the Mac is asleep.
                    try? await Task.sleep(for: .seconds(delay), clock: .continuous)
                } else {
                    await self?.checkIfDue()
                }
            }
        }
    }

    func checkIfDue() async {
        guard timeUntilNextCheck == 0, let latest = await latestVersion() else { return }
        // It may have been switched off in the meantime.
        if isOn { remember(latest) }
    }

    func checkNow() async -> Answer {
        guard let latest = await latestVersion() else { return .failed }
        remember(latest)
        return newVersion == nil ? .upToDate : .newVersion
    }

    /// Nothing while the daily check is off.
    private var timeUntilNextCheck: TimeInterval? {
        guard isOn else { return nil }
        guard let next = defaults.object(forKey: Self.nextCheckKey) as? Date else { return 0 }
        let delay = next.timeIntervalSince(now())
        // More than a day means that the clock was set back.
        return delay > Self.day ? 0 : max(delay, 0)
    }

    private func latestVersion() async -> String? {
        // Set before the request, so that a failure is followed by another try.
        defaults.set(now() + Self.hour, forKey: Self.nextCheckKey)
        guard let answer = try? await load(installation.address),
              let version = installation.version(in: answer) else { return nil }
        defaults.set(now() + Self.day, forKey: Self.nextCheckKey)
        return version
    }

    private func remember(_ version: String?) {
        let isNewer = version?.compare(installedVersion, options: .numeric) == .orderedDescending
        newVersion = isNewer ? version : nil
        defaults.set(newVersion, forKey: Self.newVersionKey)
    }

    static func download(_ address: URL) async throws -> Data {
        // Keeps no cookies and no copy of the answer.
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: URLRequest(url: address, timeoutInterval: 15))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
