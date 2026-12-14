import AVFoundation
import AudioToolbox
import Foundation
import Observation

@Observable
final class BuiltInSound {
    static let shared = BuiltInSound()

    private(set) var isEnabled = false
    var errorMessage: String?

    private let defaults = UserDefaults.standard
    private var engine: AVAudioEngine?
    private var instrument: AVAudioUnit?
    private var configurationObserver: NSObjectProtocol?
    private var router = LocalMIDIEventRouter()
    private var generation = 0
    private var restored = false

    private init() {}

    func restorePreference() {
        guard !restored else { return }
        restored = true
        if defaults.bool(forKey: "kkbb.builtInSound") {
            setEnabled(true)
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        generation += 1
        isEnabled = enabled
        defaults.set(enabled, forKey: "kkbb.builtInSound")
        if !enabled {
            stop()
            return
        }

        let currentGeneration = generation
        let description = AudioComponentDescription(
            componentType: kAudioUnitType_MusicDevice,
            componentSubType: kAudioUnitSubType_DLSSynth,
            componentManufacturer: kAudioUnitManufacturer_Apple,
            componentFlags: 0,
            componentFlagsMask: 0
        )
        AVAudioUnit.instantiate(with: description, options: []) { [weak self] unit, error in
            DispatchQueue.main.async {
                guard let self, self.isEnabled, self.generation == currentGeneration else { return }
                if let error {
                    self.fail("Could not initialize the macOS MIDI synthesizer: \(error.localizedDescription)")
                    return
                }
                guard let unit else {
                    self.fail("The macOS MIDI synthesizer is unavailable.")
                    return
                }
                let engine = AVAudioEngine()
                engine.attach(unit)
                engine.connect(unit, to: engine.mainMixerNode, format: nil)
                do {
                    try engine.start()
                } catch {
                    self.fail("Could not start audio output: \(error.localizedDescription)")
                    return
                }
                self.engine = engine
                self.instrument = unit
                self.configurationObserver = NotificationCenter.default.addObserver(
                    forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
                ) { [weak self, weak engine] _ in
                    DispatchQueue.main.async {
                        guard let self, let engine, self.isEnabled,
                              self.engine === engine, !engine.isRunning,
                              let instrument = self.instrument else { return }
                        engine.disconnectNodeOutput(instrument)
                        engine.connect(instrument, to: engine.mainMixerNode, format: nil)
                        do {
                            try engine.start()
                            self.silence()
                        } catch {
                            self.fail("Could not restart audio output: \(error.localizedDescription)")
                        }
                    }
                }
            }
        }
    }

    func receive(event: MIDIEvent, destinationUID: Int32?) {
        guard isEnabled, instrument != nil,
              let localEvent = router.process(event, destinationUID: destinationUID) else { return }
        switch localEvent {
        case .noteOn(let note, let velocity, let channel):
            send(status: 0x90, data1: note, data2: velocity, channel: channel)
        case .noteOff(let note, let velocity, let channel):
            send(status: 0x80, data1: note, data2: velocity, channel: channel)
        case .controlChange(let controller, let value, let channel):
            send(status: 0xB0, data1: controller, data2: value, channel: channel)
        case .pitchBend(let value, let channel):
            let bend = min(value, 16383)
            send(status: 0xE0, data1: UInt8(bend & 0x7F), data2: UInt8(bend >> 7), channel: channel)
        case .allNotesOff(let channel):
            send(status: 0xB0, data1: 64, data2: 0, channel: channel)
            send(status: 0xB0, data1: 123, data2: 0, channel: channel)
            send(status: 0xB0, data1: 120, data2: 0, channel: channel)
        }
    }

    func silence() {
        router.reset()
        guard instrument != nil else { return }
        for channel in 1...16 {
            send(status: 0xB0, data1: 64, data2: 0, channel: channel)
            send(status: 0xB0, data1: 123, data2: 0, channel: channel)
            send(status: 0xB0, data1: 120, data2: 0, channel: channel)
        }
    }

    private func send(status: UInt32, data1: UInt8, data2: UInt8, channel: Int) {
        guard let instrument else { return }
        let midiChannel = UInt32(max(0, min(15, channel - 1)))
        let result = MusicDeviceMIDIEvent(
            instrument.audioUnit, status | midiChannel, UInt32(min(data1, 127)), UInt32(min(data2, 127)), 0
        )
        if result != noErr {
            fail("The macOS MIDI synthesizer could not play an event (error \(result)).")
        }
    }

    private func stop() {
        silence()
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
            self.configurationObserver = nil
        }
        engine?.stop()
        engine = nil
        instrument = nil
    }

    private func fail(_ message: String) {
        generation += 1
        isEnabled = false
        defaults.set(false, forKey: "kkbb.builtInSound")
        // Avoid sending more events to a synthesizer that has already failed.
        instrument = nil
        stop()
        errorMessage = message
    }
}
