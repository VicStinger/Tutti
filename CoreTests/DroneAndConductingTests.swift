import XCTest
import TuttiCore

final class DroneTests: XCTestCase {
    func testJustIntervalsAndBandDirectorNumbers() {
        let just = Chord.major.frequencies(rootMidi: 58, temperament: .just, a4: 440)
        XCTAssertEqual(just[1] / just[0], 1.25, accuracy: 1e-12)
        XCTAssertEqual(just[2] / just[0], 1.5, accuracy: 1e-12)
        XCTAssertEqual(Chord.major.justAdjustment ?? 0, -13.69, accuracy: 0.01)
        XCTAssertEqual(Chord.minor.justAdjustment ?? 0, 15.64, accuracy: 0.01)
        XCTAssertEqual(Chord.fifth.justAdjustment ?? 0, 1.96, accuracy: 0.01)
        XCTAssertNil(Chord.unison.justAdjustment)
        // Concert B♭ major in equal temperament beats a bit over nine times a second.
        XCTAssertEqual(Chord.major.equalBeatRate(rootMidi: 58, a4: 440) ?? 0, 9.26, accuracy: 0.05)
    }

    func testDroneSoundsWithoutClippingThenFadesOut() {
        var synth = DroneSynth(sampleRate: 48000)
        synth.play(Chord.major.frequencies(rootMidi: 58, temperament: .just, a4: 440), timbre: .warm)
        var buffer = [Float](repeating: 0, count: 24000)
        buffer.withUnsafeMutableBufferPointer { synth.render(into: $0) }
        let peak = buffer.map { abs($0) }.max() ?? 0
        XCTAssertGreaterThan(peak, 0.1)
        XCTAssertLessThanOrEqual(peak, 1)
        synth.stop()
        for _ in 0..<3 {
            buffer = [Float](repeating: 0, count: 24000)
            buffer.withUnsafeMutableBufferPointer { synth.render(into: $0) }
        }
        XCTAssertFalse(synth.isSounding)
        XCTAssertTrue(buffer.allSatisfy { abs($0) < 0.001 })
    }
}

final class ConductingTests: XCTestCase {
    func testBatonLandsOnEveryIctusAndStaysOnStage() {
        for beats in 1...5 {
            for group in [2, 3] {
                for mirrored in [false, true] {
                    let pattern = ConductingPattern(beats: beats, firstGroup: group, mirrored: mirrored)
                    XCTAssertEqual(pattern.ictus.count, beats)
                    for beat in 0..<beats {
                        let start = pattern.position(beat: beat, fraction: 0)
                        let end = pattern.position(beat: beat, fraction: 1)
                        XCTAssertEqual(start.x, pattern.ictus[beat].x, accuracy: 1e-9)
                        XCTAssertEqual(start.y, pattern.ictus[beat].y, accuracy: 1e-9)
                        XCTAssertEqual(end.x, pattern.ictus[(beat + 1) % beats].x, accuracy: 1e-9)
                        XCTAssertEqual(end.y, pattern.ictus[(beat + 1) % beats].y, accuracy: 1e-9)
                        for step in 0...20 {
                            let point = pattern.position(beat: beat, fraction: Double(step) / 20)
                            XCTAssertTrue((0.0...1.0).contains(point.x), "\(beats) beats x \(point.x)")
                            XCTAssertTrue((0.0...1.0).contains(point.y), "\(beats) beats y \(point.y)")
                        }
                    }
                }
            }
        }
    }
}
