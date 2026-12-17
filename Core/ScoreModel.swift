import Foundation

// The data behind the Compose tab. Everything here is plain values so a score can be copied for undo,
// saved as JSON and laid out or played from any thread.

/// Ticks per note value. A quarter note is 480 ticks, so a 64th note is 30.
public enum ScoreTicks {
    public static let quarter = 480
    public static let whole = 1920
    public static let smallest = 30
}

// MARK: - Pitch

/// A written note: a letter and octave (counted as diatonic steps from C0, so middle C is 28) plus its alteration.
public struct NotePitch: Hashable, Codable, Comparable, Sendable {
    public var step: Int
    /// -2 double flat ... 2 double sharp.
    public var alter: Int

    public init(step: Int, alter: Int = 0) {
        self.step = step
        self.alter = alter
    }

    /// `letter` counts from 0 (C) to 6 (B).
    public init(letter: Int, octave: Int, alter: Int = 0) {
        self.init(step: octave * 7 + letter, alter: alter)
    }

    public static let letterNames = ["C", "D", "E", "F", "G", "A", "B"]
    static let semitones = [0, 2, 4, 5, 7, 9, 11]

    public var letter: Int { ((step % 7) + 7) % 7 }
    public var octave: Int { (step - letter) / 7 }
    public var midi: Int { 12 * (octave + 1) + NotePitch.semitones[letter] + alter }

    public var letterName: String { NotePitch.letterNames[letter] }

    public var accidentalText: String {
        switch alter {
        case -2: return "♭♭"
        case -1: return "♭"
        case 1: return "♯"
        case 2: return "♯♯"
        default: return ""
        }
    }

    /// "B♭3"
    public var name: String { letterName + accidentalText + String(octave) }
    /// "B♭" without the octave.
    public var nameWithoutOctave: String { letterName + accidentalText }

    public static func < (lhs: NotePitch, rhs: NotePitch) -> Bool {
        if lhs.midi != rhs.midi { return lhs.midi < rhs.midi }
        return lhs.step < rhs.step
    }

    /// The octave of `letter` that lies closest to `reference`, never more than a fourth away.
    public static func nearest(letter: Int, to reference: NotePitch, alter: Int = 0) -> NotePitch {
        let up = ((letter - reference.letter) % 7 + 7) % 7
        let delta = up <= 3 ? up : up - 7
        return NotePitch(step: reference.step + delta, alter: alter)
    }

    /// How a sounding MIDI note is best written in `key`: scale notes keep their key signature spelling,
    /// anything else takes sharps in sharp keys and flats in flat keys.
    public static func spelled(midi: Int, in key: ScoreKey) -> NotePitch {
        let pitchClass = ((midi % 12) + 12) % 12
        for letter in 0..<7 {
            let alter = key.alter(letter: letter)
            if (semitones[letter] + alter + 120) % 12 == pitchClass {
                return make(midi: midi, letter: letter, alter: alter)
            }
        }
        // letter and alteration for each pitch class, spelled with sharps or with flats
        let sharpTable: [(Int, Int)] = [(0, 0), (0, 1), (1, 0), (1, 1), (2, 0), (3, 0), (3, 1), (4, 0), (4, 1), (5, 0), (5, 1), (6, 0)]
        let flatTable: [(Int, Int)] = [(0, 0), (1, -1), (1, 0), (2, -1), (2, 0), (3, 0), (4, -1), (4, 0), (5, -1), (5, 0), (6, -1), (6, 0)]
        let pair: (Int, Int)
        if key.fifths < 0 {
            pair = flatTable[pitchClass]
        } else if key.fifths >= 2 {
            pair = sharpTable[pitchClass]
        } else if pitchClass == 3 || pitchClass == 10 {
            // Keys with no more than one sharp: flats for E♭ and B♭, sharps for C♯ F♯ G♯.
            pair = flatTable[pitchClass]
        } else {
            pair = sharpTable[pitchClass]
        }
        return make(midi: midi, letter: pair.0, alter: pair.1)
    }

    private static func make(midi: Int, letter: Int, alter: Int) -> NotePitch {
        // midi = 12 * (octave + 1) + semitones + alter
        let octave = Int((Double(midi - semitones[letter] - alter) / 12).rounded()) - 1
        return NotePitch(letter: letter, octave: octave, alter: alter)
    }
}

// MARK: - Clef, key, time

public enum Clef: String, Codable, CaseIterable, Sendable {
    case treble, bass, alto, tenor

    public var title: String {
        switch self {
        case .treble: return "Treble"
        case .bass: return "Bass"
        case .alto: return "Alto"
        case .tenor: return "Tenor"
        }
    }

    /// Diatonic step of the bottom staff line (E4 in treble clef).
    public var bottomStep: Int {
        switch self {
        case .treble: return 30
        case .bass: return 18
        case .alto: return 24
        case .tenor: return 22
        }
    }

    public var middleStep: Int { bottomStep + 4 }

    /// Where the sharps of a key signature go, in the order F C G D A E B.
    var sharpSteps: [Int] {
        switch self {
        case .treble: return [38, 35, 39, 36, 33, 37, 34]
        case .bass: return [24, 21, 25, 22, 19, 23, 20]
        case .alto: return [31, 28, 32, 29, 26, 30, 27]
        case .tenor: return [24, 28, 25, 29, 26, 30, 27]
        }
    }

    /// Where the flats of a key signature go, in the order B E A D G C F.
    var flatSteps: [Int] {
        switch self {
        case .treble: return [34, 37, 33, 36, 32, 35, 31]
        case .bass: return [20, 23, 19, 22, 18, 21, 17]
        case .alto: return [27, 30, 26, 29, 25, 28, 24]
        case .tenor: return [27, 30, 26, 29, 25, 28, 24]
        }
    }

    /// Vertical position of a step in staff spaces below the top line (the top line is 0, the bottom line 4).
    public func y(forStep step: Int) -> Double {
        4.0 - Double(step - bottomStep) * 0.5
    }

    /// The step whose line or space is nearest to `y`.
    public func step(forY y: Double) -> Int {
        bottomStep + Int(((4.0 - y) * 2).rounded())
    }

    /// The pitch most parts of this clef start around, used as the first reference for note entry.
    public var home: NotePitch {
        NotePitch(step: bottomStep + 4)
    }
}

public struct ScoreKey: Hashable, Codable, Sendable {
    /// Sharps (positive) or flats (negative), -7 ... 7.
    public var fifths: Int
    public var minor: Bool

    public init(fifths: Int = 0, minor: Bool = false) {
        self.fifths = max(-7, min(7, fifths))
        self.minor = minor
    }

    static let sharpOrder = [3, 0, 4, 1, 5, 2, 6]
    static let flatOrder = [6, 2, 5, 1, 4, 0, 3]

    /// The alteration the key signature gives to a letter (0 = C ... 6 = B).
    public func alter(letter: Int) -> Int {
        if fifths > 0 { return ScoreKey.sharpOrder.prefix(fifths).contains(letter) ? 1 : 0 }
        if fifths < 0 { return ScoreKey.flatOrder.prefix(-fifths).contains(letter) ? -1 : 0 }
        return 0
    }

    private static let majorTonics = ["C♭", "G♭", "D♭", "A♭", "E♭", "B♭", "F", "C", "G", "D", "A", "E", "B", "F♯", "C♯"]
    private static let minorTonics = ["A♭", "E♭", "B♭", "F", "C", "G", "D", "A", "E", "B", "F♯", "C♯", "G♯", "D♯", "A♯"]

    public var tonic: String {
        let index = max(0, min(14, fifths + 7))
        return minor ? ScoreKey.minorTonics[index] : ScoreKey.majorTonics[index]
    }

    /// "B♭ major"
    public var name: String { tonic + (minor ? " minor" : " major") }

    /// "2 flats"
    public var signatureText: String {
        switch fifths {
        case 0: return "no sharps or flats"
        case 1: return "1 sharp"
        case -1: return "1 flat"
        default: return fifths > 0 ? "\(fifths) sharps" : "\(-fifths) flats"
        }
    }

    /// Major keys from seven flats to seven sharps.
    public static let majors: [ScoreKey] = (-7...7).map { ScoreKey(fifths: $0) }
    public static let minors: [ScoreKey] = (-7...7).map { ScoreKey(fifths: $0, minor: true) }
}

public struct ScoreTime: Hashable, Codable, Sendable {
    public var num: Int
    public var den: Int
    /// Optional beat groups in units of 1/den, such as [3, 2] for 5/8.
    public var grouping: [Int]?

    public init(_ num: Int = 4, _ den: Int = 4, grouping: [Int]? = nil) {
        self.num = max(1, min(32, num))
        self.den = [1, 2, 4, 8, 16].contains(den) ? den : 4
        self.grouping = grouping
    }

    public static let common = ScoreTime(4, 4)

    public static let presets: [ScoreTime] = [
        ScoreTime(2, 4), ScoreTime(3, 4), ScoreTime(4, 4), ScoreTime(5, 4),
        ScoreTime(2, 2), ScoreTime(3, 2),
        ScoreTime(3, 8), ScoreTime(6, 8), ScoreTime(9, 8), ScoreTime(12, 8),
        ScoreTime(5, 8, grouping: [3, 2]), ScoreTime(7, 8, grouping: [2, 2, 3]),
    ]

    public var label: String { "\(num)/\(den)" }

    /// Ticks in one 1/den note.
    public var unit: Int { ScoreTicks.whole / den }
    /// Ticks in a full measure.
    public var capacity: Int { num * unit }

    /// The beats the measure divides into, in ticks. They add up to `capacity`.
    public var groups: [Int] {
        let u = unit
        if let grouping, grouping.reduce(0, +) == num, !grouping.contains(where: { $0 <= 0 }) {
            return grouping.map { $0 * u }
        }
        if den == 8 {
            if num % 3 == 0 { return Array(repeating: 3 * u, count: num / 3) }
            if num == 5 { return [3 * u, 2 * u] }
            if num == 7 { return [2 * u, 2 * u, 3 * u] }
            if num % 2 == 0 { return Array(repeating: 2 * u, count: num / 2) }
            return Array(repeating: 2 * u, count: (num - 3) / 2) + [3 * u]
        }
        if den == 16 {
            var out: [Int] = Array(repeating: 4 * u, count: num / 4)
            if num % 4 != 0 { out.append((num % 4) * u) }
            return out
        }
        return Array(repeating: u, count: num)
    }

    /// The length of the beat a tempo is counted in: a dotted quarter in 6/8, a half note in 2/2.
    public var beatTicks: Int {
        if den == 8 { return num % 3 == 0 && num >= 6 ? 720 : 240 }
        if den == 16 { return num % 3 == 0 && num >= 6 ? 360 : 120 }
        return unit
    }
}

// MARK: - Marks and dynamics

public struct ScoreMarks: OptionSet, Hashable, Codable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let staccato = ScoreMarks(rawValue: 1)
    public static let accent = ScoreMarks(rawValue: 2)
    public static let tenuto = ScoreMarks(rawValue: 4)
    public static let marcato = ScoreMarks(rawValue: 8)
    public static let fermata = ScoreMarks(rawValue: 16)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(rawValue: try container.decode(Int.self))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

public enum ScoreDynamic: Int, Codable, CaseIterable, Sendable {
    case ppp, pp, p, mp, mf, f, ff, fff

    public var name: String {
        switch self {
        case .ppp: return "ppp"
        case .pp: return "pp"
        case .p: return "p"
        case .mp: return "mp"
        case .mf: return "mf"
        case .f: return "f"
        case .ff: return "ff"
        case .fff: return "fff"
        }
    }

    public var velocity: Int {
        switch self {
        case .ppp: return 22
        case .pp: return 34
        case .p: return 48
        case .mp: return 62
        case .mf: return 78
        case .f: return 94
        case .ff: return 110
        case .fff: return 122
        }
    }

    /// The closest dynamic to a MIDI velocity.
    public static func nearest(velocity: Int) -> ScoreDynamic {
        allCases.min { abs($0.velocity - velocity) < abs($1.velocity - velocity) } ?? .mf
    }
}

// MARK: - Durations

public enum ScoreDuration {
    /// Whole note down to 64th, in ticks.
    public static let standard = [1920, 960, 480, 240, 120, 60, 30]

    /// The value and number of dots when `ticks` is a single plain or dotted note.
    public static func valueAndDots(_ ticks: Int) -> (value: Int, dots: Int)? {
        for value in standard {
            if ticks == value { return (value, 0) }
            if value >= 60 && ticks == value * 3 / 2 { return (value, 1) }
            if value >= 120 && ticks == value * 7 / 4 { return (value, 2) }
        }
        return nil
    }

    /// Plain or dotted note values that add up to `ticks`, longest first.
    public static func decompose(_ ticks: Int) -> [Int] {
        var allowed: [Int] = []
        for value in standard {
            if value >= 60 { allowed.append(value * 3 / 2) }
            allowed.append(value)
        }
        allowed = Array(Set(allowed)).sorted(by: >)
        var left = ticks
        var out: [Int] = []
        while left >= ScoreTicks.smallest {
            guard let next = allowed.first(where: { $0 <= left }) else { break }
            out.append(next)
            left -= next
        }
        return out
    }

    public static func name(of value: Int) -> String {
        switch value {
        case 1920: return "Whole"
        case 960: return "Half"
        case 480: return "Quarter"
        case 240: return "Eighth"
        case 120: return "16th"
        case 60: return "32nd"
        case 30: return "64th"
        default: return "Note"
        }
    }

    /// Rest sizes that cover [a, b) of a measure, aligned to its beats. `a` and `b` count from the start of a full bar.
    public static func restFill(from start: Int, to end: Int, time: ScoreTime) -> [Int] {
        let groups = time.groups
        var starts: [Int] = []
        var acc = 0
        for g in groups {
            starts.append(acc)
            acc += g
        }
        var out: [Int] = []
        var a = start
        let singles: Set<Int> = [1920, 960, 720, 480, 240, 120, 60, 30]
        while a < end {
            var best: Int?
            if let j = starts.firstIndex(of: a) {
                var total = 0
                var k = j
                while k < groups.count {
                    total += groups[k]
                    if a + total > end { break }
                    if k == j {
                        if singles.contains(total) { best = total }
                    } else if a % total == 0 && (total == 960 || (total == 1440 && groups[j] == 720)) {
                        best = total
                    }
                    k += 1
                }
            }
            if best == nil {
                var gi = 0
                for (i, s) in starts.enumerated() where s <= a { gi = i }
                let gstart = starts[gi]
                let gend = gstart + groups[gi]
                let room = min(end, gend) - a
                for size in [960, 480, 240, 120, 60, 30] where best == nil {
                    if size <= room && (a - gstart) % size == 0 { best = size }
                }
                if best == nil { best = max(1, min(30, room)) }
            }
            let size = best ?? 30
            out.append(size)
            a += size
        }
        return out
    }
}

// MARK: - Events, measures, parts

public struct ScoreEvent: Hashable, Codable, Sendable {
    public var ticks: Int
    /// Lowest first. Empty means a rest.
    public var pitches: [NotePitch]
    /// Joins this note to the next one when that is a note with the same pitches.
    public var tie: Bool
    public var marks: ScoreMarks
    public var dynamic: ScoreDynamic?

    public init(ticks: Int, pitches: [NotePitch] = [], tie: Bool = false, marks: ScoreMarks = [], dynamic: ScoreDynamic? = nil) {
        self.ticks = ticks
        self.pitches = pitches.sorted()
        self.tie = tie
        self.marks = marks
        self.dynamic = dynamic
    }

    public var isRest: Bool { pitches.isEmpty }

    public static func rest(_ ticks: Int) -> ScoreEvent { ScoreEvent(ticks: ticks) }

    private enum CodingKeys: String, CodingKey { case ticks, pitches, tie, marks, dynamic }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ticks = try c.decode(Int.self, forKey: .ticks)
        pitches = (try c.decodeIfPresent([NotePitch].self, forKey: .pitches) ?? []).sorted()
        tie = try c.decodeIfPresent(Bool.self, forKey: .tie) ?? false
        marks = try c.decodeIfPresent(ScoreMarks.self, forKey: .marks) ?? []
        dynamic = try c.decodeIfPresent(ScoreDynamic.self, forKey: .dynamic)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(ticks, forKey: .ticks)
        if !pitches.isEmpty { try c.encode(pitches, forKey: .pitches) }
        if tie { try c.encode(true, forKey: .tie) }
        if !marks.isEmpty { try c.encode(marks, forKey: .marks) }
        try c.encodeIfPresent(dynamic, forKey: .dynamic)
    }
}

public struct ScoreMeasure: Hashable, Codable, Sendable {
    public var events: [ScoreEvent]

    public init(events: [ScoreEvent]) {
        self.events = events
    }
}

/// What a part sounds like.
public enum ScoreSound: String, Codable, CaseIterable, Sendable {
    case piano, organ, flute, clarinet, trumpet, marimba

    public var title: String {
        switch self {
        case .piano: return "Piano"
        case .organ: return "Organ"
        case .flute: return "Flute"
        case .clarinet: return "Clarinet"
        case .trumpet: return "Trumpet"
        case .marimba: return "Marimba"
        }
    }
}

public struct ScorePart: Hashable, Codable, Sendable {
    public var name: String
    /// An `Instrument` id. The notes are written pitch, so a B♭ clarinet part sounds a tone lower than written.
    public var instrument: String
    public var clef: Clef
    public var sound: ScoreSound
    public var volume: Double
    public var muted: Bool
    public var measures: [ScoreMeasure]

    public init(name: String = "Melody", instrument: String = "concert", clef: Clef = .treble, sound: ScoreSound = .piano,
                volume: Double = 0.8, muted: Bool = false, measures: [ScoreMeasure] = []) {
        self.name = name
        self.instrument = instrument
        self.clef = clef
        self.sound = sound
        self.volume = volume
        self.muted = muted
        self.measures = measures
    }

    /// Semitones to subtract from a written note to get the pitch that sounds.
    public var transposition: Int { Instrument.with(id: instrument).writtenOffset }
}

// MARK: - Score

public struct Score: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var composer: String
    public var key: ScoreKey
    public var time: ScoreTime
    /// Beats per minute, counting `time.beatTicks`.
    public var tempo: Double
    /// Length in ticks of a short first measure, or 0 when the music starts on the first beat.
    public var pickup: Int
    public var parts: [ScorePart]
    public var created: Date
    public var modified: Date
    public var version: Int

    public init(id: UUID = UUID(), title: String = "Untitled", composer: String = "", key: ScoreKey = ScoreKey(),
                time: ScoreTime = .common, tempo: Double = 100, pickup: Int = 0, parts: [ScorePart] = [],
                created: Date = Date(), modified: Date = Date(), version: Int = 1) {
        self.id = id
        self.title = title
        self.composer = composer
        self.key = key
        self.time = time
        self.tempo = tempo
        self.pickup = pickup
        self.parts = parts
        self.created = created
        self.modified = modified
        self.version = version
    }

    public static let tempoRange: ClosedRange<Double> = 30...240

    /// A new score with one part and `measures` empty measures.
    public static func blank(title: String = "Untitled", key: ScoreKey = ScoreKey(), time: ScoreTime = .common, tempo: Double = 100,
                             clef: Clef = .treble, measures: Int = 4, pickup: Int = 0) -> Score {
        var score = Score(title: title, key: key, time: time, tempo: tempo, pickup: pickup,
                          parts: [ScorePart(name: "Melody", clef: clef)])
        score.addMeasures(max(1, measures))
        return score
    }
}
