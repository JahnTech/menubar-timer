import Foundation
import Testing
@testable import MenubarTimer

struct InstallationTests {
    private static let cask = """
        cask "menubar-timer" do
          version "0.2.0"
          sha256 "cecbb5da1a87ae2d1e3224511ec86e2c66e05a0e30c34f7e83c9ee0c11efe092"

          url "https://github.com/JahnTech/menubar-timer/releases/download/v#{version}/Menubar-Timer-#{version}.dmg"
        end
        """

    @Test func homebrewIsRecognisedByItsFolder() throws {
        let folder = URL.temporaryDirectory.appending(path: "Caskroom-\(UUID().uuidString)")
        #expect(Installation(caskFolder: folder) == .byHand)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(Installation(caskFolder: folder) == .homebrew)
    }

    @Test func eachInstallationAsksWhereItsUpdateComesFrom() {
        #expect(Installation.byHand.address.absoluteString
            == "https://api.github.com/repos/JahnTech/menubar-timer/releases/latest")
        #expect(Installation.homebrew.address.absoluteString
            == "https://raw.githubusercontent.com/JahnTech/homebrew-tap/main/Casks/menubar-timer.rb")
    }

    @Test func readsTheVersionOfARelease() {
        let release = #"{"tag_name": "v0.2.0", "name": "Menubar Timer 0.2.0", "draft": false}"#
        #expect(Installation.byHand.version(in: Data(release.utf8)) == "0.2.0")
    }

    @Test func readsTheVersionOfTheCask() {
        #expect(Installation.homebrew.version(in: Data(Self.cask.utf8)) == "0.2.0")
    }

    @Test(arguments: [
        "", "<html>Sign in to the Wi-Fi</html>", "{}", #"{"tag_name": 2}"#, #"{"tag_name": "latest"}"#,
        #"{"tag_name": "v0.2.0-rc1"}"#, #"version "latest""#, #"version "0.2.0-rc1""#,
    ])
    func ignoresAnUnexpectedAnswer(answer: String) {
        #expect(Installation.byHand.version(in: Data(answer.utf8)) == nil)
        #expect(Installation.homebrew.version(in: Data(answer.utf8)) == nil)
    }
}
