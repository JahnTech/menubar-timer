import AppKit
import Testing
@testable import MenubarTimer

extension WindowTests {
    /// Uses the real Settings window of the app that runs the tests.
    struct SettingsWindowTests {
        enum WayToClose: CaseIterable {
            case escape, doneButton, closeButton
        }

        @Test func escapeClosesTheWindowWhileAFieldIsEdited() async throws {
            let window = try await openSettings()
            defer { window.close() }
            try await editFirstPreset(in: window)

            pressEscape(in: window)
            #expect(await becomesTrue { !window.isVisible })
        }

        @Test func escapeClosesTheWindowWhileNoFieldIsEdited() async throws {
            let window = try await openSettings()
            defer { window.close() }
            window.makeFirstResponder(nil)
            #expect(!(window.firstResponder is NSTextView))

            pressEscape(in: window)
            #expect(await becomesTrue { !window.isVisible })
        }

        @Test(arguments: WayToClose.allCases)
        func closingSavesAValidPreset(way: WayToClose) async throws {
            let window = try await openSettings()
            defer { window.close() }
            let editor = try await editFirstPreset(in: window)
            // The app keeps its presets between these tests.
            let minutes = firstPreset == 120 ? 3 : 2
            type("\(minutes)", into: editor)

            try await close(window, way)
            #expect(await becomesTrue { firstPreset == Double(minutes * 60) })
        }

        @Test(arguments: WayToClose.allCases)
        func closingDropsAnInvalidPreset(way: WayToClose) async throws {
            let window = try await openSettings()
            defer { window.close() }
            let editor = try await editFirstPreset(in: window)
            let saved = firstPreset
            type("abc", into: editor)

            try await close(window, way)
            #expect(firstPreset == saved)

            let reopened = try await openSettings()
            defer { reopened.close() }
            try await editFirstPreset(in: reopened)
        }

        private var firstPreset: TimeInterval? {
            PresetList(defaults: TimerStore.forThisLaunch.defaults).durations.first
        }

        private func type(_ text: String, into editor: NSTextView) {
            editor.selectAll(nil)
            editor.insertText(text, replacementRange: editor.selectedRange())
            #expect(editor.string == text)
        }

        private func close(_ window: NSWindow, _ way: WayToClose) async throws {
            switch way {
            case .escape:
                pressEscape(in: window)
            case .doneButton:
                clickBottomRight(of: window)
            case .closeButton:
                window.performClose(nil)
            }
            try #require(await becomesTrue { !window.isVisible })
        }

        /// Puts the cursor into the first text field, which is the shortest preset.
        @discardableResult
        private func editFirstPreset(in window: NSWindow) async throws -> NSTextView {
            var field: NSTextField?
            _ = await becomesTrue {
                field = window.contentView.flatMap(firstTextField)
                return field != nil
            }
            window.makeFirstResponder(field)
            let editor = try #require(window.firstResponder as? NSTextView)
            let shown = durationInput(for: try #require(firstPreset))
            try #require(await becomesTrue { editor.string == shown })
            return editor
        }

        private func firstTextField(in view: NSView) -> NSTextField? {
            if let field = view as? NSTextField, field.isEditable { return field }
            return view.subviews.lazy.compactMap(firstTextField).first
        }
    }
}
