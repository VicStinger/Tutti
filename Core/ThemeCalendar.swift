import Foundation

/// When each seasonal theme is at its best, so the picker can point out what suits today.
public enum ThemeCalendar {
    /// Easter Sunday in `year`, worked out for the Gregorian calendar.
    public static func easter(in year: Int) -> (month: Int, day: Int) {
        let a: Int = year % 19
        let b: Int = year / 100
        let c: Int = year % 100
        let d: Int = b / 4
        let e: Int = b % 4
        let f: Int = (b + 8) / 25
        let g: Int = (b - f + 1) / 3
        let h: Int = (19 * a + b - d - g + 15) % 30
        let i: Int = c / 4
        let k: Int = c % 4
        let l: Int = (32 + 2 * e + 2 * i - h - k) % 7
        let m: Int = (a + 11 * h + 22 * l) / 451
        let sum: Int = h + l - 7 * m + 114
        return (month: sum / 31, day: sum % 31 + 1)
    }

    /// US Thanksgiving in `year`: the fourth Thursday of November.
    public static func thanksgiving(in year: Int) -> (month: Int, day: Int) {
        // Day numbers leave a remainder of 3 on division by 7 when they are Thursdays.
        let first: Int = dayNumber(year: year, month: 11, day: 1)
        let toThursday: Int = (3 - first % 7 + 7) % 7
        return (month: 11, day: 1 + toThursday + 21)
    }

    /// The first day of Hanukkah, the 25th of Kislev, in the Gregorian calendar. It falls in the autumn
    /// of `year`, anywhere from late November to late December. Hanukkah then runs for eight days, and
    /// its first evening is the evening before this date.
    public static func hanukkah(in year: Int) -> (month: Int, day: Int) {
        let date = gregorianDate(ofDayNumber: firstDayOfHanukkah(in: year))
        return (month: date.month, day: date.day)
    }

    /// The seasonal themes that suit `date`: a holiday if one is near, then the season.
    /// Seasons are the northern hemisphere's, by whole months.
    public static func inSeason(on date: Date, calendar: Calendar = .current) -> [ThemeID] {
        // Holidays and seasons are named in the Gregorian calendar, even when the phone is set to
        // another one (Buddhist, Japanese, Hebrew), so the day is read in that calendar's time zone.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let calendar = gregorian
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return [] }

        // February 14th is 214, so a range of days is a range of numbers.
        let today: Int = month * 100 + day
        func within(_ from: Int, _ to: Int) -> Bool {
            today >= from && today <= to
        }

        var found: [ThemeID] = []
        if within(201, 214) { found.append(.valentine) }
        if within(301, 317) { found.append(.stpatrick) }
        if let away = daysBeforeEaster(year: year, month: month, day: day, calendar: calendar),
           away >= 0, away <= 14 {
            found.append(.easter)
        }
        if within(620, 705) { found.append(.july4) }
        if within(1001, 1031) { found.append(.halloween) }
        // The fortnight before Thanksgiving, which falls between November 22nd and 28th.
        let thanksgiving = thanksgiving(in: year)
        if within(1100 + thanksgiving.day - 14, 1100 + thanksgiving.day) { found.append(.thanksgiving) }
        // The week before the first candle, through the eight days and the day after. January still
        // has the Hanukkah of the December before.
        let todayNumber: Int = dayNumber(year: year, month: month, day: day)
        for autumn in [year, year - 1] {
            let sinceFirstDay: Int = todayNumber - firstDayOfHanukkah(in: autumn)
            if sinceFirstDay >= -7 && sinceFirstDay <= 8 {
                found.append(.hanukkah)
                break
            }
        }
        if within(1201, 1226) { found.append(.christmas) }
        if within(1227, 1231) || within(101, 102) { found.append(.newyear) }

        switch month {
        case 12, 1, 2: found.append(.winter)
        case 3, 4, 5: found.append(.spring)
        case 6, 7, 8: found.append(.summer)
        default: found.append(.autumn)
        }
        return found
    }

    // MARK: Counting days

    /// The Julian day number of a Gregorian date: days counted on from one starting point, so that the
    /// gap between two dates is a subtraction.
    private static func dayNumber(year: Int, month: Int, day: Int) -> Int {
        let a: Int = (14 - month) / 12
        let y: Int = year + 4800 - a
        let m: Int = month + 12 * a - 3
        return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    /// The Gregorian date of a Julian day number.
    private static func gregorianDate(ofDayNumber number: Int) -> (year: Int, month: Int, day: Int) {
        let a: Int = number + 32044
        let b: Int = (4 * a + 3) / 146097
        let c: Int = a - 146097 * b / 4
        let d: Int = (4 * c + 3) / 1461
        let e: Int = c - 1461 * d / 4
        let m: Int = (5 * e + 2) / 153
        return (year: 100 * b + d - 4800 + m / 10,
                month: m + 3 - 12 * (m / 10),
                day: e - (153 * m + 2) / 5 + 1)
    }

    // MARK: The Hebrew calendar

    /// The day number of the 25th of Kislev in the Hebrew year that begins in the autumn of the Gregorian
    /// `year`. This is worked out from the molad (the calendar's own new moon) and the rules that
    /// keep Yom Kippur off the wrong days, so it needs no calendar from the phone.
    private static func firstDayOfHanukkah(in year: Int) -> Int {
        let hebrewYear: Int = year + 3761
        let start: Int = hebrewNewYear(hebrewYear)
        let length: Int = hebrewNewYear(hebrewYear + 1) - start
        // Heshvan has thirty days in a "complete" year, which is 355 or 385 days long.
        let heshvan: Int = length % 10 == 5 ? 30 : 29
        // Tishri has thirty days; the 25th of Kislev is twenty-four days into the third month.
        return 347998 + start + 30 + heshvan + 24
    }

    /// The day of the Hebrew new year, Rosh Hashanah, counted from the calendar's starting point.
    private static func hebrewNewYear(_ year: Int) -> Int {
        let last: Int = firstTry(year - 1)
        let present: Int = firstTry(year)
        let next: Int = firstTry(year + 1)
        // Two more rules push the new year back when it would make a year too short or too long.
        if next - present == 356 { return present + 2 }
        if present - last == 382 { return present + 1 }
        return present
    }

    /// The new year's day before the last two rules: the molad, moved off the days it may not fall on.
    private static func firstTry(_ year: Int) -> Int {
        let months: Int = (235 * year - 234) / 19
        let parts: Int = 12084 + 13753 * months
        var day: Int = months * 29 + parts / 25920
        if (3 * (day + 1)) % 7 < 3 { day += 1 }
        return day
    }

    /// Whole days from the given day to that year's Easter Sunday; negative once it has passed.
    private static func daysBeforeEaster(year: Int, month: Int, day: Int, calendar: Calendar) -> Int? {
        let easter = easter(in: year)
        guard let today = calendar.date(from: DateComponents(year: year, month: month, day: day)),
              let sunday = calendar.date(from: DateComponents(year: year, month: easter.month, day: easter.day))
        else { return nil }
        return calendar.dateComponents([.day], from: today, to: sunday).day
    }
}
