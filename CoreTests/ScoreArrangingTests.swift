import XCTest
import TuttiCore

final class ScoreArrangingTests: XCTestCase {
    private func score(_ notation: String, fifths: Int = 0, measures: Int = 1) -> Score {
        var made = Score.blank(key: ScoreKey(fifths: fifths), tempo: 120, measures: measures)
        made.append(notation: notation)
        return made
    }

    private func names(_ score: Score, part: Int) -> [String] {
        score.parts[part].measures.flatMap { $0.events.flatMap { $0.pitches.map(\.name) } }
    }

    private func sounding(_ score: Score, part: Int) -> [Int] {
        score.soundingNotes().filter { $0.part == part }.map(\.midi)
    }

    private func glyphs(_ code: UInt16, in score: Score) -> Int {
        ScoreLayout.systems(for: score, width: 80)
            .flatMap(\.items)
            .filter { $0.code == code }
            .count
    }

    // MARK: Keys

    func testEachInstrumentReadsItsOwnKey() {
        let concert = ScoreKey(fifths: -2)
        XCTAssertEqual(concert.written(above: 0).fifths, -2)
        XCTAssertEqual(concert.written(above: 2).fifths, 0)    // B♭ clarinet, trumpet
        XCTAssertEqual(concert.written(above: 14).fifths, 0)   // tenor sax, bass clarinet
        XCTAssertEqual(concert.written(above: 9).fifths, 1)    // alto sax
        XCTAssertEqual(concert.written(above: 21).fifths, 1)   // bari sax
        XCTAssertEqual(concert.written(above: 7).fifths, -1)   // horn
        XCTAssertEqual(concert.written(above: -3).fifths, 1)   // E♭ clarinet
        XCTAssertEqual(concert.written(above: -12).fifths, -2) // piccolo
        XCTAssertTrue(ScoreKey(fifths: 0, minor: true).written(above: 2).minor)
    }

    func testAwkwardKeysAreSpelledTheShortWay() {
        // F♯ concert would put a B♭ instrument in eight sharps: it reads A♭ instead.
        XCTAssertEqual(ScoreKey(fifths: 6).written(above: 2).fifths, -4)
        XCTAssertEqual(ScoreKey(fifths: 5).written(above: 9).fifths, -4)
    }

    func testWrittenAndConcertKeysUndoEachOther() {
        for offset in [-12, -3, 0, 2, 7, 9, 14, 21] {
            for fifths in -5...3 {
                let key = ScoreKey(fifths: fifths)
                XCTAssertEqual(key.written(above: offset).concert(below: offset), key, "\(fifths) \(offset)")
            }
        }
    }

    func testEachStaffDrawsItsOwnSignature() {
        var made = score("Bb4:w", fifths: -2)
        XCTAssertEqual(glyphs(ScoreGlyph.flat, in: made), 2)
        made.addPart(name: "Clarinet", instrument: "bb-clarinet")
        // The clarinet reads C major, so there are still only the two flats of the top staff.
        XCTAssertEqual(glyphs(ScoreGlyph.flat, in: made), 2)
        XCTAssertEqual(made.writtenKey(of: 1).fifths, 0)
        made.addPart(name: "Alto", instrument: "alto-sax")
        XCTAssertEqual(glyphs(ScoreGlyph.sharp, in: made), 1)
    }

    func testANoteInTheWrittenKeyNeedsNoAccidental() {
        var made = Score.blank(key: ScoreKey(fifths: -2), measures: 1)
        made.parts[0].instrument = "bb-clarinet"
        made.append(notation: "B4:q E5 B4 E5")
        XCTAssertEqual(glyphs(ScoreGlyph.natural, in: made), 0)
        XCTAssertEqual(glyphs(ScoreGlyph.flat, in: made), 0)
    }

    func testChangingTheConcertKeyMovesEveryPartTogether() {
        var made = score("Bb4:q C5 D5 Eb5", fifths: -2)
        made.addPart(copying: 0, for: "bb-clarinet", name: "Clarinet", clef: .treble, sound: .clarinet)
        made.changeKey(to: ScoreKey(fifths: -1), transposing: true)
        XCTAssertEqual(made.writtenKey(of: 1).fifths, 1)
        XCTAssertEqual(names(made, part: 0), ["F4", "G4", "A4", "B♭4"])
        let top = sounding(made, part: 0)
        let low = sounding(made, part: 1)
        XCTAssertEqual(top.map { $0 % 12 }, low.map { $0 % 12 })
    }

    func testATrillUsesThePartsOwnKey() {
        // Written A trills to B natural in the clarinet's C major, though the concert key has a B♭.
        var made = Score.blank(key: ScoreKey(fifths: -2), tempo: 120, measures: 1)
        made.parts[0].instrument = "bb-clarinet"
        made.append(notation: "A4:w*")
        let notes = sounding(made, part: 0)
        XCTAssertEqual(Set(notes), [67, 69])
    }

    // MARK: Moving between instruments

    func testACopyForAClarinetSoundsTheSame() {
        var made = score("Bb4:q C5 D5 Eb5", fifths: -2)
        made.addPart(copying: 0, for: "bb-clarinet", name: "Clarinet", clef: .treble, sound: .clarinet)
        XCTAssertEqual(made.parts.count, 2)
        XCTAssertEqual(made.parts[1].name, "Clarinet")
        XCTAssertEqual(names(made, part: 1), ["C5", "D5", "E5", "F5"])
        XCTAssertEqual(sounding(made, part: 1), sounding(made, part: 0))
        XCTAssertTrue(made.isConsistent)
    }

    func testACopyMovesByOctavesToSitOnItsStaff() {
        var made = score("C5:q D5 E5 F5")
        made.addPart(copying: 0, for: "alto-sax", name: "Alto", clef: .treble, sound: .clarinet)
        XCTAssertEqual(names(made, part: 1), ["A4", "B4", "C♯5", "D5"])
        made.addPart(copying: 0, for: "trombone", name: "Trombone", clef: .bass, sound: .trumpet)
        XCTAssertEqual(names(made, part: 2), ["C3", "D3", "E3", "F3"])
        XCTAssertEqual(sounding(made, part: 2), sounding(made, part: 0).map { $0 - 24 })
    }

    func testACopyKeepsMarksAndDynamics() {
        var made = score("@mf C5:q( D5' E5 F5)")
        made.addPart(copying: 0, for: "trumpet", name: "Trumpet", clef: .treble, sound: .trumpet)
        XCTAssertEqual(made.spans(part: 1).map(\.kind), [.slur])
        XCTAssertEqual(made.parts[1].measures[0].events[0].dynamic, .mf)
        XCTAssertTrue(made.parts[1].measures[0].events[1].marks.contains(.staccato))
    }

    func testChangingInstrumentCanKeepTheSound() {
        var made = score("C5:q D5 E5 F5")
        made.addPart(name: "Second")
        let before = sounding(made, part: 0)
        made.changeInstrument(part: 0, to: "bb-clarinet", clef: .treble, keepingSound: true)
        XCTAssertEqual(made.key.fifths, 0)
        XCTAssertEqual(made.writtenKey(of: 0).fifths, 2)
        XCTAssertEqual(names(made, part: 0), ["D5", "E5", "F♯5", "G5"])
        XCTAssertEqual(sounding(made, part: 0), before)
    }

    func testASoloPartCanKeepItsPageWhenTheInstrumentChanges() {
        var made = score("G4:q A4 B4 C5", fifths: 1)
        made.changeInstrument(part: 0, to: "alto-sax", clef: .treble, keepingSound: false)
        XCTAssertEqual(made.writtenKey(of: 0).fifths, 1)
        XCTAssertEqual(names(made, part: 0), ["G4", "A4", "B4", "C5"])
        // It sounds a major sixth lower now, in B♭.
        XCTAssertEqual(made.key.fifths, -2)
        XCTAssertEqual(sounding(made, part: 0).first, 58)
    }

    func testMovingNotesBetweenKeys() {
        let events = ScoreNotation.events("C5:q F#5 r")
        let moved = Score.moved(events, by: 2, in: ScoreKey(fifths: 2))
        XCTAssertEqual(moved.flatMap { $0.pitches.map(\.name) }, ["D5", "G♯5"])
        XCTAssertTrue(moved[2].isRest)
        XCTAssertEqual(Score.moved(events, by: -12, in: ScoreKey()).first?.pitches.first?.name, "C4")
    }

    // MARK: Older scores

    func testAScoreFromVersion20KeepsItsPage() throws {
        var old = score("G4:q A4 B4 C5", fifths: 1)
        old.parts[0].instrument = "bb-clarinet"
        old.version = 1
        let back = try ScoreFile.decode(try ScoreFile.encode(old))
        XCTAssertEqual(back.version, Score.currentVersion)
        XCTAssertEqual(back.writtenKey(of: 0).fifths, 1)
        XCTAssertEqual(back.key.fifths, -1)
        XCTAssertEqual(names(back, part: 0), ["G4", "A4", "B4", "C5"])
        // Opening it again changes nothing.
        XCTAssertEqual(try ScoreFile.decode(try ScoreFile.encode(back)).key, back.key)
    }

    func testMidiCarriesTheConcertKey() {
        var made = score("C5:w", fifths: -2)
        made.parts[0].instrument = "bb-clarinet"
        let bytes = Array(ScoreMIDI.data(for: made))
        let marker: [UInt8] = [0xFF, 0x59, 0x02]
        let at = (0..<(bytes.count - 3)).first { Array(bytes[$0..<$0 + 3]) == marker }
        XCTAssertNotNil(at)
        if let at { XCTAssertEqual(Int8(bitPattern: bytes[at + 3]), -2) }
    }

    func testTheBandWarmUpGivesEveryPlayerTheirKey() {
        let band = ScoreSamples.bandWarmUp()
        XCTAssertEqual(band.parts.map(\.instrument), ["flute", "bb-clarinet", "alto-sax", "trombone"])
        XCTAssertEqual((0..<4).map { band.writtenKey(of: $0).fifths }, [-2, 0, 1, -2])
        XCTAssertEqual(names(band, part: 1).first, "C4")
        XCTAssertEqual(names(band, part: 2).first, "G4")
        XCTAssertEqual(names(band, part: 3).first, "B♭2")
        XCTAssertEqual(names(band, part: 0).first, "B♭4")
        // Everyone plays the same notes, in whatever octave suits them.
        let classes = (0..<4).map { sounding(band, part: $0).map { $0 % 12 } }
        XCTAssertEqual(Set(classes).count, 1)
    }

    // MARK: Files

    func testFileNamesSpellOutFlatsAndSharps() {
        XCTAssertEqual(ScoreFile.safeName("Concert B♭ scale"), "Concert Bb scale")
        XCTAssertEqual(ScoreFile.safeName("F♯ minor / Étude: No. 2"), "F sharp minor Étude No. 2")
        XCTAssertEqual(ScoreFile.safeName("Frère Jacques"), "Frère Jacques")
        XCTAssertEqual(ScoreFile.safeName(" ..?? "), "Score")
        XCTAssertEqual(ScoreFile.safeName(String(repeating: "a", count: 300)).count, 100)
        XCTAssertLessThanOrEqual(ScoreFile.safeName(String(repeating: "é", count: 300)).utf8.count, 100)
    }
}
