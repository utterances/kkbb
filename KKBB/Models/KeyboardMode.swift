import Foundation

public enum PianoViewMode: String, CaseIterable, Identifiable, Codable {
    case piano = "Piano"
    case keyboard = "Keyboard"

    public var id: String { rawValue }
}

public enum PianoRowMode: String, CaseIterable, Identifiable, Codable {
    case one = "1"
    case two = "2"

    public var id: String { rawValue }
}

public enum KeyboardMode: String, CaseIterable, Identifiable, Codable {
    case chromatic = "Chromatic Accordion"
    case piano = "Piano"
    case drumGrid = "4x4 Grid"
    case computerKeyboard = "Computer Keyboard"

    public var id: String { rawValue }

    public init?(rawValue: String) {
        switch rawValue {
        case "Piano", "Piano: 1 row", "Piano: 2 row", "1-Octave", "2-Octave":
            self = .piano
        case "Chromatic Accordion":
            self = .chromatic
        case "4x4 Grid":
            self = .drumGrid
        case "Computer Keyboard":
            self = .computerKeyboard
        default:
            return nil
        }
    }
}
