import Foundation

@main
struct ChromaticKeyboardTests {
    static func main() {
        let rows = ChromaticKeyboard.rows
        let codes = rows.flatMap { $0.map(\.keyCode) }
        precondition(Set(codes).count == codes.count, "Physical key codes must be unique")

        func note(_ row: Int, _ column: Int, _ system: ChromaticSystem = .c,
                  octave: Int = 3, transpose: Int = 0, position: Int = 0) -> UInt8? {
            ChromaticKeyboard.note(for: rows[row][column], system: system, octave: octave,
                                   transpose: transpose, position: position)
        }

        precondition((0..<4).map { note($0, 5) } == [60, 61, 62, 60])
        precondition((0..<4).map { note($0, 5, .b) } == [62, 61, 60, 62])
        for system in ChromaticSystem.allCases {
            for row in rows.indices {
                for column in 0..<(rows[row].count - 1) {
                    let left = Int(note(row, column, system)!)
                    let right = Int(note(row, column + 1, system)!)
                    precondition(right - left == 3)
                }
            }
        }
        precondition(note(0, 6, position: 1) == 60)
        precondition(note(0, 4, position: -1) == 60)
        precondition(note(0, 5, transpose: 1) == 61)
        precondition(note(0, 5, octave: 4) == 72)
        precondition(note(0, 0, octave: 0, transpose: -12, position: 5) == nil)
        precondition(note(1, 12, octave: 6, transpose: 12, position: -5) == nil)
        precondition(ChromaticKeyboard.key(for: 22)?.label == "6")
        precondition(ChromaticKeyboard.key(for: 4)?.label == "H")
        precondition(ChromaticKeyboard.key(for: 49) == nil)
        print("Chromatic keyboard mapping tests passed")
    }
}
