import Foundation

public enum ChromaticSystem: String, Codable, CaseIterable, Identifiable {
    case c = "C System"
    case b = "B System"

    public var id: String { rawValue }
}

public struct ChromaticKey: Identifiable {
    public let keyCode: UInt16
    public let label: String
    public let row: Int
    public let column: Int

    public var id: UInt16 { keyCode }
}

public enum ChromaticKeyboard {
    public static let transposeRange = -12...12
    public static let positionRange = -5...5

    private static let keyRows: [[(UInt16, String)]] = [
        [(18, "1"), (19, "2"), (20, "3"), (21, "4"), (23, "5"), (22, "6"),
         (26, "7"), (28, "8"), (25, "9"), (29, "0"), (27, "-"), (24, "=")],
        [(12, "Q"), (13, "W"), (14, "E"), (15, "R"), (17, "T"), (16, "Y"),
         (32, "U"), (34, "I"), (31, "O"), (35, "P"), (33, "["), (30, "]"), (42, "\\")],
        [(0, "A"), (1, "S"), (2, "D"), (3, "F"), (5, "G"), (4, "H"),
         (38, "J"), (40, "K"), (37, "L"), (41, ";"), (39, "'")],
        [(6, "Z"), (7, "X"), (8, "C"), (9, "V"), (11, "B"), (45, "N"),
         (46, "M"), (43, ","), (47, "."), (44, "/")]
    ]

    public static let rows: [[ChromaticKey]] = keyRows.enumerated().map { row, keys in
        keys.enumerated().map { column, key in
            ChromaticKey(keyCode: key.0, label: key.1, row: row, column: column)
        }
    }

    public static func key(for keyCode: UInt16) -> ChromaticKey? {
        rows.lazy.flatMap { $0 }.first { $0.keyCode == keyCode }
    }

    public static func note(for key: ChromaticKey, system: ChromaticSystem, octave: Int,
                            transpose: Int, position: Int) -> UInt8? {
        let rowOffsets = system == .c ? [0, 1, 2, 0] : [2, 1, 0, 2]
        guard rowOffsets.indices.contains(key.row), (0...6).contains(octave),
              transposeRange.contains(transpose), positionRange.contains(position) else { return nil }
        let note = 60 + (octave - 3) * 12 + (key.column - 5 - position) * 3
            + rowOffsets[key.row] + transpose
        return (0...127).contains(note) ? UInt8(note) : nil
    }
}
