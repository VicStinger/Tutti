import Foundation

/// An sRGB colour that can be measured, so every theme can be tested for legibility.
public struct RGB: Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = min(1, max(0, red))
        self.green = min(1, max(0, green))
        self.blue = min(1, max(0, blue))
    }

    public init(_ hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    public var hex: UInt32 {
        let r = UInt32((red * 255).rounded())
        let g = UInt32((green * 255).rounded())
        let b = UInt32((blue * 255).rounded())
        return r << 16 | g << 8 | b
    }

    public static let black = RGB(0x000000)
    public static let white = RGB(0xFFFFFF)

    /// WCAG relative luminance, from 0 for black to 1 for white.
    public var luminance: Double {
        func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let r: Double = 0.2126 * linear(red)
        let g: Double = 0.7152 * linear(green)
        let b: Double = 0.0722 * linear(blue)
        return r + g + b
    }

    /// WCAG contrast ratio, from 1 (identical) to 21 (black on white).
    public func contrast(with other: RGB) -> Double {
        let a = luminance
        let b = other.luminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    public func mixed(with other: RGB, by amount: Double) -> RGB {
        RGB(red: red + (other.red - red) * amount,
            green: green + (other.green - green) * amount,
            blue: blue + (other.blue - blue) * amount)
    }

    /// Whether the eye would call this a green.
    var isGreen: Bool {
        let top = max(red, green, blue)
        let bottom = min(red, green, blue)
        guard top > 0, (top - bottom) / top > 0.25, green == top else { return false }
        // Between yellow-green and blue-green.
        let lean: Double = (blue - red) / (top - bottom)
        return lean > -0.75 && lean < 0.75
    }

    /// Darkened, if need be, until no brighter than `limit`.
    func darkened(to limit: Double) -> RGB {
        var result = self
        var steps = 0
        while result.luminance > limit && steps < 80 {
            result = result.mixed(with: .black, by: 0.06)
            steps += 1
        }
        return result
    }

    /// Lifted towards white until it reads against `background`.
    func lifted(on background: RGB, to ratio: Double) -> RGB {
        var result = self
        var steps = 0
        while result.contrast(with: background) < ratio && steps < 80 {
            result = result.mixed(with: .white, by: 0.06)
            steps += 1
        }
        return result
    }
}

/// The three kinds of theme. The theme picker keeps the band's own themes apart
/// from the seasonal ones, and splits the seasonal ones into holidays and seasons.
public enum ThemeGroup: String, CaseIterable, Sendable {
    case band
    case holidays
    case seasons

    public var title: String {
        switch self {
        case .band: return "Band"
        case .holidays: return "Holidays"
        case .seasons: return "Seasons"
        }
    }

    public var themes: [ThemeID] {
        ThemeID.allCases.filter { $0.group == self }
    }

    /// Holidays and seasons share the Seasonal section of the picker.
    public var isSeasonal: Bool { self != .band }
}

public enum ThemeID: String, CaseIterable, Sendable {
    // The band's own themes.
    case hall
    case sheet
    case stadium
    case chalk
    case pit
    case school
    // Holidays, in the order they come round.
    case valentine
    case stpatrick
    case easter
    case july4
    case halloween
    case thanksgiving
    case hanukkah
    case christmas
    case newyear
    // The seasons.
    case winter
    case spring
    case summer
    case autumn

    public var group: ThemeGroup {
        switch self {
        case .hall, .sheet, .stadium, .chalk, .pit, .school:
            return .band
        case .valentine, .stpatrick, .easter, .july4, .halloween, .thanksgiving, .hanukkah, .christmas, .newyear:
            return .holidays
        case .winter, .spring, .summer, .autumn:
            return .seasons
        }
    }

    public var isSeasonal: Bool { group.isSeasonal }

    public var name: String {
        switch self {
        case .hall: return "Concert Hall"
        case .sheet: return "Sheet Music"
        case .stadium: return "Friday Night"
        case .chalk: return "Chalkboard"
        case .pit: return "Pit Light"
        case .school: return "School Colors"
        case .valentine: return "Valentine's Day"
        case .stpatrick: return "St. Patrick's Day"
        case .easter: return "Easter"
        case .july4: return "Fourth of July"
        case .halloween: return "Halloween"
        case .thanksgiving: return "Thanksgiving"
        case .hanukkah: return "Hanukkah"
        case .christmas: return "Christmas"
        case .newyear: return "New Year's"
        case .winter: return "Winter"
        case .spring: return "Spring"
        case .summer: return "Summer"
        case .autumn: return "Autumn"
        }
    }

    public var summary: String {
        switch self {
        case .hall: return "Velvet and brass"
        case .sheet: return "Ink on paper"
        case .stadium: return "Marching season"
        case .chalk: return "The band room"
        case .pit: return "Red, for dark shows"
        case .school: return "Pick your own two"
        case .valentine: return "Hearts and roses"
        case .stpatrick: return "Shamrocks and gold"
        case .easter: return "Eggs and spring flowers"
        case .july4: return "Stars and fireworks"
        case .halloween: return "A haunted harvest moon"
        case .thanksgiving: return "A warm harvest table"
        case .hanukkah: return "Candles, dreidels and stars"
        case .christmas: return "Snow, lights and holly"
        case .newyear: return "Midnight, confetti and gold"
        case .winter: return "Snowfall and pines"
        case .spring: return "Blossoms and rain"
        case .summer: return "Sunset by the sea"
        case .autumn: return "Leaves on the turn"
        }
    }
}

/// Every colour a theme uses.
public struct Palette: Hashable, Sendable {
    /// The middle of the room, its walls and its corners.
    public var lit: RGB
    public var backdrop: RGB
    public var deep: RGB
    /// Recessed faces: the disc, note buttons, beat markers.
    public var well: RGB
    /// Rows and cards in sheets.
    public var surface: RGB
    public var text: RGB
    public var textSoft: RGB
    /// The house colour, its highlight and shadow, and what is written on it.
    public var accent: RGB
    public var accentLight: RGB
    public var accentDeep: RGB
    public var onAccent: RGB
    public var inTune: RGB
    public var onInTune: RGB
    public var flat: RGB
    public var sharp: RGB
    /// Two colours for scenery and details: paint, stripes, tape.
    public var trim: RGB
    public var second: RGB

    public var isLight: Bool { backdrop.luminance > 0.5 }
}

extension Palette {
    public static let defaultPrimary = RGB(0x1F4FB8)
    public static let defaultSecondary = RGB(0xFFC629)

    /// The usual school colours, offered as one-tap swatches.
    public static let swatches: [(name: String, colour: RGB)] = [
        ("Royal", defaultPrimary), ("Navy", RGB(0x14285A)), ("Sky", RGB(0x6CACE4)),
        ("Teal", RGB(0x00797C)), ("Kelly green", RGB(0x1A8F4C)), ("Forest", RGB(0x14532D)),
        ("Gold", defaultSecondary), ("Old gold", RGB(0xC5A55A)), ("Orange", RGB(0xE8661B)),
        ("Red", RGB(0xC8102E)), ("Maroon", RGB(0x6E1423)), ("Purple", RGB(0x4B2A83)),
        ("Black", RGB(0x111111)), ("Silver", RGB(0xB8BCC2)), ("White", RGB.white),
    ]

    public static func of(_ theme: ThemeID,
                          primary: RGB = Palette.defaultPrimary,
                          secondary: RGB = Palette.defaultSecondary) -> Palette {
        switch theme {
        case .hall: return hall
        case .sheet: return sheet
        case .stadium: return stadium
        case .chalk: return chalk
        case .pit: return pit
        case .school: return school(primary, secondary)
        case .valentine: return valentine
        case .stpatrick: return stpatrick
        case .easter: return easter
        case .july4: return july4
        case .halloween: return halloween
        case .thanksgiving: return thanksgiving
        case .hanukkah: return hanukkah
        case .christmas: return christmas
        case .newyear: return newyear
        case .winter: return winter
        case .spring: return spring
        case .summer: return summer
        case .autumn: return autumn
        }
    }

    private static let hall = Palette(
        lit: RGB(0x4B1C29), backdrop: RGB(0x2B0E17), deep: RGB(0x17060B),
        well: RGB(0x17060B), surface: RGB(0x3F1822),
        text: RGB(0xF8EFDC), textSoft: RGB(0xBCAE9F),
        accent: RGB(0xE4B15C), accentLight: RGB(0xFFE6AE), accentDeep: RGB(0x8D5F23), onAccent: RGB(0x17060B),
        inTune: RGB(0xAAF37E), onInTune: RGB(0x17060B),
        flat: RGB(0x7CCBF7), sharp: RGB(0xFF9250),
        trim: RGB(0xC99A66), second: RGB(0x8D5F23))

    /// Black ink on paper; colour only comes from a conductor's red and blue pencil.
    private static let sheet = Palette(
        lit: RGB(0xFFFDF8), backdrop: RGB(0xF7F3E9), deep: RGB(0xEAE4D4),
        well: RGB(0xFFFFFF), surface: RGB(0xFFFFFF),
        text: RGB(0x1C1915), textSoft: RGB(0x5A544A),
        accent: RGB(0x26221D), accentLight: RGB(0x423C33), accentDeep: RGB(0x11100E), onAccent: RGB(0xFAF7EF),
        inTune: RGB(0x1A7440), onInTune: RGB(0xFFFFFF),
        flat: RGB(0x1D5BB0), sharp: RGB(0xBC3428),
        trim: RGB(0xBC3428), second: RGB(0x1D5BB0))

    private static let stadium = Palette(
        lit: RGB(0x195F31), backdrop: RGB(0x0F4524), deep: RGB(0x072A14),
        well: RGB(0x061F0F), surface: RGB(0x15532B),
        text: RGB(0xFFFFFF), textSoft: RGB(0xCFE6D5),
        accent: RGB(0xFFD23F), accentLight: RGB(0xFFE98F), accentDeep: RGB(0xC79600), onAccent: RGB(0x082412),
        inTune: RGB(0xC2FF3D), onInTune: RGB(0x082412),
        flat: RGB(0x8FD8FF), sharp: RGB(0xFF9F5A),
        trim: RGB(0xFFFFFF), second: RGB(0xC9D3DC))

    private static let chalk = Palette(
        lit: RGB(0x3A484E), backdrop: RGB(0x2C373C), deep: RGB(0x212A2E),
        well: RGB(0x1F282C), surface: RGB(0x3A464B),
        text: RGB(0xF2F4EE), textSoft: RGB(0xC3CCC6),
        accent: RGB(0xF7E383), accentLight: RGB(0xFFF3B4), accentDeep: RGB(0xD0BA5E), onAccent: RGB(0x212A2E),
        inTune: RGB(0xA6E89B), onInTune: RGB(0x1F282C),
        flat: RGB(0xA5D8F7), sharp: RGB(0xFFAE9B),
        trim: RGB(0xFFAE9B), second: RGB(0xA5D8F7))

    /// Red on black keeps your eyes adjusted in a dark pit. Only "in tune" turns amber.
    private static let pit = Palette(
        lit: RGB(0x1A0303), backdrop: RGB(0x070000), deep: RGB(0x000000),
        well: RGB(0x0B0000), surface: RGB(0x1A0505),
        text: RGB(0xFF8F85), textSoft: RGB(0xC9655E),
        accent: RGB(0xFF453A), accentLight: RGB(0xFF6B61), accentDeep: RGB(0xB8291F), onAccent: RGB(0x000000),
        inTune: RGB(0xFFC266), onInTune: RGB(0x000000),
        flat: RGB(0xFF6A60), sharp: RGB(0xFF6A60),
        trim: RGB(0x7A1F19), second: RGB(0xB8291F))

    // MARK: Holidays

    /// Blush paper and raspberry ink.
    private static let valentine = Palette(
        lit: RGB(0xFFF6F8), backdrop: RGB(0xFFE4EB), deep: RGB(0xF8C9D6),
        well: RGB(0xFFFFFF), surface: RGB(0xFFF1F4),
        text: RGB(0x4A0E26), textSoft: RGB(0x8A3556),
        accent: RGB(0xD81B60), accentLight: RGB(0xE8467F), accentDeep: RGB(0x9C1048), onAccent: RGB(0xFFFFFF),
        inTune: RGB(0x17803D), onInTune: RGB(0xFFFFFF),
        flat: RGB(0x1D5BB0), sharp: RGB(0xC2410C),
        trim: RGB(0xFF8FAB), second: RGB(0xE3A72F))

    /// Cream and shamrock green. In tune turns the colour of a gold coin.
    private static let stpatrick = Palette(
        lit: RGB(0xFBFFF6), backdrop: RGB(0xEAF6DF), deep: RGB(0xCFE8BF),
        well: RGB(0xFFFFFF), surface: RGB(0xF6FFF0),
        text: RGB(0x0F3D1E), textSoft: RGB(0x3F6B4A),
        accent: RGB(0x12803F), accentLight: RGB(0x2FA05A), accentDeep: RGB(0x0B5A2B), onAccent: RGB(0xFFFFFF),
        inTune: RGB(0x9A6700), onInTune: RGB(0xFFFFFF),
        flat: RGB(0x1D5BB0), sharp: RGB(0xC2410C),
        trim: RGB(0xD4A017), second: RGB(0xFF9A1F))

    /// Pastel lilac, with violet where the egg is dyed.
    private static let easter = Palette(
        lit: RGB(0xFFFCF5), backdrop: RGB(0xF3ECFF), deep: RGB(0xE1D4FA),
        well: RGB(0xFFFFFF), surface: RGB(0xFBF8FF),
        text: RGB(0x2E2A57), textSoft: RGB(0x5A5488),
        accent: RGB(0x7B4FD8), accentLight: RGB(0x9566EE), accentDeep: RGB(0x5A32AE), onAccent: RGB(0xFFFFFF),
        inTune: RGB(0x167A41), onInTune: RGB(0xFFFFFF),
        flat: RGB(0x2563B8), sharp: RGB(0xC0392B),
        trim: RGB(0xFFC2DA), second: RGB(0xB8EBD0))

    /// A navy night sky for the fireworks.
    private static let july4 = Palette(
        lit: RGB(0x1B2C66), backdrop: RGB(0x0F1A44), deep: RGB(0x070D26),
        well: RGB(0x050A1C), surface: RGB(0x17265C),
        text: RGB(0xFFFFFF), textSoft: RGB(0xC7D1F5),
        accent: RGB(0xFF5A5F), accentLight: RGB(0xFF8A8E), accentDeep: RGB(0xC8323A), onAccent: RGB(0x0A1230),
        inTune: RGB(0x8CF2A5), onInTune: RGB(0x06210F),
        flat: RGB(0x7CC4FF), sharp: RGB(0xFFB454),
        trim: RGB(0xFFFFFF), second: RGB(0x4F7DF0))

    /// Purple dark, pumpkin orange and slime green.
    private static let halloween = Palette(
        lit: RGB(0x2B1348), backdrop: RGB(0x180A29), deep: RGB(0x0B0414),
        well: RGB(0x070210), surface: RGB(0x25123D),
        text: RGB(0xFFEBD6), textSoft: RGB(0xCDB8DB),
        accent: RGB(0xFF7A1A), accentLight: RGB(0xFFA24D), accentDeep: RGB(0xC4510B), onAccent: RGB(0x14061F),
        inTune: RGB(0xA3FF52), onInTune: RGB(0x0B0414),
        flat: RGB(0x8FA8FF), sharp: RGB(0xFF5C8A),
        trim: RGB(0xFF7A1A), second: RGB(0x8B5CF6))

    /// Linen cloth and candle-lit wood: cream, burnt orange, cranberry and wheat.
    private static let thanksgiving = Palette(
        lit: RGB(0xFFF9EE), backdrop: RGB(0xFBEBD0), deep: RGB(0xF0D3A5),
        well: RGB(0xFFFDF8), surface: RGB(0xFFF3DF),
        text: RGB(0x3A1B09), textSoft: RGB(0x7A4727),
        accent: RGB(0xB4470C), accentLight: RGB(0xD2641F), accentDeep: RGB(0x873106), onAccent: RGB(0xFFFFFF),
        inTune: RGB(0x1B7A3A), onInTune: RGB(0xFFFFFF),
        flat: RGB(0x2B5FAE), sharp: RGB(0xA8203F),
        trim: RGB(0x9B2335), second: RGB(0xDDA33A))

    /// A blue night with silver for the lamp and gold for the flames, which stay in the decorations.
    private static let hanukkah = Palette(
        lit: RGB(0x1E4CBD), backdrop: RGB(0x0F2F94), deep: RGB(0x071A5C),
        well: RGB(0x051247), surface: RGB(0x173FA6),
        text: RGB(0xFFFFFF), textSoft: RGB(0xCFDCFA),
        accent: RGB(0xDCE8FF), accentLight: RGB(0xF4F8FF), accentDeep: RGB(0x9DB8F0), onAccent: RGB(0x071A5C),
        inTune: RGB(0x7DF2A6), onInTune: RGB(0x05210F),
        flat: RGB(0x8FD0FF), sharp: RGB(0xFFB07A),
        trim: RGB(0xFFC93C), second: RGB(0x9DB8F0))

    /// Evergreen with gold lights. Red stays in the decorations, because it would sink into the green.
    private static let christmas = Palette(
        lit: RGB(0x17563A), backdrop: RGB(0x0B3B27), deep: RGB(0x05221A),
        well: RGB(0x041A13), surface: RGB(0x114A31),
        text: RGB(0xFFFFFF), textSoft: RGB(0xD2EBDD),
        accent: RGB(0xFFC93C), accentLight: RGB(0xFFE18A), accentDeep: RGB(0xC9921A), onAccent: RGB(0x0A2A1B),
        inTune: RGB(0x9CFFB5), onInTune: RGB(0x05210F),
        flat: RGB(0x8FD3FF), sharp: RGB(0xFF8F8F),
        trim: RGB(0xE5384A), second: RGB(0x2FA866))

    /// Midnight: charcoal and champagne, with silver and rose for the confetti.
    private static let newyear = Palette(
        lit: RGB(0x2B2E3D), backdrop: RGB(0x15171F), deep: RGB(0x090A0F),
        well: RGB(0x06070B), surface: RGB(0x212431),
        text: RGB(0xFFF8E8), textSoft: RGB(0xCFC8B8),
        accent: RGB(0xF2CF7A), accentLight: RGB(0xFFE7A8), accentDeep: RGB(0xB88B2E), onAccent: RGB(0x14110A),
        inTune: RGB(0x6EF3C5), onInTune: RGB(0x04150F),
        flat: RGB(0x8EC5FF), sharp: RGB(0xFF8FA8),
        trim: RGB(0xC9CFDB), second: RGB(0xFF5C8A))

    // MARK: Seasons

    /// A snow day: white, pale blue and deep blue ink.
    private static let winter = Palette(
        lit: RGB(0xF7FCFF), backdrop: RGB(0xE2F0FA), deep: RGB(0xC5DDF0),
        well: RGB(0xFFFFFF), surface: RGB(0xF2F9FE),
        text: RGB(0x0E2A47), textSoft: RGB(0x46647F),
        accent: RGB(0x1A6FB5), accentLight: RGB(0x3A8FD2), accentDeep: RGB(0x0F4C85), onAccent: RGB(0xFFFFFF),
        inTune: RGB(0x12804A), onInTune: RGB(0xFFFFFF),
        flat: RGB(0x5B3FC4), sharp: RGB(0xC2410C),
        trim: RGB(0xA8D4F0), second: RGB(0xFFFFFF))

    /// New leaves, with blossom pink in the decorations and a teal house colour.
    private static let spring = Palette(
        lit: RGB(0xFBFFF0), backdrop: RGB(0xEFF9DA), deep: RGB(0xD9EDB5),
        well: RGB(0xFFFFFF), surface: RGB(0xF7FCE8),
        text: RGB(0x16401F), textSoft: RGB(0x486B4C),
        accent: RGB(0x0B7285), accentLight: RGB(0x1C93A8), accentDeep: RGB(0x075565), onAccent: RGB(0xFFFFFF),
        inTune: RGB(0x227A37), onInTune: RGB(0xFFFFFF),
        flat: RGB(0x3B5BDB), sharp: RGB(0xC2410C),
        trim: RGB(0xF783AC), second: RGB(0xFFD43B))

    /// Dusk by the sea: plum sky, a low sun, and the glow along the horizon.
    private static let summer = Palette(
        lit: RGB(0x8A3347), backdrop: RGB(0x3E1A55), deep: RGB(0x1B0F3A),
        well: RGB(0x14092E), surface: RGB(0x4A2060),
        text: RGB(0xFFF8EE), textSoft: RGB(0xF0D2D8),
        accent: RGB(0xFFB43B), accentLight: RGB(0xFFD27A), accentDeep: RGB(0xE08A12), onAccent: RGB(0x2A0F33),
        inTune: RGB(0x7CF0C8), onInTune: RGB(0x0B1F1A),
        flat: RGB(0x8FD3FF), sharp: RGB(0xFF7A8A),
        trim: RGB(0xFF6B6B), second: RGB(0x2EC4B6))

    /// Brown earth and amber light.
    private static let autumn = Palette(
        lit: RGB(0x5A3118), backdrop: RGB(0x3A1F0F), deep: RGB(0x1F1008),
        well: RGB(0x180C05), surface: RGB(0x4B2812),
        text: RGB(0xFFF1DC), textSoft: RGB(0xD9BFA0),
        accent: RGB(0xF2B04A), accentLight: RGB(0xFFD083), accentDeep: RGB(0xC47A12), onAccent: RGB(0x1F1005),
        inTune: RGB(0xBFE87A), onInTune: RGB(0x1A2305),
        flat: RGB(0x8FC7E8), sharp: RGB(0xFF8A65),
        trim: RGB(0xC8501E), second: RGB(0xE8B04A))

    /// Builds a readable dark theme out of any two colours.
    private static func school(_ primary: RGB, _ secondary: RGB) -> Palette {
        // The room takes the first colour, deepened until white text reads easily.
        let lit = primary.darkened(to: 0.065)
        let backdrop = primary.darkened(to: 0.03)
        let deep = primary.darkened(to: 0.01)
        // The second colour leads, lifted if it would vanish into the room.
        let accent = secondary.lifted(on: lit, to: 3.2)
        let onAccent = accent.contrast(with: .black) >= accent.contrast(with: .white) ? RGB.black : RGB.white

        var accentLight = accent
        var accentDeep = accent
        if onAccent == RGB.black {
            accentLight = accent.mixed(with: .white, by: 0.45)
            for amount in [0.3, 0.2, 0.1] where accent.mixed(with: .black, by: amount).contrast(with: onAccent) >= 3.5 {
                accentDeep = accent.mixed(with: .black, by: amount)
                break
            }
        } else {
            accentDeep = accent.mixed(with: .black, by: 0.3)
        }

        return Palette(
            lit: lit, backdrop: backdrop, deep: deep, well: deep, surface: lit,
            text: .white, textSoft: RGB.white.mixed(with: backdrop, by: 0.22),
            accent: accent, accentLight: accentLight, accentDeep: accentDeep, onAccent: onAccent,
            // A green house colour would hide a green "in tune".
            inTune: accent.isGreen ? .white : RGB(0x9CFF8A), onInTune: .black,
            flat: RGB(0x8FD3FF), sharp: RGB(0xFFA45C),
            trim: primary, second: secondary)
    }
}
