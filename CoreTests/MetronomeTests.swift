import XCTest
import TuttiCore

final class MeterTests: XCTestCase {
    func testBeatsAddUpToTheTimeSignature() {
        for meter in Meter.all {
            let quartersPerUnit: Double
            switch meter.unit {
            case .eighth: quartersPerUnit = 0.5
            case .quarter: quartersPerUnit = 1
            case .dottedQuarter: quartersPerUnit = 1.5
            case .half: quartersPerUnit = 2
            }
            let units: Double = meter.beats.reduce(0, +)
            let quarters: Double = Double(meter.top) * 4 / Double(meter.bottom)
            XCTAssertEqual(units * quartersPerUnit, quarters, accuracy: 1e-9, meter.id)
            XCTAssertEqual(meter.defaultAccents.count, meter.beatCount)
        }
        XCTAssertEqual(Set(Meter.all.map(\.id)).count, Meter.all.count)
    }

    func testMixedMeterSubdivisions() {
        let seven = Meter.with(id: "7/8 2+2+3")
        XCTAssertEqual((0..<3).map { seven.clicks(inBeat: $0, divisions: 2) }, [2, 2, 3])
        XCTAssertEqual(seven.clicks(inBeat: 2, divisions: 1), 1)
        XCTAssertEqual(Meter.with(id: "6/8").clicks(inBeat: 0, divisions: 3), 3)
    }
}

final class ClickSequencerTests: XCTestCase {
    private let rate = 48000.0

    private func make(bpm: Double, meter: Meter = .common, divisions: Int = 1, accents: [Accent]? = nil) -> ClickSequencer {
        let pattern = ClickPattern(bpm: bpm, meter: meter, divisions: divisions, accents: accents ?? meter.defaultAccents)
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

    func testClicksStayOnTheGridWithoutDrift() {
        var sequencer = make(bpm: 132)
        let found = onsets(render(&sequencer, seconds: 19.9, block: 471))
        XCTAssertEqual(found.count, 44)
        for (beat, onset) in found.enumerated() {
            XCTAssertEqual(Double(onset), Double(beat) * rate * 60 / 132, accuracy: 8, "beat \(beat)")
        }
    }

    func testSubdivisionsAndMutedBeats() {
        var eighths = make(bpm: 120, divisions: 2)
        XCTAssertEqual(onsets(render(&eighths, seconds: 3.9)).count, 16)
        var muted = make(bpm: 120, accents: [.strong, .mute, .normal, .mute])
        XCTAssertEqual(onsets(render(&muted, seconds: 1.9)).count, 2)
    }

    func testTempoChangeKeepsThePlaceInTheBeat() {
        var sequencer = make(bpm: 60)
        var audio = render(&sequencer, seconds: 0.5)
        sequencer.update(ClickPattern(bpm: 120, meter: .common, divisions: 1, accents: Meter.common.defaultAccents))
        audio += render(&sequencer, seconds: 0.5)
        let found = onsets(audio)
        XCTAssertEqual(found.count, 2)
        XCTAssertEqual(Double(found.last ?? 0), 0.75 * rate, accuracy: 8)
    }

    func testNewMeterWaitsForTheNextBeat() {
        var sequencer = make(bpm: 120)
        _ = render(&sequencer, seconds: 0.75)
        let waltz = Meter.with(id: "3/4")
        sequencer.update(ClickPattern(bpm: 120, meter: waltz, divisions: 1, accents: waltz.defaultAccents))
        XCTAssertEqual(sequencer.pattern.meter, .common)
        XCTAssertEqual(sequencer.position.beat, 1)
        _ = render(&sequencer, seconds: 0.35)
        XCTAssertEqual(sequencer.pattern.meter, waltz)
        XCTAssertEqual(sequencer.position.beat, 0)
    }

    func testPositionCanBeProjectedForwardsAndBackwards() {
        let pattern = ClickPattern(bpm: 120, meter: .common, divisions: 1, accents: Meter.common.defaultAccents)
        let position = ClickPosition(running: true, beat: 3, fraction: 0.5, serial: 7)
        let later = position.advanced(by: 0.5, in: pattern)
        XCTAssertEqual(later.beat, 0)
        XCTAssertEqual(later.serial, 8)
        XCTAssertEqual(later.fraction, 0.5, accuracy: 1e-9)
        let earlier = position.advanced(by: -0.5, in: pattern)
        XCTAssertEqual(earlier.beat, 2)
        XCTAssertEqual(earlier.fraction, 0.5, accuracy: 1e-9)
        let start = ClickPosition(running: true, beat: 0, fraction: 0.1, serial: 0).advanced(by: -1, in: pattern)
        XCTAssertEqual(start.beat, 0)
        XCTAssertEqual(start.fraction, 0)
    }

    func testStoppedSequencerIsSilent() {
        var sequencer = make(bpm: 120)
        sequencer.stop()
        XCTAssertTrue(render(&sequencer, seconds: 1).allSatisfy { $0 == 0 })
        XCTAssertFalse(sequencer.position.running)
    }
}

final class TempoTests: XCTestCase {
    func testTapTempo() {
        var tap = TapTempo()
        XCTAssertNil(tap.tap(at: 10))
        XCTAssertEqual(tap.tap(at: 10.5), 120)
        XCTAssertEqual(tap.tap(at: 11.0), 120)
        XCTAssertNil(tap.tap(at: 20), "a long pause starts again")
        XCTAssertEqual(tap.tap(at: 21), 60)
    }

    func testMarkings() {
        XCTAssertEqual(Tempo.marking(for: 50), "Largo")
        XCTAssertEqual(Tempo.marking(for: 96), "Andante")
        XCTAssertEqual(Tempo.marking(for: 132), "Allegro")
        XCTAssertEqual(Tempo.clamp(999), 260)
        XCTAssertEqual(Tempo.clamp(1), 30)
    }
}
