import XCTest
import TuttiCore

final class TuningNoteTests: XCTestCase {
    private func written(_ id: String) -> [String] {
        let instrument = Instrument.with(id: id)
        return TuningNote.band.map { $0.writtenName(for: instrument) }
    }

    func testTheBandTunesToBFlatFAndA() {
        XCTAssertEqual(TuningNote.band.map(\.concertName), ["B♭", "F", "A"])
    }

    func testConcertInstrumentsReadTheSameNotes() {
        XCTAssertEqual(written("concert"), ["B♭", "F", "A"])
        XCTAssertEqual(written("flute"), ["B♭", "F", "A"])
        XCTAssertEqual(written("trombone"), ["B♭", "F", "A"])
        XCTAssertEqual(written("tuba"), ["B♭", "F", "A"])
    }

    func testPiccoloOnlyMovesAnOctave() {
        XCTAssertEqual(written("piccolo"), ["B♭", "F", "A"])
    }

    func testBFlatInstrumentsReadAWholeToneUp() {
        XCTAssertEqual(written("bb-clarinet"), ["C", "G", "B"])
        XCTAssertEqual(written("trumpet"), ["C", "G", "B"])
        XCTAssertEqual(written("tenor-sax"), ["C", "G", "B"])
        XCTAssertEqual(written("bass-clarinet"), ["C", "G", "B"])
    }

    func testEFlatInstrumentsReadAMajorSixthUp() {
        XCTAssertEqual(written("alto-sax"), ["G", "D", "F♯"])
        XCTAssertEqual(written("alto-clarinet"), ["G", "D", "F♯"])
        XCTAssertEqual(written("bari-sax"), ["G", "D", "F♯"])
    }

    func testEFlatClarinetReadsAMinorThirdDown() {
        XCTAssertEqual(written("eb-clarinet"), ["G", "D", "F♯"])
    }

    func testFInstrumentsReadAFifthUp() {
        XCTAssertEqual(written("horn"), ["F", "C", "E"])
        XCTAssertEqual(written("english-horn"), ["F", "C", "E"])
    }

    func testEveryNoteHasALinkToTheDrone() {
        XCTAssertEqual(TuningNote.bFlat.link, .drone(pitchClass: 10, octave: 3))
        XCTAssertEqual(TuningNote.f.link, .drone(pitchClass: 5, octave: 3))
        XCTAssertEqual(TuningNote.a.link, .drone(pitchClass: 9, octave: 4))
        XCTAssertEqual(DeepLink(url: TuningNote.a.link.url), TuningNote.a.link)
    }

    func testTheNotesAreWhereTheDroneScreenPutsThem() {
        XCTAssertEqual(TuningNote.bFlat.midi, 58)
        XCTAssertEqual(TuningNote.f.midi, 53)
        XCTAssertEqual(TuningNote.a.midi, 69)
    }
}

final class TempoPresetTests: XCTestCase {
    func testPlainTemposAreRead() {
        let presets = TempoPreset.parse("72 96 120 144")
        XCTAssertEqual(presets, TempoPreset.standard)
        XCTAssertTrue(presets.allSatisfy { !$0.isSpeedBuilder })
    }

    func testCommasAndLineBreaksWorkToo() {
        XCTAssertEqual(TempoPreset.parse("60, 90,120\n150").map(\.bpm), [60, 90, 120, 150])
    }

    func testARampIsASpeedBuilder() {
        let presets = TempoPreset.parse("72, 80>120, 144")
        XCTAssertEqual(presets.count, 3)
        XCTAssertEqual(presets[1].bpm, 80)
        XCTAssertEqual(presets[1].goal, 120)
        XCTAssertEqual(presets[1].title, "80→120")
        XCTAssertNil(presets[0].goal)
    }

    func testHyphensAndArrowsMeanTheSame() {
        let expected = TempoPreset(bpm: 80, goal: 120)
        XCTAssertEqual(TempoPreset.parse("80>120"), [expected])
        XCTAssertEqual(TempoPreset.parse("80-120"), [expected])
        XCTAssertEqual(TempoPreset.parse("80–120"), [expected])
        XCTAssertEqual(TempoPreset.parse("80→120"), [expected])
    }

    func testAClimbCanAlsoGoDown() {
        let preset = TempoPreset.parse("140>100")[0]
        XCTAssertEqual(preset.bpm, 140)
        XCTAssertEqual(preset.goal, 100)
    }

    func testJunkAndOutOfRangeTemposAreSkipped() {
        XCTAssertEqual(TempoPreset.parse("abc 96 9999 0 120 29 261 1>2>3 >").map(\.bpm), [96, 120])
        XCTAssertEqual(TempoPreset.parse("nan inf 100").map(\.bpm), [100])
        XCTAssertTrue(TempoPreset.parse("").isEmpty)
    }

    func testARampToItselfIsJustATempo() {
        XCTAssertEqual(TempoPreset.parse("100>100"), [TempoPreset(bpm: 100)])
    }

    func testOnlyAsManyAsFit() {
        XCTAssertEqual(TempoPreset.parse("60 70 80 90 100 110 120 130", limit: 6).count, 6)
        XCTAssertEqual(TempoPreset.parse("60 70 80 90", limit: 1).map(\.bpm), [60])
    }

    func testLinksSetTheTempoMeterAndRamp() {
        XCTAssertEqual(TempoPreset(bpm: 96).link(meterID: "3/4"),
                       .metronome(bpm: 96, meterID: "3/4", ramp: nil))
        XCTAssertEqual(TempoPreset(bpm: 80, goal: 120).link(meterID: nil),
                       .metronome(bpm: 80, meterID: nil, ramp: TempoRamp(goal: 120, step: 4, every: 4)))
    }

    func testLinksSurviveTheTripThroughAURL() {
        for preset in TempoPreset.parse("72 80>120 200") {
            let link = preset.link(meterID: "6/8")
            XCTAssertEqual(DeepLink(url: link.url), link)
        }
    }
}
