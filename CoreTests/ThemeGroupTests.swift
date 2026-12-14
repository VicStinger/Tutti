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
        for wanted in [ThemeID.christmas, .easter, .halloween, .valentine, .thanksgiving, .hanukkah, .newyear] {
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
        // Nor may the seasonal ones, which the picker lists in the order the holidays come round.
        XCTAssertEqual(ThemeGroup.holidays.themes.map(\.rawValue),
                       ["valentine", "stpatrick", "easter", "july4", "halloween",
                        "thanksgiving", "hanukkah", "christmas", "newyear"])
        XCTAssertEqual(ThemeGroup.seasons.themes.map(\.rawValue), ["winter", "spring", "summer", "autumn"])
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

        // A Hebrew calendar on the phone must not change what the holidays are called in this one.
        var hebrew = Calendar(identifier: .hebrew)
        hebrew.timeZone = calendar.timeZone
        let night = date(2026, 12, 8)
        XCTAssertEqual(ThemeCalendar.inSeason(on: night, calendar: hebrew), [.hanukkah, .christmas, .winter])
        XCTAssertEqual(ThemeCalendar.inSeason(on: night, calendar: hebrew),
                       ThemeCalendar.inSeason(on: night, calendar: calendar))
    }

    func testThanksgivingIsTheFourthThursdayOfNovember() {
        let known: [(year: Int, day: Int)] = [
            (2020, 26), (2021, 25), (2022, 24), (2023, 23), (2024, 28), (2025, 27), (2026, 26), (2027, 25),
            (2028, 23), (2029, 22), (2030, 28), (2031, 27), (2032, 25), (2033, 24), (2034, 23), (2035, 22),
            (2036, 27), (2037, 26), (2038, 25), (2039, 24), (2040, 22),
        ]
        for thanksgiving in known {
            let found = ThemeCalendar.thanksgiving(in: thanksgiving.year)
            XCTAssertEqual(found.month, 11, "\(thanksgiving.year)")
            XCTAssertEqual(found.day, thanksgiving.day, "\(thanksgiving.year)")
        }
    }

    func testThanksgivingIsInSeasonForTheFortnightBefore() {
        // Thanksgiving 2026 is November 26th.
        XCTAssertFalse(themes(2026, 11, 11).contains(.thanksgiving))
        XCTAssertTrue(themes(2026, 11, 12).contains(.thanksgiving))
        XCTAssertTrue(themes(2026, 11, 26).contains(.thanksgiving))
        XCTAssertFalse(themes(2026, 11, 27).contains(.thanksgiving))
        // In 2027 it is the 25th, so the window moves with it.
        XCTAssertFalse(themes(2027, 11, 10).contains(.thanksgiving))
        XCTAssertTrue(themes(2027, 11, 11).contains(.thanksgiving))
        XCTAssertFalse(themes(2026, 10, 31).contains(.thanksgiving))
    }

    /// Dates worked out independently with a Hebrew calendar library. The first day of Hanukkah is the 25th
    /// of Kislev, and the first candle is lit the evening before.
    func testHanukkahFallsWhereTheHebrewCalendarSaysItDoes() {
        let known: [(year: Int, month: Int, day: Int)] = [
            (2020, 12, 11), (2021, 11, 29), (2022, 12, 19), (2023, 12, 8), (2024, 12, 26), (2025, 12, 15),
            (2026, 12, 5), (2027, 12, 25), (2028, 12, 13), (2029, 12, 2), (2030, 12, 21), (2031, 12, 10),
            (2032, 11, 28), (2033, 12, 17), (2034, 12, 7), (2035, 12, 26), (2036, 12, 14), (2037, 12, 3),
            (2038, 12, 22), (2039, 12, 12), (2040, 11, 30),
        ]
        for hanukkah in known {
            let found = ThemeCalendar.hanukkah(in: hanukkah.year)
            XCTAssertEqual(found.month, hanukkah.month, "\(hanukkah.year)")
            XCTAssertEqual(found.day, hanukkah.day, "\(hanukkah.year)")
        }
    }

    func testHanukkahIsInSeasonForTheWeekBeforeAndTheEightDays() {
        // The 25th of Kislev 5787 is December 5th, 2026.
        XCTAssertFalse(themes(2026, 11, 27).contains(.hanukkah))
        XCTAssertTrue(themes(2026, 11, 28).contains(.hanukkah))
        XCTAssertTrue(themes(2026, 12, 5).contains(.hanukkah))
        XCTAssertTrue(themes(2026, 12, 12).contains(.hanukkah))
        XCTAssertTrue(themes(2026, 12, 13).contains(.hanukkah))
        XCTAssertFalse(themes(2026, 12, 14).contains(.hanukkah))
        XCTAssertFalse(themes(2026, 6, 1).contains(.hanukkah))
        // In 2027 it starts on Christmas Day, so it carries over into January.
        XCTAssertFalse(themes(2027, 12, 17).contains(.hanukkah))
        XCTAssertTrue(themes(2027, 12, 18).contains(.hanukkah))
        XCTAssertTrue(themes(2028, 1, 2).contains(.hanukkah))
        XCTAssertFalse(themes(2028, 1, 3).contains(.hanukkah))
    }

    func testHanukkahAndThanksgivingCanFallTogether() {
        // They met on November 28th, 2013, and the weeks leading up to them overlap in 2021.
        XCTAssertEqual(themes(2013, 11, 28), [.thanksgiving, .hanukkah, .autumn])
        XCTAssertEqual(themes(2021, 11, 25), [.thanksgiving, .hanukkah, .autumn])
    }

    func testNewYearsIsInSeasonFromTheDayAfterChristmas() {
        XCTAssertFalse(themes(2026, 12, 26).contains(.newyear))
        XCTAssertTrue(themes(2026, 12, 27).contains(.newyear))
        XCTAssertTrue(themes(2026, 12, 31).contains(.newyear))
        XCTAssertTrue(themes(2027, 1, 1).contains(.newyear))
        XCTAssertTrue(themes(2027, 1, 2).contains(.newyear))
        XCTAssertFalse(themes(2027, 1, 3).contains(.newyear))
        // Christmas ends where New Year's begins, so the two never overlap.
        for day in 1...31 {
            XCTAssertFalse(themes(2026, 12, day).contains(.christmas) && themes(2026, 12, day).contains(.newyear), "\(day)")
        }
    }

    func testEveryDayHasExactlyOneSeason() {
        let seasons: Set<ThemeID> = Set(ThemeGroup.seasons.themes)
        for month in 1...12 {
            for day in [1, 10, 15, 28] {
                let found = themes(2026, month, day)
                XCTAssertEqual(found.filter { seasons.contains($0) }.count, 1, "\(month)/\(day)")
            }
        }
        XCTAssertEqual(themes(2026, 12, 10), [.hanukkah, .christmas, .winter])
        XCTAssertEqual(themes(2026, 12, 20), [.christmas, .winter])
        XCTAssertEqual(themes(2026, 12, 29), [.newyear, .winter])
        XCTAssertEqual(themes(2026, 7, 4), [.july4, .summer])
        XCTAssertEqual(themes(2026, 11, 5), [.autumn])
        XCTAssertEqual(themes(2026, 11, 20), [.thanksgiving, .autumn])
        XCTAssertEqual(themes(2026, 5, 20), [.spring])
        XCTAssertEqual(themes(2027, 1, 20), [.winter])
    }
}
