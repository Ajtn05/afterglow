import AppKit
import SwiftUI

struct ScreenLight: View {
    @AppStorage("light.mode") private var mode = LightMode.disco
    @AppStorage("light.color") private var solid = LightColor(rawValue: 0x42baff)
    @AppStorage("light.temperature") private var temperature = WhiteBalance.neutral
    @AppStorage("light.tint") private var tint = 0.0
    @AppStorage("light.brightness") private var intensity = 1.0
    @AppStorage("light.palette") private var palette = LightPalette.disco
    @AppStorage("light.customCycles") private var cycleData = Data()
    @AppStorage("light.selectedCycle") private var selectedCycleID = ""

    @State private var playback = Playback()
    @State private var blackout = false
    @State private var fullScreen = false
    @State private var controlsVisible = false
    @State private var showsHint = false
    @State private var showsColorPicker = false
    @State private var editingCycle: ColorCycle?
    @State private var deletingCycle: ColorCycle?

    private var cycles: [ColorCycle] {
        (try? JSONDecoder().decode([ColorCycle].self, from: cycleData)) ?? []
    }

    private var selectedCycle: ColorCycle? {
        let saved = cycles
        return saved.first { $0.id.uuidString == selectedCycleID } ?? saved.first
    }

    private var canCycle: Bool {
        mode.cyclesColors && (mode != .custom || selectedCycle != nil)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            output
                .contentShape(Rectangle())
                .onTapGesture(perform: toggleControls)
                .accessibilityAction(named: "Toggle controls", toggleControls)

            if !fullScreen || controlsVisible {
                controls
                    .padding(22)
            } else if showsHint {
                Text("Click for controls  ·  Esc to exit full screen")
                    .font(.system(size: 13, weight: .medium))
                    .padding(.horizontal, 15)
                    .padding(.vertical, 9)
                    .background(.black.opacity(0.7), in: Capsule())
                    .padding(.bottom, 22)
                    .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
        .background { if editingCycle == nil { shortcuts } }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEnterFullScreenNotification)) { _ in
            fullScreen = true
            controlsVisible = false
            showsHint = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification)) { _ in
            fullScreen = false
            showsHint = false
        }
        .onChange(of: mode) {
            playback.restart()
            showsColorPicker = false
        }
        .onChange(of: palette) { playback.restart() }
        .onChange(of: selectedCycleID) { playback.restart() }
        .task(id: showsHint) {
            guard showsHint else { return }
            do {
                try await Task.sleep(for: .seconds(3))
            } catch {
                return
            }
            showsHint = false
        }
        .sheet(item: $editingCycle) { cycle in
            CycleEditor(cycle: cycle, onSave: saveCycle)
        }
        .alert("Delete this cycle?", isPresented: Binding(
            get: { deletingCycle != nil },
            set: { if !$0 { deletingCycle = nil } }
        ), presenting: deletingCycle) { cycle in
            Button("Delete", role: .destructive) { deleteCycle(cycle) }
            Button("Cancel", role: .cancel) {}
        } message: { cycle in
            Text("“\(cycle.name)” will be removed from your custom cycles.")
        }
    }

    private var output: some View {
        let cycle = selectedCycle
        let animated = canCycle && !blackout && playback.isPlaying && playback.speed > 0
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animated)) { _ in
            let position = playback.position(at: ProcessInfo.processInfo.systemUptime)
            ZStack {
                Color.black
                if !blackout {
                    lightColor(at: position, cycle: cycle)
                        .opacity(intensity)
                }
            }
            .accessibilityLabel(blackout ? "Light off" : "Light output")
        }
    }

    private var controls: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) {
                selectionControls
                Divider()
                    .frame(height: 26)
                sliders(inline: true)
                screenControls
            }
            .frame(minWidth: mode == .white || (mode == .custom && selectedCycle != nil) ? 930 : 820)

            VStack(spacing: 14) {
                HStack(spacing: 16) {
                    selectionControls
                    Spacer(minLength: 0)
                    screenControls
                }

                sliders(inline: false)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 20)
        .padding(.vertical, 15)
        .frame(maxWidth: 1200)
        .background(.black.opacity(0.83), in: RoundedRectangle(cornerRadius: 23, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 23, style: .continuous).strokeBorder(.white.opacity(0.21)))
        .foregroundStyle(.white)
        .font(.system(size: 13, weight: .medium))
        .tint(.white)
    }

    private var selectionControls: some View {
        HStack(spacing: 14) {
            if canCycle {
                Button { playback.toggle() } label: {
                    Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                        .frame(width: 22, height: 26)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(playback.isPlaying ? "Pause cycle" : "Play cycle")
                .help("Play or pause (Space)")
            }

            Menu {
                ForEach(LightMode.allCases) { item in
                    Button {
                        mode = item
                    } label: {
                        if mode == item {
                            Label(item.title, systemImage: "checkmark")
                        } else {
                            Text(item.title)
                        }
                    }
                }
            } label: {
                menuLabel(mode.title)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()

            modeSettings
        }
    }

    private func sliders(inline: Bool) -> some View {
        HStack(spacing: 22) {
            if mode == .white {
                level("Temperature", symbol: "thermometer.medium", value: $temperature,
                      range: WhiteBalance.temperatures, step: 100,
                      display: "\(Int(temperature)) K", inline: inline)
                    .help("Warm to cool white")
                level("Tint", symbol: "circle.lefthalf.filled", value: $tint, range: -1...1,
                      display: "\(Int((tint * 100).rounded()))", inline: inline)
                    .help("Green to magenta")
            }

            if canCycle {
                level("Speed", symbol: "speedometer", value: Binding(
                    get: { playback.speed },
                    set: { playback.setSpeed($0) }
                ), display: "\(Int((playback.speed * 100).rounded()))%", inline: inline)
            }

            level("Brightness", symbol: "sun.max", value: $intensity,
                  display: "\(Int((intensity * 100).rounded()))%", inline: inline)
        }
        .frame(maxWidth: .infinity)
    }

    private func menuLabel(_ title: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(.vertical, 5)
    }

    private var screenControls: some View {
        HStack(spacing: 12) {
            Button {
                blackout.toggle()
            } label: {
                Image(systemName: blackout ? "lightbulb.fill" : "lightbulb.slash")
                    .frame(width: 26, height: 26)
            }
            .accessibilityLabel(blackout ? "Restore Light" : "Blackout")
            .help("Toggle blackout (B)")

            Button(action: toggleFullScreen) {
                Image(systemName: fullScreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .frame(width: 26, height: 26)
            }
            .accessibilityLabel(fullScreen ? "Exit full screen" : "Enter full screen")
            .help(fullScreen ? "Exit full screen (Esc)" : "Enter full screen")
        }
        .buttonStyle(.plain)
        .fixedSize()
    }

    @ViewBuilder
    private var modeSettings: some View {
        switch mode {
        case .color:
            Button {
                showsColorPicker.toggle()
            } label: {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(solid.display)
                        .frame(width: 30, height: 20)
                        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.white.opacity(0.3)))
                    Text("Color")
                    Image(systemName: "chevron.up")
                        .font(.system(size: 9, weight: .semibold))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showsColorPicker, arrowEdge: .bottom) {
                SolidColorPopover(color: $solid)
            }
        case .white:
            EmptyView()
        case .disco:
            Menu {
                Picker("Palette", selection: $palette) {
                    ForEach(LightPalette.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
            } label: {
                menuLabel(palette.rawValue)
                    .foregroundStyle(.white.opacity(0.75))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        case .custom:
            customSettings
        }
    }

    private var customSettings: some View {
        HStack(spacing: 10) {
            if let cycle = selectedCycle {
                Menu {
                    Picker("Cycle", selection: Binding(
                        get: { cycle.id.uuidString },
                        set: { selectedCycleID = $0 }
                    )) {
                        ForEach(cycles) { item in
                            Text(item.name).tag(item.id.uuidString)
                        }
                    }
                } label: {
                    menuLabel(cycle.name)
                        .frame(maxWidth: 130)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()

                Button {
                    editingCycle = cycle
                } label: {
                    Image(systemName: "pencil")
                }
                .accessibilityLabel("Edit cycle")
                .help("Edit cycle")

                Button {
                    deletingCycle = cycle
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete cycle")
                .help("Delete cycle")
            }

            Button {
                editingCycle = ColorCycle()
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("New cycle")
            .help("New cycle")
        }
        .buttonStyle(.plain)
    }

    private func level(
        _ title: String,
        symbol: String,
        value: Binding<Double>,
        range: ClosedRange<Double> = 0...1,
        step: Double = 0.01,
        display: String,
        inline: Bool
    ) -> some View {
        Group {
            if inline {
                HStack(spacing: 10) {
                    Label(title, systemImage: symbol)
                        .fixedSize()
                    PlainSlider(value: value, range: range, step: step, title: title)
                        .frame(minWidth: 65, maxWidth: .infinity)
                        .frame(height: 24)
                        .accessibilityValue(display)
                }
            } else {
                VStack(spacing: 5) {
                    HStack {
                        Label(title, systemImage: symbol)
                        Spacer()
                        Text(display)
                            .foregroundStyle(.white.opacity(0.6))
                            .monospacedDigit()
                    }
                    .font(.system(size: 12, weight: .medium))
                    .accessibilityHidden(true)

                    PlainSlider(value: value, range: range, step: step, title: title)
                        .frame(height: 24)
                        .accessibilityValue(display)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var shortcuts: some View {
        Group {
            Button("Play or pause") {
                if canCycle { playback.toggle() }
            }
            .keyboardShortcut(.space, modifiers: [])
            Button("Toggle blackout") { blackout.toggle() }
                .keyboardShortcut("b", modifiers: [])
            Button("Toggle full screen", action: toggleFullScreen)
                .keyboardShortcut("f", modifiers: [.command, .control])
            Button("Exit full screen") {
                if fullScreen { toggleFullScreen() }
            }
            .keyboardShortcut(.escape, modifiers: [])
        }
        .opacity(0)
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
    }

    private func lightColor(at position: Double, cycle: ColorCycle?) -> Color {
        switch mode {
        case .color: solid.display
        case .white: WhiteBalance(temperature: temperature, tint: tint).color
        case .disco: palette.color(at: position)
        case .custom: cycle?.color(at: position) ?? .black
        }
    }

    private func saveCycle(_ cycle: ColorCycle) {
        var updated = cycles
        if let index = updated.firstIndex(where: { $0.id == cycle.id }) {
            updated[index] = cycle
        } else {
            updated.append(cycle)
        }

        if let data = try? JSONEncoder().encode(updated) {
            cycleData = data
            selectedCycleID = cycle.id.uuidString
            playback.restart()
        }
    }

    private func deleteCycle(_ cycle: ColorCycle) {
        let updated = cycles.filter { $0.id != cycle.id }
        if let data = try? JSONEncoder().encode(updated) {
            cycleData = data
            selectedCycleID = updated.first?.id.uuidString ?? ""
        }
    }

    private func toggleControls() {
        controlsVisible.toggle()
        showsHint = false
    }

    private func toggleFullScreen() {
        NSApp.mainWindow?.toggleFullScreen(nil)
    }
}
