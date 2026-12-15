import SwiftUI

struct TopBarView: View {
    @Bindable var appState: AppState

    var body: some View {
        VStack(alignment: .leading) {
            // LINE 1: MIDI ROUTING & SYSTEM CONTROLS
            HStack(alignment: .center, spacing: 10) {
                // MIDI Output Destination
                HStack(spacing:4) {
                    Text("MIDI Output")
                        .font(.system(.footnote, weight: .medium))
                        .foregroundStyle(.secondary)
                        .fixedSize()
                    Picker("Output", selection: $appState.selectedDestinationUID) {
                        Text("KKBB Virtual Only").tag(Int32?.none)
                        Divider()
                        ForEach(appState.availableDestinations) { dest in
                            Text(dest.name).tag(Int32?.some(dest.id))
                        }
                        if let selectedUID = appState.selectedDestinationUID,
                           !appState.availableDestinations.contains(where: { $0.id == selectedUID }) {
                            Text("Offline Device (Saved)").tag(Int32?.some(selectedUID))
                        }
                    }
                    .labelsHidden()
                    .lineLimit(1)
                    .fixedSize()
                }

                // Channel
                HStack(spacing:4) {
                    Text("Channel")
                        .font(.system(.footnote, weight: .medium))
                        .foregroundStyle(.secondary)
                    Picker("Channel", selection: $appState.channel) {
                        ForEach(1...16, id: \.self) { ch in
                            Text("\(ch)").tag(ch)
                        }
                    }
                    .labelsHidden()
                    .fixedSize()
                }

                // One-Shot Mode Toggle
                Toggle("One-Shot", isOn: $appState.isOneShotMode)
                    .toggleStyle(.checkbox)
                    .font(.footnote)
                    .help("One-Shot Mode: sends a short 50ms trigger note without sustain (ideal for drums and percussion)")
                Spacer(minLength: 8)

                Button {
                    BuiltInSound.shared.setEnabled(!BuiltInSound.shared.isEnabled)
                } label: {
                    HStack(alignment: .firstTextBaseline) {
                        Image(systemName: BuiltInSound.shared.isEnabled ? "speaker.wave.3.fill" : "speaker.slash")
                            .frame(width:18, alignment: .leading)
                        Text("System MIDI Sound")
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .accessibilityValue(BuiltInSound.shared.isEnabled ? "On" : "Off")
                .help("Play MIDI through the macOS synthesizer as well as the selected MIDI output")


                // Panic Button
                Button("Panic") {
                    KeyboardMonitor.shared.allNotesOff()
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .help("All Notes Off (Panic)")

                // Window State Switcher (Full / Compact / Micro)
                HStack(spacing: 2) {
                    ForEach(AppWindowState.allCases) { state in
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                appState.setWindowState(state)
                            }
                        } label: {
                            Image(systemName: state.iconName)
                                .font(.system(size: 10, weight: .semibold))
                                .frame(width: 17, height: 18)
                                .foregroundColor(appState.windowState == state ? .white : .secondary)
                                .background(appState.windowState == state ? Color.accentColor : Color.clear)
                                .cornerRadius(3)
                        }
                        .buttonStyle(.plain)
                        .help("\(state.displayName) (\(state.shortcutHint))")
                    }
                }
                .padding(2)
                .background(Color.black.opacity(0.25))
                .cornerRadius(5)
            }

            // LINE 2: PERFORMANCE MODE & LAYOUT CONFIGURATION
            HStack(alignment: .center, spacing: 12) {
                // Mode
                HStack(spacing: 4) {
                    Text("Mode")
                        .font(.system(.footnote, weight: .medium))
                        .foregroundStyle(.secondary)
                        .fixedSize()
                    Picker("Mode", selection: $appState.mode) {
                        ForEach(KeyboardMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }.fixedSize()
                    .labelsHidden()
                }

                if appState.mode == .piano {
                    Divider()
                    HStack {
                        Text("Rows")
                            .font(.system(.footnote, weight: .medium))
                            .foregroundStyle(.secondary)
                        Picker("Rows", selection: Binding(
                            get: { appState.pianoRowMode },
                            set: { newValue in
                                withAnimation {
                                    appState.pianoRowMode = newValue
                                }
                            }
                        )) {
                            ForEach(PianoRowMode.allCases) { rowMode in
                                Text(rowMode.rawValue).tag(rowMode)
                            }
                        }.controlSize(.small)
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                    }

                    HStack {
                        Text("View")
                            .font(.system(.footnote, weight: .medium))
                            .foregroundStyle(.secondary)
                        Picker("View", selection: Binding(
                            get: { appState.pianoViewMode },
                            set: { newValue in
                                withAnimation {
                                    appState.pianoViewMode = newValue
                                }
                            }
                        )) {
                            ForEach(PianoViewMode.allCases) { viewMode in
                                Text(viewMode.rawValue).tag(viewMode)
                            }
                        }.controlSize(.small)
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                    }

                    Divider()
                    KeyboardRangePicker(
                        selection: $appState.keyboardRange,
                        helpText: "Enable or disable the extended right-edge piano keys"
                    )
                }

                // Computer Keyboard Sub-Layout & Layer
                if appState.mode == .computerKeyboard {
                    Divider()
                    HStack {
                        Text("Layout")
                            .font(.system(.footnote, weight: .medium))
                            .foregroundStyle(.secondary)
                        Picker("Layout", selection: $appState.computerKeyboardType) {
                            ForEach(ComputerKeyboardType.allCases) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }.fixedSize()
                        .labelsHidden()
                    }

                    HStack {
                        Text("Layer")
                            .font(.system(.footnote, weight: .medium))
                            .foregroundStyle(.secondary)
                        Picker("Layer", selection: Binding(
                            get: { appState.effectiveComputerKeyboardLayer },
                            set: { appState.computerKeyboardLayer = $0 }
                        )) {
                            ForEach(ComputerKeyboardLayer.allCases) { layer in
                                Text(layer.shortTitle).tag(layer)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                    }
                }

                if appState.mode == .chromatic {
                    Divider()
                    Picker("System", selection: Binding(
                        get: { appState.chromaticSystem },
                        set: { newValue in
                            withAnimation {
                                appState.chromaticSystem = newValue
                            }
                        }
                    )) {
                        ForEach(ChromaticSystem.allCases) { system in
                            Text(system.rawValue).tag(system)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                    .controlSize(.small)
                    
                    HStack(spacing: 2) {
                        Text("Transpose").fixedSize()
                        Button("−") {
                            appState.chromaticTranspose -= 1
                        }.frame(minWidth: 24, alignment: .center)
                        .disabled(appState.chromaticTranspose <= ChromaticKeyboard.transposeRange.lowerBound)
                        .fixedSize()
                        Text("\(appState.chromaticTranspose)")
                            .monospacedDigit()
                            .frame(minWidth: 18)
                        Button("+") {
                            appState.chromaticTranspose += 1
                        }.frame(minWidth: 24, alignment: .center)
                        .disabled(appState.chromaticTranspose >= ChromaticKeyboard.transposeRange.upperBound)
                        .fixedSize()
                    }
                    .help("Transpose by semitone (Option-Up/Down)")
                    
                    HStack(spacing: 2) {
                        Text("C position").fixedSize()
                        Button("‹") {
                            appState.chromaticPosition -= 1
                        }.frame(width: 22, alignment: .center)
                        .disabled(appState.chromaticPosition <= ChromaticKeyboard.positionRange.lowerBound)
                        .fixedSize()
                        Text("\(appState.chromaticPosition)")
                            .monospacedDigit()
                            .frame(minWidth: 16)
                        Button("›") {
                            appState.chromaticPosition += 1
                        }.frame(width: 22, alignment: .center)
                        .fixedSize()
                        .disabled(appState.chromaticPosition >= ChromaticKeyboard.positionRange.upperBound)
                    }
                    .help("Shift the layout left or right by one key")
                    Divider()
                    KeyboardRangePicker(
                        selection: $appState.keyboardRange,
                        helpText: "Switch between regular and extended chromatic key range"
                    )
                }

//                Spacer(minLength: 8)
            }
        }

        .padding(.horizontal)
        .padding(.vertical, 6)
//        .frame(height: 62)
        .background(.bar)
    }
}

private struct KeyboardRangePicker: View {
    @Binding var selection: KeyboardRange
    let helpText: String

    var body: some View {
        Picker("Range", selection: Binding(
            get: { selection },
            set: { newValue in
                withAnimation {
                    selection = newValue
                }
            }
        )) {
            ForEach(KeyboardRange.allCases) { range in
                Text(range.rawValue).tag(range)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.small)
        .fixedSize()
        .help(helpText)
    }
}
