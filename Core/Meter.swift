import Foundation

/// The note value that the tempo number counts.
public enum BeatUnit: String, Sendable {
    case eighth
    case quarter
    case dottedQuarter
    case half
}

public enum Accent: Int, Sendable, CaseIterable {
    case mute
    case normal
    case medium
    case strong

    /// What tapping a beat does.
    public var next: Accent {
        switch self {
        case .normal: return .strong
        case .medium: return .strong
        case .strong: return .mute
        case .mute: return .normal
        }
    }
}

/// A time signature, described by the beats a conductor would show.
public struct Meter: Identifiable, Hashable, Sendable {
    public enum Kind: String, CaseIterable, Sendable {
        case simple = "Simple"
        case compound = "Compound"
        case mixed = "Mixed"
    }

    public let id: String
    public let top: Int
    public let bottom: Int
    public let kind: Kind
    public let unit: BeatUnit
    /// Length of each conducted beat, measured in `unit`.
    public let beats: [Double]
    /// "2+2+3" and friends.
    public let grouping: String?
    /// Beats that get a medium accent by default.
    public let secondary: Set<Int>

    public var beatCount: Int { beats.count }

    /// Clicks-per-unit options that make musical sense in this meter.
    public var divisionChoices: [Int] {
        if unit == .dottedQuarter { return [1, 3, 6] }
        if beats.contains(where: { $0 != 1 }) { return [1, 2, 4] }
        return [1, 2, 3, 4]
    }

    /// Number of clicks inside one beat.
    public func clicks(inBeat index: Int, divisions: Int) -> Int {
        guard divisions > 1, beats.indices.contains(index) else { return 1 }
        return max(1, Int((Double(divisions) * beats[index]).rounded()))
    }

    public var defaultAccents: [Accent] {
        (0..<beatCount).map { index in
            if index == 0 { return .strong }
            return secondary.contains(index) ? .medium : .normal
        }
    }

    private init(_ id: String, _ top: Int, _ bottom: Int, _ kind: Kind, _ unit: BeatUnit,
                 _ beats: [Double], grouping: String? = nil, secondary: Set<Int> = []) {
        self.id = id
        self.top = top
        self.bottom = bottom
        self.kind = kind
        self.unit = unit
        self.beats = beats
        self.grouping = grouping
        self.secondary = secondary
    }

    public static let common = Meter("4/4", 4, 4, .simple, .quarter, [1, 1, 1, 1])

    public static let all: [Meter] = [
        Meter("2/4", 2, 4, .simple, .quarter, [1, 1]),
        Meter("3/4", 3, 4, .simple, .quarter, [1, 1, 1]),
        common,
        Meter("2/2", 2, 2, .simple, .half, [1, 1]),
        Meter("3/8", 3, 8, .simple, .eighth, [1, 1, 1]),
        Meter("6/8", 6, 8, .compound, .dottedQuarter, [1, 1]),
        Meter("9/8", 9, 8, .compound, .dottedQuarter, [1, 1, 1]),
        Meter("12/8", 12, 8, .compound, .dottedQuarter, [1, 1, 1, 1]),
        Meter("5/4 3+2", 5, 4, .mixed, .quarter, [1, 1, 1, 1, 1], grouping: "3+2", secondary: [3]),
        Meter("5/4 2+3", 5, 4, .mixed, .quarter, [1, 1, 1, 1, 1], grouping: "2+3", secondary: [2]),
        Meter("5/8 2+3", 5, 8, .mixed, .quarter, [1, 1.5], grouping: "2+3"),
        Meter("5/8 3+2", 5, 8, .mixed, .quarter, [1.5, 1], grouping: "3+2"),
        Meter("7/8 2+2+3", 7, 8, .mixed, .quarter, [1, 1, 1.5], grouping: "2+2+3"),
        Meter("7/8 3+2+2", 7, 8, .mixed, .quarter, [1.5, 1, 1], grouping: "3+2+2"),
        Meter("7/8 2+3+2", 7, 8, .mixed, .quarter, [1, 1.5, 1], grouping: "2+3+2"),
    ]

    public static func with(id: String) -> Meter {
        all.first { $0.id == id } ?? common
    }
}
