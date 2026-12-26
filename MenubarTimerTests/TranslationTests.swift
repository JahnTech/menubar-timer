import Foundation
import Testing

/// Checks the String Catalog in the source folder, because the built app no
/// longer shows which translations are missing.
struct TranslationTests {
    private struct Catalog: Decodable {
        struct Entry: Decodable {
            var shouldTranslate: Bool?
            var localizations: [String: Localization]?
        }
        struct Localization: Decodable { let stringUnit: Unit }
        struct Unit: Decodable {
            let state: String
            let value: String
        }
        let strings: [String: Entry]
    }

    private nonisolated static let languages = [
        "de", "es", "fr", "it", "ja", "zh-Hans", "ko", "nl", "pl", "pt-BR", "tr", "cs", "hu",
    ]

    @Test(arguments: languages)
    func everyTextIsTranslated(language: String) throws {
        let project = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: project.appending(path: "MenubarTimer/Localizable.xcstrings"))
        let catalog = try JSONDecoder().decode(Catalog.self, from: data)
        #expect(!catalog.strings.isEmpty)

        for (text, entry) in catalog.strings where entry.shouldTranslate != false {
            let unit = entry.localizations?[language]?.stringUnit
            #expect(unit?.state == "translated", "\(text)")
            #expect(unit?.value.isEmpty == false, "\(text)")
            #expect(unit?.value.contains("%@") == text.contains("%@"), "\(text)")
        }
    }

    @Test func theAppOffersAllLanguages() {
        #expect(Set(Bundle.main.localizations).subtracting(["Base"]) == Set(Self.languages + ["en"]))
    }
}
