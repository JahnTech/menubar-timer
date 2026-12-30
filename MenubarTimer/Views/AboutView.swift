import SwiftUI

/// Says what the app is, which version it has and where to get help.
struct AboutView: View {
    static let windowID = "about"
    /// Read from the app itself, because `applicationIconImage` can be a gray
    /// stand-in while the app runs.
    static var icon: NSImage { NSImage(named: "AppIcon")! }

    let version: String
    let installation: Installation

    @Environment(\.dismiss) private var dismiss
    @State private var copies = 0
    @State private var showsCopied = false
    @State private var hasJustOpened = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 20) {
                app
                links
                Label("No tracking, no third-party code.", systemImage: "hand.raised")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(20)
            Divider()
            bottomBar
        }
        .frame(width: 340)
        .onAppear { hasJustOpened = true }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { notification in
            // With keyboard navigation switched on, macOS would mark the copy
            // button right away. This way, the first Tab does.
            guard hasJustOpened, let window = notification.object as? NSWindow,
                  window.identifier?.rawValue == Self.windowID else { return }
            hasJustOpened = false
            window.makeFirstResponder(nil)
        }
        .listsAppInCmdTab(window: Self.windowID)
    }

    private var app: some View {
        VStack(spacing: 4) {
            Image(nsImage: Self.icon)
                .resizable()
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)
            Text(verbatim: "Menubar Timer")
                .font(.title2.bold())
            HStack(spacing: 6) {
                Text("Version \(version)")
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                copyButton
            }
            Text("A countdown timer for the menu bar.")
                .padding(.top, 6)
        }
    }

    private var copyButton: some View {
        Button(action: copyDetails) {
            Label("Copy Details", systemImage: showsCopied ? "checkmark" : "doc.on.doc")
                // Both symbols take the same space, so that nothing moves.
                .frame(width: 16, height: 16)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .help("Copy Details")
        .task(id: copies) {
            guard copies > 0 else { return }
            showsCopied = true
            try? await Task.sleep(for: .seconds(2))
            // Another click has started its own two seconds.
            if !Task.isCancelled { showsCopied = false }
        }
    }

    private var links: some View {
        VStack(spacing: 0) {
            ForEach(AboutLink.allCases, id: \.self) { link in
                if link != AboutLink.allCases.first {
                    Divider().padding(.leading, 42)
                }
                AboutRow(link: link)
            }
        }
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 10))
    }

    private var bottomBar: some View {
        HStack {
            HStack(spacing: 4) {
                Text(verbatim: "© 2026")
                    .foregroundStyle(.secondary)
                Link(destination: AboutLink.company) { Text(verbatim: "JahnTech GmbH") }
            }
            .font(.callout)
            Spacer()
            // Without a control that takes Escape, macOS would close the timer
            // panel behind this window.
            Button("Done") { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
        .padding()
    }

    private func copyDetails() {
        let details = problemDetails(
            version: version,
            system: ProcessInfo.processInfo.operatingSystemVersion,
            installation: installation
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(details, forType: .string)
        copies += 1
    }
}

private struct AboutRow: View {
    let link: AboutLink

    var body: some View {
        Link(destination: link.address) {
            HStack(spacing: 10) {
                Image(systemName: link.symbol)
                    .foregroundStyle(.tint)
                    .frame(width: 20)
                    .accessibilityHidden(true)
                Text(link.title)
                    .foregroundStyle(Color.primary)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 12)
            .frame(height: 34)
            // The empty space in the middle reacts to a click as well.
            .contentShape(.rect)
        }
    }
}

/// The pages on GitHub that the window links to.
enum AboutLink: CaseIterable {
    case whatsNew, problem, project, license

    static let company = URL(string: "https://jahntech.com")!

    var address: URL {
        let project = "https://github.com/JahnTech/menubar-timer"
        return switch self {
        case .whatsNew: URL(string: project + "/releases")!
        case .problem: URL(string: project + "/issues")!
        case .project: URL(string: project)!
        case .license: URL(string: project + "/blob/main/LICENSE")!
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .whatsNew: "What’s New"
        case .problem: "Report a Problem"
        case .project: "Project on GitHub"
        case .license: "License (MIT)"
        }
    }

    var symbol: String {
        switch self {
        case .whatsNew: "sparkles"
        case .problem: "exclamationmark.bubble"
        case .project: "chevron.left.forwardslash.chevron.right"
        case .license: "doc.text"
        }
    }
}

/// What a problem report should mention. Always in English, like the reports.
func problemDetails(version: String, system: OperatingSystemVersion, installation: Installation) -> String {
    var macOS = "\(system.majorVersion).\(system.minorVersion)"
    if system.patchVersion > 0 { macOS += ".\(system.patchVersion)" }
    let origin = switch installation {
    case .byHand: "installed by hand"
    case .homebrew: "Homebrew"
    }
    return "Menubar Timer \(version), macOS \(macOS), \(origin)"
}
