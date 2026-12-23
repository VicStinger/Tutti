import XCTest
import TuttiCore

final class PitchTendencyTests: XCTestCase {
    func testTheAverageGivesLongNotesMoreWeight() {
        var log = TendencyLog()
        log.add(midi: 60, cents: 10, seconds: 1)
        log.add(midi: 60, cents: -2, seconds: 3)
        XCTAssertEqual(log.entries().first?.cents ?? 0, 1, accuracy: 0.001)
        XCTAssertEqual(log.entries().first?.seconds ?? 0, 4, accuracy: 0.001)
    }

    func testNotesComeLowestFirstAndOnlyWhenHeldLongEnough() {
        var log = TendencyLog()
        log.add(midi: 70, cents: 8, seconds: 2)
        log.add(midi: 58, cents: -6, seconds: 1.5)
        log.add(midi: 65, cents: 30, seconds: 0.4)
        XCTAssertEqual(log.entries().map(\.midi), [58, 70])
        XCTAssertEqual(log.entries(atLeast: 0).map(\.midi), [58, 65, 70])
        XCTAssertEqual(log.average() ?? 0, (8 * 2 - 6 * 1.5) / 3.5, accuracy: 0.001)
    }

    func testRecentPlayingCountsForMore() {
        var log = TendencyLog()
        log.add(midi: 62, cents: 20, seconds: 100)
        log.add(midi: 62, cents: -20, seconds: 30)
        let entry = log.entries()[0]
        XCTAssertEqual(entry.seconds, TendencyLog.memory, accuracy: 0.001)
        // Counting everything alike would give about 11 cents.
        XCTAssertLessThan(entry.cents, 7)
        XCTAssertGreaterThan(entry.cents, 0)
    }

    func testNonsenseIsLeftOut() {
        var log = TendencyLog()
        log.add(midi: 60, cents: .nan, seconds: 2)
        log.add(midi: 60, cents: 400, seconds: 2)
        log.add(midi: 60, cents: 3, seconds: 0)
        log.add(midi: 60, cents: 3, seconds: -1)
        XCTAssertTrue(log.entries(atLeast: 0).isEmpty)
        XCTAssertNil(log.average())
    }

    func testTheLogSurvivesBeingSaved() throws {
        var log = TendencyLog()
        log.add(midi: 57, cents: -11, seconds: 5)
        let saved = try JSONEncoder().encode(["alto-sax": log])
        let back = try JSONDecoder().decode([String: TendencyLog].self, from: saved)
        XCTAssertEqual(back["alto-sax"], log)
    }

    private let frame = 2048.0 / 48000

    /// Seconds counted out of `count` readings of one note, one per frame from `start`.
    private func counted(_ gate: inout SteadyNote, note: Int?, count: Int, from start: Double) -> Double {
        (0..<count).reduce(0) { $0 + gate.hear(note, at: start + Double($1) * frame) }
    }

    func testANoteCountsOnceItHasSettled() {
        var gate = SteadyNote()
        // About two seconds of one note.
        let total = counted(&gate, note: 60, count: 47, from: 100)
        XCTAssertEqual(total, 46 * frame - SteadyNote.settle, accuracy: 0.06)
    }

    func testPassingNotesNeverCount() {
        var gate = SteadyNote()
        var total = 0.0
        // Sixteenth notes: a new one every five frames.
        for index in 0..<100 {
            total += gate.hear(60 + (index / 5) % 3, at: 50 + Double(index) * frame)
        }
        XCTAssertEqual(total, 0, accuracy: 0.0001)
    }

    func testSilenceAndGapsStartTheNoteOver() {
        var gate = SteadyNote()
        let first = counted(&gate, note: 60, count: 20, from: 0)
        XCTAssertGreaterThan(first, 0)
        let silence = gate.hear(nil, at: 20 * frame)
        XCTAssertEqual(silence, 0)
        let again = counted(&gate, note: 60, count: 6, from: 21 * frame)
        XCTAssertEqual(again, 0, accuracy: 0.0001)
        // The tuner was away for a while.
        let later = counted(&gate, note: 60, count: 20, from: 2)
        XCTAssertGreaterThan(later, 0)
        let muchLater = gate.hear(60, at: 30)
        XCTAssertEqual(muchLater, 0)
    }
}
