import AppKit
import Testing
@testable import MenubarTimer

// What the tests with real windows do to a window.

/// Clicks where the "Done" button is. SwiftUI hides its buttons from code
/// in the same app, so the test cannot look it up.
func clickBottomRight(of window: NSWindow) {
    let location = NSPoint(x: window.frame.width - 32, y: 28)
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        guard let event = NSEvent.mouseEvent(
            with: type, location: location, modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
            context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        ) else { continue }
        window.sendEvent(event)
    }
}

func pressEscape(in window: NSWindow) {
    for type in [NSEvent.EventType.keyDown, .keyUp] {
        guard let event = NSEvent.keyEvent(
            with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, characters: "\u{1b}",
            charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53
        ) else { continue }
        NSApp.sendEvent(event)
    }
}

func becomesTrue(_ condition: () -> Bool) async -> Bool {
    for _ in 0..<40 {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(50))
    }
    return condition()
}

var aboutTitle: String { String(localized: "About Menubar Timer") }

var aboutWindows: [NSWindow] {
    NSApp.windows.filter { $0.isVisible && $0.title == aboutTitle }
}

/// macOS lists the window in the menu "Window". The button in the panel
/// cannot be used, because the panel opens only after a real click.
func openAbout() async throws -> NSWindow {
    let menu = try #require(NSApp.windowsMenu)
    let index = try #require(menu.items.firstIndex { $0.title == aboutTitle })
    menu.performActionForItem(at: index)
    _ = await becomesTrue { !aboutWindows.isEmpty }
    // SwiftUI connects the buttons a moment after the window is visible.
    try await Task.sleep(for: .milliseconds(500))
    return try #require(aboutWindows.first)
}

func openSettings() async throws -> NSWindow {
    let menu = try #require(NSApp.mainMenu?.items.first?.submenu)
    let index = try #require(menu.items.firstIndex { $0.keyEquivalent == "," })
    let before = NSApp.windows.filter(\.isVisible)
    menu.performActionForItem(at: index)
    var window: NSWindow?
    _ = await becomesTrue {
        window = NSApp.windows.first { $0.isVisible && $0.styleMask.contains(.closable) && !before.contains($0) }
        return window != nil
    }
    // SwiftUI calls `onAppear` of the rows a moment after the window is
    // visible, and nothing outside shows when. Nobody types that fast.
    try await Task.sleep(for: .milliseconds(500))
    return try #require(window)
}
