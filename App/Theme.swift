import SwiftUI
import UIKit

/// The current look, in the words the views use.
enum Theme {
    static var look: Look { ThemeStore.shared.look }

    static var surface: Color { look.surface }
    static var text: Color { look.text }
    static var textSoft: Color { look.textSoft }
    static var accent: Color { look.accent }
    static var onAccent: Color { look.onAccent }
    static var inTune: Color { look.inTune }
    static var flat: Color { look.flat }
    static var sharp: Color { look.sharp }

    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        look.display(size, weight: weight)
    }

    static func label(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        look.label(size, weight: weight)
    }
}

/// Which theme is on, remembered between launches.
@Observable
final class ThemeStore {
    static let shared = ThemeStore()

    var theme: ThemeID { didSet { refresh() } }
    /// The two School Colors.
    var primary: RGB { didSet { refresh() } }
    var secondary: RGB { didSet { refresh() } }
    private(set) var look: Look

    @ObservationIgnored private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store

        func colour(_ key: String, _ fallback: RGB) -> RGB {
            guard let value = store.object(forKey: key) as? Int else { return fallback }
            return RGB(UInt32(clamping: value))
        }

        let savedTheme = store.string(forKey: "theme").flatMap(ThemeID.init(rawValue:)) ?? .hall
        let savedPrimary = colour("schoolPrimary", Palette.defaultPrimary)
        let savedSecondary = colour("schoolSecondary", Palette.defaultSecondary)
        theme = savedTheme
        primary = savedPrimary
        secondary = savedSecondary
        look = Look(savedTheme, primary: savedPrimary, secondary: savedSecondary)
    }

    /// Changes whenever the look does, so that screens can be redrawn from scratch.
    var key: String { "\(theme.rawValue) \(primary.hex) \(secondary.hex)" }

    private func refresh() {
        look = Look(theme, primary: primary, secondary: secondary)
        store.set(theme.rawValue, forKey: "theme")
        store.set(Int(primary.hex), forKey: "schoolPrimary")
        store.set(Int(secondary.hex), forKey: "schoolSecondary")
    }
}

/// Everything that makes one theme unlike another: colour, type and the shapes
/// of things. The drawing code asks the look how to draw.
struct Look {
    let id: ThemeID
    let palette: Palette

    let lit: Color
    let backdrop: Color
    let deep: Color
    let well: Color
    let surface: Color
    let text: Color
    let textSoft: Color
    let accent: Color
    let accentLight: Color
    let accentDeep: Color
    let onAccent: Color
    let inTune: Color
    let onInTune: Color
    let flat: Color
    let sharp: Color
    let trim: Color
    let second: Color

    init(_ id: ThemeID,
         primary: RGB = Palette.defaultPrimary,
         secondary: RGB = Palette.defaultSecondary) {
        let palette = Palette.of(id, primary: primary, secondary: secondary)
        self.id = id
        self.palette = palette
        lit = Color(palette.lit)
        backdrop = Color(palette.backdrop)
        deep = Color(palette.deep)
        well = Color(palette.well)
        surface = Color(palette.surface)
        text = Color(palette.text)
        textSoft = Color(palette.textSoft)
        accent = Color(palette.accent)
        accentLight = Color(palette.accentLight)
        accentDeep = Color(palette.accentDeep)
        onAccent = Color(palette.onAccent)
        inTune = Color(palette.inTune)
        onInTune = Color(palette.onInTune)
        flat = Color(palette.flat)
        sharp = Color(palette.sharp)
        trim = Color(palette.trim)
        second = Color(palette.second)
    }

    var scheme: ColorScheme { palette.isLight ? .light : .dark }

    /// Switches need to stay visible under their white knobs.
    var switchTint: Color {
        palette.accent.luminance > 0.7 ? Color(palette.accent.mixed(with: .black, by: 0.35)) : accent
    }

    // MARK: Type

    /// Every typeface the themes ask the system for by name.
    static let fontNames = [
        "Baskerville", "Baskerville-SemiBold", "Baskerville-BoldItalic",
        "AvenirNextCondensed-Heavy", "AvenirNextCondensed-HeavyItalic",
        "AvenirNextCondensed-Bold", "AvenirNextCondensed-DemiBold",
        "ChalkboardSE-Regular", "ChalkboardSE-Bold", "Chalkduster",
        "DINAlternate-Bold", "Rockwell-Regular", "Rockwell-Bold",
    ]

    private func isStrong(_ weight: Font.Weight) -> Bool {
        weight == .semibold || weight == .bold || weight == .heavy
    }

    /// Titles, note names and numbers: whatever would be engraved on a part.
    func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        switch id {
        case .hall: return .system(size: size, weight: weight, design: .serif)
        case .sheet:
            return .custom(isStrong(weight) ? "Baskerville-SemiBold" : "Baskerville", fixedSize: size * 1.06)
        case .stadium: return .custom("AvenirNextCondensed-Heavy", fixedSize: size * 1.08)
        case .chalk: return .custom("ChalkboardSE-Bold", fixedSize: size)
        case .pit: return .custom("DINAlternate-Bold", fixedSize: size * 1.02)
        case .school: return .custom("Rockwell-Bold", fixedSize: size)
        }
    }

    /// Buttons, labels and explanations.
    func label(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let strong = isStrong(weight)
        switch id {
        case .hall: return .system(size: size, weight: weight)
        case .sheet: return .custom(strong ? "Baskerville-SemiBold" : "Baskerville", fixedSize: size * 1.1)
        case .stadium:
            let name = strong ? "AvenirNextCondensed-Bold" : "AvenirNextCondensed-DemiBold"
            return .custom(name, fixedSize: size * 1.12)
        case .chalk: return .custom(strong ? "ChalkboardSE-Bold" : "ChalkboardSE-Regular", fixedSize: size)
        case .pit: return .custom("DINAlternate-Bold", fixedSize: size)
        case .school: return .custom(strong ? "Rockwell-Bold" : "Rockwell-Regular", fixedSize: size)
        }
    }

    // MARK: Shapes

    var pillCut: ControlShape.Cut {
        switch id {
        case .hall: return .round(100)
        case .sheet: return .round(3)
        case .stadium: return .slant
        case .chalk: return .sketch
        case .pit: return .round(8)
        case .school: return .chamfer
        }
    }

    var buttonCut: ControlShape.Cut { id == .hall ? .round(18) : pillCut }
    var tileCut: ControlShape.Cut { id == .hall ? .round(14) : pillCut }

    var barCut: ControlShape.Cut {
        switch id {
        case .hall: return .round(7)
        case .sheet: return .round(1)
        case .pit: return .round(4)
        default: return pillCut
        }
    }

    var markerKind: MarkerShape.Kind {
        switch id {
        case .hall, .stadium, .pit: return .circle
        case .sheet: return .box
        case .chalk: return .sketch
        case .school: return .shield
        }
    }

    var markerStroke: Color {
        switch id {
        case .hall: return accent.opacity(0.55)
        case .sheet: return text
        case .stadium: return Color.white
        case .chalk: return text.opacity(0.85)
        case .pit: return accentDeep
        case .school: return accent
        }
    }

    var markerWidth: CGFloat {
        switch id {
        case .hall, .pit: return 1.2
        case .sheet: return 1.4
        case .stadium: return 2.5
        case .chalk: return 1.8
        case .school: return 2
        }
    }

    // MARK: Button faces

    var plateFill: Color {
        switch id {
        case .hall: return text.opacity(0.07)
        case .sheet: return well
        case .stadium: return well.opacity(0.6)
        case .chalk: return text.opacity(0.05)
        case .pit: return surface
        case .school: return text.opacity(0.1)
        }
    }

    var plateStroke: Color {
        switch id {
        case .hall: return accent.opacity(0.32)
        case .sheet: return text.opacity(0.75)
        case .stadium: return Color.white.opacity(0.7)
        case .chalk: return text.opacity(0.7)
        case .pit: return accentDeep.opacity(0.8)
        case .school: return accent.opacity(0.75)
        }
    }

    var lineWidth: CGFloat {
        switch id {
        case .hall, .pit: return 1
        case .sheet: return 1.2
        case .chalk: return 1.6
        case .stadium, .school: return 2
        }
    }

    /// The finish on the big buttons.
    var sheen: LinearGradient {
        let colours: [Color]
        switch id {
        case .hall: colours = [accentLight, accent, accentDeep, accent]
        case .stadium, .school: colours = [accentLight, accent, accent]
        case .sheet, .chalk, .pit: colours = [accent, accent]
        }
        let diagonal = id == .hall
        return LinearGradient(colors: colours,
                              startPoint: diagonal ? .topLeading : .top,
                              endPoint: diagonal ? .bottomTrailing : .bottom)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    init(_ rgb: RGB) {
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
    }
}

extension RGB {
    /// A colour from the system's picker.
    init(color: Color) {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        _ = UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        self.init(red: Double(red), green: Double(green), blue: Double(blue))
    }
}

extension Path {
    static func circle(center: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}
