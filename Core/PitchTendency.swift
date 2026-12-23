import Foundation

/// How sharp or flat each note has tended to be: a band player's tendency chart, filled in by the tuner.
public struct TendencyLog: Codable, Equatable, Sendable {
    public struct Note: Codable, Equatable, Sendable {
        public var seconds: Double
        /// Cents multiplied by the seconds they were held, added up.
        public var centSeconds: Double
    }

    public struct Entry: Equatable, Sendable {
        /// Concert MIDI number.
        public let midi: Int
        /// The average distance from the note. Negative is flat.
        public let cents: Double
        public let seconds: Double
    }

    /// Past this much of one note, older playing fades as new playing comes in.
    public static let memory = 60.0

    /// By concert MIDI number.
    public private(set) var notes: [Int: Note] = [:]

    public init() {}

    public mutating func add(midi: Int, cents: Double, seconds: Double) {
        guard seconds > 0, seconds.isFinite, cents.isFinite, abs(cents) <= 65 else { return }
        var note = notes[midi] ?? Note(seconds: 0, centSeconds: 0)
        note.seconds += seconds
        note.centSeconds += cents * seconds
        if note.seconds > Self.memory {
            note.centSeconds *= Self.memory / note.seconds
            note.seconds = Self.memory
        }
        notes[midi] = note
    }

    /// The notes held long enough to say something about, lowest first.
    public func entries(atLeast seconds: Double = 1) -> [Entry] {
        notes.filter { $0.value.seconds >= seconds && $0.value.seconds > 0 }
            .sorted { $0.key < $1.key }
            .map { Entry(midi: $0.key, cents: $0.value.centSeconds / $0.value.seconds, seconds: $0.value.seconds) }
    }

    /// The average over those notes, a long-held note counting for more. Nil with nothing to go on.
    public func average(atLeast seconds: Double = 1) -> Double? {
        let counted = entries(atLeast: seconds)
        let total = counted.reduce(0) { $0 + $1.seconds }
        guard total > 0 else { return nil }
        return counted.reduce(0) { $0 + $1.cents * $1.seconds } / total
    }
}

/// Picks out the readings worth logging: a note has to be held a moment before it counts,
/// which leaves out attacks, slides and notes in passing.
public struct SteadyNote: Sendable {
    /// Seconds a note must have been sounding.
    public static let settle = 0.35

    private var midi: Int?
    private var began = 0.0
    private var last = 0.0

    public init() {}

    /// Takes a reading heard at `time`, in seconds from any fixed moment, and says
    /// how many seconds of playing it stands for: none until the note has settled.
    public mutating func hear(_ note: Int?, at time: Double) -> Double {
        guard let note else {
            midi = nil
            return 0
        }
        let gap = time - last
        last = time
        guard note == midi, abs(gap) < 0.25 else {
            midi = note
            began = time
            return 0
        }
        return time - began >= Self.settle ? max(0, min(gap, 0.1)) : 0
    }
}
