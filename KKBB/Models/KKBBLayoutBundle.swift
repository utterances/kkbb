import Foundation

public struct KKBBLayoutBundle: Codable {
    public var version: Int
    public var name: String?
    public var createdAt: Date?
    public var mode: KeyboardMode?
    public var pianoRowMode: PianoRowMode?
    public var pianoViewMode: PianoViewMode?
    public var drumPads: [String: DrumPadConfig]?
    public var computerKeyboardKeys: [String: DrumPadConfig]?
    public var computerKeyboardType: ComputerKeyboardType?
    public var computerKeyboardLayer: ComputerKeyboardLayer?
    public var chromaticSystem: ChromaticSystem?
    public var keyboardRange: KeyboardRange?
    public var chromaticTranspose: Int?
    public var chromaticPosition: Int?

    public init(
        version: Int = 1,
        name: String? = nil,
        createdAt: Date? = Date(),
        mode: KeyboardMode? = nil,
        pianoRowMode: PianoRowMode? = nil,
        pianoViewMode: PianoViewMode? = nil,
        drumPads: [String: DrumPadConfig]? = nil,
        computerKeyboardKeys: [String: DrumPadConfig]? = nil,
        computerKeyboardType: ComputerKeyboardType? = nil,
        computerKeyboardLayer: ComputerKeyboardLayer? = nil,
        chromaticSystem: ChromaticSystem? = nil,
        keyboardRange: KeyboardRange? = nil,
        chromaticTranspose: Int? = nil,
        chromaticPosition: Int? = nil
    ) {
        self.version = version
        self.name = name
        self.createdAt = createdAt
        self.mode = mode
        self.pianoRowMode = pianoRowMode
        self.pianoViewMode = pianoViewMode
        self.drumPads = drumPads
        self.computerKeyboardKeys = computerKeyboardKeys
        self.computerKeyboardType = computerKeyboardType
        self.computerKeyboardLayer = computerKeyboardLayer
        self.chromaticSystem = chromaticSystem
        self.keyboardRange = keyboardRange
        self.chromaticTranspose = chromaticTranspose
        self.chromaticPosition = chromaticPosition
    }

    enum CodingKeys: String, CodingKey {
        case version, name, createdAt, mode, pianoRowMode, pianoViewMode, drumPads
        case computerKeyboardKeys, computerKeyboardType, computerKeyboardLayer
        case chromaticSystem, keyboardRange, chromaticTranspose, chromaticPosition
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(Int.self, forKey: .version)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        mode = try container.decodeIfPresent(KeyboardMode.self, forKey: .mode)
        pianoRowMode = try container.decodeIfPresent(PianoRowMode.self, forKey: .pianoRowMode)
        pianoViewMode = try container.decodeIfPresent(PianoViewMode.self, forKey: .pianoViewMode)
        drumPads = try container.decodeIfPresent([String: DrumPadConfig].self, forKey: .drumPads)
        computerKeyboardKeys = try container.decodeIfPresent([String: DrumPadConfig].self, forKey: .computerKeyboardKeys)
        computerKeyboardType = try container.decodeIfPresent(ComputerKeyboardType.self, forKey: .computerKeyboardType)
        computerKeyboardLayer = try container.decodeIfPresent(ComputerKeyboardLayer.self, forKey: .computerKeyboardLayer)
        chromaticSystem = try container.decodeIfPresent(ChromaticSystem.self, forKey: .chromaticSystem)
        keyboardRange = try container.decodeIfPresent(KeyboardRange.self, forKey: .keyboardRange)
        chromaticTranspose = try container.decodeIfPresent(Int.self, forKey: .chromaticTranspose)
        chromaticPosition = try container.decodeIfPresent(Int.self, forKey: .chromaticPosition)
    }

    public static func decode(from data: Data) throws -> KKBBLayoutBundle {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var layout = try decoder.decode(KKBBLayoutBundle.self, from: data)
        if layout.pianoRowMode == nil,
           let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let rawMode = object["mode"] as? String,
           rawMode == "Piano: 2 row" || rawMode == "2-Octave" {
            layout.pianoRowMode = .two
        }
        return layout
    }

    public func encode() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }
}
