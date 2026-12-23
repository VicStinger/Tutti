import Foundation

/// A compact way to write music down: "E4:q E4 F4 G4 | G4:h r:q C4+E4+G4:q".
/// A note is a letter, any ♯ (#) or ♭ (b), and an octave. `+` joins a chord and `r` is a rest. After a colon come
/// the value (w h q e s t x for whole to 64th), then dots, or a 3 for a triplet (e3 is an eighth-note triplet). A
/// value stays until another is given. `~` ties to the next note and `@mf` sets the dynamic of the next note. Marks
/// follow the note: `'` staccato, `"` staccatissimo, `^` accent, `-` tenuto, `*` trill, `,` breath mark, `<` and `>`
/// begin a crescendo or a diminuendo, `/` ends it, and `(` and `)` begin and end a slur.
public enum ScoreNotation {
    public static func events(_ text: String) -> [ScoreEvent] {
        var out: [ScoreEvent] = []
        var duration = 480
        var pendingDynamic: ScoreDynamic?
        let cleaned = text.replacingOccurrences(of: "|", with: " ").replacingOccurrences(of: "\n", with: " ")
        for raw in cleaned.split(separator: " ") {
            var token = String(raw)
            if token.hasPrefix("@") {
                let name = String(token.dropFirst())
                pendingDynamic = ScoreDynamic.allCases.first { $0.name == name }
                continue
            }
            var tie = false
            if token.hasSuffix("~") {
                tie = true
                token.removeLast()
            }
            var marks: ScoreMarks = []
            while let last = token.last, "'\"^-*,<>/()".contains(last) {
                switch last {
                case "'": marks.insert(.staccato)
                case "\"": marks.insert(.staccatissimo)
                case "^": marks.insert(.accent)
                case "*": marks.insert(.trill)
                case ",": marks.insert(.breath)
                case "<": marks.insert(.crescendo)
                case ">": marks.insert(.diminuendo)
                case "/": marks.insert(.hairpinEnd)
                case "(": marks.insert(.slurStart)
                case ")": marks.insert(.slurEnd)
                default: marks.insert(.tenuto)
                }
                token.removeLast()
            }
            var pitchText = token
            if let colon = token.firstIndex(of: ":") {
                pitchText = String(token[token.startIndex..<colon])
                duration = ticks(String(token[token.index(after: colon)...]), fallback: duration)
            }
            var pitches: [NotePitch] = []
            if pitchText.lowercased() != "r" {
                for part in pitchText.split(separator: "+") {
                    if let pitch = pitch(String(part)) { pitches.append(pitch) }
                }
                if pitches.isEmpty { continue }
            }
            out.append(ScoreEvent(ticks: duration, pitches: pitches, tie: tie, marks: pitches.isEmpty ? [] : marks,
                                  dynamic: pitches.isEmpty ? nil : pendingDynamic))
            if !pitches.isEmpty { pendingDynamic = nil }
        }
        return out
    }

    static func ticks(_ text: String, fallback: Int) -> Int {
        guard let first = text.first else { return fallback }
        let value: Int
        switch first {
        case "w": value = 1920
        case "h": value = 960
        case "q": value = 480
        case "e": value = 240
        case "s": value = 120
        case "t": value = 60
        case "x": value = 30
        default: return fallback
        }
        if text.dropFirst().first == "3" { return ScoreDuration.tripletLength(of: value) ?? value }
        var result = value
        var add = value / 2
        for ch in text.dropFirst() where ch == "." {
            result += add
            add /= 2
        }
        return result
    }

    static func pitch(_ text: String) -> NotePitch? {
        var chars = Array(text)
        guard let first = chars.first, let letter = NotePitch.letterNames.firstIndex(of: String(first).uppercased()) else { return nil }
        chars.removeFirst()
        var alter = 0
        while let c = chars.first, c == "#" || c == "b" {
            alter += c == "#" ? 1 : -1
            chars.removeFirst()
        }
        guard let octave = Int(String(chars)) else { return nil }
        return NotePitch(letter: letter, octave: octave, alter: alter)
    }
}

extension Score {
    /// Writes music in the notation above into a part, one note after another, from `start`. Returns where it ends.
    @discardableResult
    public mutating func append(notation: String, part: Int = 0, at start: Int = 0) -> Int {
        var position = start
        for event in ScoreNotation.events(notation) {
            position = put(part: part, at: position, pitches: event.pitches, ticks: event.ticks, tie: event.tie,
                           marks: event.marks, dynamic: event.dynamic)
        }
        return position
    }
}

/// A starting point for a new score.
public struct ScoreTemplate: Identifiable {
    public let id: String
    public let title: String
    public let detail: String
    public let make: () -> Score
}

public enum ScoreSamples {
    public static let templates: [ScoreTemplate] = [
        ScoreTemplate(id: "blank", title: "Blank score", detail: "Four bars in 4/4, ready for notes", make: { blank() }),
        ScoreTemplate(id: "ode", title: "Ode to Joy", detail: "Beethoven, in C major", make: { odeToJoy() }),
        ScoreTemplate(id: "frere", title: "Frère Jacques", detail: "A round for two parts", make: { frereJacques() }),
        ScoreTemplate(id: "jingle", title: "Jingle Bells", detail: "The chorus, in G major", make: { jingleBells() }),
        ScoreTemplate(id: "scale", title: "Concert B♭ scale", detail: "A warm-up for the whole band", make: { concertScale() }),
        ScoreTemplate(id: "band", title: "Band warm-up", detail: "The scale written out for four players", make: { bandWarmUp() }),
        ScoreTemplate(id: "expression", title: "Expression study", detail: "Triplets, slurs, hairpins and articulations", make: { expressionStudy() }),
    ]

    public static func blank() -> Score {
        Score.blank(title: "Untitled", measures: 4)
    }

    public static func odeToJoy() -> Score {
        var score = Score.blank(title: "Ode to Joy", key: ScoreKey(fifths: 0), time: ScoreTime(4, 4), tempo: 108, measures: 16)
        score.composer = "Ludwig van Beethoven"
        score.parts[0].name = "Melody"
        score.parts[0].sound = .flute
        score.append(notation: """
        @mf E4:q E4 F4 G4 | G4 F4 E4 D4 | C4 C4 D4 E4 | E4:q. D4:e D4:h |
        E4:q E4 F4 G4 | G4 F4 E4 D4 | C4 C4 D4 E4 | D4:q. C4:e C4:h |
        D4:q D4 E4 C4 | D4 E4:e F4 E4:q C4 | D4:q E4:e F4 E4:q D4 | C4:q D4 G3:h |
        E4:q E4 F4 G4 | G4 F4 E4 D4 | C4 C4 D4 E4 | D4:q. C4:e C4:h
        """)
        return score
    }

    /// The round: the second part comes in two bars after the first.
    public static func frereJacques() -> Score {
        var score = Score.blank(title: "Frère Jacques", key: ScoreKey(fifths: 0), time: ScoreTime(4, 4), tempo: 100, measures: 10)
        score.composer = "Traditional"
        score.parts[0].name = "Voice 1"
        score.parts[0].sound = .clarinet
        let tune = """
        C4:q D4 E4 C4 | C4 D4 E4 C4 | E4 F4 G4:h | E4:q F4 G4:h |
        G4:e A4 G4 F4 E4:q C4 | G4:e A4 G4 F4 E4:q C4 | C4:q G3 C4:h | C4:q G3 C4:h
        """
        score.append(notation: "@mp " + tune, part: 0)
        score.addPart(name: "Voice 2", instrument: "concert", clef: .treble, sound: .flute)
        score.append(notation: "@mp " + tune, part: 1, at: 2 * 1920)
        score.changeKey(to: ScoreKey(fifths: -1), transposing: true)
        return score
    }

    public static func jingleBells() -> Score {
        var score = Score.blank(title: "Jingle Bells", key: ScoreKey(fifths: 0), time: ScoreTime(4, 4), tempo: 120, measures: 8)
        score.composer = "James Lord Pierpont"
        score.parts[0].sound = .marimba
        score.append(notation: """
        @mf E4:q E4 E4:h | E4:q E4 E4:h | E4:q G4 C4:q. D4:e | E4:w |
        F4:q F4 F4:q. F4:e | F4:q E4 E4 E4:e E4 | E4:q D4 D4 E4 | D4:h G4
        """)
        score.changeKey(to: ScoreKey(fifths: 1), transposing: true)
        score.transpose(part: 0, from: 0, to: score.totalTicks, semitones: 12)
        return score
    }

    /// A short piece that uses what the editor can mark: triplets, slurs, hairpins, dynamics and articulations.
    public static func expressionStudy() -> Score {
        var score = Score.blank(title: "Expression study", key: ScoreKey(fifths: 0), time: ScoreTime(4, 4), tempo: 96, measures: 8)
        score.parts[0].name = "Melody"
        score.parts[0].sound = .clarinet
        score.append(notation: """
        @p C4:q( E4 G4 E4) | E4:q< G4 C5 E5/ | @f G5:h^ E5:q' C5:q' | E5:e3 D5 C5 B4:e3 C5 D5 E5:q G5 |
        @mf C5:q> B4 A4 G4/ | @sfz A4:h @p G4:q\" F4:q\" | G4:q3 A4 B4 C5:h*, | @mf E4:q( D4 C4:h)
        """)
        return score
    }

    public static func concertScale() -> Score {
        var score = Score.blank(title: "Concert B♭ scale", key: ScoreKey(fifths: -2), time: ScoreTime(4, 4), tempo: 84, measures: 7)
        score.composer = "Warm-up"
        score.parts[0].name = "All instruments"
        score.parts[0].sound = .organ
        score.append(notation: """
        @mf Bb3:e C4 D4 Eb4 F4 G4 A4 Bb4 | Bb4 A4 G4 F4 Eb4 D4 C4 Bb3 |
        Bb3:q C4 D4 Eb4 | @f F4:q G4 A4 Bb4 | Bb4:q A4 G4 F4 | @mf Eb4:q D4 C4 Bb3 | Bb3:w
        """)
        return score
    }

    /// The concert B♭ scale written out for four players, each in their own key.
    public static func bandWarmUp() -> Score {
        var score = concertScale()
        score.title = "Band warm-up"
        score.addPart(copying: 0, for: "bb-clarinet", name: "B♭ clarinet", clef: .treble, sound: .clarinet)
        score.addPart(copying: 0, for: "alto-sax", name: "Alto sax", clef: .treble, sound: .clarinet)
        score.addPart(copying: 0, for: "trombone", name: "Trombone", clef: .bass, sound: .trumpet)
        // The flute takes the top line, an octave above everyone's starting point.
        score.changeInstrument(part: 0, to: "flute", clef: .treble, keepingSound: true)
        score.transpose(part: 0, from: 0, to: score.totalTicks, semitones: 12)
        score.parts[0].name = "Flute"
        score.parts[0].sound = .flute
        return score
    }
}
