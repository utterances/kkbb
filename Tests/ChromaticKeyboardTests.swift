import Foundation

@main
struct ChromaticKeyboardTests {
    static func main() {
        let rows = ChromaticKeyboard.rows
        let codes = rows.flatMap { $0.map(\.keyCode) }
        precondition(Set(codes).count == codes.count, "Physical key codes must be unique")

        let backslash = rows[1][13]
        precondition(backslash.label == "\\")
        let targetEdge = ChromaticKeyboard.keyXUnits(for: backslash)
            + ChromaticKeyboard.keyWidthUnits(for: backslash)
        precondition(targetEdge == ChromaticKeyboard.totalWidthUnits)
        for (row, label, width) in [(0, "`", 1.0), (1, "tab", 1.25), (2, "caps lock", 1.5), (3, "L shift", 1.75)] {
            let key = rows[row][0]
            precondition(key.label == label)
            precondition(ChromaticKeyboard.keyXUnits(for: key) == 0, "\(key.label) must align on left edge")
            precondition(ChromaticKeyboard.keyWidthUnits(for: key) == width, "\(key.label) width mismatch")
        }
        for (row, label) in [(0, "delete"), (2, "return"), (3, "R shift")] {
            let key = rows[row][rows[row].count - 1]
            precondition(key.label == label)
            let edge = ChromaticKeyboard.keyXUnits(for: key)
                + ChromaticKeyboard.keyWidthUnits(for: key)
            precondition(edge == targetEdge, "\(key.label) must align with backslash")
        }
        for key in rows.flatMap({ $0 }) where ![48, 56, 57, 51, 36, 60].contains(key.keyCode) {
            precondition(ChromaticKeyboard.keyWidthUnits(for: key) == 1, "\(key.label) must keep its width")
        }

        func note(_ row: Int, _ column: Int, _ system: ChromaticSystem = .c,
                  octave: Int = 3, transpose: Int = 0, position: Int = 0,
                  range: ChromaticRange = .extended) -> UInt8? {
            ChromaticKeyboard.note(for: rows[row][column], system: system, octave: octave,
                                   transpose: transpose, position: position, range: range)
        }

        func noteForKey(_ label: String, _ system: ChromaticSystem, range: ChromaticRange = .extended) -> UInt8? {
            guard let key = rows.flatMap({ $0 }).first(where: { $0.label == label }) else {
                preconditionFailure("Missing key \(label)")
            }
            return ChromaticKeyboard.note(for: key, system: system, octave: 3, transpose: 0, position: 0, range: range)
        }

        let cScale = ["V", "G", "Y", "B", "H", "U", "N", "J", "I", "M", "K", "O"]
        for (semitone, label) in cScale.enumerated() {
            precondition(noteForKey(label, .c) == UInt8(60 + semitone), "C system: \(label)")
        }
        for (label, expected) in [("6", 60), ("7", 63), ("8", 66), ("9", 69)] {
            precondition(noteForKey(label, .c) == UInt8(expected), "C system duplicate: \(label)")
        }

        let bScale = ["Y", "G", "V", "U", "H", "B", "I", "J", "N", "O", "K", "M"]
        for (semitone, label) in bScale.enumerated() {
            precondition(noteForKey(label, .b) == UInt8(60 + semitone), "B system: \(label)")
        }
        for (label, expected) in [("7", 65), ("8", 68), ("9", 71)] {
            precondition(noteForKey(label, .b) == UInt8(expected), "B system duplicate: \(label)")
        }
        for label in ["`", "tab", "caps lock"] {
            for range in ChromaticRange.allCases {
                precondition(noteForKey(label, .c, range: range) == nil, "\(label) must be unassigned in \(range)")
                precondition(noteForKey(label, .b, range: range) == nil, "\(label) must be unassigned in \(range)")
            }
        }
        for (label, cNote, bNote) in [
            ("L shift", 48, 50), ("delete", 81, 83), ("\\", 83, 81), ("return", 82, 82), ("R shift", 81, 83)
        ] {
            precondition(noteForKey(label, .c, range: .extended) == UInt8(cNote), "C system extended: \(label)")
            precondition(noteForKey(label, .b, range: .extended) == UInt8(bNote), "B system extended: \(label)")
            precondition(noteForKey(label, .c, range: .regular) == nil, "C system regular must unassign: \(label)")
            precondition(noteForKey(label, .b, range: .regular) == nil, "B system regular must unassign: \(label)")
        }
        for system in ChromaticSystem.allCases {
            for range in ChromaticRange.allCases {
                for row in rows.indices {
                    let playable = rows[row].filter { ChromaticKeyboard.isPlayable($0, range: range) }
                    for idx in 0..<(playable.count - 1) {
                        let left = Int(ChromaticKeyboard.note(for: playable[idx], system: system, octave: 3, transpose: 0, position: 0, range: range)!)
                        let right = Int(ChromaticKeyboard.note(for: playable[idx + 1], system: system, octave: 3, transpose: 0, position: 0, range: range)!)
                        precondition(right - left == 3)
                    }
                }
            }
        }
        precondition(note(3, 5, position: 1) == 60)
        precondition(note(3, 3, position: -1) == 60)
        precondition(note(1, 7, .b, position: 1) == 60)
        precondition(note(3, 4, transpose: 1) == 61)
        precondition(note(3, 4, octave: 4) == 72)
        precondition(ChromaticKeyboard.isBottomRowC(rows[3][0], note: note(3, 0), transpose: 0))
        precondition(ChromaticKeyboard.isBottomRowC(rows[3][4], note: note(3, 4), transpose: 0))
        precondition(ChromaticKeyboard.isBottomRowC(rows[3][8], note: note(3, 8), transpose: 0))
        precondition(!ChromaticKeyboard.isBottomRowC(rows[0][6], note: note(0, 6), transpose: 0))
        precondition(ChromaticKeyboard.isBottomRowC(rows[3][4], note: note(3, 4, transpose: 1), transpose: 1))
        precondition(!ChromaticKeyboard.isBottomRowC(rows[3][7], note: note(3, 7, transpose: 3), transpose: 3))
        precondition(!ChromaticKeyboard.isBottomRowC(rows[3][3], note: note(3, 3, .b, transpose: 1), transpose: 1))
        precondition(ChromaticKeyboard.isBottomRowC(rows[3][5], note: note(3, 5, position: 1), transpose: 0))
        precondition(!ChromaticKeyboard.isBottomRowC(rows[3][4], note: nil, transpose: 0))
        for transpose in ChromaticKeyboard.transposeRange {
            precondition(ChromaticKeyboard.isBottomRowC(rows[3][4], note: note(3, 4, transpose: transpose), transpose: transpose),
                         "C key should stay underlined at transpose \(transpose)")
            precondition(!ChromaticKeyboard.isBottomRowC(rows[3][5], note: note(3, 5, transpose: transpose), transpose: transpose),
                         "Non-C key should not be underlined at transpose \(transpose)")
            for pitch in 0..<12 {
                let note = UInt8(60 + pitch + transpose)
                let expectedBlack = [1, 3, 6, 8, 10].contains(pitch)
                precondition(ChromaticKeyboard.isBlackKey(for: note, transpose: transpose) == expectedBlack,
                             "Pitch \(pitch) should keep its color at transpose \(transpose)")
            }
        }
        precondition(ChromaticKeyboard.isBlackKey(for: 0, transpose: 2))
        precondition(!ChromaticKeyboard.isBlackKey(for: 0, transpose: 1))
        precondition(ChromaticKeyboard.isBlackKey(for: 127, transpose: -1))
        precondition(!ChromaticKeyboard.isBlackKey(for: 127, transpose: -2))
        for system in ChromaticSystem.allCases {
            for position in ChromaticKeyboard.positionRange {
                for octave in 0...6 {
                    for key in rows.flatMap({ $0 }) {
                        guard let untransposed = ChromaticKeyboard.note(
                            for: key, system: system, octave: octave, transpose: 0, position: position
                        ) else { continue }
                        let noteOctave = Int(untransposed) / 12 - 1
                        let expected = (noteOctave - (octave + 1)).isMultiple(of: 2)
                        precondition(ChromaticKeyboard.isHighlightedOctave(for: key, system: system, position: position) == expected,
                                     "Unexpected background for octave \(noteOctave)")
                    }
                }
            }
        }
        precondition(ChromaticKeyboard.isHighlightedOctave(for: rows[3][4], system: .c, position: 0) == true)
        precondition(ChromaticKeyboard.isHighlightedOctave(for: rows[3][8], system: .c, position: 0) == false)
        precondition(ChromaticKeyboard.isHighlightedOctave(for: rows[0][0], system: .c, position: 0, range: .extended) == nil)
        precondition(ChromaticKeyboard.isHighlightedOctave(for: rows[3][0], system: .c, position: 0, range: .extended) != nil)
        precondition(ChromaticKeyboard.isHighlightedOctave(for: rows[3][0], system: .c, position: 0, range: .regular) == nil)
        precondition(ChromaticKeyboard.isHighlightedOctave(for: rows[1][13], system: .c, position: 0, range: .regular) == nil)
        let edgeKey = rows[0][1]
        precondition(ChromaticKeyboard.note(for: edgeKey, system: .c, octave: 0, transpose: 0, position: 4) == nil)
        precondition(ChromaticKeyboard.note(for: edgeKey, system: .c, octave: 0, transpose: 12, position: 4) != nil)
        precondition(ChromaticKeyboard.isHighlightedOctave(for: edgeKey, system: .c, position: 4) == false)
        precondition(note(0, 0, octave: 0, transpose: -12, position: 5) == nil)
        precondition(note(1, 13, octave: 6, transpose: 12, position: -5) == nil)
        precondition(ChromaticKeyboard.key(for: 50)?.label == "`")
        precondition(ChromaticKeyboard.key(for: 48)?.label == "tab")
        precondition(ChromaticKeyboard.key(for: 57)?.label == "caps lock")
        precondition(ChromaticKeyboard.key(for: 56)?.label == "L shift")
        precondition(ChromaticKeyboard.key(for: 22)?.label == "6")
        precondition(ChromaticKeyboard.key(for: 4)?.label == "H")
        precondition(ChromaticKeyboard.key(for: 49) == nil)

        var modifiers = ChromaticModifierTracker()
        precondition(modifiers.update(keyCode: 60, modifierFlags: 0x20004) == true)
        precondition(modifiers.update(keyCode: 56, modifierFlags: 0x20006) == true)
        precondition(modifiers.update(keyCode: 60, modifierFlags: 0x20006) == nil)
        precondition(modifiers.update(keyCode: 60, modifierFlags: 0x20002) == false)
        precondition(modifiers.update(keyCode: 56, modifierFlags: 0x0) == false)
        precondition(modifiers.update(keyCode: 57, modifierFlags: 0x10000) == nil)
        precondition(modifiers.update(keyCode: 55, modifierFlags: 0x100000) == nil)
        modifiers.reset()
        precondition(modifiers.update(keyCode: 60, modifierFlags: 0x20002) == nil)
        precondition(modifiers.update(keyCode: 60, modifierFlags: 0x20006) == true)
        precondition(modifiers.update(keyCode: 56, modifierFlags: 0x20006) == true)
        print("Chromatic keyboard mapping tests passed")
    }
}
