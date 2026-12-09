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

public enum ThemeID: String, CaseIterable, Sendable {
    case hall
    case sheet
    case stadium
    case chalk
    case pit
    case school

    public var name: String {
        switch self {
        case .hall: return "Concert Hall"
        case .sheet: return "Sheet Music"
        case .stadium: return "Friday Night"
        case .chalk: return "Chalkboard"
        case .pit: return "Pit Light"
        case .school: return "School Colors"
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
