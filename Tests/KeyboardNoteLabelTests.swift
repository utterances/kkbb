import Foundation

@main
struct KeyboardNoteLabelTests {
    static func main() {
        let examples = [
            ("C-1", "C-1"), ("C4", "C4"), ("C5", "C5"), ("C9", "C9"),
            ("C#-1", "C#"), ("C#4", "C#"), ("Db5", "Db"), ("D♭4", "D♭"),
            ("D4", "D"), ("D#5", "D#"), ("E4", "E"), ("F5", "F"),
            ("F#4", "F#"), ("G5", "G"), ("G#4", "G#"), ("A5", "A"),
            ("A#4", "A#"), ("B9", "B")
        ]
        for (note, expected) in examples {
            precondition(KeyboardNoteLabel.format(note) == expected, "Unexpected label for \(note)")
        }
        print("Keyboard note label tests passed")
    }
}
