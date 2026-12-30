import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let presets: PresetList
    let launchAtLogin: LaunchAtLogin
    let updateCheck: UpdateCheck

    @Environment(\.dismiss) private var dismiss
    @State private var newPreset = ""

    var body: some View {
        Form {
            Section {
                Toggle("Launch at login", isOn: Binding(
                    get: { launchAtLogin.isEnabled },
                    set: { launchAtLogin.set($0) }
                ))
                if launchAtLogin.needsApproval {
                    VStack(alignment: .leading) {
                        Text("Allow Menubar Timer in the login items of System Settings.")
                            .foregroundStyle(.secondary)
                        Button("Open System Settings") { SMAppService.openSystemSettingsLoginItems() }
                    }
                }
            }
            UpdateSection(updateCheck: updateCheck)
            Section {
                ForEach(presets.durations, id: \.self) { duration in
                    PresetRow(duration: duration, presets: presets)
                }
                HStack {
                    TextField("New preset", text: $newPreset, prompt: Text("e.g. 25 or 1h30"))
                        .onSubmit(add)
                    Button("Add", action: add)
                        .disabled(parseDuration(newPreset) == nil)
                }
            } header: {
                Text("Presets")
            } footer: {
                Text("To change a preset, edit its duration and press Return.")
            }
        }
        .formStyle(.grouped)
        .safeAreaInset(edge: .bottom, spacing: 0) { doneBar }
        .frame(width: 400, height: 600)
        .onAppear { launchAtLogin.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            launchAtLogin.refresh()
        }
        .listsAppInCmdTab(window: "settings")
    }

    private var doneBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack {
                Spacer()
                // Without a control that takes Escape, macOS would close the
                // timer panel behind this window.
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding()
        }
        .background(.background)
    }

    private func add() {
        guard let duration = parseDuration(newPreset) else { return }
        presets.add(duration)
        newPreset = ""
    }
}

private struct UpdateSection: View {
    let updateCheck: UpdateCheck

    @State private var answer: UpdateCheck.Answer?
    @State private var isChecking = false

    var body: some View {
        Section {
            Toggle(isOn: Binding(
                get: { updateCheck.isOn },
                set: {
                    answer = nil
                    updateCheck.set($0)
                }
            )) {
                Text("Check for new versions")
                Text("Asks GitHub once a day.")
            }
            HStack {
                VStack(alignment: .leading) {
                    Text("Version \(updateCheck.installedVersion)")
                    Group {
                        switch answer {
                        case .upToDate: Text("Menubar Timer is up to date.")
                        case .failed: Text("The check failed. Try again later.")
                        case .newVersion, nil: EmptyView()
                        }
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Check Now", action: checkNow)
                    .disabled(isChecking)
            }
            if let version = updateCheck.newVersion {
                notice(version)
            }
        }
        .onAppear { answer = nil }
    }

    private func notice(_ version: String) -> some View {
        VStack(alignment: .leading) {
            Text("Version \(version) is available.")
                .bold()
            switch updateCheck.installation {
            case .byHand:
                Link("Open Release Page", destination: Installation.releasePage)
            case .homebrew:
                Text(verbatim: Installation.homebrewCommand)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                Button("Copy Command") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(Installation.homebrewCommand, forType: .string)
                }
            }
        }
    }

    private func checkNow() {
        answer = nil
        isChecking = true
        Task {
            answer = await updateCheck.checkNow()
            isChecking = false
        }
    }
}

private struct PresetRow: View {
    let duration: TimeInterval
    let presets: PresetList

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack {
            TextField(durationName(duration), text: $text)
                .focused($isFocused)
                .onSubmit(save)
                .onChange(of: isFocused) { if !isFocused { save() } }
            Button { presets.remove(duration) } label: {
                Label("Remove", systemImage: "minus.circle")
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help("Remove")
        }
        .onAppear { text = durationInput(for: duration) }
        .onDisappear {
            // Also called for a removed preset, which must not come back.
            if presets.durations.contains(duration) { save() }
        }
    }

    /// Saves a valid change and takes back an invalid one.
    private func save() {
        guard let changed = parseDuration(text) else {
            text = durationInput(for: duration)
            return
        }
        if changed != duration { presets.replace(duration, with: changed) }
    }
}
