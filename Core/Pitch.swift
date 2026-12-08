import Foundation

/// Conversions between frequency, MIDI note numbers and cents.
public enum Pitch {
    public static func midi(forFrequency frequency: Double, a4: Double = 440) -> Double {
        69 + 12 * log2(frequency / a4)
    }

    public static func frequency(forMidi midi: Double, a4: Double = 440) -> Double {
        a4 * pow(2, (midi - 69) / 12)
    }

    public static func cents(from reference: Double, to frequency: Double) -> Double {
        1200 * log2(frequency / reference)
    }
}

/// How to name the five black keys.
public enum Spelling: String, CaseIterable, Codable, Sendable {
    /// The mix band parts use most: C♯ E♭ F♯ A♭ B♭.
    case band
    case flats
    case sharps
}

public enum Accidental: Sendable {
    case natural
    case flat
    case sharp

    public var symbol: String {
        switch self {
        case .natural: return ""
        case .flat: return "♭"
        case .sharp: return "♯"
        }
    }
}

public struct NoteName: Equatable, Sendable {
    public let letter: String
    public let accidental: Accidental
    /// Scientific pitch notation: middle C is C4.
    public let octave: Int

    public init(midi: Int, spelling: Spelling = .band) {
        let pitchClass = ((midi % 12) + 12) % 12
        let naturals = ["C", "", "D", "", "E", "F", "", "G", "", "A", "", "B"]
        if naturals[pitchClass].isEmpty {
            let useSharp: Bool
            switch spelling {
            case .sharps: useSharp = true
            case .flats: useSharp = false
            case .band: useSharp = pitchClass == 1 || pitchClass == 6
            }
            letter = useSharp ? naturals[pitchClass - 1] : naturals[pitchClass + 1]
            accidental = useSharp ? .sharp : .flat
        } else {
            letter = naturals[pitchClass]
            accidental = .natural
        }
        octave = Int((Double(midi) / 12).rounded(.down)) - 1
    }

    /// "B♭"
    public var name: String { letter + accidental.symbol }
    /// "B♭3"
    public var text: String { name + String(octave) }
}
