import XCTest
import TuttiCore

private func pitch(_ letter: String, _ octave: Int, _ alter: Int = 0) -> NotePitch {
    NotePitch(letter: NotePitch.letterNames.firstIndex(of: letter) ?? 0, octave: octave, alter: alter)
}

final class ScoreMarksTests: XCTestCase {
    private func score(_ notation: String, measures: Int = 1) -> Score {
        var made = Score.blank(tempo: 120, measures: measures)
        made.append(notation: notation)
        return made
    }

    // MARK: Writing marks down

    func testNotationReadsTheNewMarks() {
        let events = ScoreNotation.events("C4:q\" D4* E4, F4< G4> A4/ B4( C5)")
        XCTAssertEqual(events.count, 8)
        XCTAssertTrue(events[0].marks.contains(.staccatissimo))
        XCTAssertTrue(events[1].marks.contains(.trill))
        XCTAssertTrue(events[2].marks.contains(.breath))
        XCTAssertTrue(events[3].marks.contains(.crescendo))
        XCTAssertTrue(events[4].marks.contains(.diminuendo))
        XCTAssertTrue(events[5].marks.contains(.hairpinEnd))
        XCTAssertTrue(events[6].marks.contains(.slurStart))
        XCTAssertTrue(events[7].marks.contains(.slurEnd))
    }

    func testSforzandoIsADynamicThatDoesNotSetALevel() {
        XCTAssertFalse(ScoreDynamic.sfz.isLevel)
        XCTAssertTrue(ScoreDynamic.ff.isLevel)
        XCTAssertEqual(ScoreDynamic.sfz.name, "sfz")
        XCTAssertEqual(ScoreDynamic.nearest(velocity: 120), .fff)
        XCTAssertEqual(ScoreDynamic.nearest(velocity: 50), .p)
        let events = ScoreNotation.events("@sfz C4:q")
        XCTAssertEqual(events.first?.dynamic, .sfz)
    }

    func testMarksSurviveJSON() throws {
        let study = ScoreSamples.expressionStudy()
        let data = try JSONEncoder().encode(study)
        let back = try JSONDecoder().decode(Score.self, from: data)
        XCTAssertEqual(back, study)
        XCTAssertEqual(back.spans(part: 0), study.spans(part: 0))
    }

    // MARK: Hairpins and slurs

    func testASlurRunsFromItsFirstNoteToItsLast() {
        let made = score("C4:q( D4 E4 F4)")
        let spans = made.spans(part: 0)
        XCTAssertEqual(spans.count, 1)
        XCTAssertEqual(spans.first?.kind, .slur)
        XCTAssertEqual(spans.first?.startTick, 0)
        XCTAssertEqual(spans.first?.endTick, 1440)
        XCTAssertEqual(spans.first?.first.index, 0)
        XCTAssertEqual(spans.first?.last.index, 3)
    }

    func testAHairpinEndsOnItsMarkOrOnTheNextDynamic() {
        let marked = score("C4:q< D4 E4 F4/")
        XCTAssertEqual(marked.spans(part: 0).map { $0.kind }, [.crescendo])
        XCTAssertEqual(marked.spans(part: 0).first?.endTick, 1440)

        let open = score("@p C4:q> D4 @pp E4 F4")
        let spans = open.spans(part: 0)
        XCTAssertEqual(spans.map { $0.kind }, [.diminuendo])
        XCTAssertEqual(spans.first?.endTick, 960)
    }

    func testAMarkWithoutItsPartnerIsRemoved() {
        var made = score("C4:q( D4 E4 F4)")
        made.clear(part: 0, from: 1440, to: 1920)
        XCTAssertTrue(made.spans(part: 0).isEmpty)
        XCTAssertFalse(made.parts[0].measures[0].events[0].marks.contains(.slurStart))

        var lone = score("C4:q D4")
        lone.setMarks(part: 0, from: 0, to: 480, [.slurStart, .crescendo], on: true)
        XCTAssertTrue(lone.spans(part: 0).isEmpty)
        lone.normalizeSpans()
        XCTAssertTrue(lone.parts[0].measures[0].events[0].marks.intersection(.spans).isEmpty)
    }

    func testPuttingAHairpinOverNotes() {
        var made = score("C4:q D4 E4 F4")
        XCTAssertFalse(made.hasHairpin(.crescendo, part: 0, from: 0, to: 1920))
        XCTAssertTrue(made.setHairpin(.crescendo, part: 0, from: 0, to: 1920, on: true))
        XCTAssertTrue(made.hasHairpin(.crescendo, part: 0, from: 0, to: 1920))
        XCTAssertFalse(made.hasHairpin(.diminuendo, part: 0, from: 0, to: 1920))
        XCTAssertEqual(made.spans(part: 0).map { $0.kind }, [.crescendo])

        // A diminuendo over the same notes takes its place.
        XCTAssertTrue(made.setHairpin(.diminuendo, part: 0, from: 0, to: 1920, on: true))
        XCTAssertEqual(made.spans(part: 0).map { $0.kind }, [.diminuendo])

        XCTAssertTrue(made.setHairpin(.diminuendo, part: 0, from: 0, to: 1920, on: false))
        XCTAssertTrue(made.spans(part: 0).isEmpty)
        XCTAssertTrue(made.isConsistent)
    }

    func testPuttingASlurOverNotes() {
        var made = score("C4:q D4 E4 F4")
        XCTAssertTrue(made.setSlur(part: 0, from: 480, to: 1920, on: true))
        XCTAssertTrue(made.hasSlur(part: 0, from: 480, to: 1920))
        XCTAssertFalse(made.hasSlur(part: 0, from: 0, to: 1920))
        let spans = made.spans(part: 0)
        XCTAssertEqual(spans.count, 1)
        XCTAssertEqual(spans.first?.startTick, 480)
        XCTAssertEqual(spans.first?.endTick, 1440)
        XCTAssertTrue(made.setSlur(part: 0, from: 480, to: 1920, on: false))
        XCTAssertTrue(made.spans(part: 0).isEmpty)
    }

    func testASpanNeedsTwoNotes() {
        var made = score("C4:q r D4 r")
        XCTAssertFalse(made.setSlur(part: 0, from: 0, to: 480, on: true))
        XCTAssertFalse(made.setHairpin(.crescendo, part: 0, from: 0, to: 480, on: true))
        XCTAssertFalse(made.setSlur(part: 0, from: 480, to: 960, on: true))
        XCTAssertTrue(made.setSlur(part: 0, from: 0, to: 1440, on: true))
    }

    func testClearingSpansTakesBothKindsOff() {
        var made = score("C4:q D4 E4 F4")
        made.setSlur(part: 0, from: 0, to: 1920, on: true)
        made.setHairpin(.crescendo, part: 0, from: 0, to: 1920, on: true)
        XCTAssertEqual(made.spans(part: 0).count, 2)
        made.clearSpans(part: 0, from: 0, to: 480)
        XCTAssertTrue(made.spans(part: 0).isEmpty)
        for event in made.parts[0].measures[0].events {
            XCTAssertTrue(event.marks.intersection(.spans).isEmpty)
        }
    }

    func testASlurCanRunThroughATiedNote() {
        var made = Score.blank(measures: 2)
        made.append(notation: "C4:h( D4:h~ D4:h)")
        let spans = made.spans(part: 0)
        XCTAssertEqual(spans.count, 1)
        XCTAssertEqual(spans.first?.startTick, 0)
    }

    func testSpansSurviveCopyAndPaste() {
        var made = Score.blank(measures: 2)
        made.append(notation: "C4:q( D4 E4 F4)")
        let clip = made.clip(part: 0, from: 0, to: 1920)
        made.paste(clip, part: 0, at: 1920)
        let spans = made.spans(part: 0)
        XCTAssertEqual(spans.count, 2)
        XCTAssertEqual(spans.last?.startTick, 1920)
    }

    func testReflowKeepsSpans() {
        var made = score("C4:q( D4 E4 F4)")
        made.reflow(time: ScoreTime(3, 4), pickup: 0)
        XCTAssertTrue(made.isConsistent)
        XCTAssertEqual(made.spans(part: 0).count, 1)
    }

    // MARK: The study

    func testTheExpressionStudyUsesEverythingTheEditorCanMark() {
        let study = ScoreSamples.expressionStudy()
        XCTAssertTrue(study.isConsistent)
        XCTAssertEqual(study.measureCount, 8)
        let spans = study.spans(part: 0)
        XCTAssertEqual(spans.filter { $0.kind == .slur }.count, 2)
        XCTAssertEqual(spans.filter { $0.kind == .crescendo }.count, 1)
        XCTAssertEqual(spans.filter { $0.kind == .diminuendo }.count, 1)

        var marks: ScoreMarks = []
        var dynamics = Set<ScoreDynamic>()
        var triplets = 0
        for event in study.parts[0].measures.flatMap({ $0.events }) {
            marks.formUnion(event.marks)
            if let dynamic = event.dynamic { dynamics.insert(dynamic) }
            if ScoreDuration.isTriplet(event.ticks) { triplets += 1 }
        }
        for mark in [ScoreMarks.staccato, .staccatissimo, .accent, .trill, .breath, .crescendo, .diminuendo, .slurStart] {
            XCTAssertTrue(marks.contains(mark))
        }
        XCTAssertTrue(dynamics.contains(.sfz))
        XCTAssertTrue(dynamics.contains(.p))
        XCTAssertGreaterThanOrEqual(triplets, 9)
    }

    func testTheStudyLaysOutWithItsTripletsAndMarks() {
        let study = ScoreSamples.expressionStudy()
        for width in [40.0, 60.0, 90.0] {
            let systems = ScoreLayout.systems(for: study, width: width)
            XCTAssertFalse(systems.isEmpty)
            let items = systems.flatMap { $0.items }
            for item in items {
                for v in [item.x, item.y, item.x2, item.y2] {
                    XCTAssertTrue(v.isFinite && abs(v) < 10_000, "width \(width)")
                }
            }
            XCTAssertTrue(items.contains { $0.kind == .glyph && $0.code == ScoreGlyph.tuplet3 }, "triplet number")
            XCTAssertTrue(items.contains { $0.kind == .glyph && $0.code == ScoreGlyph.trill }, "trill")
            XCTAssertTrue(items.contains { $0.kind == .glyph && $0.code == ScoreGlyph.breath }, "breath mark")
            XCTAssertTrue(items.contains { $0.kind == .glyph && $0.code == ScoreGlyph.dynamic(.sfz) }, "sforzando")
            XCTAssertTrue(items.contains { $0.kind == .curve }, "slur")
            let wedges = items.filter {
                $0.kind == .glyph && ($0.code == ScoreGlyph.staccatissimoAbove || $0.code == ScoreGlyph.staccatissimoBelow)
            }
            XCTAssertEqual(wedges.count, 2, "two staccatissimo notes")
        }
    }

    func testATripletNumberSitsOverEachTriplet() {
        var made = Score.blank(measures: 1)
        made.append(notation: "C5:e3 D5 E5 C5:q3 D5 E5")
        let items = ScoreLayout.systems(for: made, width: 60).flatMap { $0.items }
        let numbers = items.filter { $0.kind == .glyph && $0.code == ScoreGlyph.tuplet3 }
        XCTAssertEqual(numbers.count, 2)
    }

    // MARK: Hearing it

    func testAHairpinMakesTheNotesLouderOrSofter() {
        let louder = score("@p C4:q< D4 E4 F4/").soundingNotes()
        XCTAssertEqual(louder.count, 4)
        for (a, b) in zip(louder, louder.dropFirst()) { XCTAssertLessThan(a.velocity, b.velocity) }

        let softer = score("@f C4:q> D4 E4 F4/").soundingNotes()
        for (a, b) in zip(softer, softer.dropFirst()) { XCTAssertGreaterThan(a.velocity, b.velocity) }

        let toward = score("@p C4:q< D4 E4 @f F4").soundingNotes()
        XCTAssertEqual(toward[0].velocity, ScoreDynamic.p.velocity)
        XCTAssertEqual(toward[3].velocity, ScoreDynamic.f.velocity)
    }

    func testTheLevelAfterAHairpinIsWhereItEnded() {
        let notes = score("@p C4:q< D4 @f E4 F4").soundingNotes()
        XCTAssertEqual(notes[2].velocity, ScoreDynamic.f.velocity)
        XCTAssertEqual(notes[3].velocity, ScoreDynamic.f.velocity)
    }

    func testSforzandoIsLoudForOneNote() {
        let notes = score("@mp C4:q @sfz D4 E4 F4").soundingNotes()
        XCTAssertEqual(notes[0].velocity, ScoreDynamic.mp.velocity)
        XCTAssertEqual(notes[1].velocity, ScoreDynamic.sfz.velocity)
        XCTAssertEqual(notes[2].velocity, ScoreDynamic.mp.velocity)
        XCTAssertEqual(notes[3].velocity, ScoreDynamic.mp.velocity)
    }

    func testASlurJoinsTheNotesAndStaccatissimoClipsThem() {
        let slurred = score("C4:q( D4 E4) F4").soundingNotes()
        XCTAssertEqual(slurred[0].lengthFactor, 1.0, accuracy: 1e-9)
        XCTAssertEqual(slurred[1].lengthFactor, 1.0, accuracy: 1e-9)
        XCTAssertLessThan(slurred[2].lengthFactor, 1.0)
        XCTAssertLessThan(slurred[3].lengthFactor, 1.0)
        XCTAssertGreaterThan(slurred[0].lengthFactor, slurred[3].lengthFactor)

        let short = score("C4:q\" D4' E4").soundingNotes()
        XCTAssertLessThan(short[0].lengthFactor, short[1].lengthFactor)
        XCTAssertLessThan(short[1].lengthFactor, short[2].lengthFactor)
    }

    func testABreathMarkLeavesAGap() {
        let notes = score("C4:q, D4 E4").soundingNotes()
        XCTAssertLessThan(notes[0].lengthFactor, notes[1].lengthFactor)
        XCTAssertLessThan(notes[0].lengthFactor, 0.7)
    }

    func testATrillShakesAndEndsOnTheWrittenNote() {
        let notes = score("C4:h*").soundingNotes()
        XCTAssertGreaterThan(notes.count, 4)
        XCTAssertEqual(notes.count % 2, 1)
        XCTAssertEqual(Set(notes.map { $0.midi }), [60, 62])
        XCTAssertEqual(notes.last?.midi, 60)
        XCTAssertEqual(notes.first?.start, 0)
        if let last = notes.last { XCTAssertEqual(last.start + last.ticks, 960) }
        for (a, b) in zip(notes, notes.dropFirst()) {
            XCTAssertEqual(a.start + a.ticks, b.start)
            XCTAssertNotEqual(a.midi, b.midi)
        }

        // A note too short to shake is played as it is.
        let quick = score("C4:t*").soundingNotes()
        XCTAssertEqual(quick.count, 1)
    }

    func testTripletNotesSoundForTheirOwnLength() {
        let notes = score("C4:e3 D4 E4").soundingNotes()
        XCTAssertEqual(notes.map { $0.start }, [0, 160, 320])
        XCTAssertEqual(notes.map { $0.ticks }, [160, 160, 160])
        let timeline = ScoreTimeline(score("C4:e3 D4 E4"))
        XCTAssertEqual(timeline.notes.count, 3)
        XCTAssertEqual(timeline.notes[1].start, 160.0 / 960.0, accuracy: 1e-9)
    }

    func testTheStudyIsHeardAndExported() {
        let study = ScoreSamples.expressionStudy()
        let notes = study.soundingNotes()
        XCTAssertGreaterThan(notes.count, 30)
        for note in notes {
            XCTAssertTrue((1...127).contains(note.velocity))
            XCTAssertGreaterThan(note.ticks, 0)
            XCTAssertGreaterThan(note.lengthFactor, 0)
        }
        let bytes = [UInt8](ScoreMIDI.data(for: study))
        XCTAssertEqual(Array(bytes.prefix(4)), [0x4D, 0x54, 0x68, 0x64])
    }

    // MARK: Random

    func testRandomMarksAndSpansLayOutAndPlayCleanly() {
        var state: UInt64 = 11
        func roll(_ count: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Int(state >> 33) % count
        }
        let marks: [ScoreMarks] = [[], [], .staccato, .staccatissimo, .accent, .marcato, .tenuto, .fermata, .trill, .breath,
                                   .slurStart, .slurEnd, .crescendo, .diminuendo, .hairpinEnd, [.trill, .accent], [.breath, .staccato]]
        let dynamics: [ScoreDynamic?] = [nil, nil, nil, .ppp, .pp, .p, .mp, .mf, .f, .ff, .fff, .sfz]
        let lengths = [40, 80, 160, 320, 640, 60, 120, 240, 480, 960, 1920, 360, 720]
        for trial in 0..<120 {
            var made = Score.blank(key: ScoreKey(fifths: roll(15) - 7), time: [ScoreTime(4, 4), ScoreTime(3, 4), ScoreTime(6, 8)][roll(3)],
                                   measures: 1 + roll(4))
            for _ in 0..<(1 + roll(24)) {
                let start = roll(max(1, made.totalTicks)) / 30 * 30
                let notes: [NotePitch] = roll(8) == 0 ? [] : [NotePitch(step: 26 + roll(14), alter: roll(3) - 1)]
                made.put(part: 0, at: start, pitches: notes, ticks: lengths[roll(lengths.count)], tie: roll(8) == 0,
                         marks: marks[roll(marks.count)], dynamic: dynamics[roll(dynamics.count)])
                XCTAssertTrue(made.isConsistent, "trial \(trial)")
            }
            made.normalizeSpans()
            for span in made.spans(part: 0) {
                XCTAssertLessThan(span.startTick, span.endTick, "trial \(trial)")
            }
            let played = made.soundingNotes()
            for note in played {
                XCTAssertTrue((1...127).contains(note.velocity), "trial \(trial)")
                XCTAssertGreaterThan(note.ticks, 0)
            }
            for width in [30.0, 60.0] {
                for system in ScoreLayout.systems(for: made, width: width) {
                    for item in system.items {
                        for v in [item.x, item.y, item.x2, item.y2] {
                            XCTAssertTrue(v.isFinite && abs(v) < 10_000, "trial \(trial)")
                        }
                    }
                }
            }
        }
    }
}
