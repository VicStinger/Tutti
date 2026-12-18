import XCTest
import TuttiCore

private func pitch(_ letter: String, _ octave: Int, _ alter: Int = 0) -> NotePitch {
    NotePitch(letter: NotePitch.letterNames.firstIndex(of: letter) ?? 0, octave: octave, alter: alter)
}

final class ScorePlaybackTests: XCTestCase {
    private func scale() -> Score {
        var score = Score.blank(tempo: 120, measures: 1)
        score.append(notation: "C4:q E4 G4 C5")
        return score
    }

    func testTiedNotesSoundAsOne() {
        var score = Score.blank(measures: 2)
        score.append(notation: "C4:h~ C4:h~ C4:q D4:q r:h")
        let notes = score.soundingNotes()
        XCTAssertEqual(notes.count, 2)
        XCTAssertEqual(notes[0].start, 0)
        XCTAssertEqual(notes[0].ticks, 960 + 960 + 480)
        XCTAssertEqual(notes[1].midi, 62)
    }

    func testTransposingPartsSoundLowerThanWritten() {
        var score = Score.blank(measures: 1)
        score.parts[0].instrument = "bb-clarinet"
        score.append(notation: "C5:w")
        XCTAssertEqual(score.soundingNotes().first?.midi, 72 - 2)
        score.parts[0].instrument = "alto-sax"
        XCTAssertEqual(score.soundingNotes().first?.midi, 72 - 9)
    }

    func testDynamicsAndArticulationsShapeTheSound() {
        var score = Score.blank(measures: 1)
        score.append(notation: "@pp C4:q D4:q' E4:q^ @ff F4:q")
        let notes = score.soundingNotes()
        XCTAssertEqual(notes.count, 4)
        XCTAssertEqual(notes[0].velocity, ScoreDynamic.pp.velocity)
        XCTAssertEqual(notes[1].velocity, ScoreDynamic.pp.velocity)
        XCTAssertLessThan(notes[1].lengthFactor, notes[0].lengthFactor)
        XCTAssertGreaterThan(notes[2].velocity, notes[1].velocity)
        XCTAssertEqual(notes[3].velocity, ScoreDynamic.ff.velocity)
    }

    func testMutedPartsAreSilent() {
        var score = Score.blank(measures: 1)
        score.append(notation: "C4:w")
        score.parts[0].muted = true
        XCTAssertTrue(score.soundingNotes().isEmpty)
    }

    func testTimelineFollowsTheTempo() {
        let timeline = ScoreTimeline(scale())
        XCTAssertEqual(timeline.notes.count, 4)
        XCTAssertEqual(timeline.notes[1].start, 0.5, accuracy: 1e-9)
        XCTAssertEqual(timeline.duration, 2.0, accuracy: 1e-9)
        XCTAssertEqual(timeline.seconds(forTick: 960), 1.0, accuracy: 1e-9)
        XCTAssertEqual(timeline.tick(forSeconds: 1.5), 1440, accuracy: 1e-6)
        XCTAssertEqual(timeline.clicks.count, 4)
        XCTAssertTrue(timeline.clicks[0].accent)
        XCTAssertFalse(timeline.clicks[1].accent)
    }

    func testCompoundTimeCountsDottedQuarters() {
        var score = Score.blank(time: ScoreTime(6, 8), tempo: 60, measures: 1)
        score.append(notation: "C4:q. D4:q.")
        let timeline = ScoreTimeline(score)
        XCTAssertEqual(timeline.notes[1].start, 1.0, accuracy: 1e-9)
        XCTAssertEqual(timeline.clicks.count, 2)
        XCTAssertEqual(timeline.beatsPerBar, 2)
    }

    func testPickupBeatsStartPartWayThroughTheBar() {
        var score = Score.blank(measures: 2, pickup: 480)
        score.append(notation: "G4:q C5:h.")
        let timeline = ScoreTimeline(score)
        XCTAssertEqual(timeline.clicks.count, 1 + 4)
        XCTAssertFalse(timeline.clicks[0].accent)
        XCTAssertTrue(timeline.clicks[1].accent)
    }

    func testAFermataHoldsEveryPart() {
        var score = Score.blank(tempo: 120, measures: 2)
        score.append(notation: "C4:q D4:q E4:q F4:q G4:w")
        score.setMarks(part: 0, from: 960, to: 1440, .fermata, on: true)
        let timeline = ScoreTimeline(score)
        XCTAssertEqual(timeline.notes[2].length, 0.5 * 2 * 0.94, accuracy: 1e-6)
        XCTAssertEqual(timeline.notes[3].start, 0.5 * 2 + 0.5 * 2, accuracy: 1e-6)
        XCTAssertEqual(timeline.tick(forSeconds: timeline.seconds(forTick: 1700)), 1700, accuracy: 1e-6)
        XCTAssertEqual(timeline.duration, 4.0 + 0.5, accuracy: 1e-6)
    }

    private func render(_ player: ScorePlayer, seconds: Double) -> [Float] {
        let count = Int(seconds * player.sampleRate)
        var out = [Float](repeating: 0, count: count)
        var offset = 0
        while offset < count {
            let n = min(512, count - offset)
            out.withUnsafeMutableBufferPointer { buffer in
                let slice = UnsafeMutableBufferPointer(rebasing: buffer[offset..<(offset + n)])
                player.render(into: slice)
            }
            offset += n
        }
        return out
    }

    func testThePlayerMakesCleanSoundAndFinishes() {
        let player = ScorePlayer(sampleRate: 48000)
        XCTAssertFalse(player.isSounding)
        player.start(ScoreTimeline(scale()), from: 0, countIn: 0, click: false, loop: nil)
        XCTAssertTrue(player.isRunning)
        let first = render(player, seconds: 1.0)
        XCTAssertTrue(first.allSatisfy { $0.isFinite && abs($0) <= 1.0 })
        XCTAssertGreaterThan(first.map { abs($0) }.max() ?? 0, 0.05)
        XCTAssertEqual(player.songSeconds, 1.0, accuracy: 0.02)
        _ = render(player, seconds: 3.5)
        XCTAssertFalse(player.isRunning)
        XCTAssertFalse(player.isSounding)
    }

    func testEverySoundIsHeardAtTheRightPitch() {
        let detector = PitchDetector(sampleRate: 48000)
        for sound in ScoreSound.allCases {
            let player = ScorePlayer(sampleRate: 48000)
            player.audition(midi: 69, sound: sound, velocity: 100, seconds: 1.0)
            let samples = render(player, seconds: 0.6)
            let window = Array(samples[12000..<(12000 + 4096)])
            guard let estimate = detector.detect(window) else {
                XCTFail("No pitch for \(sound)")
                continue
            }
            XCTAssertEqual(Pitch.cents(from: 440, to: estimate.frequency), 0, accuracy: 12, "\(sound)")
        }
    }

    func testTheCountInClicksBeforeTheMusic() {
        let player = ScorePlayer(sampleRate: 48000)
        player.start(ScoreTimeline(scale()), from: 0, countIn: 4, click: true, loop: nil)
        XCTAssertTrue(player.isCountingIn)
        let samples = render(player, seconds: 0.2)
        XCTAssertGreaterThan(samples.map { abs($0) }.max() ?? 0, 0.05)
        XCTAssertLessThan(player.songSeconds, 0)
        _ = render(player, seconds: 2.2)
        XCTAssertFalse(player.isCountingIn)
        XCTAssertGreaterThan(player.songSeconds, 0)
    }

    func testALoopKeepsGoing() {
        let player = ScorePlayer(sampleRate: 48000)
        player.start(ScoreTimeline(scale()), from: 0, countIn: 0, click: false, loop: (start: 0.5, end: 1.5))
        _ = render(player, seconds: 5.0)
        XCTAssertTrue(player.isRunning)
        XCTAssertGreaterThanOrEqual(player.songSeconds, 0.5)
        XCTAssertLessThan(player.songSeconds, 1.6)
        player.stop()
        _ = render(player, seconds: 1.0)
        XCTAssertFalse(player.isSounding)
    }

    func testMIDIFileIsWellFormed() {
        var score = Score.blank(title: "Tune", key: ScoreKey(fifths: -2), time: ScoreTime(6, 8), tempo: 90, measures: 2)
        score.append(notation: "Bb4:q. C5:q. D5:q.+F5:q. r:q.")
        score.addPart(name: "Low", clef: .bass)
        score.append(notation: "Bb2:h. F2:h.", part: 1)
        let bytes = [UInt8](ScoreMIDI.data(for: score))
        XCTAssertEqual(String(decoding: bytes[0..<4], as: UTF8.self), "MThd")
        XCTAssertEqual(Int(bytes[9]), 1)
        XCTAssertEqual(Int(bytes[11]), 3)
        XCTAssertEqual(Int(bytes[12]) << 8 | Int(bytes[13]), 480)
        var index = 14
        var noteOns = 0
        var tracks = 0
        while index + 8 <= bytes.count {
            XCTAssertEqual(String(decoding: bytes[index..<(index + 4)], as: UTF8.self), "MTrk")
            let length = (Int(bytes[index + 4]) << 24) | (Int(bytes[index + 5]) << 16) | (Int(bytes[index + 6]) << 8) | Int(bytes[index + 7])
            let body = Array(bytes[(index + 8)..<(index + 8 + length)])
            XCTAssertEqual(Array(body.suffix(3)), [0xFF, 0x2F, 0x00])
            var i = 0
            var running: UInt8 = 0
            while i < body.count {
                while body[i] & 0x80 != 0 { i += 1 }
                i += 1
                let status = body[i]
                if status == 0xFF {
                    let len = Int(body[i + 2])
                    i += 3 + len
                    continue
                }
                running = status
                if running & 0xF0 == 0x90 { noteOns += 1 }
                i += (running & 0xF0 == 0xC0) ? 2 : 3
            }
            tracks += 1
            index += 8 + length
        }
        XCTAssertEqual(tracks, 3)
        XCTAssertEqual(noteOns, score.soundingNotes().count)
        XCTAssertEqual(noteOns, 5)
    }
}

final class ScoreNotationTests: XCTestCase {
    func testNotationReadsNotesRestsAndChords() {
        let events = ScoreNotation.events("C4:q D4 r E4+G4:h Bb3:e. F#5:s~ | @mf A4:w")
        XCTAssertEqual(events.map { $0.ticks }, [480, 480, 480, 960, 360, 120, 1920])
        XCTAssertTrue(events[2].isRest)
        XCTAssertEqual(events[3].pitches.map { $0.name }, ["E4", "G4"])
        XCTAssertEqual(events[4].pitches.first?.alter, -1)
        XCTAssertEqual(events[5].pitches.first?.alter, 1)
        XCTAssertTrue(events[5].tie)
        XCTAssertEqual(events[6].dynamic, .mf)
    }

    func testMarksInNotation() {
        let events = ScoreNotation.events("C4:q' D4^ E4-")
        XCTAssertTrue(events[0].marks.contains(.staccato))
        XCTAssertTrue(events[1].marks.contains(.accent))
        XCTAssertTrue(events[2].marks.contains(.tenuto))
    }

    func testEverySampleIsAWholeScore() {
        for template in ScoreSamples.templates {
            let score = template.make()
            XCTAssertTrue(score.isConsistent, template.title)
            XCTAssertFalse(score.title.isEmpty)
            XCTAssertFalse(score.soundingNotes().isEmpty && template.id != "blank", template.title)
            XCTAssertFalse(ScoreLayout.systems(for: score, width: 50).isEmpty, template.title)
        }
    }

    func testOdeToJoyHasSixteenBars() {
        let score = ScoreSamples.odeToJoy()
        XCTAssertEqual(score.measureCount, 16)
        XCTAssertEqual(score.parts[0].measures[0].events.first?.pitches.first?.name, "E4")
        XCTAssertEqual(score.soundingNotes().count, 62)
    }

    func testTheRoundEntersTwoBarsLate() {
        let score = ScoreSamples.frereJacques()
        XCTAssertEqual(score.parts.count, 2)
        XCTAssertEqual(score.key.fifths, -1)
        let first = score.soundingNotes().filter { $0.part == 0 }.first
        let second = score.soundingNotes().filter { $0.part == 1 }.first
        XCTAssertEqual(first?.midi, second?.midi)
        XCTAssertEqual((second?.start ?? 0) - (first?.start ?? 0), 2 * 1920)
    }

    func testJingleBellsIsInG() {
        let score = ScoreSamples.jingleBells()
        XCTAssertEqual(score.key.name, "G major")
        XCTAssertEqual(score.parts[0].measures[0].events.first?.pitches.first?.name, "B4")
    }

    func testFilesRoundTripAndRepairThemselves() throws {
        let score = ScoreSamples.odeToJoy()
        let data = try ScoreFile.encode(score)
        let back = try ScoreFile.decode(data)
        XCTAssertEqual(back.title, score.title)
        XCTAssertEqual(back.parts[0].measures, score.parts[0].measures)
        XCTAssertTrue(back.isConsistent)

        // A measure that does not add up is replaced by rests rather than breaking the page.
        var broken = score
        broken.parts[0].measures[2].events.removeLast()
        let repaired = try ScoreFile.decode(try ScoreFile.encode(broken))
        XCTAssertTrue(repaired.isConsistent)
        XCTAssertEqual(repaired.parts[0].measures[2].events, [.rest(1920)])
    }
}

final class ScoreStyleTests: XCTestCase {
    func testEveryThemeIsReadableOnItsPaper() {
        for theme in ThemeID.allCases {
            for classic in [false, true] {
                let style = ScoreStyle.of(theme, classic: classic)
                let label = "\(theme.rawValue) classic=\(classic)"
                XCTAssertGreaterThanOrEqual(style.ink.contrast(with: style.paper), 7, "ink \(label)")
                XCTAssertGreaterThanOrEqual(style.staff.contrast(with: style.paper), 4.5, "staff \(label)")
                XCTAssertGreaterThanOrEqual(style.soft.contrast(with: style.paper), 4.4, "soft \(label)")
                XCTAssertGreaterThanOrEqual(style.accent.contrast(with: style.paper), 3, "accent \(label)")
                XCTAssertGreaterThanOrEqual(style.playhead.contrast(with: style.paper), 3, "playhead \(label)")
                XCTAssertGreaterThanOrEqual(style.ink.contrast(with: style.wash), 7, "ink on selection \(label)")
                XCTAssertNotEqual(style.accent, style.playhead, label)
            }
        }
    }

    func testSchoolColoursReachThePage() {
        let red = ScoreStyle.of(.school, primary: RGB(0xC8102E), secondary: RGB(0xFFC629))
        let blue = ScoreStyle.of(.school, primary: RGB(0x1F4FB8), secondary: RGB(0xFFC629))
        XCTAssertNotEqual(red.paper, blue.paper)
        let sky = ScoreStyle.of(.school, primary: RGB(0xC8102E), secondary: RGB(0x41B6E6))
        XCTAssertNotEqual(red.accent, sky.accent)
    }

    func testThemesKeepTheirOwnCharacter() {
        XCTAssertEqual(ScoreStyle.of(.chalk).finish, .chalk)
        XCTAssertEqual(ScoreStyle.of(.hall).finish, .gilt)
        XCTAssertEqual(ScoreStyle.of(.sheet).finish, .pencil)
        XCTAssertTrue(ScoreStyle.of(.pit).isDark)
        XCTAssertFalse(ScoreStyle.of(.sheet).isDark)
        let papers = Set(ThemeID.allCases.map { ScoreStyle.of($0).paper })
        XCTAssertGreaterThan(papers.count, 12)
    }
}
