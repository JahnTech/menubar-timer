import Foundation

/// How the app got onto this Mac. An update has to come the same way.
enum Installation {
    case byHand
    case homebrew

    static let releasePage = URL(string: "https://github.com/JahnTech/menubar-timer/releases/latest")!
    static let homebrewCommand = "brew update && brew upgrade --cask menubar-timer"

    /// Homebrew keeps a folder for every app that it has installed.
    init(caskFolder: URL = URL(filePath: "/opt/homebrew/Caskroom/menubar-timer")) {
        self = FileManager.default.fileExists(atPath: caskFolder.path) ? .homebrew : .byHand
    }

    /// Where the latest version is published. Homebrew gets a release a little
    /// later than GitHub, so its users must not hear about it before.
    var address: URL {
        switch self {
        case .byHand:
            URL(string: "https://api.github.com/repos/JahnTech/menubar-timer/releases/latest")!
        case .homebrew:
            URL(string: "https://raw.githubusercontent.com/JahnTech/homebrew-tap/main/Casks/menubar-timer.rb")!
        }
    }

    /// Reads the version from what the address answers.
    func version(in answer: Data) -> String? {
        switch self {
        case .byHand:
            struct Release: Decodable { let tag_name: String }
            let tag = try? JSONDecoder().decode(Release.self, from: answer).tag_name
            return tag?.wholeMatch(of: /v([0-9]+(?:\.[0-9]+)+)/).map { String($0.1) }
        case .homebrew:
            let cask = String(decoding: answer, as: UTF8.self)
            return cask.firstMatch(of: /(?m)^ *version "([0-9]+(?:\.[0-9]+)+)"/).map { String($0.1) }
        }
    }
}
