import XCTest
import TuttiCore

final class TempoRampTests: XCTestCase {
    func testStepsEveryFewBarsAndHoldsAtTheGoal() {
        let ramp = TempoRamp(goal: 120, step: 5, every: 2)
        XCTAssertEqual(ramp.tempo(from: 100, afterBars: 0), 100)
        XCTAssertEqual(ramp.tempo(from: 100, afterBars: 1), 100)
        XCTAssertEqual(ramp.tempo(from: 100, afterBars: 2), 105)
        XCTAssertEqual(ramp.tempo(from: 100, afterBars: 7), 115)
        XCTAssertEqual(ramp.tempo(from: 100, afterBars: 8), 120)
        XCTAssertEqual(ramp.tempo(from: 100, afterBars: 400), 120)
    }

    func testAStepThatWouldOvershootLandsOnTheGoal() {
        let ramp = TempoRamp(goal: 120, step: 7, every: 1)
        XCTAssertEqual(ramp.tempo(from: 110, afterBars: 1), 117)
        XCTAssertEqual(ramp.tempo(from: 110, afterBars: 2), 120)
    }

    func testSlowingDown() {
        let ramp = TempoRamp(goal: 80, step: 10, every: 4)
        XCTAssertEqual(ramp.tempo(from: 120, afterBars: 3), 120)
        XCTAssertEqual(ramp.tempo(from: 120, afterBars: 4), 110)
        XCTAssertEqual(ramp.tempo(from: 120, afterBars: 16), 80)
        XCTAssertEqual(ramp.tempo(from: 120, afterBars: 99), 80)
    }

    func testAlreadyAtTheGoal() {
        let ramp = TempoRamp(goal: 100, step: 4, every: 4)
        XCTAssertEqual(ramp.tempo(from: 100, afterBars: 12), 100)
        XCTAssertEqual(ramp.steps(from: 100), 0)
        XCTAssertEqual(ramp.bars(from: 100), 0)
        XCTAssertEqual(ramp.seconds(from: 100, meter: .common), 0)
    }

    func testHowLongTheClimbTakes() {
        let ramp = TempoRamp(goal: 130, step: 10, every: 2)
        XCTAssertEqual(ramp.steps(from: 110), 2)
        XCTAssertEqual(ramp.bars(from: 110), 4)
        // Two bars of four beats at 110, then two at 120.
        let expected: Double = 2 * 4 * 60.0 / 110 + 2 * 4 * 60.0 / 120
        XCTAssertEqual(ramp.seconds(from: 110, meter: .common), expected, accuracy: 1e-9)
    }

    func testValuesStayInRange() {
        let ramp = TempoRamp(goal: 999, step: 0, every: 0)
        XCTAssertEqual(ramp.goal, 260)
        XCTAssertEqual(ramp.step, 1)
        XCTAssertEqual(ramp.every, 1)
        let slow = TempoRamp(goal: 3, step: 500, every: 500)
        XCTAssertEqual(slow.goal, 30)
        XCTAssertEqual(slow.step, 20)
        XCTAssertEqual(slow.every, 16)
    }
}

final class SpeedBuilderSequencerTests: XCTestCase {
    private let rate = 48000.0

    private func make(bpm: Double, ramp: TempoRamp?, meter: Meter = .common) -> ClickSequencer {
        let pattern = ClickPattern(bpm: bpm, meter: meter, divisions: 1, accents: meter.defaultAccents, ramp: ramp)
        var sequencer = ClickSequencer(sampleRate: rate, pattern: pattern)
        sequencer.sound = .click
        sequencer.start()
        return sequencer
    }

    private func render(_ sequencer: inout ClickSequencer, seconds: Double, block: Int = 512) -> [Float] {
        let total = Int(seconds * rate)
        var out = [Float](repeating: 0, count: total)
        out.withUnsafeMutableBufferPointer { buffer in
            var offset = 0
            while offset < total {
                let count = min(block, total - offset)
                sequencer.render(into: UnsafeMutableBufferPointer(rebasing: buffer[offset..<offset + count]))
                offset += count
            }
        }
        return out
    }

    /// Sample indices where a click starts.
    private func onsets(_ samples: [Float]) -> [Int] {
        var result: [Int] = []
        var quiet = 10_000
        for (index, value) in samples.enumerated() {
            if abs(value) > 0.05 {
                if quiet > 2000 { result.append(index) }
                quiet = 0
            } else {
                quiet += 1
            }
        }
        return result
    }

    private func pattern(bpm: Double, ramp: TempoRamp?, accents: [Accent]? = nil, meter: Meter = .common) -> ClickPattern {
        ClickPattern(bpm: bpm, meter: meter, divisions: 1, accents: accents ?? meter.defaultAccents, ramp: ramp)
    }

    func testTheClicksSpeedUpExactlyOnTheBarLine() {
        var sequencer = make(bpm: 120, ramp: TempoRamp(goal: 144, step: 12, every: 2))
        let found = onsets(render(&sequencer, seconds: 12.9, block: 471))

        // Two bars at 120, two at 132, then 144.
        var expected: [Double] = []
        var time = 0.0
        for beat in 0..<80 {
            if time > 12.85 { break }
            expected.append(time)
            let steps: Double = Double((beat / 4) / 2)
            let tempo: Double = min(144, 120 + steps * 12)
            time += 60 / tempo
        }
        XCTAssertEqual(found.count, expected.count)
        for (index, onset) in found.enumerated() where index < expected.count {
            XCTAssertEqual(Double(onset), expected[index] * rate, accuracy: 8, "click \(index)")
        }
    }

    func testTheTempoHoldsAtTheGoal() {
        var sequencer = make(bpm: 100, ramp: TempoRamp(goal: 110, step: 5, every: 1))
        _ = render(&sequencer, seconds: 8)
        XCTAssertEqual(sequencer.pattern.bpm, 110)
    }

    func testWithoutASpeedBuilderTheTempoNeverMoves() {
        var sequencer = make(bpm: 100, ramp: nil)
        _ = render(&sequencer, seconds: 12)
        XCTAssertEqual(sequencer.pattern.bpm, 100)
    }

    func testChangingTheTempoStartsTheSpeedBuilderAgain() {
        let ramp = TempoRamp(goal: 130, step: 10, every: 1)
        var sequencer = make(bpm: 100, ramp: ramp)
        // The first bar lasts 2.4 seconds, so this is the second, at 110.
        _ = render(&sequencer, seconds: 3)
        XCTAssertEqual(sequencer.pattern.bpm, 110)
        sequencer.update(pattern(bpm: 90, ramp: ramp))
        XCTAssertEqual(sequencer.pattern.bpm, 90)
        // The bar in progress ends before the three seconds are up, and the next steps to 100.
        _ = render(&sequencer, seconds: 3)
        XCTAssertEqual(sequencer.pattern.bpm, 100)
    }

    func testOtherChangesDoNotRestartTheSpeedBuilder() {
        let ramp = TempoRamp(goal: 130, step: 10, every: 1)
        var sequencer = make(bpm: 100, ramp: ramp)
        _ = render(&sequencer, seconds: 3)
        XCTAssertEqual(sequencer.pattern.bpm, 110)
        let accents: [Accent] = [.strong, .mute, .mute, .mute]
        sequencer.update(pattern(bpm: 100, ramp: ramp, accents: accents))
        XCTAssertEqual(sequencer.pattern.bpm, 110)
        XCTAssertEqual(sequencer.pattern.accents, accents)
    }

    func testTurningTheSpeedBuilderOffGoesBackToTheDialTempo() {
        var sequencer = make(bpm: 100, ramp: TempoRamp(goal: 130, step: 10, every: 1))
        _ = render(&sequencer, seconds: 3)
        XCTAssertEqual(sequencer.pattern.bpm, 110)
        sequencer.update(pattern(bpm: 100, ramp: nil))
        XCTAssertEqual(sequencer.pattern.bpm, 100)
        XCTAssertNil(sequencer.pattern.ramp)
        _ = render(&sequencer, seconds: 6)
        XCTAssertEqual(sequencer.pattern.bpm, 100)
    }

    func testEachRunStartsAtTheDialTempo() {
        var sequencer = make(bpm: 100, ramp: TempoRamp(goal: 130, step: 10, every: 1))
        _ = render(&sequencer, seconds: 5)
        XCTAssertGreaterThan(sequencer.pattern.bpm, 100)
        sequencer.stop()
        sequencer.start()
        XCTAssertEqual(sequencer.pattern.bpm, 100)
    }

    func testANewMeterKeepsTheTempoTheSpeedBuilderHasReached() {
        let ramp = TempoRamp(goal: 140, step: 10, every: 1)
        var sequencer = make(bpm: 100, ramp: ramp)
        _ = render(&sequencer, seconds: 3)
        XCTAssertEqual(sequencer.pattern.bpm, 110)
        let waltz = Meter.with(id: "3/4")
        sequencer.update(pattern(bpm: 100, ramp: ramp, meter: waltz))
        XCTAssertEqual(sequencer.pattern.bpm, 110)
        _ = render(&sequencer, seconds: 0.6)
        XCTAssertEqual(sequencer.pattern.meter, waltz)
        XCTAssertGreaterThanOrEqual(sequencer.pattern.bpm, 110)
    }
}

final class DeepLinkTests: XCTestCase {
    private func roundTrip(_ link: DeepLink, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(DeepLink(url: link.url), link, "\(link.url)", file: file, line: line)
    }

    func testEveryKindOfLinkSurvivesTheRoundTrip() {
        roundTrip(.tuner)
        roundTrip(.drone(pitchClass: 10, octave: 3))
        roundTrip(.drone(pitchClass: 0, octave: 5))
        roundTrip(.metronome(bpm: 96, meterID: nil, ramp: nil))
        roundTrip(.metronome(bpm: 132, meterID: "5/4 3+2", ramp: nil))
        roundTrip(.metronome(bpm: 80, meterID: "6/8", ramp: TempoRamp(goal: 120, step: 4, every: 8)))
        for meter in Meter.all {
            roundTrip(.metronome(bpm: 90, meterID: meter.id, ramp: nil))
        }
    }

    func testTheLinksLookAsDocumented() {
        XCTAssertEqual(DeepLink.tuner.url.absoluteString, "tutti://tuner")
        XCTAssertEqual(DeepLink.drone(pitchClass: 10, octave: 3).url.absoluteString,
                       "tutti://drone?pitch=10&octave=3")
    }

    func testOtherAppsAndNonsenseAreRefused() {
        XCTAssertNil(DeepLink(url: URL(string: "https://example.com/metronome?bpm=90")!))
        XCTAssertNil(DeepLink(url: URL(string: "tutti://settings")!))
        XCTAssertNil(DeepLink(url: URL(string: "tutti://metronome")!))
        XCTAssertNil(DeepLink(url: URL(string: "tutti://drone?pitch=ten&octave=3")!))
        XCTAssertNil(DeepLink(url: URL(string: "tutti://metronome?bpm=nan")!))
        XCTAssertNil(DeepLink(url: URL(string: "tutti://metronome?bpm=inf")!))
    }

    func testWildValuesAreBroughtBackIntoRange() {
        XCTAssertEqual(DeepLink(url: URL(string: "tutti://metronome?bpm=9999")!),
                       .metronome(bpm: 260, meterID: nil, ramp: nil))
        XCTAssertEqual(DeepLink(url: URL(string: "tutti://metronome?bpm=-5")!),
                       .metronome(bpm: 30, meterID: nil, ramp: nil))
        XCTAssertEqual(DeepLink(url: URL(string: "tutti://drone?pitch=-2&octave=99")!),
                       .drone(pitchClass: 10, octave: 5))
        XCTAssertEqual(DeepLink(url: URL(string: "tutti://metronome?bpm=90&goal=1e300&step=0&every=500")!),
                       .metronome(bpm: 90, meterID: nil, ramp: TempoRamp(goal: 260, step: 1, every: 16)))
    }
}
