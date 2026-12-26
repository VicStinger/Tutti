import Foundation

/// Standard MIDI Files, so a score can be opened in any notation or music app.
public enum ScoreMIDI {
    private static func variableLength(_ value: Int) -> [UInt8] {
        var v = max(0, value)
        var bytes: [UInt8] = [UInt8(v & 0x7F)]
        v >>= 7
        while v > 0 {
            bytes.append(UInt8(v & 0x7F) | 0x80)
            v >>= 7
        }
        return bytes.reversed()
    }

    private static func bigEndian(_ value: Int, bytes: Int) -> [UInt8] {
        (0..<bytes).map { UInt8((value >> (8 * (bytes - 1 - $0))) & 0xFF) }
    }

    private static func track(_ events: [(tick: Int, order: Int, bytes: [UInt8])]) -> [UInt8] {
        let sorted = events.sorted { a, b in
            if a.tick != b.tick { return a.tick < b.tick }
            return a.order < b.order
        }
        var body: [UInt8] = []
        var last = 0
        for event in sorted {
            body += variableLength(event.tick - last)
            body += event.bytes
            last = event.tick
        }
        body += variableLength(0) + [0xFF, 0x2F, 0x00]
        return Array("MTrk".utf8) + bigEndian(body.count, bytes: 4) + body
    }

    private static func text(_ type: UInt8, _ string: String) -> [UInt8] {
        let data = Array(string.utf8.prefix(120))
        return [0xFF, type] + variableLength(data.count) + data
    }

    private static func program(for sound: ScoreSound) -> UInt8 {
        switch sound {
        case .piano: return 0
        case .organ: return 19
        case .flute: return 73
        case .clarinet: return 71
        case .trumpet: return 56
        case .marimba: return 12
        }
    }

    public static func data(for score: Score) -> Data {
        var tracks: [[UInt8]] = []

        let quarterBeats = score.tempo * Double(score.time.beatTicks) / 480.0
        let microseconds = Int((60_000_000.0 / max(1, quarterBeats)).rounded())
        var conductor: [(tick: Int, order: Int, bytes: [UInt8])] = []
        conductor.append((0, 0, text(0x03, score.title)))
        conductor.append((0, 1, [0xFF, 0x51, 0x03] + bigEndian(microseconds, bytes: 3)))
        var denominatorPower: UInt8 = 0
        var d = score.time.den
        while d > 1 {
            d /= 2
            denominatorPower += 1
        }
        conductor.append((0, 2, [0xFF, 0x58, 0x04, UInt8(score.time.num & 0x7F), denominatorPower, 24, 8]))
        conductor.append((0, 3, [0xFF, 0x59, 0x02, UInt8(bitPattern: Int8(score.key.fifths)), score.key.minor ? 1 : 0]))
        if !score.composer.isEmpty { conductor.append((0, 4, text(0x02, "Composed by " + score.composer))) }
        tracks.append(track(conductor))

        let notes = score.soundingNotes()
        for (index, part) in score.parts.enumerated() {
            let channel = UInt8(min(15, index < 9 ? index : index + 1))
            var events: [(tick: Int, order: Int, bytes: [UInt8])] = []
            events.append((0, 0, text(0x03, part.name)))
            events.append((0, 1, [0xC0 | channel, program(for: part.sound)]))
            let volume = UInt8(max(0, min(127, Int((part.volume * 127).rounded()))))
            events.append((0, 2, [0xB0 | channel, 7, volume]))
            for note in notes where note.part == index {
                let length = max(1, Int((Double(note.ticks) * note.lengthFactor).rounded()))
                let pitch = UInt8(max(0, min(127, note.midi)))
                events.append((note.start, 5, [0x90 | channel, pitch, UInt8(note.velocity)]))
                events.append((note.start + length, 4, [0x80 | channel, pitch, 0]))
            }
            tracks.append(track(events))
        }

        var file: [UInt8] = Array("MThd".utf8) + bigEndian(6, bytes: 4) + bigEndian(1, bytes: 2)
        file += bigEndian(tracks.count, bytes: 2) + bigEndian(480, bytes: 2)
        for t in tracks { file += t }
        return Data(file)
    }
}

/// Saving and opening scores as JSON.
public enum ScoreFile {
    /// A title as a file can be called on any computer: flats and sharps spelled out, other symbols left out.
    public static func safeName(_ title: String) -> String {
        let spelled = title.replacingOccurrences(of: "♭", with: "b").replacingOccurrences(of: "♯", with: " sharp")
        let kept = spelled.filter { $0.isLetter || $0.isNumber || " ._-".contains($0) }
        var words = kept.split(separator: " ").joined(separator: " ")
        // File names have a limit, and a part's name may be added to this one.
        while words.utf8.count > 100 { words.removeLast() }
        // A leading full stop would hide the file.
        let name = words.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        return name.isEmpty ? "Score" : name
    }

    public static func encode(_ score: Score) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(score)
    }

    public static func decode(_ data: Data) throws -> Score {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var score = try decoder.decode(Score.self, from: data)
        ScoreFile.repair(&score)
        return score
    }

    /// Makes sure every part has the same number of measures, and that each one adds up, whatever was in the file.
    static func repair(_ score: inout Score) {
        if score.parts.isEmpty { score.parts = [ScorePart()] }
        if score.version < 2 {
            // Version 1 wrote one signature on every part. Keep the first part looking as it did.
            score.key = score.key.concert(below: score.parts[0].transposition)
            score.version = 2
        }
        score.tempo = max(Score.tempoRange.lowerBound, min(Score.tempoRange.upperBound, score.tempo))
        if score.pickup < 0 || score.pickup >= score.time.capacity { score.pickup = 0 }
        let count = max(1, score.parts.map { $0.measures.count }.max() ?? 1)
        for p in score.parts.indices {
            while score.parts[p].measures.count < count {
                let index = score.parts[p].measures.count
                score.parts[p].measures.append(score.emptyMeasure(index))
            }
            for m in 0..<count {
                let capacity = score.capacity(ofMeasure: m)
                let events = score.parts[p].measures[m].events.filter { $0.ticks > 0 }
                let total = events.reduce(0) { $0 + $1.ticks }
                if total != capacity || events.isEmpty {
                    score.parts[p].measures[m] = score.emptyMeasure(m)
                } else {
                    score.parts[p].measures[m] = ScoreMeasure(events: events)
                }
            }
            score.cleanTies(part: p)
        }
        score.normalizeSpans()
    }
}
