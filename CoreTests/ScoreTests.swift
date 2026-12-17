import XCTest
import TuttiCore

private func pitch(_ letter: String, _ octave: Int, _ alter: Int = 0) -> NotePitch {
    NotePitch(letter: NotePitch.letterNames.firstIndex(of: letter) ?? 0, octave: octave, alter: alter)
}

private struct ScoreRandom {
    var state: UInt64

    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 33) / Double(1 << 31)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() * Double(range.count)) % range.count
    }

    mutating func pick<T>(_ items: [T]) -> T {
        items[int(0...(items.count - 1))]
    }
}

private let markChoices: [ScoreMarks] = [[], [], .staccato, .accent, .tenuto, .marcato, .fermata, [.staccato, .accent]]
private let dynamicChoices: [ScoreDynamic?] = [nil, nil, .p, .f, .pp, .mf, .fff]
private let alterChoices: [Int] = [0, 0, 0, 1, -1, 2, -2]
private let lengthChoices: [Int] = [30, 60, 90, 120, 180, 240, 360, 480, 720, 960, 1440, 1920, 2400]

final class ScoreEditingTests: XCTestCase {
    private func shape(_ score: Score, measure: Int = 0, part: Int = 0) -> [[Int]] {
        score.parts[part].measures[measure].events.map { [$0.ticks, $0.isRest ? 0 : 1, $0.tie ? 1 : 0] }
    }

    func testRestFillFollowsTheBeats() {
        let common = ScoreTime(4, 4)
        XCTAssertEqual(ScoreDuration.restFill(from: 0, to: 1440, time: common), [960, 480])
        XCTAssertEqual(ScoreDuration.restFill(from: 480, to: 1920, time: common), [480, 960])
        XCTAssertEqual(ScoreDuration.restFill(from: 240, to: 1920, time: common), [240, 480, 960])
        XCTAssertEqual(ScoreDuration.restFill(from: 0, to: 960, time: ScoreTime(3, 4)), [960])
        XCTAssertEqual(ScoreDuration.restFill(from: 480, to: 1440, time: ScoreTime(3, 4)), [480, 480])
        XCTAssertEqual(ScoreDuration.restFill(from: 0, to: 1440, time: ScoreTime(12, 8)), [1440])
        let compound = ScoreDuration.restFill(from: 720, to: 2160, time: ScoreTime(12, 8))
        XCTAssertEqual(compound.reduce(0, +), 1440)
    }

    func testNoteValuesSplitIntoPlainAndDotted() {
        XCTAssertEqual(ScoreDuration.decompose(1440), [1440])
        XCTAssertEqual(ScoreDuration.decompose(1680), [960, 480, 240])
        XCTAssertEqual(ScoreDuration.decompose(1920 + 480), [1920, 480])
        XCTAssertEqual(ScoreDuration.valueAndDots(720)?.value, 480)
        XCTAssertEqual(ScoreDuration.valueAndDots(720)?.dots, 1)
        XCTAssertNil(ScoreDuration.valueAndDots(600))
    }

    func testEnteringANoteLeavesRests() {
        var score = Score.blank(measures: 2)
        score.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 480)
        XCTAssertTrue(score.isConsistent)
        XCTAssertEqual(shape(score), [[480, 1, 0], [480, 0, 0], [960, 0, 0]])
    }

    func testANoteAcrossTheBarlineIsTied() {
        var score = Score.blank(measures: 2)
        score.put(part: 0, at: 1440, pitches: [pitch("D", 4)], ticks: 960)
        XCTAssertTrue(score.isConsistent)
        let notes = score.placedEvents(part: 0).filter { !$0.event.isRest }
        XCTAssertEqual(notes.map { $0.start }, [1440, 1920])
        XCTAssertEqual(notes.map { $0.event.ticks }, [480, 480])
        XCTAssertEqual(notes.map { $0.event.tie }, [true, false])
    }

    func testEnteringPastTheEndAddsMeasures() {
        var score = Score.blank(measures: 1)
        score.put(part: 0, at: 1920, pitches: [pitch("E", 4)], ticks: 480)
        XCTAssertEqual(score.measureCount, 2)
        XCTAssertTrue(score.isConsistent)
    }

    func testOverwritingTheMiddleOfAWholeNote() {
        var score = Score.blank(measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("C", 5)], ticks: 1920)
        score.put(part: 0, at: 480, pitches: [pitch("E", 5)], ticks: 480)
        XCTAssertTrue(score.isConsistent)
        XCTAssertEqual(shape(score).map { [$0[0], $0[1]] }, [[480, 1], [480, 1], [960, 0]])
    }

    func testDeletingMergesRestsAndEmptiesMeasures() {
        var score = Score.blank(measures: 1)
        for k in 0..<4 { score.put(part: 0, at: k * 480, pitches: [pitch("C", 4)], ticks: 480) }
        score.clear(part: 0, from: 480, to: 1440)
        XCTAssertTrue(score.isConsistent)
        XCTAssertEqual(shape(score).map { [$0[0], $0[1]] }, [[480, 1], [480, 0], [480, 0], [480, 1]])
        score.clear(part: 0, from: 0, to: 1920)
        XCTAssertEqual(score.parts[0].measures[0].events, [.rest(1920)])
    }

    func testATieOnlyStaysWhenThePartnerMatches() {
        var score = Score.blank(measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 480, tie: true)
        score.put(part: 0, at: 480, pitches: [pitch("C", 4)], ticks: 480)
        XCTAssertTrue(score.parts[0].measures[0].events[0].tie)
        score.put(part: 0, at: 480, pitches: [pitch("D", 4)], ticks: 480)
        XCTAssertFalse(score.parts[0].measures[0].events[0].tie)
    }

    func testPickupMeasure() {
        var score = Score.blank(measures: 2, pickup: 480)
        XCTAssertEqual(score.capacity(ofMeasure: 0), 480)
        XCTAssertEqual(score.capacity(ofMeasure: 1), 1920)
        score.put(part: 0, at: 0, pitches: [pitch("G", 4)], ticks: 480)
        score.put(part: 0, at: 480, pitches: [pitch("C", 5)], ticks: 960)
        XCTAssertTrue(score.isConsistent)
        XCTAssertEqual(score.measureStart(1), 480)
        XCTAssertEqual(score.locate(480).measure, 1)
        XCTAssertEqual(score.locate(480).tick, 0)
        XCTAssertEqual(score.locate(479).measure, 0)
        score.clear(part: 0, from: 0, to: 480)
        XCTAssertTrue(score.isConsistent)
        XCTAssertEqual(score.barNumber(ofMeasure: 1), 1)
    }

    func testCuttingALongNoteKeepsPlainValues() {
        var score = Score.blank(measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 1920)
        score.put(part: 0, at: 1680, pitches: [pitch("D", 4)], ticks: 240)
        XCTAssertTrue(score.isConsistent)
        let events = score.parts[0].measures[0].events
        XCTAssertEqual(events.map { $0.ticks }, [960, 480, 240, 240])
        XCTAssertEqual(events.map { $0.tie }, [true, true, false, false])
    }

    func testChangingTheTimeSignatureKeepsTheMusic() {
        var score = Score.blank(measures: 2)
        let notes = [pitch("C", 4), pitch("D", 4), pitch("E", 4), pitch("F", 4), pitch("G", 4), pitch("A", 4), pitch("B", 4), pitch("C", 5)]
        for (i, p) in notes.enumerated() { score.put(part: 0, at: i * 480, pitches: [p], ticks: 480) }
        score.reflow(time: ScoreTime(3, 4), pickup: 0)
        XCTAssertTrue(score.isConsistent)
        XCTAssertEqual(score.time.label, "3/4")
        let heard = score.placedEvents(part: 0).filter { !$0.event.isRest }.map { $0.event.pitches[0] }
        XCTAssertEqual(heard, notes)
        XCTAssertGreaterThanOrEqual(score.measureCount, 3)
    }

    func testTransposingRespellsForTheKey() {
        var score = Score.blank(key: ScoreKey(fifths: 0), measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("F", 4)], ticks: 480)
        score.put(part: 0, at: 480, pitches: [pitch("A", 4)], ticks: 480)
        score.transpose(part: 0, from: 0, to: 960, semitones: 1)
        let pitches = score.placedEvents(part: 0).filter { !$0.event.isRest }.map { $0.event.pitches[0] }
        XCTAssertEqual(pitches[0].name, "F♯4")
        XCTAssertEqual(pitches[1].name, "B♭4")
        score.transpose(part: 0, from: 0, to: 960, semitones: 12)
        let up = score.placedEvents(part: 0).filter { !$0.event.isRest }.map { $0.event.pitches[0] }
        XCTAssertEqual(up[0].name, "F♯5")
    }

    func testChangingKeyCanMoveTheNotes() {
        var score = Score.blank(key: ScoreKey(fifths: 0), measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("C", 5)], ticks: 480)
        score.changeKey(to: ScoreKey(fifths: -2), transposing: true)
        XCTAssertEqual(score.key.name, "B♭ major")
        XCTAssertEqual(score.parts[0].measures[0].events[0].pitches[0].name, "B♭4")
        score.changeKey(to: ScoreKey(fifths: 3), transposing: false)
        XCTAssertEqual(score.parts[0].measures[0].events[0].pitches[0].name, "B♭4")
    }

    func testPitchSpelling() {
        XCTAssertEqual(pitch("C", 4).midi, 60)
        XCTAssertEqual(pitch("B", 3, 1).midi, 60)
        XCTAssertEqual(pitch("E", 4, -1).midi, 63)
        XCTAssertEqual(NotePitch.spelled(midi: 70, in: ScoreKey(fifths: -2)).name, "B♭4")
        XCTAssertEqual(NotePitch.spelled(midi: 66, in: ScoreKey(fifths: 2)).name, "F♯4")
        XCTAssertEqual(NotePitch.spelled(midi: 61, in: ScoreKey(fifths: -3)).name, "D♭4")
        XCTAssertEqual(NotePitch.spelled(midi: 61, in: ScoreKey(fifths: 4)).name, "C♯4")
        XCTAssertEqual(NotePitch.spelled(midi: 72, in: ScoreKey(fifths: 7)).name, "B♯4")
    }

    func testKeySignatures() {
        let g = ScoreKey(fifths: 1)
        XCTAssertEqual(g.alter(letter: 3), 1)
        XCTAssertEqual(g.alter(letter: 0), 0)
        let flats = ScoreKey(fifths: -3)
        XCTAssertEqual((0..<7).map { flats.alter(letter: $0) }, [0, 0, -1, 0, 0, -1, -1])
        XCTAssertEqual(ScoreKey(fifths: -2).name, "B♭ major")
        XCTAssertEqual(ScoreKey(fifths: 0, minor: true).name, "A minor")
        XCTAssertEqual(ScoreKey(fifths: 3, minor: true).tonic, "F♯")
        XCTAssertEqual(ScoreKey.majors.count, 15)
    }

    func testNoteEntryPicksTheNearestOctave() {
        let e4 = pitch("E", 4)
        XCTAssertEqual(NotePitch.nearest(letter: 2, to: e4).name, "E4")
        XCTAssertEqual(NotePitch.nearest(letter: 4, to: e4).name, "G4")
        XCTAssertEqual(NotePitch.nearest(letter: 6, to: e4).name, "B3")
        XCTAssertEqual(NotePitch.nearest(letter: 0, to: pitch("B", 4)).name, "C5")
    }

    func testBeatGroups() {
        XCTAssertEqual(ScoreTime(4, 4).groups, [480, 480, 480, 480])
        XCTAssertEqual(ScoreTime(6, 8).groups, [720, 720])
        XCTAssertEqual(ScoreTime(5, 8, grouping: [3, 2]).groups, [720, 480])
        XCTAssertEqual(ScoreTime(7, 8).groups, [480, 480, 720])
        XCTAssertEqual(ScoreTime(2, 2).groups, [960, 960])
        XCTAssertEqual(ScoreTime(6, 8).beatTicks, 720)
        XCTAssertEqual(ScoreTime(3, 4).capacity, 1440)
    }

    func testMeasuresCanBeInsertedAndDeleted() {
        var score = Score.blank(measures: 3)
        score.put(part: 0, at: 1920, pitches: [pitch("G", 4)], ticks: 1920)
        score.insertMeasure(at: 1)
        XCTAssertEqual(score.measureCount, 4)
        XCTAssertEqual(score.placedEvents(part: 0).filter { !$0.event.isRest }.first?.start, 3840)
        score.deleteMeasure(1)
        XCTAssertEqual(score.measureCount, 3)
        XCTAssertEqual(score.placedEvents(part: 0).filter { !$0.event.isRest }.first?.start, 1920)
        XCTAssertTrue(score.isConsistent)
    }

    func testCopyAndPaste() {
        var score = Score.blank(measures: 2)
        score.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 480, marks: .staccato)
        score.put(part: 0, at: 480, pitches: [pitch("E", 4), pitch("G", 4)], ticks: 480)
        let clip = score.clip(part: 0, from: 0, to: 960)
        XCTAssertEqual(clip.count, 2)
        score.paste(clip, part: 0, at: 1920)
        XCTAssertTrue(score.isConsistent)
        let pasted = score.event(atTick: 1920, part: 0)
        XCTAssertEqual(pasted?.event.pitches, [pitch("C", 4)])
        XCTAssertTrue(pasted?.event.marks.contains(.staccato) ?? false)
        XCTAssertEqual(score.event(atTick: 2400, part: 0)?.event.pitches.count, 2)
    }

    func testMarksAndDynamics() {
        var score = Score.blank(measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 480)
        score.setMarks(part: 0, from: 0, to: 480, [.accent, .staccato], on: true)
        score.setDynamic(part: 0, atTick: 0, .mf)
        var first = score.parts[0].measures[0].events[0]
        XCTAssertTrue(first.marks.contains(.accent))
        XCTAssertEqual(first.dynamic, .mf)
        score.setMarks(part: 0, from: 0, to: 480, .accent, on: false)
        first = score.parts[0].measures[0].events[0]
        XCTAssertFalse(first.marks.contains(.accent))
        XCTAssertTrue(first.marks.contains(.staccato))
    }

    func testScoresSurviveJSON() throws {
        var score = Score.blank(title: "Test", key: ScoreKey(fifths: -2), time: ScoreTime(6, 8), measures: 2, pickup: 240)
        score.put(part: 0, at: 0, pitches: [pitch("B", 4, -1)], ticks: 240, dynamic: .p)
        score.put(part: 0, at: 240, pitches: [pitch("D", 5), pitch("F", 5)], ticks: 720, tie: true, marks: [.accent, .fermata])
        score.addPart(name: "Bass", instrument: "tuba", clef: .bass, sound: .organ)
        let data = try JSONEncoder().encode(score)
        let back = try JSONDecoder().decode(Score.self, from: data)
        XCTAssertEqual(back, score)
        XCTAssertTrue(back.isConsistent)
    }

    func testPartsKeepTheirLength() {
        var score = Score.blank(measures: 3)
        score.addPart(name: "Low", clef: .bass)
        XCTAssertEqual(score.parts[1].measures.count, 3)
        score.put(part: 1, at: 5000, pitches: [pitch("C", 3)], ticks: 480)
        XCTAssertEqual(score.parts[0].measures.count, score.parts[1].measures.count)
        XCTAssertTrue(score.isConsistent)
        score.removePart(at: 0)
        XCTAssertEqual(score.parts.count, 1)
        score.removePart(at: 0)
        XCTAssertEqual(score.parts.count, 1)
    }

    func testRandomEditsKeepEveryMeasureWhole() {
        var random = ScoreRandom(state: 7)
        let times = [ScoreTime(4, 4), ScoreTime(3, 4), ScoreTime(6, 8), ScoreTime(5, 8, grouping: [3, 2]), ScoreTime(7, 8),
                     ScoreTime(2, 2), ScoreTime(12, 8), ScoreTime(2, 4), ScoreTime(9, 8), ScoreTime(3, 8)]
        for trial in 0..<200 {
            let time = random.pick(times)
            let pickup = time.capacity > 720 && random.next() < 0.3 ? 240 * random.int(1...2) : 0
            var score = Score.blank(key: ScoreKey(fifths: random.int(-7...7)), time: time, clef: random.pick(Clef.allCases),
                                    measures: random.int(1...4), pickup: pickup)
            if random.next() < 0.4 { score.addPart(name: "B", clef: .bass) }
            for _ in 0..<random.int(1...25) {
                let part = random.int(0...(score.parts.count - 1))
                let start = random.int(0...max(1, score.totalTicks - 1)) / 30 * 30
                let length = random.pick(lengthChoices)
                let count = random.int(0...3)
                let base = score.parts[part].clef.bottomStep
                var pitches: [NotePitch] = []
                for _ in 0..<count {
                    pitches.append(NotePitch(step: base + random.int(-8...14), alter: random.pick(alterChoices)))
                }
                let marks: ScoreMarks = random.pick(markChoices)
                score.put(part: part, at: start, pitches: pitches, ticks: length, tie: random.next() < 0.2, marks: marks,
                          dynamic: random.pick(dynamicChoices))
                XCTAssertTrue(score.isConsistent, "trial \(trial)")
            }
            if random.next() < 0.5 { score.reflow(time: random.pick(times), pickup: 0) }
            XCTAssertTrue(score.isConsistent, "trial \(trial) after reflow")
        }
    }
}

final class ScoreLayoutTests: XCTestCase {
    private func melody() -> Score {
        var score = Score.blank(title: "Scale", key: ScoreKey(fifths: -2), measures: 8)
        let steps = [0, 1, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 2, 1, 0, 0]
        for (i, s) in steps.enumerated() {
            score.put(part: 0, at: i * 240, pitches: [NotePitch(step: 28 + s, alter: 0)], ticks: 240)
        }
        return score
    }

    func testEveryMeasureLandsInExactlyOneSystem() {
        let score = melody()
        for width in [30.0, 45.0, 70.0, 120.0] {
            let systems = ScoreLayout.systems(for: score, width: width)
            XCTAssertFalse(systems.isEmpty)
            var covered: [Int] = []
            for system in systems {
                XCTAssertGreaterThan(system.width, 0)
                XCTAssertGreaterThan(system.height, 0)
                covered += Array(system.firstMeasure...system.lastMeasure)
                XCTAssertEqual(system.measures.count, system.lastMeasure - system.firstMeasure + 1)
            }
            XCTAssertEqual(covered, Array(0..<score.measureCount), "width \(width)")
        }
        let narrow = ScoreLayout.systems(for: score, width: 30)
        let wide = ScoreLayout.systems(for: score, width: 120)
        XCTAssertGreaterThan(narrow.count, wide.count)
    }

    func testSystemsFillThePageExceptTheLast() {
        let systems = ScoreLayout.systems(for: melody(), width: 50)
        XCTAssertGreaterThan(systems.count, 1)
        for system in systems.dropLast() {
            XCTAssertEqual(system.width, 50 - 0.4, accuracy: 6.0)
        }
        for (a, b) in zip(systems, systems.dropFirst()) {
            XCTAssertGreaterThan(b.top, a.top)
        }
    }

    func testEveryEventGetsABoxAndColumnsRunLeftToRight() {
        let score = melody()
        let systems = ScoreLayout.systems(for: score, width: 60)
        var seen = Set<ScoreRef>()
        for system in systems {
            for box in system.events { seen.insert(box.ref) }
            for measure in system.measures {
                XCTAssertGreaterThan(measure.x1, measure.x0)
                let xs = measure.columns.map { $0.x }
                XCTAssertEqual(xs, xs.sorted())
                XCTAssertGreaterThanOrEqual(xs.first ?? 0, measure.x0)
                XCTAssertLessThanOrEqual(xs.last ?? 0, measure.x1)
            }
        }
        var expected = 0
        for measure in score.parts[0].measures { expected += measure.events.count }
        XCTAssertEqual(seen.count, expected)
    }

    func testTickPositionsRoundTrip() {
        let score = melody()
        let systems = ScoreLayout.systems(for: score, width: 60)
        for system in systems {
            for measure in system.measures {
                var lastX = -1.0
                for tick in stride(from: 0, to: measure.ticks, by: 60) {
                    guard let x = system.x(measure: measure.measure, tick: tick) else { return XCTFail("no x") }
                    XCTAssertGreaterThanOrEqual(x, lastX)
                    lastX = x
                    let back = system.position(atX: x + 0.001)
                    XCTAssertEqual(back?.measure, measure.measure)
                    XCTAssertLessThanOrEqual(abs((back?.tick ?? -1000) - tick), 60)
                }
            }
        }
    }

    func testBeamsAndTiesAreDrawn() {
        var score = Score.blank(measures: 2)
        for i in 0..<4 { score.put(part: 0, at: i * 240, pitches: [NotePitch(step: 30 + i)], ticks: 240) }
        score.put(part: 0, at: 1440, pitches: [NotePitch(step: 32)], ticks: 960)
        let systems = ScoreLayout.systems(for: score, width: 60)
        let items = systems.flatMap { $0.items }
        XCTAssertTrue(items.contains { $0.kind == .beam })
        XCTAssertTrue(items.contains { $0.kind == .curve })
        XCTAssertTrue(items.contains { $0.kind == .glyph && $0.code == ScoreGlyph.gClef })
    }

    func testRandomScoresLayOutCleanly() {
        var random = ScoreRandom(state: 99)
        let times = [ScoreTime(4, 4), ScoreTime(3, 4), ScoreTime(6, 8), ScoreTime(5, 8, grouping: [3, 2]), ScoreTime(7, 8),
                     ScoreTime(2, 2), ScoreTime(12, 8), ScoreTime(9, 8)]
        for trial in 0..<150 {
            let time = random.pick(times)
            var score = Score.blank(key: ScoreKey(fifths: random.int(-7...7)), time: time, clef: random.pick(Clef.allCases),
                                    measures: random.int(1...5), pickup: time.capacity > 720 && random.next() < 0.3 ? 480 : 0)
            if random.next() < 0.4 { score.addPart(name: "B", clef: random.pick(Clef.allCases)) }
            for _ in 0..<random.int(1...30) {
                let part = random.int(0...(score.parts.count - 1))
                let start = random.int(0...max(1, score.totalTicks - 1)) / 30 * 30
                let length = random.pick(lengthChoices)
                let base = score.parts[part].clef.bottomStep
                var pitches: [NotePitch] = []
                for _ in 0..<random.int(0...3) {
                    pitches.append(NotePitch(step: base + random.int(-8...14), alter: random.pick(alterChoices)))
                }
                let marks: ScoreMarks = random.pick(markChoices)
                score.put(part: part, at: start, pitches: pitches, ticks: length, tie: random.next() < 0.2, marks: marks,
                          dynamic: random.pick(dynamicChoices))
            }
            for width in [30.0, 55.0, 90.0] {
                let systems = ScoreLayout.systems(for: score, width: width, showTime: random.next() < 0.7)
                XCTAssertFalse(systems.isEmpty, "trial \(trial)")
                for system in systems {
                    XCTAssertGreaterThan(system.width, 0)
                    XCTAssertGreaterThan(system.height, 0)
                    XCTAssertEqual(system.staffTops.count, score.parts.count)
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
