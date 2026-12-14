import AppKit
import Foundation
import Carbon

public final class KeyboardMonitor {
    public static let shared = KeyboardMonitor()

    private var localMonitor: Any?
    private var hotKeyModeToken: UnsafeMutableRawPointer?
    private var pressedKeyToNotes: [UInt16: [UInt8]] = [:]
    private struct ActiveKeyboardCC {
        let binding: CCKeyBinding
        let channel: Int
        let destinationUID: Int32?
    }

    private var pressedKeyToCC: [UInt16: ActiveKeyboardCC] = [:]
    private var activeCCToggleStates: [UUID: Bool] = [:]
    public var keyCaptureHandler: ((NSEvent) -> Bool)?
    private weak var appState: AppState?
    private let pipeline = MIDIPipeline.shared

    private struct ChromaticTrigger {
        let token: UUID
        let root: UInt8
        let notes: [UInt8]
        let channel: Int
        let destinationUID: Int32?
        let oneShot: Bool
    }

    private enum ChromaticInput: Hashable {
        case keyboard(UInt16)
        case mouse(UInt16)
    }

    private var chromaticTriggers: [ChromaticInput: ChromaticTrigger] = [:]
    private var chromaticModifiers = ChromaticModifierTracker()

    private init() {}

    public var isAccessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    public func start(with appState: AppState) {
        self.appState = appState
        guard localMonitor == nil else { return }

        enableSystemHotKeySuppression()

        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.enableSystemHotKeySuppression()
        }

        // Release hanging notes when window or app loses focus
        NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.disableSystemHotKeySuppression()
            self?.allNotesOff()
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            guard let self = self else { return event }
            if self.handleEvent(event) {
                return nil // Handled, suppress system default behavior
            }
            return event
        }
    }

    public func stop() {
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
        disableSystemHotKeySuppression()
        NotificationCenter.default.removeObserver(self, name: NSApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.removeObserver(self, name: NSApplication.didResignActiveNotification, object: nil)
        allNotesOff()
    }

    private func enableSystemHotKeySuppression() {
        guard hotKeyModeToken == nil else { return }
        // 1 = kHIHotKeyModeAllDisabled (suppresses Mission Control, Show Desktop F11, etc. when focused)
        hotKeyModeToken = PushSymbolicHotKeyMode(1)
    }

    private func disableSystemHotKeySuppression() {
        guard let token = hotKeyModeToken else { return }
        PopSymbolicHotKeyMode(token)
        hotKeyModeToken = nil
    }

    private func handleEvent(_ event: NSEvent) -> Bool {
        guard let appState = appState else { return false }

        // 1. Update physical modifiers tracking
        if event.type == .flagsChanged {
            if let pressed = chromaticModifiers.update(keyCode: event.keyCode,
                                                       modifierFlags: event.modifierFlags.rawValue) {
                let input = ChromaticInput.keyboard(event.keyCode)
                if !pressed {
                    if appState.mode == .chromatic {
                        releaseChromaticInput(input)
                    } else {
                        releasePianoModifier(keyCode: event.keyCode)
                    }
                } else if appState.mode == .chromatic && canPlayPhysicalModifier(event) {
                    pressChromaticInput(input, keyCode: event.keyCode)
                } else if appState.mode == .piano && canPlayPhysicalModifier(event) {
                    pressPianoModifier(keyCode: event.keyCode)
                }
            }
            DispatchQueue.main.async {
                appState.activePhysicalModifiers = event.modifierFlags
            }
            return false
        }

        let chromaticInput = ChromaticInput.keyboard(event.keyCode)
        if event.type == .keyUp, chromaticTriggers[chromaticInput] != nil {
            releaseChromaticInput(chromaticInput)
            return true
        }
        if event.type == .keyUp, let cc = pressedKeyToCC.removeValue(forKey: event.keyCode) {
            pipeline.sendCC(controller: cc.binding.controller, value: 0,
                            channel: cc.channel, destinationUID: cc.destinationUID)
            return true
        }

        // 2. Interactive Key Recording (Modal Sheet)
        if let capture = keyCaptureHandler {
            return capture(event)
        }

        // 3. If any modal sheet is open on any window, let the sheet handle keystrokes
        for window in NSApp.windows {
            if window.isSheet || window.attachedSheet != nil {
                return false
            }
        }

        // 4. If an editable text field/view is the first responder, do not steal keys
        if let responder = event.window?.firstResponder ?? NSApp.keyWindow?.firstResponder {
            if responder is NSText || responder is NSTextView || responder is NSTextField {
                return false
            }
        }

        // 5. Let critical system menu shortcuts pass through (Cmd+Q, Cmd+W, Cmd+H, Cmd+M, Cmd+,)
        if event.modifierFlags.contains(.command) {
            if let chars = event.charactersIgnoringModifiers?.lowercased() {
                if chars == "q" || chars == "w" || chars == "h" || chars == "m" || chars == "," {
                    return false
                }
            }
        }

        if event.type == .keyDown {
            // In Computer Keyboard mode: route all physical keys directly to computer keyboard engine
            if appState.mode == .computerKeyboard {
                if event.isARepeat { return true }
                let flags = event.modifierFlags
                let layer: ComputerKeyboardLayer
                if flags.contains(.shift) {
                    layer = .shift
                } else if flags.contains(.option) {
                    layer = .option
                } else {
                    layer = appState.computerKeyboardLayer
                }
                DispatchQueue.main.async {
                    appState.triggerComputerKeyOn(keyCode: event.keyCode, layer: layer)
                }
                return true
            }

            if appState.mode == .chromatic {
                if event.modifierFlags.contains(.command) {
                    return false
                }
                if let key = ChromaticKeyboard.key(for: event.keyCode) {
                    if ChromaticKeyboard.isPlayable(key, range: appState.keyboardRange) {
                        if !event.isARepeat {
                            pressChromaticInput(.keyboard(event.keyCode), keyCode: event.keyCode)
                        }
                        return true
                    }
                    if ChromaticKeyboard.extendedOnlyKeyCodes.contains(key.keyCode) {
                        return true
                    }
                }
            }

            // Check for Arrow keys (Octave: Up/Down, Velocity: Left/Right)
            switch event.keyCode {
            case 126: // Up Arrow -> Octave +1
                DispatchQueue.main.async {
                    if appState.mode == .chromatic && event.modifierFlags.contains(.option) {
                        appState.chromaticTranspose = Swift.min(ChromaticKeyboard.transposeRange.upperBound, appState.chromaticTranspose + 1)
                        return
                    }
                    if appState.octave < 6 {
                        appState.octave += 1
                    }
                }
                return true
            case 125: // Down Arrow -> Octave -1
                DispatchQueue.main.async {
                    if appState.mode == .chromatic && event.modifierFlags.contains(.option) {
                        appState.chromaticTranspose = Swift.max(ChromaticKeyboard.transposeRange.lowerBound, appState.chromaticTranspose - 1)
                        return
                    }
                    if appState.octave > 0 {
                        appState.octave -= 1
                    }
                }
                return true
            case 123: // Left Arrow -> Velocity -1 (or -10 with Shift)
                let step = event.modifierFlags.contains(.shift) ? 10 : 1
                DispatchQueue.main.async {
                    appState.velocity = Swift.max(1, appState.velocity - step)
                }
                return true
            case 124: // Right Arrow -> Velocity +1 (or +10 with Shift)
                let step = event.modifierFlags.contains(.shift) ? 10 : 1
                DispatchQueue.main.async {
                    appState.velocity = Swift.min(127, appState.velocity + step)
                }
                return true
            default:
                break
            }

            // Check for octave shifts (* and /)
            let directChar = event.characters
            let rawChar = event.charactersIgnoringModifiers
            if directChar == "*" || rawChar == "*" {
                DispatchQueue.main.async {
                    if appState.octave < 6 {
                        appState.octave += 1
                    }
                }
                return true
            } else if directChar == "/" || rawChar == "/" {
                let slashIsPianoBinding = appState.mode == .piano
                    && appState.pianoRowMode == .two
                    && appState.activeProfile.pianoSemitone(
                        keyCode: event.keyCode,
                        charactersIgnoringModifiers: rawChar,
                        rowMode: appState.pianoRowMode,
                        range: appState.keyboardRange
                    ) != nil
                if !slashIsPianoBinding {
                    DispatchQueue.main.async {
                        if appState.octave > 0 {
                            appState.octave -= 1
                        }
                    }
                    return true
                }
            }

            // Suppress OS key repeat
            if event.isARepeat {
                return true
            }

            // Check if this key matches any Chord Pad hot-key (only in piano modes)
            if appState.mode != .drumGrid,
               let padIndex = appState.activeProfile.chordPads.firstIndex(where: { $0.matches(event: event) }) {
                DispatchQueue.main.async {
                    appState.toggleChordPad(index: padIndex)
                }
                return true
            }

            // In Drum Grid mode: check all banks, giving priority to the visible bank
            if appState.mode == .drumGrid {
                let currentBank = appState.octave
                var matchedPad: DrumPadConfig? = nil

                // 1. Check visible bank first
                for pIdx in 0..<16 {
                    if let cfg = appState.drumPadConfig(bank: currentBank, padIndex: pIdx),
                       cfg.matches(event: event) && cfg.isAssigned {
                        matchedPad = cfg
                        break
                    }
                }

                // 2. If not matched in visible bank, check all other banks across the active profile
                if matchedPad == nil {
                    for (_, cfg) in appState.activeProfile.drumPads {
                        if cfg.bank != currentBank && cfg.matches(event: event) && cfg.isAssigned {
                            matchedPad = cfg
                            break
                        }
                    }
                }

                if let pad = matchedPad {
                    // Check if this pad is assigned to a MIDI Command (Transport / Panic) or CC Button
                    if pad.midiCommand != nil || pad.ccConfig != nil {
                        DispatchQueue.main.async {
                            appState.triggerDrumPadOn(bank: pad.bank, padIndex: pad.padIndex)
                        }
                        return true
                    }

                    let notesToPlay = pad.notesToSend
                    if !notesToPlay.isEmpty {
                        pressedKeyToNotes[event.keyCode] = notesToPlay
                        let velocity = UInt8(appState.velocity)
                        let channel = appState.channel
                        let destUID = appState.selectedDestinationUID

                        for n in notesToPlay {
                            pipeline.sendNoteOn(note: n, velocity: velocity, channel: channel, destinationUID: destUID)
                        }

                        let padKey = "\(pad.bank)_\(pad.padIndex)"
                        DispatchQueue.main.async {
                            appState.activeDrumPadKeys.insert(padKey)
                            for n in notesToPlay {
                                appState.activeNotes.insert(n)
                            }
                        }

                        if appState.isOneShotMode {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self, weak appState] in
                                guard let self = self, let appState = appState else { return }
                                for n in notesToPlay {
                                    self.pipeline.sendNoteOff(note: n, channel: channel, destinationUID: destUID)
                                    appState.activeNotes.remove(n)
                                }
                                appState.activeDrumPadKeys.remove(padKey)
                            }
                        }
                        return true
                    }
                }
            }

            // Check if this key matches a configured MIDI CC Key Trigger
            if let ccBinding = appState.activeProfile.ccBindings.first(where: { matchesKey(keyChar: $0.keyChar, event: event) }) {
                let channel = appState.channel
                let destUID = appState.selectedDestinationUID

                switch ccBinding.mode {
                case .momentary:
                    pressedKeyToCC[event.keyCode] = ActiveKeyboardCC(binding: ccBinding, channel: channel, destinationUID: destUID)
                    pipeline.sendCC(controller: ccBinding.controller, value: ccBinding.value, channel: channel, destinationUID: destUID)
                case .trigger:
                    pipeline.sendCC(controller: ccBinding.controller, value: ccBinding.value, channel: channel, destinationUID: destUID)
                case .toggle:
                    let currentlyOn = activeCCToggleStates[ccBinding.id] ?? false
                    let newState = !currentlyOn
                    activeCCToggleStates[ccBinding.id] = newState
                    let val: UInt8 = newState ? ccBinding.value : 0
                    pipeline.sendCC(controller: ccBinding.controller, value: val, channel: channel, destinationUID: destUID)
                }
                return true
            }

            // Check if this key is already pressed for note
            if pressedKeyToNotes[event.keyCode] != nil {
                return true
            }

            guard let rootNote = resolveNote(
                for: event,
                mode: appState.mode,
                rowMode: appState.pianoRowMode,
                range: appState.keyboardRange,
                octave: appState.octave,
                profile: appState.activeProfile
            ) else {
                let isPianoMode = appState.mode == .piano
                let hasSystemShortcutModifier = event.modifierFlags.contains(.command)
                    || event.modifierFlags.contains(.control)
                    || event.modifierFlags.contains(.option)
                return isPianoMode && !hasSystemShortcutModifier
            }

            return pressPianoKey(keyCode: event.keyCode, rootNote: rootNote)

        } else if event.type == .keyUp {
            if appState.mode == .computerKeyboard {
                DispatchQueue.main.async {
                    appState.triggerComputerKeyOff(keyCode: event.keyCode)
                }
                return true
            }

            if appState.mode == .drumGrid {
                var handledDrumPad = false
                for (_, cfg) in appState.activeProfile.drumPads {
                    if cfg.matches(event: event) {
                        DispatchQueue.main.async {
                            appState.triggerDrumPadOff(bank: cfg.bank, padIndex: cfg.padIndex)
                        }
                        handledDrumPad = true
                    }
                }

                if let notes = pressedKeyToNotes.removeValue(forKey: event.keyCode) {
                    if !appState.isOneShotMode {
                        let channel = appState.channel
                        let destUID = appState.selectedDestinationUID
                        for n in notes {
                            pipeline.sendNoteOff(note: n, channel: channel, destinationUID: destUID)
                        }

                        DispatchQueue.main.async {
                            for n in notes {
                                appState.activeNotes.remove(n)
                            }
                        }
                    }
                    return true
                }

                if handledDrumPad {
                    return true
                }
            }

            let releasedRoot = resolveNote(
                for: event,
                mode: appState.mode,
                rowMode: appState.pianoRowMode,
                range: appState.keyboardRange,
                octave: appState.octave,
                profile: appState.activeProfile
            )
            return releasePianoKey(keyCode: event.keyCode, rootNote: releasedRoot)
        }

        return false
    }

    public func allNotesOff() {
        guard let appState = appState else { return }
        releaseChromaticNotes()
        chromaticModifiers.reset()
        for notes in pressedKeyToNotes.values {
            for note in notes {
                pipeline.sendNoteOff(note: note, channel: appState.channel, destinationUID: appState.selectedDestinationUID)
            }
        }
        pressedKeyToNotes.removeAll()
        for cc in pressedKeyToCC.values {
            pipeline.sendCC(controller: cc.binding.controller, value: 0,
                            channel: cc.channel, destinationUID: cc.destinationUID)
        }
        pressedKeyToCC.removeAll()
        activeCCToggleStates.removeAll()
        pipeline.allNotesOff(channel: appState.channel, destinationUID: appState.selectedDestinationUID)
        BuiltInSound.shared.silence()
        DispatchQueue.main.async {
            appState.activeNotes.removeAll()
            appState.pressedRootNotes.removeAll()
            appState.activeDrumPadKeys.removeAll()
            appState.activeComputerKeys.removeAll()
            appState.activeComputerCCToggles.removeAll()
        }
    }

    public func pressChromaticKey(_ keyCode: UInt16) {
        pressChromaticInput(.mouse(keyCode), keyCode: keyCode)
    }

    public func releaseChromaticKey(_ keyCode: UInt16) {
        releaseChromaticInput(.mouse(keyCode))
    }

    private func pressChromaticInput(_ input: ChromaticInput, keyCode: UInt16) {
        guard let appState, appState.mode == .chromatic,
              chromaticTriggers[input] == nil,
              let key = ChromaticKeyboard.key(for: keyCode),
              let root = ChromaticKeyboard.note(for: key, system: appState.chromaticSystem,
                                                 octave: appState.octave,
                                                 transpose: appState.chromaticTranspose,
                                                 position: appState.chromaticPosition,
                                                 range: appState.keyboardRange) else { return }

        let trigger = ChromaticTrigger(token: UUID(), root: root, notes: appState.notesForRoot(root),
                                       channel: appState.channel, destinationUID: appState.selectedDestinationUID,
                                       oneShot: appState.isOneShotMode)
        for note in trigger.notes {
            let alreadyPlaying = chromaticTriggers.values.contains {
                $0.channel == trigger.channel && $0.destinationUID == trigger.destinationUID && $0.notes.contains(note)
            }
            if !alreadyPlaying {
                pipeline.sendNoteOn(note: note, velocity: UInt8(appState.velocity),
                                    channel: trigger.channel, destinationUID: trigger.destinationUID)
            }
            appState.activeNotes.insert(note)
        }
        chromaticTriggers[input] = trigger
        appState.pressedRootNotes.insert(root)

        if trigger.oneShot {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                guard let self, self.chromaticTriggers[input]?.token == trigger.token else { return }
                self.releaseChromaticInput(input, force: true)
            }
        }
    }

    private func releaseChromaticInput(_ input: ChromaticInput, force: Bool = false) {
        guard let trigger = chromaticTriggers[input], force || !trigger.oneShot else { return }
        chromaticTriggers.removeValue(forKey: input)
        for note in trigger.notes {
            let stillPlayingOnRoute = chromaticTriggers.values.contains {
                $0.channel == trigger.channel && $0.destinationUID == trigger.destinationUID && $0.notes.contains(note)
            }
            if !stillPlayingOnRoute {
                pipeline.sendNoteOff(note: note, channel: trigger.channel, destinationUID: trigger.destinationUID)
            }
            if !chromaticTriggers.values.contains(where: { $0.notes.contains(note) }) {
                appState?.activeNotes.remove(note)
            }
        }
        if !chromaticTriggers.values.contains(where: { $0.root == trigger.root }) {
            appState?.pressedRootNotes.remove(trigger.root)
        }
    }

    public func releaseChromaticNotes() {
        for input in Array(chromaticTriggers.keys) {
            releaseChromaticInput(input, force: true)
        }
    }

    private func canPlayPhysicalModifier(_ event: NSEvent) -> Bool {
        guard NSApp.isActive, keyCaptureHandler == nil, !event.modifierFlags.contains(.command),
              !NSApp.windows.contains(where: { $0.isSheet || $0.attachedSheet != nil }) else {
            return false
        }
        if let responder = event.window?.firstResponder ?? NSApp.keyWindow?.firstResponder,
           responder is NSText || responder is NSTextView || responder is NSTextField {
            return false
        }
        return true
    }

    private func resolveNote(
        for event: NSEvent,
        mode: KeyboardMode,
        rowMode: PianoRowMode,
        range: KeyboardRange,
        octave: Int,
        profile: KeyBindingProfile
    ) -> UInt8? {
        resolveNote(
            keyCode: event.keyCode,
            charactersIgnoringModifiers: event.charactersIgnoringModifiers,
            mode: mode,
            rowMode: rowMode,
            range: range,
            octave: octave,
            profile: profile
        )
    }

    private func resolveNote(
        keyCode: UInt16,
        charactersIgnoringModifiers: String?,
        mode: KeyboardMode,
        rowMode: PianoRowMode,
        range: KeyboardRange,
        octave: Int,
        profile: KeyBindingProfile
    ) -> UInt8? {
        let baseNote = UInt8((octave + 1) * 12) // Octave 3 -> Note 48 (C3)

        switch mode {
        case .piano:
            if let semitone = profile.pianoSemitone(
                keyCode: keyCode,
                charactersIgnoringModifiers: charactersIgnoringModifiers,
                rowMode: rowMode,
                range: range
            ) {
                let finalNote = Int(baseNote) + semitone
                return (0...127).contains(finalNote) ? UInt8(finalNote) : nil
            }
        case .drumGrid, .computerKeyboard, .chromatic:
            return nil
        }
        return nil
    }

    private func pressPianoModifier(keyCode: UInt16) {
        guard let appState,
              let rootNote = resolveNote(
                keyCode: keyCode,
                charactersIgnoringModifiers: nil,
                mode: appState.mode,
                rowMode: appState.pianoRowMode,
                range: appState.keyboardRange,
                octave: appState.octave,
                profile: appState.activeProfile
              ) else { return }
        pressPianoKey(keyCode: keyCode, rootNote: rootNote)
    }

    @discardableResult
    private func pressPianoKey(keyCode: UInt16, rootNote: UInt8) -> Bool {
        guard let appState, pressedKeyToNotes[keyCode] == nil else { return false }

        let notesToPlay = appState.notesForRoot(rootNote)
        let velocity = UInt8(appState.velocity)
        let channel = appState.channel
        let destinationUID = appState.selectedDestinationUID
        pressedKeyToNotes[keyCode] = notesToPlay

        for note in notesToPlay {
            pipeline.sendNoteOn(note: note, velocity: velocity, channel: channel, destinationUID: destinationUID)
        }
        DispatchQueue.main.async {
            appState.pressedRootNotes.insert(rootNote)
            appState.activeNotes.formUnion(notesToPlay)
        }

        if appState.isOneShotMode {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self, weak appState] in
                guard let self, let appState else { return }
                for note in notesToPlay {
                    self.pipeline.sendNoteOff(note: note, channel: channel, destinationUID: destinationUID)
                    appState.activeNotes.remove(note)
                }
                appState.pressedRootNotes.remove(rootNote)
            }
        }
        return true
    }

    private func releasePianoModifier(keyCode: UInt16) {
        guard let appState else { return }
        let rootNote = resolveNote(
            keyCode: keyCode,
            charactersIgnoringModifiers: nil,
            mode: appState.mode,
            rowMode: appState.pianoRowMode,
            range: appState.keyboardRange,
            octave: appState.octave,
            profile: appState.activeProfile
        )
        releasePianoKey(keyCode: keyCode, rootNote: rootNote)
    }

    @discardableResult
    private func releasePianoKey(keyCode: UInt16, rootNote: UInt8?) -> Bool {
        guard let appState, let notes = pressedKeyToNotes.removeValue(forKey: keyCode) else {
            return false
        }
        guard !appState.isOneShotMode else { return true }

        for note in notes {
            pipeline.sendNoteOff(
                note: note,
                channel: appState.channel,
                destinationUID: appState.selectedDestinationUID
            )
        }
        DispatchQueue.main.async {
            appState.activeNotes.subtract(notes)
            if let rootNote {
                appState.pressedRootNotes.remove(rootNote)
            }
        }
        return true
    }

    private func matchesKey(keyChar: String, event: NSEvent) -> Bool {
        if keyChar == " " || keyChar.lowercased() == "space" {
            return event.keyCode == 49
        }

        let normalized = keyChar.trimmingCharacters(in: .whitespaces).lowercased()
        if normalized.count == 1 {
            if let chars = event.charactersIgnoringModifiers?.lowercased() {
                return chars == normalized
            }
        }

        switch normalized {
        case "pageup", "page up":
            return event.keyCode == 116
        case "pagedown", "page down":
            return event.keyCode == 121
        case "home":
            return event.keyCode == 115
        case "end":
            return event.keyCode == 119
        case "space":
            return event.keyCode == 49
        case "tab":
            return event.keyCode == 48
        case "return", "enter":
            return event.keyCode == 36
        case "f1": return event.keyCode == 122
        case "f2": return event.keyCode == 120
        case "f3": return event.keyCode == 99
        case "f4": return event.keyCode == 118
        case "f5": return event.keyCode == 96
        case "f6": return event.keyCode == 97
        case "f7": return event.keyCode == 98
        case "f8": return event.keyCode == 100
        case "f9": return event.keyCode == 101
        case "f10": return event.keyCode == 109
        case "f11": return event.keyCode == 103
        case "f12": return event.keyCode == 111
        default:
            if let chars = event.charactersIgnoringModifiers?.lowercased() {
                return chars == normalized
            }
            return false
        }
    }
}
