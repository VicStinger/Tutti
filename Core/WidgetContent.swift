import Foundation

/// One of the notes a band tunes to, in concert pitch.
public struct TuningNote: Equatable, Sendable {
    public let pitchClass: Int
    public let octave: Int

    public init(pitchClass: Int, octave: Int) {
        self.pitchClass = pitchClass
        self.octave = octave
    }

    /// The same three notes as the tuning buttons on the drone screen.
    public static let bFlat = TuningNote(pitchClass: 10, octave: 3)
    public static let f = TuningNote(pitchClass: 5, octave: 3)
    public static let a = TuningNote(pitchClass: 9, octave: 4)
    public static let band: [TuningNote] = [bFlat, f, a]

    public var midi: Int { (octave + 1) * 12 + pitchClass }

    /// What the band sounds: "B♭".
    public var concertName: String { NoteName(midi: midi).name }

    /// What a player of `instrument` reads and fingers to sound it.
    public func writtenName(for instrument: Instrument) -> String {
        NoteName(midi: instrument.writtenMidi(forConcert: midi)).name
    }

    /// Opens the app with this note droning.
    public var link: DeepLink { .drone(pitchClass: pitchClass, octave: octave) }
}

/// One tempo on the metronome widget: "96", or "80>120" for a speed builder.
public struct TempoPreset: Equatable, Sendable {
    public let bpm: Double
    /// Set for a speed builder, which climbs from `bpm` towards here.
    public let goal: Double?

    public init(bpm: Double, goal: Double? = nil) {
        self.bpm = Tempo.clamp(bpm)
        if let goal, Tempo.clamp(goal) != Tempo.clamp(bpm) {
            self.goal = Tempo.clamp(goal)
        } else {
            self.goal = nil
        }
    }

    public static let standard: [TempoPreset] = [72, 96, 120, 144].map { TempoPreset(bpm: $0) }

    public var isSpeedBuilder: Bool { goal != nil }

    /// "96", or "80→120".
    public var title: String {
        if let goal { return "\(Int(bpm))→\(Int(goal))" }
        return String(Int(bpm))
    }

    /// Opens the metronome at this tempo and starts it. A speed builder climbs
    /// four beats per minute every four bars.
    public func link(meterID: String?) -> DeepLink {
        var ramp: TempoRamp?
        if let goal { ramp = TempoRamp(goal: goal, step: 4, every: 4) }
        return .metronome(bpm: bpm, meterID: meterID, ramp: ramp)
    }

    /// Reads what someone typed into the widget: "72 96 120", "72, 80>120, 144".
    /// Anything that is not a tempo from 30 to 260 is skipped.
    public static func parse(_ text: String, limit: Int = 6) -> [TempoPreset] {
        let separators: Set<Character> = [" ", ",", ";", "\n", "\t"]
        let dashes: Set<Character> = [">", "→", "-", "–", "—"]
        let tokens = text.split(whereSeparator: { separators.contains($0) })
        var found: [TempoPreset] = []
        for token in tokens {
            let pieces = token.split(whereSeparator: { dashes.contains($0) })
            let numbers = pieces.compactMap { Double($0) }
            guard numbers.count == pieces.count, !numbers.isEmpty, numbers.count <= 2 else { continue }
            guard numbers.allSatisfy({ $0.isFinite && Tempo.range.contains($0) }) else { continue }
            found.append(TempoPreset(bpm: numbers[0], goal: numbers.count == 2 ? numbers[1] : nil))
            if found.count == limit { break }
        }
        return found
    }
}

extension Meter {
    /// "4/4", or "7/8 2+2+3" for the mixed ones.
    public var title: String {
        if let grouping { return "\(top)/\(bottom) \(grouping)" }
        return "\(top)/\(bottom)"
    }
}
