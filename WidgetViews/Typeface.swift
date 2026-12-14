import SwiftUI

/// The typefaces of every theme, named once for the app and for the widgets.
enum Typeface {
    /// Every typeface the themes ask the system for by name. A debug build checks that each exists.
    static let names = [
        "Baskerville", "Baskerville-SemiBold", "Baskerville-BoldItalic",
        "AvenirNextCondensed-Heavy", "AvenirNextCondensed-HeavyItalic",
        "AvenirNextCondensed-Bold", "AvenirNextCondensed-DemiBold",
        "ChalkboardSE-Regular", "ChalkboardSE-Bold", "Chalkduster",
        "DINAlternate-Bold", "Rockwell-Regular", "Rockwell-Bold",
        // The seasonal themes.
        "Cochin", "Cochin-Bold", "Cochin-Italic", "Cochin-BoldItalic", "SnellRoundhand-Bold",
        "HoeflerText-Regular", "HoeflerText-Black", "HoeflerText-BlackItalic",
        "ArialRoundedMTBold", "BradleyHandITCTT-Bold",
        "Superclarendon-Regular", "Superclarendon-Bold", "Superclarendon-Black", "Superclarendon-BlackItalic",
        "AmericanTypewriter", "AmericanTypewriter-Bold", "AmericanTypewriter-CondensedBold", "Papyrus",
        "Palatino-Roman", "Palatino-Bold", "Palatino-BoldItalic",
        "Optima-Regular", "Optima-Bold", "Optima-BoldItalic",
        "GillSans", "GillSans-SemiBold", "GillSans-BoldItalic",
        "Futura-Medium", "Futura-Bold",
        "IowanOldStyle-Roman", "IowanOldStyle-Bold", "IowanOldStyle-BoldItalic",
        "Marion-Regular", "Marion-Bold",
        "TrebuchetMS", "TrebuchetMS-Bold",
        "Didot", "Didot-Bold", "AvenirNext-Medium", "AvenirNext-DemiBold",
    ]

    private static func isStrong(_ weight: Font.Weight) -> Bool {
        weight == .semibold || weight == .bold || weight == .heavy
    }

    /// Titles, note names and numbers: whatever would be engraved on a part.
    static func display(_ id: ThemeID, _ size: CGFloat, weight: Font.Weight) -> Font {
        switch id {
        case .hall: return .system(size: size, weight: weight, design: .serif)
        case .sheet:
            return .custom(isStrong(weight) ? "Baskerville-SemiBold" : "Baskerville", fixedSize: size * 1.06)
        case .stadium: return .custom("AvenirNextCondensed-Heavy", fixedSize: size * 1.08)
        case .chalk: return .custom("ChalkboardSE-Bold", fixedSize: size)
        case .pit: return .custom("DINAlternate-Bold", fixedSize: size * 1.02)
        case .school: return .custom("Rockwell-Bold", fixedSize: size)
        case .valentine: return .custom("Cochin-BoldItalic", fixedSize: size * 1.08)
        case .stpatrick: return .custom("HoeflerText-Black", fixedSize: size * 1.02)
        case .easter: return .custom("ArialRoundedMTBold", fixedSize: size)
        case .july4: return .custom("Superclarendon-Black", fixedSize: size * 0.95)
        case .halloween: return .custom("AmericanTypewriter-CondensedBold", fixedSize: size * 1.08)
        case .thanksgiving: return .custom("Marion-Bold", fixedSize: size * 1.06)
        case .hanukkah: return .custom("TrebuchetMS-Bold", fixedSize: size * 0.98)
        case .christmas: return .custom("Palatino-Bold", fixedSize: size * 1.04)
        case .newyear: return .custom("Didot-Bold", fixedSize: size * 1.02)
        case .winter: return .custom("Optima-Bold", fixedSize: size * 1.04)
        case .spring: return .custom("GillSans-SemiBold", fixedSize: size * 1.1)
        case .summer: return .custom("Futura-Bold", fixedSize: size)
        case .autumn: return .custom("IowanOldStyle-Bold", fixedSize: size * 1.04)
        }
    }

    /// Buttons, labels and explanations.
    static func label(_ id: ThemeID, _ size: CGFloat, weight: Font.Weight) -> Font {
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
        case .valentine: return .custom(strong ? "Cochin-Bold" : "Cochin", fixedSize: size * 1.08)
        case .stpatrick: return .custom(strong ? "HoeflerText-Black" : "HoeflerText-Regular", fixedSize: size * 1.04)
        case .easter: return .system(size: size, weight: weight, design: .rounded)
        case .july4: return .custom(strong ? "Superclarendon-Bold" : "Superclarendon-Regular", fixedSize: size * 0.96)
        case .halloween: return .custom(strong ? "AmericanTypewriter-Bold" : "AmericanTypewriter", fixedSize: size * 0.98)
        case .thanksgiving: return .custom(strong ? "Marion-Bold" : "Marion-Regular", fixedSize: size * 1.1)
        case .hanukkah: return .custom(strong ? "TrebuchetMS-Bold" : "TrebuchetMS", fixedSize: size * 1.0)
        case .christmas: return .custom(strong ? "Palatino-Bold" : "Palatino-Roman", fixedSize: size * 1.06)
        case .newyear: return .custom(strong ? "AvenirNext-DemiBold" : "AvenirNext-Medium", fixedSize: size * 1.02)
        case .winter: return .custom(strong ? "Optima-Bold" : "Optima-Regular", fixedSize: size * 1.06)
        case .spring: return .custom(strong ? "GillSans-SemiBold" : "GillSans", fixedSize: size * 1.1)
        case .summer: return .custom(strong ? "Futura-Bold" : "Futura-Medium", fixedSize: size)
        case .autumn: return .custom(strong ? "IowanOldStyle-Bold" : "IowanOldStyle-Roman", fixedSize: size * 1.04)
        }
    }
}
