import SwiftUI

/// The panel that opens from the menu bar.
struct TimerPanel: View {
    let timers: TimerList
    let presets: PresetList
    let newVersion: String?

    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    @State private var durationText = ""
    @State private var label = ""
    @State private var showsHint = false
    @FocusState private var durationIsFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            newTimer
            if !timers.timers.isEmpty {
                Divider()
                timerRows
            }
            Divider()
            if let newVersion {
                Button(action: showSettings) {
                    Label("Version \(newVersion) is available.", systemImage: "arrow.down.circle")
                }
                .buttonStyle(.link)
            }
            footer
        }
        .padding()
        .frame(width: 320)
        .onAppear { durationIsFocused = true }
    }

    private var newTimer: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Duration, e.g. 25 or 1h30", text: $durationText)
                    .focused($durationIsFocused)
                    .onChange(of: durationText) { showsHint = false }
                Button("Start", action: startTypedDuration)
                    .keyboardShortcut(.defaultAction)
            }
            if showsHint {
                Text("Enter a duration such as 25, 1h30 or 90s. A number alone means minutes.")
                    .font(.callout)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            TextField("Label (optional)", text: $label)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 8) {
                ForEach(presets.durations, id: \.self) { duration in
                    Button { start(duration) } label: {
                        Text(durationName(duration))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .textFieldStyle(.roundedBorder)
    }

    private var timerRows: some View {
        let rowHeight: CGFloat = 40
        return ScrollView {
            VStack(spacing: 0) {
                ForEach(timers.timers) { timer in
                    TimerRow(timer: timer, timers: timers)
                        .frame(height: rowHeight)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: rowHeight * CGFloat(min(timers.timers.count, 6)))
    }

    private var footer: some View {
        HStack {
            Button("Settings…", action: showSettings)
                .keyboardShortcut(",")
            Spacer()
            Button("About", action: showAbout)
            Spacer()
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
    }

    private func showSettings() {
        CmdTabListing.open { openSettings() }
    }

    private func showAbout() {
        CmdTabListing.open { openWindow(id: AboutView.windowID) }
    }

    private func startTypedDuration() {
        guard let duration = parseDuration(durationText) else {
            showsHint = true
            durationIsFocused = true
            return
        }
        start(duration)
    }

    private func start(_ duration: TimeInterval) {
        timers.start(duration: duration, label: label)
        durationText = ""
        label = ""
        showsHint = false
    }
}
