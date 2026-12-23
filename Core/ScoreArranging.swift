import Foundation

// Writing for transposing instruments: which signature each part reads, and moving music from one
// instrument to another.

extension ScoreKey {
    /// The signature read by an instrument whose notes are written `semitones` above concert pitch,
    /// when the concert key is this one.
    public func written(above semitones: Int) -> ScoreKey { moved(by: semitones) }

    /// The concert key, when this is the signature an instrument reads `semitones` above it.
    public func concert(below semitones: Int) -> ScoreKey { moved(by: -semitones) }

    private func moved(by semitones: Int) -> ScoreKey {
        // A semitone up is seven steps round the circle of fifths.
        var steps = ((semitones * 7) % 12 + 12) % 12
        if steps > 6 { steps -= 12 }
        guard steps != 0 else { return self }
        var result = fifths + steps
        // Past six sharps or flats the same key reads more easily spelled the other way.
        while result > 6 { result -= 12 }
        while result < -6 { result += 12 }
        return ScoreKey(fifths: result, minor: minor)
    }
}

extension Score {
    /// The key signature a part reads. `key` is the concert key, so a transposing instrument sees another.
    public func writtenKey(of part: Int) -> ScoreKey {
        guard parts.indices.contains(part) else { return key }
        return key.written(above: parts[part].transposition)
    }

    /// `events` with every note moved by `semitones` and spelled for `key`.
    public static func moved(_ events: [ScoreEvent], by semitones: Int, in key: ScoreKey) -> [ScoreEvent] {
        guard semitones != 0 else { return events }
        return events.map { event in
            var copy = event
            copy.pitches = event.pitches.map { pitch in
                // Whole octaves keep their spelling.
                semitones % 12 == 0
                    ? NotePitch(step: pitch.step + 7 * (semitones / 12), alter: pitch.alter)
                    : NotePitch.spelled(midi: pitch.midi + semitones, in: key)
            }.sorted()
            return copy
        }
    }

    /// How many octaves to move `pitches` so that as few as possible need more than two ledger lines.
    static func octaveShift(_ pitches: [NotePitch], for clef: Clef) -> Int {
        let low = clef.bottomStep - 4
        let high = clef.bottomStep + 12
        func cost(_ octaves: Int) -> Int {
            pitches.reduce(0) { total, pitch in
                let step = pitch.step + 7 * octaves
                return total + max(0, low - step) + max(0, step - high)
            }
        }
        var best = 0
        var lowest = cost(0)
        for distance in 1...5 {
            for octaves in [-distance, distance] {
                let here = cost(octaves)
                if here < lowest {
                    best = octaves
                    lowest = here
                }
            }
        }
        return best
    }

    /// Moves every note of a part by `semitones`, then by whole octaves to suit its clef.
    private mutating func rewrite(part index: Int, by semitones: Int) {
        let written = writtenKey(of: index)
        for m in parts[index].measures.indices {
            parts[index].measures[m].events = Score.moved(parts[index].measures[m].events, by: semitones, in: written)
        }
        let pitches = parts[index].measures.flatMap { $0.events.flatMap(\.pitches) }
        let octaves = Score.octaveShift(pitches, for: parts[index].clef)
        if octaves != 0 {
            for m in parts[index].measures.indices {
                parts[index].measures[m].events = Score.moved(parts[index].measures[m].events, by: 12 * octaves, in: written)
            }
        }
        cleanTies(part: index)
    }

    /// Gives a part a different instrument. With `keepingSound` the notes are rewritten so the part sounds
    /// as it did, an octave away if that puts them on the staff. Otherwise they stay where they are written.
    public mutating func changeInstrument(part index: Int, to instrument: String, clef: Clef, keepingSound: Bool) {
        guard parts.indices.contains(index) else { return }
        let shown = writtenKey(of: index)
        let semitones = Instrument.with(id: instrument).writtenOffset - parts[index].transposition
        parts[index].instrument = instrument
        parts[index].clef = clef
        if keepingSound {
            rewrite(part: index, by: semitones)
        } else if parts.count == 1 {
            // On its own the part keeps its signature, and it's the concert key that changes.
            key = shown.concert(below: parts[index].transposition)
        }
    }

    /// Adds a part that plays what `source` plays, written out for another instrument.
    public mutating func addPart(copying source: Int, for instrument: String, name: String, clef: Clef, sound: ScoreSound) {
        guard parts.indices.contains(source) else { return }
        var part = parts[source]
        let semitones = Instrument.with(id: instrument).writtenOffset - part.transposition
        part.name = name
        part.instrument = instrument
        part.clef = clef
        part.sound = sound
        part.muted = false
        parts.append(part)
        rewrite(part: parts.count - 1, by: semitones)
    }
}
