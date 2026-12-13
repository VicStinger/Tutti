import XCTest
import TuttiCore

final class PaletteTests: XCTestCase {
    func testHexRoundTripAndContrast() {
        XCTAssertEqual(RGB(0x1F4FB8).hex, 0x1F4FB8)
        XCTAssertEqual(RGB.black.contrast(with: .white), 21, accuracy: 0.01)
        XCTAssertEqual(RGB.white.contrast(with: .white), 1, accuracy: 0.01)
    }

    func testEveryThemeCanBeRead() {
        for theme in ThemeID.allCases {
            check(Palette.of(theme), theme.name)
        }
    }

    /// Players will pick combinations nobody designed for, including the same colour twice.
    func testAnyPairOfSchoolColoursCanBeRead() {
        let extras: [(name: String, colour: RGB)] = [
            ("Mid grey", RGB(0x808080)), ("Yellow", RGB(0xFFFF00)),
            ("Pure blue", RGB(0x0000FF)), ("Pure green", RGB(0x00FF00)),
        ]
        let colours = Palette.swatches + extras
        for primary in colours {
            for secondary in colours {
                let palette = Palette.of(.school, primary: primary.colour, secondary: secondary.colour)
                check(palette, "\(primary.name) and \(secondary.name)")
            }
        }
    }

    /// The lamp changes colour when a note settles, so "in tune" must not look like the house colour.
    func testInTuneNeverLooksLikeTheHouseColour() {
        func distance(_ a: RGB, _ b: RGB) -> Double {
            let r = (a.red - b.red) * 255
            let g = (a.green - b.green) * 255
            let b2 = (a.blue - b.blue) * 255
            return (r * r + g * g + b2 * b2).squareRoot()
        }
        for theme in ThemeID.allCases {
            let palette = Palette.of(theme)
            // The band themes were drawn before this check existed and stay as people know them.
            let least: Double = theme.isSeasonal ? 80 : 70
            XCTAssertGreaterThan(distance(palette.inTune, palette.accent), least, theme.name)
        }
    }

    func testSeasonalThemesDifferFromEachOther() {
        let backdrops = ThemeID.allCases.map { Palette.of($0).backdrop }
        XCTAssertEqual(Set(backdrops).count, backdrops.count)
        // The seasonal section has both light and dark rooms.
        let seasonal = ThemeID.allCases.filter(\.isSeasonal).map { Palette.of($0).isLight }
        XCTAssertTrue(seasonal.contains(true))
        XCTAssertTrue(seasonal.contains(false))
    }

    func testGreenSchoolsStillSeeWhenTheyAreInTune() {
        let green = Palette.of(.school, primary: RGB(0x111111), secondary: RGB(0x1A8F4C))
        XCTAssertEqual(green.inTune, RGB.white)
        let gold = Palette.of(.school)
        XCTAssertNotEqual(gold.inTune, RGB.white)
    }

    private func check(_ palette: Palette, _ name: String, file: StaticString = #filePath, line: UInt = #line) {
        func need(_ ratio: Double, _ front: RGB, _ back: RGB, _ what: String) {
            let found = front.contrast(with: back)
            XCTAssertGreaterThanOrEqual(found, ratio, "\(name): \(what) is only \(found)", file: file, line: line)
        }

        for back in [palette.lit, palette.backdrop, palette.deep, palette.well, palette.surface] {
            need(7, palette.text, back, "text")
        }
        need(4.5, palette.textSoft, palette.backdrop, "soft text")
        need(4.5, palette.textSoft, palette.well, "soft text on the disc")
        for back in [palette.lit, palette.backdrop, palette.well] {
            need(3, palette.accent, back, "accent")
        }
        need(4.5, palette.onAccent, palette.accent, "label on accent")
        need(3, palette.onAccent, palette.accentDeep, "label on the accent's shadow")
        need(3, palette.onAccent, palette.accentLight, "label on the accent's highlight")
        need(4.5, palette.onInTune, palette.inTune, "label on in-tune")
        for (colour, what) in [(palette.inTune, "in tune"), (palette.flat, "flat"), (palette.sharp, "sharp")] {
            need(3, colour, palette.backdrop, what)
            need(3, colour, palette.well, "\(what) on the disc")
        }
    }
}
