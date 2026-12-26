import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let presets: PresetList
    let launchAtLogin: LaunchAtLogin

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
        .frame(width: 400, height: 460)
        .onAppear { launchAtLogin.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            launchAtLogin.refresh()
        }
    }

    private func add() {
        guard let duration = parseDuration(newPreset) else { return }
        presets.add(duration)
        newPreset = ""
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
