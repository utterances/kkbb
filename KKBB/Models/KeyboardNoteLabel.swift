import Foundation

enum KeyboardNoteLabel {
    static func format(_ noteName: String) -> String {
        let pitch = noteName.trimmingCharacters(in: .decimalDigits.union(CharacterSet(charactersIn: "-")))
        return pitch == "C" ? noteName : pitch
    }
}
