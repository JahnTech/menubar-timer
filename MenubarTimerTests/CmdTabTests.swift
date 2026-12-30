import AppKit
import Testing
@testable import MenubarTimer

extension WindowTests {
    /// macOS lists only regular apps in Cmd-Tab and in the Dock.
    struct CmdTabTests {
        @Test func appIsListedUntilTheLastWindowIsClosed() async throws {
            #expect(await becomesTrue { NSApp.activationPolicy() == .accessory })

            let settings = try await openSettings()
            defer { settings.close() }
            #expect(NSApp.activationPolicy() == .regular)
            let about = try await openAbout()
            defer { about.close() }
            #expect(NSApp.activationPolicy() == .regular)

            settings.close()
            try await Task.sleep(for: .milliseconds(500))
            #expect(NSApp.activationPolicy() == .regular)
            about.close()
            #expect(await becomesTrue { NSApp.activationPolicy() == .accessory })
        }

        @Test func appIsListedAgainWhenAWindowIsReopened() async throws {
            for _ in 1...2 {
                let about = try await openAbout()
                defer { about.close() }
                #expect(NSApp.activationPolicy() == .regular)
                about.close()
                #expect(await becomesTrue { NSApp.activationPolicy() == .accessory })
            }
        }

        /// In the other order, macOS puts the app at the end of Cmd-Tab. The
        /// place itself cannot be tested, because the app stays in the background.
        @Test func appIsListedBeforeItsWindowComesToTheFront() async throws {
            var policy: NSApplication.ActivationPolicy?
            CmdTabListing.open { policy = NSApp.activationPolicy() }
            #expect(policy == .regular)

            let about = try await openAbout()
            about.close()
            #expect(await becomesTrue { NSApp.activationPolicy() == .accessory })
        }

        @Test func alertDoesNotListTheApp() async throws {
            let alert = AlertWindow(timers: TimerList())
            defer { alert.update(isVisible: false, isRinging: false) }
            alert.update(isVisible: true, isRinging: false)
            try await Task.sleep(for: .milliseconds(300))
            #expect(NSApp.activationPolicy() == .accessory)
        }

        @Test func menuItemAboutOpensOurWindow() async throws {
            let before = NSApp.windows.filter(\.isVisible)
            defer { NSApp.windows.filter { $0.isVisible && !before.contains($0) }.forEach { $0.close() } }
            let menu = try #require(NSApp.mainMenu?.items.first?.submenu)
            #expect(menu.items.first?.title == aboutTitle)
            menu.performActionForItem(at: 0)
            #expect(await becomesTrue { aboutWindows.count == 1 })
        }

        @Test func helpMenuIsHiddenWhileAWindowIsOpen() async throws {
            for _ in 1...2 {
                let about = try await openAbout()
                defer { about.close() }
                let menus = try #require(NSApp.mainMenu).items
                let help = try #require(menus.first { $0.submenu === NSApp.helpMenu })
                #expect(help.isHidden)
                // The app menu, Edit, View and Window.
                #expect(menus.filter { !$0.isHidden }.count == 4, "\(menus.map(\.title))")
            }
        }
    }
}
