import Foundation

/// A concert band instrument and how its written part relates to concert pitch.
public struct Instrument: Identifiable, Hashable, Sendable {
    public enum Family: String, CaseIterable, Sendable {
        case reference = "Reference"
        case woodwind = "Woodwinds"
        case brass = "Brass"
        case percussion = "Percussion"
    }

    public let id: String
    public let name: String
    /// The key the instrument is pitched in: "C", "B♭", "E♭" or "F".
    public let key: String
    public let family: Family
    /// Semitones to add to a sounding (concert) pitch to get the written pitch.
    public let writtenOffset: Int

    public init(id: String, name: String, key: String, family: Family, writtenOffset: Int) {
        self.id = id
        self.name = name
        self.key = key
        self.family = family
        self.writtenOffset = writtenOffset
    }

    public var isTransposing: Bool { writtenOffset != 0 }

    public func writtenMidi(forConcert midi: Int) -> Int { midi + writtenOffset }

    /// What to do with the instrument when the note is flat.
    public var flatAdvice: String { family == .percussion ? "Bring the pitch up" : "Push in" }
    /// What to do with the instrument when the note is sharp.
    public var sharpAdvice: String { family == .percussion ? "Bring the pitch down" : "Pull out" }

    public static let concert = Instrument(id: "concert", name: "Concert pitch", key: "C", family: .reference, writtenOffset: 0)

    public static let all: [Instrument] = [
        concert,
        Instrument(id: "piccolo", name: "Piccolo", key: "C", family: .woodwind, writtenOffset: -12),
        Instrument(id: "flute", name: "Flute", key: "C", family: .woodwind, writtenOffset: 0),
        Instrument(id: "oboe", name: "Oboe", key: "C", family: .woodwind, writtenOffset: 0),
        Instrument(id: "english-horn", name: "English horn", key: "F", family: .woodwind, writtenOffset: 7),
        Instrument(id: "bassoon", name: "Bassoon", key: "C", family: .woodwind, writtenOffset: 0),
        Instrument(id: "eb-clarinet", name: "E♭ clarinet", key: "E♭", family: .woodwind, writtenOffset: -3),
        Instrument(id: "bb-clarinet", name: "B♭ clarinet", key: "B♭", family: .woodwind, writtenOffset: 2),
        Instrument(id: "alto-clarinet", name: "Alto clarinet", key: "E♭", family: .woodwind, writtenOffset: 9),
        Instrument(id: "bass-clarinet", name: "Bass clarinet", key: "B♭", family: .woodwind, writtenOffset: 14),
        Instrument(id: "alto-sax", name: "Alto sax", key: "E♭", family: .woodwind, writtenOffset: 9),
        Instrument(id: "tenor-sax", name: "Tenor sax", key: "B♭", family: .woodwind, writtenOffset: 14),
        Instrument(id: "bari-sax", name: "Bari sax", key: "E♭", family: .woodwind, writtenOffset: 21),
        Instrument(id: "trumpet", name: "Trumpet", key: "B♭", family: .brass, writtenOffset: 2),
        Instrument(id: "horn", name: "Horn", key: "F", family: .brass, writtenOffset: 7),
        Instrument(id: "trombone", name: "Trombone", key: "C", family: .brass, writtenOffset: 0),
        Instrument(id: "euphonium", name: "Euphonium (bass clef)", key: "C", family: .brass, writtenOffset: 0),
        Instrument(id: "baritone-tc", name: "Baritone (treble clef)", key: "B♭", family: .brass, writtenOffset: 14),
        Instrument(id: "tuba", name: "Tuba", key: "C", family: .brass, writtenOffset: 0),
        Instrument(id: "timpani", name: "Timpani and mallets", key: "C", family: .percussion, writtenOffset: 0),
    ]

    public static func with(id: String) -> Instrument {
        all.first { $0.id == id } ?? concert
    }
}
