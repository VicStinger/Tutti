import XCTest
import TuttiCore

final class PitchDetectorTests: XCTestCase {
    func testSustainedTonesAcrossTheBandAreAccurate() {
        for sampleRate in [44100.0, 48000.0] {
            let detector = PitchDetector(sampleRate: sampleRate)
            for profile in instrumentProfiles {
                // C1 (below a tuba's low F) up to C7.
                for midi in stride(from: 24, through: 96, by: 4) {
                    let frequency = Pitch.frequency(forMidi: Double(midi) + 0.13)
                    if frequency > 1900 && profile.name != "sine" && profile.name != "flute" { continue }
                    let samples = tone(frequency, sampleRate: sampleRate, harmonics: profile.harmonics)
                    guard let estimate = detector.detect(samples) else {
                        XCTFail("No pitch for \(profile.name) at \(frequency) Hz, \(sampleRate)")
                        continue
                    }
                    XCTAssertEqual(Pitch.cents(from: frequency, to: estimate.frequency), 0, accuracy: 2.5,
                                   "\(profile.name) at \(frequency) Hz, sample rate \(sampleRate)")
                }
            }
        }
    }

    func testSilenceAndNoiseGiveNoPitch() {
        let detector = PitchDetector(sampleRate: 48000)
        XCTAssertNil(detector.detect([Float](repeating: 0, count: 4096)))
        var random = SeededRandom(seed: 7)
        for _ in 0..<20 {
            let noise = (0..<4096).map { _ in Float(random.next() * 0.1 - 0.05) }
            XCTAssertNil(detector.detect(noise))
        }
    }

    func testShortBufferIsRejected() {
        XCTAssertNil(PitchDetector(sampleRate: 48000).detect([0.1, 0.2, 0.3]))
    }
}

final class NoteTests: XCTestCase {
    func testConcertAAndSpelling() {
        XCTAssertEqual(Pitch.midi(forFrequency: 440), 69, accuracy: 1e-9)
        XCTAssertEqual(Pitch.frequency(forMidi: 69, a4: 442), 442, accuracy: 1e-9)
        XCTAssertEqual(NoteName(midi: 58).text, "B♭3")
        XCTAssertEqual(NoteName(midi: 60).text, "C4")
        XCTAssertEqual(NoteName(midi: 61).text, "C♯4")
        XCTAssertEqual(NoteName(midi: 71).text, "B4")
        XCTAssertEqual(NoteName(midi: 63, spelling: .sharps).text, "D♯4")
        XCTAssertEqual(NoteName(midi: 66, spelling: .flats).text, "G♭4")
    }

    func testBandTransposition() {
        // (instrument, concert note that is sounding, note on the player's part)
        let cases: [(String, Int, String)] = [
            ("bb-clarinet", 58, "C4"),
            ("trumpet", 58, "C4"),
            ("bass-clarinet", 46, "C4"),
            ("tenor-sax", 58, "C5"),
            ("alto-sax", 63, "C5"),
            ("bari-sax", 51, "C5"),
            ("horn", 53, "C4"),
            ("eb-clarinet", 75, "C5"),
            ("piccolo", 84, "C5"),
            ("tuba", 34, "B♭1"),
        ]
        for (id, concert, written) in cases {
            let instrument = Instrument.with(id: id)
            XCTAssertEqual(instrument.id, id)
            XCTAssertEqual(NoteName(midi: instrument.writtenMidi(forConcert: concert)).text, written, id)
        }
        XCTAssertEqual(Set(Instrument.all.map(\.id)).count, Instrument.all.count)
    }
}

final class PitchTrackerTests: XCTestCase {
    private func estimate(_ frequency: Double) -> PitchEstimate {
        PitchEstimate(frequency: frequency, clarity: 0.99, rms: 0.1)
    }

    func testNeedsTwoAgreeingFramesThenReads() {
        var tracker = PitchTracker()
        XCTAssertNil(tracker.push(estimate(440), a4: 440))
        let reading = tracker.push(estimate(440), a4: 440)
        XCTAssertEqual(reading?.midi, 69)
        XCTAssertEqual(reading?.cents ?? 99, 0, accuracy: 0.01)
    }

    func testOneOffGlitchIsIgnored() {
        var tracker = PitchTracker()
        for _ in 0..<3 { tracker.push(estimate(440), a4: 440) }
        XCTAssertEqual(tracker.push(estimate(880), a4: 440)?.midi, 69)
        XCTAssertEqual(tracker.push(estimate(440), a4: 440)?.midi, 69)
    }

    func testFollowsANewNoteAndReleasesOnSilence() {
        var tracker = PitchTracker()
        for _ in 0..<3 { tracker.push(estimate(440), a4: 440) }
        tracker.push(estimate(466.16), a4: 440)
        XCTAssertEqual(tracker.push(estimate(466.16), a4: 440)?.midi, 70)
        for _ in 0..<5 { XCTAssertNotNil(tracker.push(nil, a4: 440)) }
        XCTAssertNil(tracker.push(nil, a4: 440))
    }

    func testCalibrationShiftsTheReading() {
        var tracker = PitchTracker()
        tracker.push(estimate(440), a4: 442)
        let reading = tracker.push(estimate(440), a4: 442)
        XCTAssertEqual(reading?.cents ?? 0, -7.85, accuracy: 0.1)
    }
}
