import Foundation

@main
struct LocalMIDIEventRouterTests {
    static func main() {
        var router = LocalMIDIEventRouter()
        let on = MIDIEvent.noteOn(note: 60, velocity: 100, channel: 1)
        let off = MIDIEvent.noteOff(note: 60, velocity: 0, channel: 1)

        precondition(router.process(on, destinationUID: nil) == on)
        precondition(router.process(on, destinationUID: 42) == nil)
        precondition(router.process(off, destinationUID: nil) == nil)
        precondition(router.process(off, destinationUID: nil) == nil)
        precondition(router.process(off, destinationUID: 42) == off)

        precondition(router.process(on, destinationUID: nil) == on)
        let release = MIDIEvent.noteOff(note: 60, velocity: 35, channel: 1)
        precondition(router.process(release, destinationUID: nil) == release)

        precondition(router.process(on, destinationUID: 42) == on)
        precondition(router.process(on, destinationUID: 42) == nil)
        precondition(router.process(off, destinationUID: 42) == nil)
        precondition(router.process(.noteOn(note: 60, velocity: 0, channel: 1), destinationUID: 42) == off)

        let otherChannel = MIDIEvent.noteOn(note: 60, velocity: 80, channel: 2)
        precondition(router.process(on, destinationUID: nil) == on)
        precondition(router.process(otherChannel, destinationUID: nil) == otherChannel)
        let panic = MIDIEvent.allNotesOff(channel: 1)
        precondition(router.process(panic, destinationUID: nil) == panic)
        precondition(router.process(off, destinationUID: nil) == nil)
        let otherOff = MIDIEvent.noteOff(note: 60, velocity: 0, channel: 2)
        precondition(router.process(otherOff, destinationUID: nil) == otherOff)

        precondition(router.process(on, destinationUID: nil) == on)
        let allSoundOff = MIDIEvent.controlChange(controller: 120, value: 0, channel: 1)
        precondition(router.process(allSoundOff, destinationUID: nil) == allSoundOff)
        precondition(router.process(off, destinationUID: nil) == nil)
        precondition(router.process(on, destinationUID: nil) == on)
        let allNotesOff = MIDIEvent.controlChange(controller: 123, value: 0, channel: 1)
        precondition(router.process(allNotesOff, destinationUID: nil) == allNotesOff)
        precondition(router.process(off, destinationUID: nil) == nil)
        precondition(router.process(on, destinationUID: nil) == on)
        router.reset()
        precondition(router.process(off, destinationUID: nil) == nil)
        let sustain = MIDIEvent.controlChange(controller: 64, value: 127, channel: 1)
        precondition(router.process(sustain, destinationUID: nil) == sustain)

        print("Local MIDI event router tests passed")
    }
}
