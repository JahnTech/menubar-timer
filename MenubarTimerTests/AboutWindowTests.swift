import AppKit
import Testing
@testable import MenubarTimer

struct AboutTests {
    @Test func detailsNameVersionSystemAndInstallation() {
        let system = OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 1)
        #expect(problemDetails(version: "0.1.0", system: system, installation: .homebrew)
            == "Menubar Timer 0.1.0, macOS 27.3.1, Homebrew")
        #expect(problemDetails(version: "0.1.0", system: system, installation: .byHand)
            == "Menubar Timer 0.1.0, macOS 27.3.1, installed by hand")
    }

    @Test func detailsLeaveOutAPatchOfZero() {
        let system = OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0)
        #expect(problemDetails(version: "1.2.3", system: system, installation: .byHand)
            == "Menubar Timer 1.2.3, macOS 27.0, installed by hand")
    }

    /// macOS can answer with a gray stand-in instead of the blue icon of the app.
    @Test func showsTheIconOfTheApp() throws {
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 96, pixelsHigh: 96, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ))
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        AboutView.icon.draw(in: NSRect(x: 0, y: 0, width: 96, height: 96))

        // Between the left edge and the hourglass.
        let color = try #require(bitmap.colorAt(x: 20, y: 48))
        #expect(color.blueComponent - color.redComponent > 0.5, "\(color)")
    }

    @Test func linksLeadToTheirPages() {
        let project = "https://github.com/JahnTech/menubar-timer"
        #expect(AboutLink.whatsNew.address.absoluteString == project + "/releases")
        #expect(AboutLink.problem.address.absoluteString == project + "/issues")
        #expect(AboutLink.project.address.absoluteString == project)
        #expect(AboutLink.license.address.absoluteString == project + "/blob/main/LICENSE")
        #expect(AboutLink.company.absoluteString == "https://jahntech.com")
    }
}

extension WindowTests {
    /// Uses the real About window of the app that runs the tests.
    struct AboutWindowTests {
        @Test func opensOnlyWhenAskedAndOnlyOnce() async throws {
            #expect(aboutWindows.isEmpty)
            let window = try await openAbout()
            defer { window.close() }
            #expect(try await openAbout() === window)
            #expect(aboutWindows.count == 1)
        }

        @Test func escapeClosesTheWindow() async throws {
            let window = try await openAbout()
            defer { window.close() }
            pressEscape(in: window)
            #expect(await becomesTrue { !window.isVisible })
        }

        @Test func doneClosesTheWindow() async throws {
            let window = try await openAbout()
            defer { window.close() }
            clickBottomRight(of: window)
            #expect(await becomesTrue { !window.isVisible })
        }

        /// Only a Mac with keyboard navigation switched on would mark a button.
        @Test func opensWithoutAMarkedButton() async throws {
            for _ in 1...2 {
                let window = try await openAbout()
                defer { window.close() }
                // macOS keeps the app that runs the tests in the background, so
                // the window does not get the keyboard by itself.
                window.becomeKey()
                #expect(await becomesTrue { window.firstResponder === window })
            }
        }
    }
}
