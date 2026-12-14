import Foundation

public enum ChromaticSystem: String, Codable, CaseIterable, Identifiable {
    case c = "C System"
    case b = "B System"

    public var id: String { rawValue }
}

public enum KeyboardRange: String, Codable, CaseIterable, Identifiable {
    case regular = "Regular"
    case extended = "Extended"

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
    public static let alwaysUnassignedKeyCodes: Set<UInt16> = [50, 48, 57] // `, tab, caps lock
    public static let extendedOnlyKeyCodes: Set<UInt16> = [56, 60, 36, 42, 51] // L shift, R shift, return, \, delete

    private static let keyRows: [[(UInt16, String)]] = [
        [(50, "`"), (18, "1"), (19, "2"), (20, "3"), (21, "4"), (23, "5"), (22, "6"),
         (26, "7"), (28, "8"), (25, "9"), (29, "0"), (27, "-"), (24, "="), (51, "delete")],
        [(48, "tab"), (12, "Q"), (13, "W"), (14, "E"), (15, "R"), (17, "T"), (16, "Y"),
         (32, "U"), (34, "I"), (31, "O"), (35, "P"), (33, "["), (30, "]"), (42, "\\")],
        [(57, "caps lock"), (0, "A"), (1, "S"), (2, "D"), (3, "F"), (5, "G"), (4, "H"),
         (38, "J"), (40, "K"), (37, "L"), (41, ";"), (39, "'"), (36, "return")],
        [(56, "L shift"), (6, "Z"), (7, "X"), (8, "C"), (9, "V"), (11, "B"), (45, "N"),
         (46, "M"), (43, ","), (47, "."), (44, "/"), (60, "R shift")]
    ]

    public static let rows: [[ChromaticKey]] = keyRows.enumerated().map { row, keys in
        keys.enumerated().map { column, key in
            ChromaticKey(keyCode: key.0, label: key.1, row: row, column: column)
        }
    }

    public static func key(for keyCode: UInt16) -> ChromaticKey? {
        rows.lazy.flatMap { $0 }.first { $0.keyCode == keyCode }
    }

    public static func key(forLabel label: String) -> ChromaticKey? {
        let normalized = label.lowercased()
        return rows.lazy.flatMap { $0 }.first { $0.label.lowercased() == normalized }
    }

    public static func bindingLabel(for keyCode: UInt16) -> String? {
        key(for: keyCode)?.label.lowercased()
    }

    public static func isPlayable(_ key: ChromaticKey, range: KeyboardRange = .extended) -> Bool {
        if alwaysUnassignedKeyCodes.contains(key.keyCode) {
            return false
        }
        if range == .regular && extendedOnlyKeyCodes.contains(key.keyCode) {
            return false
        }
        return true
    }

    static let totalWidthUnits: Double = 1.25 + Double(rows[1].count - 1)

    static func keyXUnits(for key: ChromaticKey) -> Double {
        guard key.column > 0 else { return 0 }
        return keyWidthUnits(for: rows[key.row][0]) + Double(key.column - 1)
    }

    static func keyWidthUnits(for key: ChromaticKey) -> Double {
        if key.column == 0 {
            return 1.0 + Double(key.row) * 0.25
        }
        switch key.keyCode {
        case 51, 36, 60:
            return totalWidthUnits - keyXUnits(for: key)
        default:
            return 1
        }
    }

    static func isBlackKey(for note: UInt8, transpose: Int) -> Bool {
        let pitch = (Int(note) - transpose) % 12
        return [1, 3, 6, 8, 10].contains((pitch + 12) % 12)
    }

    static func isBottomRowC(_ key: ChromaticKey, note: UInt8?, transpose: Int) -> Bool {
        guard key.row == rows.count - 1, let note else { return false }
        return (Int(note) - transpose) % 12 == 0
    }

    private static func untransposedOffset(for key: ChromaticKey, system: ChromaticSystem, position: Int) -> Int? {
        // The number row repeats the bottom row two physical keys to the right.
        let rowOffsets = system == .c ? [-6, -4, -2, 0] : [-4, -6, -2, 2]
        guard rowOffsets.indices.contains(key.row), positionRange.contains(position) else { return nil }
        return (key.column - 4 - position) * 3 + rowOffsets[key.row]
    }

    static func isHighlightedOctave(for key: ChromaticKey, system: ChromaticSystem, position: Int,
                                    range: KeyboardRange = .extended) -> Bool? {
        guard isPlayable(key, range: range),
              let offset = untransposedOffset(for: key, system: system, position: position) else { return nil }
        return ((offset % 24) + 24) % 24 < 12
    }

    public static func note(for key: ChromaticKey, system: ChromaticSystem, octave: Int,
                            transpose: Int, position: Int, range: KeyboardRange = .extended) -> UInt8? {
        guard isPlayable(key, range: range),
              (0...6).contains(octave), transposeRange.contains(transpose),
              let offset = untransposedOffset(for: key, system: system, position: position) else { return nil }
        let note = 60 + (octave - 3) * 12 + offset + transpose
        return (0...127).contains(note) ? UInt8(note) : nil
    }
}

struct ChromaticModifierTracker {
    private static let masks: [UInt16: UInt] = [
        56: 0x02, // NX_DEVICELSHIFTKEYMASK
        60: 0x04  // NX_DEVICERSHIFTKEYMASK
    ]

    private var downKeys: Set<UInt16> = []

    mutating func update(keyCode: UInt16, modifierFlags: UInt) -> Bool? {
        guard let mask = Self.masks[keyCode] else { return nil }
        let pressed = modifierFlags & mask != 0
        let wasDown = downKeys.contains(keyCode)
        guard pressed != wasDown else { return nil }
        if pressed {
            downKeys.insert(keyCode)
        } else {
            downKeys.remove(keyCode)
        }
        return pressed
    }

    mutating func reset() {
        downKeys.removeAll()
    }
}
