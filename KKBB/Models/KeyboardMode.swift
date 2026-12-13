import Foundation

public enum KeyboardMode: String, CaseIterable, Identifiable, Codable {
    case pianoOneRow = "Piano: 1 row"
    case pianoTwoRow = "Piano: 2 row"
    case chromatic = "Chromatic Accordion"
    case drumGrid = "4x4 Grid"
    case computerKeyboard = "Computer Keyboard"

    public var id: String { rawValue }

    public init?(rawValue: String) {
        switch rawValue {
        case "Chromatic Accordion":
            self = .chromatic
        case "Piano: 1 row", "1-Octave":
            self = .pianoOneRow
        case "Piano: 2 row", "2-Octave":
            self = .pianoTwoRow
        case "4x4 Grid":
            self = .drumGrid
        case "Computer Keyboard":
            self = .computerKeyboard
        default:
            return nil
        }
    }
}
