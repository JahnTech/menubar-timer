import Foundation
import Testing
@testable import MenubarTimer

/// Stands in for GitHub, so that the tests do not use the network.
private final class GitHubStub {
    /// No version means no connection.
    var version: String? = "0.2.0"
    private(set) var requests: [URL] = []

    func load(_ address: URL) throws -> Data {
        requests.append(address)
        guard let version else { throw URLError(.notConnectedToInternet) }
        return Data(#"{"tag_name": "v\#(version)"}"#.utf8)
    }
}

struct UpdateCheckTests {
    private static let hour: TimeInterval = 60 * 60

    private let clock = TestClock()
    private let defaults = TestDefaults()
    private let gitHub = GitHubStub()

    private func launch(version: String = "0.1.0") -> UpdateCheck {
        UpdateCheck(
            installation: .byHand,
            installedVersion: version,
            defaults: defaults.store,
            now: { [clock] in clock.now },
            load: { [gitHub] in try gitHub.load($0) }
        )
    }

    /// Launches the app with the daily check on and its first check done.
    private func launchSwitchedOn(version: String = "0.1.0") async -> UpdateCheck {
        let check = launch(version: version)
        check.set(true)
        await check.checkIfDue()
        return check
    }

    @Test func isOffAndSilentByDefault() async {
        let check = launch()
        await check.checkIfDue()
        #expect(!check.isOn)
        #expect(gitHub.requests.isEmpty)
    }

    @Test func knowsTheInstalledVersionWithoutACheck() {
        #expect(launch(version: "0.1.0").installedVersion == "0.1.0")
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        #expect(UpdateCheck(defaults: defaults.store).installedVersion == version)
        #expect(gitHub.requests.isEmpty)
    }

    @Test func checksAsSoonAsItIsSwitchedOn() async {
        let check = await launchSwitchedOn()
        #expect(check.isOn)
        #expect(check.newVersion == "0.2.0")
        #expect(gitHub.requests == [Installation.byHand.address])
    }

    @Test(arguments: [
        ("0.1.0", "0.1.1", true), ("0.9.0", "0.10.0", true), ("0.9.9", "1.0.0", true),
        ("0.2.0", "0.2.0", false), ("0.10.0", "0.9.0", false), ("1.0.0", "0.9.9", false),
    ])
    func announcesOnlyANewerVersion(installed: String, published: String, isNewer: Bool) async {
        gitHub.version = published
        let check = await launchSwitchedOn(version: installed)
        #expect(gitHub.requests.count == 1)
        #expect(check.newVersion == (isNewer ? published : nil))
    }

    @Test func checksOnceADay() async {
        let check = await launchSwitchedOn()
        clock.advance(24 * Self.hour - 1)
        await check.checkIfDue()
        #expect(gitHub.requests.count == 1)
        clock.advance(1)
        await check.checkIfDue()
        #expect(gitHub.requests.count == 2)
    }

    @Test func aRelaunchDoesNotCheckAgainOnTheSameDay() async {
        _ = await launchSwitchedOn()
        clock.advance(Self.hour)
        let second = launch()
        await second.checkIfDue()
        #expect(second.isOn)
        #expect(second.newVersion == "0.2.0")
        #expect(gitHub.requests.count == 1)
    }

    @Test func aClockThatWasSetBackDoesNotStopTheCheck() async {
        let check = await launchSwitchedOn()
        clock.advance(-1000 * Self.hour)
        await check.checkIfDue()
        #expect(gitHub.requests.count == 2)
    }

    @Test func triesAgainAnHourAfterAFailure() async {
        gitHub.version = nil
        let check = await launchSwitchedOn()
        #expect(check.newVersion == nil)
        gitHub.version = "0.2.0"
        clock.advance(Self.hour - 1)
        await check.checkIfDue()
        #expect(gitHub.requests.count == 1)
        clock.advance(1)
        await check.checkIfDue()
        #expect(check.newVersion == "0.2.0")
    }

    @Test func aFailureKeepsWhatIsAlreadyKnown() async {
        let check = await launchSwitchedOn()
        gitHub.version = nil
        clock.advance(24 * Self.hour)
        await check.checkIfDue()
        #expect(gitHub.requests.count == 2)
        #expect(check.newVersion == "0.2.0")
    }

    @Test func theNoticeIsGoneAfterTheUpdate() async {
        let old = await launchSwitchedOn()
        #expect(old.newVersion == "0.2.0")
        #expect(launch(version: "0.2.0").newVersion == nil)
    }

    @Test func switchingOffEndsTheChecksAndRemovesTheNotice() async {
        let check = await launchSwitchedOn()
        check.set(false)
        #expect(check.newVersion == nil)
        clock.advance(48 * Self.hour)
        await check.checkIfDue()
        #expect(gitHub.requests.count == 1)
        #expect(!launch().isOn)
    }

    @Test func checkNowWorksWhileSwitchedOff() async {
        let check = launch()
        #expect(await check.checkNow() == .newVersion)
        #expect(check.newVersion == "0.2.0")
        #expect(!check.isOn)
        #expect(launch().newVersion == "0.2.0")
    }

    @Test func checkNowAlwaysAnswers() async {
        let check = launch(version: "0.2.0")
        #expect(await check.checkNow() == .upToDate)
        gitHub.version = nil
        #expect(await check.checkNow() == .failed)
        gitHub.version = "0.3.0"
        #expect(await check.checkNow() == .newVersion)
    }
}
