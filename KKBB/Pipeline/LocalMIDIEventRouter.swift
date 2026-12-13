import Foundation

struct LocalMIDIEventRouter {
    private struct Note: Hashable {
        let channel: Int
        let note: UInt8
    }

    private struct Route: Hashable {
        let note: Note
        let destinationUID: Int32?
    }

    private var routes: [Route: Int] = [:]
    private var notes: [Note: Int] = [:]

    mutating func process(_ event: MIDIEvent, destinationUID: Int32?) -> MIDIEvent? {
        switch event {
        case .noteOn(let note, let velocity, let channel) where velocity > 0:
            let key = Note(channel: channel, note: note)
            let route = Route(note: key, destinationUID: destinationUID)
            routes[route, default: 0] += 1
            let count = notes[key, default: 0]
            notes[key] = count + 1
            return count == 0 ? event : nil
        case .noteOn(let note, let velocity, let channel), .noteOff(let note, let velocity, let channel):
            let key = Note(channel: channel, note: note)
            let route = Route(note: key, destinationUID: destinationUID)
            guard let routeCount = routes[route], let noteCount = notes[key] else { return nil }
            if routeCount == 1 {
                routes.removeValue(forKey: route)
            } else {
                routes[route] = routeCount - 1
            }
            if noteCount == 1 {
                notes.removeValue(forKey: key)
                return .noteOff(note: note, velocity: velocity, channel: channel)
            }
            notes[key] = noteCount - 1
            return nil
        case .allNotesOff(let channel):
            clear(channel: channel)
            return event
        case .controlChange(let controller, _, let channel) where controller == 120 || controller == 123:
            clear(channel: channel)
            return event
        default:
            return event
        }
    }

    mutating func reset() {
        routes.removeAll()
        notes.removeAll()
    }

    private mutating func clear(channel: Int) {
        routes = routes.filter { $0.key.note.channel != channel }
        notes = notes.filter { $0.key.channel != channel }
    }
}
