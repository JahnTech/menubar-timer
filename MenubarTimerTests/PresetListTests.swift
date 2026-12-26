import Foundation
import Testing
@testable import MenubarTimer

struct PresetListTests {
    private let testDefaults = TestDefaults()
    private var defaults: UserDefaults { testDefaults.store }

    @Test func startsWithTheDefaultPresets() {
        #expect(PresetList(defaults: defaults).durations == [300, 600, 1500, 3600])
    }

    @Test func addedPresetIsSortedIn() {
        let presets = PresetList(defaults: defaults)
        presets.add(420)
        #expect(presets.durations == [300, 420, 600, 1500, 3600])
    }

    @Test func presetExistsOnlyOnce() {
        let presets = PresetList(defaults: defaults)
        presets.add(300)
        presets.replace(600, with: 1500)
        #expect(presets.durations == [300, 1500, 3600])
    }

    @Test func changesAreKeptForTheNextLaunch() {
        let presets = PresetList(defaults: defaults)
        presets.replace(300, with: 240)
        presets.remove(3600)
        #expect(PresetList(defaults: defaults).durations == [240, 600, 1500])
    }

    @Test func allPresetsCanBeRemoved() {
        let presets = PresetList(defaults: defaults)
        presets.durations.forEach(presets.remove)
        #expect(PresetList(defaults: defaults).durations.isEmpty)
    }
}
