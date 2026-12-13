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
        if within(1201, 1226) { found.append(.christmas) }

        switch month {
        case 12, 1, 2: found.append(.winter)
        case 3, 4, 5: found.append(.spring)
        case 6, 7, 8: found.append(.summer)
        default: found.append(.autumn)
        }
        return found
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
