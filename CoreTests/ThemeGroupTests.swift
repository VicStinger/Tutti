import XCTest
import TuttiCore

final class ThemeGroupTests: XCTestCase {
    func testEveryThemeIsInExactlyOneGroup() {
        var seen: [ThemeID] = []
        for group in ThemeGroup.allCases {
            seen += group.themes
        }
        XCTAssertEqual(seen.count, ThemeID.allCases.count)
        XCTAssertEqual(Set(seen), Set(ThemeID.allCases))
    }

    func testBandThemesStayApartFromSeasonalOnes() {
        XCTAssertEqual(ThemeGroup.band.themes, [.hall, .sheet, .stadium, .chalk, .pit, .school])
        XCTAssertFalse(ThemeGroup.band.isSeasonal)
        XCTAssertTrue(ThemeGroup.holidays.isSeasonal)
        XCTAssertTrue(ThemeGroup.seasons.isSeasonal)
        for theme in ThemeGroup.band.themes {
            XCTAssertFalse(theme.isSeasonal, theme.name)
        }
    }

    func testTheHolidaysAndSeasonsAskedFor() {
        let holidays = ThemeGroup.holidays.themes
        for wanted in [ThemeID.christmas, .easter, .halloween, .valentine] {
            XCTAssertTrue(holidays.contains(wanted), wanted.name)
        }
        XCTAssertTrue(ThemeGroup.seasons.themes.contains(.summer))
        XCTAssertEqual(Set(ThemeGroup.seasons.themes), Set([ThemeID.winter, .spring, .summer, .autumn]))
    }

    func testNamesAndStoredValuesAreDistinct() {
        let names = ThemeID.allCases.map(\.name)
        XCTAssertEqual(Set(names).count, names.count)
        let raw = ThemeID.allCases.map(\.rawValue)
        XCTAssertEqual(Set(raw).count, raw.count)
        for theme in ThemeID.allCases {
            XCTAssertFalse(theme.summary.isEmpty, theme.name)
            XCTAssertEqual(ThemeID(rawValue: theme.rawValue), theme)
        }
        // These raw values are saved on people's phones, so the first six must never change.
        XCTAssertEqual(ThemeGroup.band.themes.map(\.rawValue), ["hall", "sheet", "stadium", "chalk", "pit", "school"])
    }
}

final class ThemeCalendarTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? calendar.timeZone
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date()
    }

    private func themes(_ year: Int, _ month: Int, _ day: Int) -> [ThemeID] {
        ThemeCalendar.inSeason(on: date(year, month, day), calendar: calendar)
    }

    func testEasterFallsWhereTheAlmanacSaysItDoes() {
        let known: [(year: Int, month: Int, day: Int)] = [
            (2024, 3, 31), (2025, 4, 20), (2026, 4, 5), (2027, 3, 28), (2028, 4, 16), (2038, 4, 25),
        ]
        for easter in known {
            let found = ThemeCalendar.easter(in: easter.year)
            XCTAssertEqual(found.month, easter.month, "\(easter.year)")
            XCTAssertEqual(found.day, easter.day, "\(easter.year)")
        }
    }

    func testHolidaysAreInSeasonAroundTheirDay() {
        XCTAssertTrue(themes(2026, 2, 14).contains(.valentine))
        XCTAssertFalse(themes(2026, 2, 15).contains(.valentine))
        XCTAssertTrue(themes(2026, 3, 17).contains(.stpatrick))
        XCTAssertTrue(themes(2026, 7, 4).contains(.july4))
        XCTAssertTrue(themes(2026, 10, 31).contains(.halloween))
        XCTAssertTrue(themes(2026, 12, 10).contains(.christmas))
        XCTAssertTrue(themes(2026, 12, 25).contains(.christmas))
        XCTAssertFalse(themes(2026, 12, 31).contains(.christmas))
        XCTAssertFalse(themes(2026, 6, 1).contains(.july4))
    }

    func testEasterMovesWithTheYear() {
        // Easter 2026 is April 5th, so the fortnight before starts on March 22nd.
        XCTAssertFalse(themes(2026, 3, 21).contains(.easter))
        XCTAssertTrue(themes(2026, 3, 22).contains(.easter))
        XCTAssertTrue(themes(2026, 4, 5).contains(.easter))
        XCTAssertFalse(themes(2026, 4, 6).contains(.easter))
        // In 2027 it is March 28th.
        XCTAssertTrue(themes(2027, 3, 20).contains(.easter))
        XCTAssertFalse(themes(2027, 4, 5).contains(.easter))
    }

    func testAPhoneSetToAnotherCalendarGetsTheSameAnswer() {
        // In the Japanese calendar the year is a small number, which would throw Easter off.
        var japanese = Calendar(identifier: .japanese)
        japanese.timeZone = calendar.timeZone
        let day = date(2026, 4, 1)
        let found = ThemeCalendar.inSeason(on: day, calendar: japanese)
        XCTAssertEqual(found, ThemeCalendar.inSeason(on: day, calendar: calendar))
        XCTAssertEqual(found, [.easter, .spring])
    }

    func testEveryDayHasExactlyOneSeason() {
        let seasons: Set<ThemeID> = Set(ThemeGroup.seasons.themes)
        for month in 1...12 {
            for day in [1, 10, 15, 28] {
                let found = themes(2026, month, day)
                XCTAssertEqual(found.filter { seasons.contains($0) }.count, 1, "\(month)/\(day)")
            }
        }
        XCTAssertEqual(themes(2026, 12, 10), [.christmas, .winter])
        XCTAssertEqual(themes(2026, 7, 4), [.july4, .summer])
        XCTAssertEqual(themes(2026, 11, 20), [.autumn])
        XCTAssertEqual(themes(2026, 5, 20), [.spring])
        XCTAssertEqual(themes(2027, 1, 20), [.winter])
    }
}
