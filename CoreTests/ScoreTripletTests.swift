import XCTest
import TuttiCore

private func pitch(_ letter: String, _ octave: Int, _ alter: Int = 0) -> NotePitch {
    NotePitch(letter: NotePitch.letterNames.firstIndex(of: letter) ?? 0, octave: octave, alter: alter)
}

private struct TripletRandom {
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

final class ScoreTripletTests: XCTestCase {
    /// Ticks and whether it is a note (1) or a rest (0), for each event of a measure.
    private func shape(_ score: Score, measure: Int = 0, part: Int = 0) -> [[Int]] {
        score.parts[part].measures[measure].events.map { [$0.ticks, $0.isRest ? 0 : 1] }
    }

    private func enterTriplet(_ score: inout Score, at start: Int, length: Int, count: Int = 3) {
        for k in 0..<count {
            score.put(part: 0, at: start + k * length, pitches: [NotePitch(step: 30 + k)], ticks: length)
        }
    }

    // MARK: Lengths

    func testTripletLengthsAreTwoThirdsOfTheNoteValue() {
        XCTAssertEqual(ScoreDuration.tripletLength(of: 960), 640)
        XCTAssertEqual(ScoreDuration.tripletLength(of: 480), 320)
        XCTAssertEqual(ScoreDuration.tripletLength(of: 240), 160)
        XCTAssertEqual(ScoreDuration.tripletLength(of: 120), 80)
        XCTAssertEqual(ScoreDuration.tripletLength(of: 60), 40)
        XCTAssertNil(ScoreDuration.tripletLength(of: 1920))
        XCTAssertNil(ScoreDuration.tripletLength(of: 30))
        for length in ScoreDuration.tripletLengths {
            XCTAssertTrue(ScoreDuration.isTriplet(length))
            let value = ScoreDuration.tripletValue(length)
            XCTAssertNotNil(value)
            XCTAssertEqual((value ?? 0) * 2 / 3, length)
            XCTAssertEqual(ScoreDuration.valueAndDots(length)?.value, value)
            XCTAssertEqual(ScoreDuration.valueAndDots(length)?.dots, 0)
        }
        XCTAssertFalse(ScoreDuration.isTriplet(240))
        XCTAssertFalse(ScoreDuration.isTriplet(480))
    }

    func testPlainLengthsAreStillWrittenAsBefore() {
        XCTAssertEqual(ScoreDuration.decompose(160), [160])
        XCTAssertEqual(ScoreDuration.decompose(1440), [1440])
        XCTAssertEqual(ScoreDuration.decompose(2400), [1920, 480])
        XCTAssertNil(ScoreDuration.valueAndDots(600))
        XCTAssertTrue(ScoreDuration.isWritable(160))
        XCTAssertTrue(ScoreDuration.isWritable(90))
        XCTAssertFalse(ScoreDuration.isWritable(50))
    }

    // MARK: Entering

    func testEnteringOneTripletNoteMakesTheWholeTriplet() {
        var score = Score.blank(measures: 1)
        let end = score.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 160)
        XCTAssertEqual(end, 160)
        XCTAssertEqual(shape(score), [[160, 1], [320, 0], [480, 0], [960, 0]])
        XCTAssertTrue(score.isConsistent)
        let groups = ScoreDuration.tripletGroups(in: score.parts[0].measures[0].events)
        XCTAssertEqual(groups.map { $0.span }, [480])
    }

    func testThreeTripletNotesFillTheTriplet() {
        var score = Score.blank(measures: 1)
        var position = 0
        for k in 0..<3 {
            position = score.put(part: 0, at: position, pitches: [NotePitch(step: 30 + k)], ticks: 160)
        }
        XCTAssertEqual(position, 480)
        XCTAssertEqual(shape(score), [[160, 1], [160, 1], [160, 1], [480, 0], [960, 0]])
        XCTAssertTrue(score.isConsistent)
    }

    func testANoteInTheMiddleSlotLeavesRestsAroundIt() {
        var score = Score.blank(measures: 1)
        let end = score.put(part: 0, at: 160, pitches: [pitch("D", 4)], ticks: 160)
        XCTAssertEqual(end, 320)
        XCTAssertEqual(shape(score), [[160, 0], [160, 1], [160, 0], [480, 0], [960, 0]])
    }

    func testQuarterAndHalfNoteTriplets() {
        var quarters = Score.blank(measures: 1)
        enterTriplet(&quarters, at: 0, length: 320)
        XCTAssertEqual(shape(quarters), [[320, 1], [320, 1], [320, 1], [960, 0]])

        var halves = Score.blank(measures: 1)
        enterTriplet(&halves, at: 0, length: 640)
        XCTAssertEqual(shape(halves), [[640, 1], [640, 1], [640, 1]])
        XCTAssertTrue(halves.isConsistent)
    }

    func testSixteenthAndThirtySecondTriplets() {
        var sixteenths = Score.blank(measures: 1)
        sixteenths.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 80)
        XCTAssertEqual(shape(sixteenths), [[80, 1], [160, 0], [240, 0], [480, 0], [960, 0]])

        var thirtySeconds = Score.blank(measures: 1)
        let end = thirtySeconds.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 40)
        XCTAssertEqual(end, 40)
        XCTAssertEqual(shape(thirtySeconds), [[40, 1], [80, 0], [120, 0], [240, 0], [480, 0], [960, 0]])
        XCTAssertTrue(thirtySeconds.isConsistent)
    }

    func testATripletOnTheSecondBeatLinesUpWithTheBeat() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 480, length: 160)
        XCTAssertEqual(shape(score), [[480, 0], [160, 1], [160, 1], [160, 1], [960, 0]])
    }

    func testTwoTripletsInARow() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 0, length: 160, count: 6)
        XCTAssertEqual(shape(score), [[160, 1], [160, 1], [160, 1], [160, 1], [160, 1], [160, 1], [960, 0]])
        let groups = ScoreDuration.tripletGroups(in: score.parts[0].measures[0].events)
        XCTAssertEqual(groups.map { $0.span }, [480, 480])
        XCTAssertEqual(groups.map { $0.start }, [0, 480])
    }

    func testATripletAfterAPlainNoteStartsWhereTheNoteEnds() {
        var score = Score.blank(measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("C", 5)], ticks: 240)
        var position = 240
        for k in 0..<3 {
            position = score.put(part: 0, at: position, pitches: [NotePitch(step: 30 + k)], ticks: 160)
        }
        position = score.put(part: 0, at: position, pitches: [pitch("G", 4)], ticks: 480)
        XCTAssertEqual(position, 1200)
        XCTAssertEqual(shape(score), [[240, 1], [160, 1], [160, 1], [160, 1], [480, 1], [240, 0], [480, 0]])
        XCTAssertTrue(score.isConsistent)
    }

    func testATripletRestMakesRoomForTheNote() {
        var score = Score.blank(measures: 1)
        let end = score.put(part: 0, at: 0, pitches: [], ticks: 160)
        XCTAssertEqual(end, 160)
        XCTAssertEqual(shape(score), [[1920, 0]])
        score.put(part: 0, at: end, pitches: [pitch("E", 4)], ticks: 160)
        XCTAssertEqual(shape(score), [[160, 0], [160, 1], [160, 0], [480, 0], [960, 0]])
    }

    func testTripletsInOtherBars() {
        var compound = Score.blank(time: ScoreTime(6, 8), measures: 1)
        compound.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 160)
        XCTAssertEqual(shape(compound), [[160, 1], [320, 0], [240, 0], [720, 0]])
        XCTAssertTrue(compound.isConsistent)

        var pickup = Score.blank(measures: 2, pickup: 480)
        pickup.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 160)
        XCTAssertEqual(shape(pickup, measure: 0), [[160, 1], [320, 0]])
        XCTAssertEqual(shape(pickup, measure: 1), [[1920, 0]])
        XCTAssertTrue(pickup.isConsistent)
    }

    func testATripletThatDoesNotFitChangesNothing() {
        var score = Score.blank(measures: 1)
        let end = score.put(part: 0, at: 1440, pitches: [pitch("C", 4)], ticks: 320)
        XCTAssertEqual(end, 1440)
        XCTAssertEqual(shape(score), [[1920, 0]])
        // Pasting and changing the time signature put such notes down as they are instead.
        let placed = score.put(part: 0, at: 1440, pitches: [pitch("C", 4)], ticks: 320, strict: false)
        XCTAssertGreaterThan(placed, 1440)
        XCTAssertTrue(score.isConsistent)
    }

    func testEnteringPastTheLastBarAddsABarForTheTriplet() {
        var score = Score.blank(measures: 1)
        let end = score.put(part: 0, at: 1920, pitches: [pitch("C", 4)], ticks: 160)
        XCTAssertEqual(end, 2080)
        XCTAssertEqual(score.measureCount, 2)
        XCTAssertTrue(score.isConsistent)
    }

    // MARK: Changing and clearing

    func testClearingOneNoteOfATripletKeepsTheTriplet() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 0, length: 160)
        score.clear(part: 0, from: 160, to: 320)
        XCTAssertEqual(shape(score), [[160, 1], [160, 0], [160, 1], [480, 0], [960, 0]])
        score.clear(part: 0, from: 0, to: 160)
        XCTAssertEqual(shape(score), [[320, 0], [160, 1], [480, 0], [960, 0]])
        XCTAssertTrue(score.isConsistent)
    }

    func testClearingTheWholeTripletLeavesPlainRests() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 0, length: 160)
        score.clear(part: 0, from: 0, to: 480)
        XCTAssertEqual(shape(score), [[1920, 0]])
    }

    func testANoteEnteredOverATripletSlotReplacesIt() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 0, length: 160)
        score.put(part: 0, at: 160, pitches: [pitch("A", 4)], ticks: 160)
        let notes = score.placedEvents(part: 0).filter { !$0.event.isRest }
        XCTAssertEqual(notes.map { $0.start }, [0, 160, 320])
        XCTAssertEqual(notes[1].event.pitches, [pitch("A", 4)])
    }

    func testARestEnteredOverATripletSlotKeepsTheOthers() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 0, length: 160)
        score.put(part: 0, at: 160, pitches: [], ticks: 160)
        XCTAssertEqual(shape(score), [[160, 1], [160, 0], [160, 1], [480, 0], [960, 0]])
    }

    func testAPlainNoteOverATripletReplacesTheTriplet() {
        var cut = Score.blank(measures: 1)
        enterTriplet(&cut, at: 0, length: 160)
        let end = cut.put(part: 0, at: 0, pitches: [pitch("C", 5)], ticks: 240)
        XCTAssertEqual(end, 240)
        XCTAssertEqual(shape(cut), [[240, 1], [240, 0], [480, 0], [960, 0]])

        var whole = Score.blank(measures: 1)
        enterTriplet(&whole, at: 0, length: 160)
        whole.put(part: 0, at: 0, pitches: [pitch("C", 5)], ticks: 480)
        XCTAssertEqual(shape(whole), [[480, 1], [480, 0], [960, 0]])
    }

    func testAShorterTripletNoteGoesInsideALongerOne() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 0, length: 160)
        score.put(part: 0, at: 0, pitches: [pitch("C", 5)], ticks: 80)
        XCTAssertEqual(shape(score), [[80, 1], [80, 0], [160, 1], [160, 1], [480, 0], [960, 0]])
        XCTAssertTrue(score.isConsistent)
    }

    func testALongerTripletNoteTakesTwoSlots() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 0, length: 160)
        let end = score.put(part: 0, at: 0, pitches: [pitch("C", 5)], ticks: 320)
        XCTAssertEqual(end, 320)
        XCTAssertEqual(shape(score), [[320, 1], [160, 1], [480, 0], [960, 0]])
    }

    func testATieIntoATripletNoteIsCheckedLikeAnyOther() {
        var score = Score.blank(measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 480, tie: true)
        score.put(part: 0, at: 480, pitches: [pitch("D", 4)], ticks: 160)
        XCTAssertFalse(score.parts[0].measures[0].events[0].tie)
        score.put(part: 0, at: 0, pitches: [pitch("D", 4)], ticks: 480, tie: true)
        score.put(part: 0, at: 480, pitches: [pitch("D", 4)], ticks: 160)
        XCTAssertTrue(score.parts[0].measures[0].events[0].tie)
    }

    // MARK: The cursor

    func testAPlainNoteStartsWhereATripletEnds() {
        var score = Score.blank(measures: 1)
        score.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 160)
        XCTAssertEqual(score.settledPosition(part: 0, at: 0), 0)
        XCTAssertEqual(score.settledPosition(part: 0, at: 160), 480)
        XCTAssertEqual(score.settledPosition(part: 0, at: 320), 480)
        XCTAssertEqual(score.settledPosition(part: 0, at: 480), 480)
        XCTAssertEqual(score.settledPosition(part: 0, at: 960), 960)
        XCTAssertEqual(score.settledPosition(part: 0, at: 500), 600)

        var small = Score.blank(measures: 1)
        small.put(part: 0, at: 0, pitches: [pitch("C", 4)], ticks: 40)
        XCTAssertEqual(small.settledPosition(part: 0, at: 40), 120)
        XCTAssertEqual(small.settledPosition(part: 0, at: 80), 120)
    }

    func testTheCursorRulesKeepPlainNotesOnTheGrid() {
        var score = Score.blank(measures: 2)
        var cursor = 0
        let steps: [(triplet: Bool, ticks: Int)] = [
            (true, 160), (false, 240), (true, 80), (false, 480), (true, 40), (true, 40), (false, 120), (true, 320), (false, 60),
        ]
        for step in steps {
            if !step.triplet { cursor = score.settledPosition(part: 0, at: cursor) }
            let end = score.put(part: 0, at: cursor, pitches: [pitch("C", 4)], ticks: step.ticks)
            XCTAssertTrue(score.isConsistent)
            if end > cursor { cursor = end }
        }
        for item in score.placedEvents(part: 0) {
            XCTAssertNotNil(ScoreDuration.valueAndDots(item.event.ticks), "\(item.start) \(item.event.ticks)")
        }
    }

    // MARK: Groups

    func testGroupsAreFoundFromTheLengths() {
        var score = Score.blank(measures: 1)
        enterTriplet(&score, at: 0, length: 160)
        enterTriplet(&score, at: 480, length: 320, count: 1)
        let groups = ScoreDuration.tripletGroups(in: score.parts[0].measures[0].events)
        XCTAssertEqual(groups.map { $0.start }, [0, 480])
        XCTAssertEqual(groups.map { $0.span }, [480, 960])
        XCTAssertEqual(groups.map { $0.first }, [0, 3])
    }

    func testPlainEventsAreNeverAGroup() {
        var score = Score.blank(measures: 1)
        for k in 0..<4 { score.put(part: 0, at: k * 480, pitches: [NotePitch(step: 30 + k)], ticks: 480) }
        XCTAssertTrue(ScoreDuration.tripletGroups(in: score.parts[0].measures[0].events).isEmpty)
    }

    // MARK: Copying and files

    func testATripletCanBeCopiedAndPasted() {
        var score = Score.blank(measures: 2)
        enterTriplet(&score, at: 0, length: 160)
        let clip = score.clip(part: 0, from: 0, to: 480)
        let end = score.paste(clip, part: 0, at: 1920)
        XCTAssertEqual(end, 1920 + 480)
        XCTAssertTrue(score.isConsistent)
        XCTAssertEqual(shape(score, measure: 1), [[160, 1], [160, 1], [160, 1], [480, 0], [960, 0]])
    }

    func testATripletSurvivesChangingTheTimeSignatureAndJSON() throws {
        var score = Score.blank(measures: 2)
        enterTriplet(&score, at: 0, length: 160, count: 6)
        score.reflow(time: ScoreTime(3, 4), pickup: 0)
        XCTAssertTrue(score.isConsistent)
        let notes = score.placedEvents(part: 0).filter { !$0.event.isRest }
        XCTAssertEqual(notes.map { $0.start }, [0, 160, 320, 480, 640, 800])
        XCTAssertEqual(notes.map { $0.event.ticks }, [160, 160, 160, 160, 160, 160])
        let data = try JSONEncoder().encode(score)
        let back = try JSONDecoder().decode(Score.self, from: data)
        XCTAssertEqual(back, score)
    }

    func testNotationWritesTriplets() {
        let events = ScoreNotation.events("C4:e3 D4 E4 F4:q3 G4 A4")
        XCTAssertEqual(events.map { $0.ticks }, [160, 160, 160, 320, 320, 320])
        var score = Score.blank(measures: 1)
        score.append(notation: "C4:e3 D4 E4 F4:q3 G4 A4")
        XCTAssertEqual(shape(score), [[160, 1], [160, 1], [160, 1], [320, 1], [320, 1], [320, 1], [480, 0]])
    }

    // MARK: Random

    func testRandomTripletEditsKeepEveryMeasureWhole() {
        var random = TripletRandom(state: 2026)
        let times = [ScoreTime(4, 4), ScoreTime(3, 4), ScoreTime(6, 8), ScoreTime(5, 8, grouping: [3, 2]), ScoreTime(7, 8),
                     ScoreTime(2, 2), ScoreTime(12, 8), ScoreTime(2, 4), ScoreTime(9, 8), ScoreTime(3, 8)]
        let plain = [30, 60, 90, 120, 180, 240, 360, 480, 720, 960, 1440, 1920]
        for trial in 0..<250 {
            let time = random.pick(times)
            let pickup = time.capacity > 720 && random.next() < 0.3 ? 240 * random.int(1...2) : 0
            var score = Score.blank(time: time, measures: random.int(1...4), pickup: pickup)
            var cursor = 0
            for step in 0..<random.int(1...30) {
                let kind = random.next()
                let note = random.next() < 0.85 ? [NotePitch(step: 28 + random.int(0...12))] : []
                if kind < 0.45 {
                    let length = random.pick(ScoreDuration.tripletLengths)
                    let start = random.next() < 0.6 ? cursor : random.int(0...max(1, score.totalTicks - 1)) / 10 * 10
                    let end = score.put(part: 0, at: start, pitches: note, ticks: length, tie: random.next() < 0.1)
                    if end > start { cursor = end }
                } else if kind < 0.75 {
                    let start = random.next() < 0.6 ? score.settledPosition(part: 0, at: cursor)
                                                    : random.int(0...max(1, score.totalTicks - 1)) / 30 * 30
                    let end = score.put(part: 0, at: start, pitches: note, ticks: random.pick(plain))
                    if end > start { cursor = end }
                } else if kind < 0.9 {
                    let a = random.int(0...max(1, score.totalTicks - 1)) / 30 * 30
                    let b = min(score.totalTicks, a + random.pick([40, 80, 160, 320, 480, 640, 960]))
                    score.clear(part: 0, from: a, to: b)
                } else {
                    let items = score.placedEvents(part: 0)
                    let item = items[random.int(0...(items.count - 1))]
                    score.clear(part: 0, from: item.start, to: item.end)
                }
                XCTAssertTrue(score.isConsistent, "trial \(trial) step \(step)")
            }
            if random.next() < 0.3 { score.reflow(time: random.pick(times), pickup: 0) }
            XCTAssertTrue(score.isConsistent, "trial \(trial) after reflow")

            // The page and the player have to cope with whatever is left.
            let systems = ScoreLayout.systems(for: score, width: 60)
            XCTAssertFalse(systems.isEmpty)
            for system in systems {
                for item in system.items {
                    for v in [item.x, item.y, item.x2, item.y2] {
                        XCTAssertTrue(v.isFinite && abs(v) < 10_000, "trial \(trial)")
                    }
                }
            }
            _ = score.soundingNotes()
        }
    }
}
