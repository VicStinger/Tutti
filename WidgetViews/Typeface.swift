import SwiftUI
import UIKit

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

    private static func heft(_ weight: Font.Weight) -> UIFont.Weight {
        if weight == .medium { return .medium }
        if weight == .semibold { return .semibold }
        if weight == .bold { return .bold }
        if weight == .heavy { return .heavy }
        return .regular
    }

    /// Most of these typefaces have no flat or sharp, and what iOS puts in their place is so wide that
    /// it leaves a hole after the note name. This has them looked up in the system's own type first.
    private static func lettering(_ descriptor: UIFontDescriptor, _ size: CGFloat, italic: Bool) -> Font {
        var chosen = descriptor
        if italic {
            let upright = UIFont(descriptor: descriptor, size: size).fontDescriptor
            chosen = upright.withSymbolicTraits(upright.symbolicTraits.union(.traitItalic)) ?? upright
        }
        let plain = UIFont.systemFont(ofSize: size).fontDescriptor
        chosen = chosen.addingAttributes([.cascadeList: [plain]])
        return Font(UIFont(descriptor: chosen, size: size) as CTFont)
    }

    private static func named(_ name: String, _ size: CGFloat, _ italic: Bool) -> Font {
        lettering(UIFontDescriptor(name: name, size: size), size, italic: italic)
    }

    /// The system's serif type.
    static func serif(_ size: CGFloat, weight: UIFont.Weight = .regular, italic: Bool = false) -> Font {
        let system = UIFont.systemFont(ofSize: size, weight: weight).fontDescriptor
        return lettering(system.withDesign(.serif) ?? system, size, italic: italic)
    }

    /// Titles, note names and numbers: whatever would be engraved on a part.
    static func display(_ id: ThemeID, _ size: CGFloat, weight: Font.Weight, italic: Bool = false) -> Font {
        switch id {
        case .hall: return serif(size, weight: heft(weight), italic: italic)
        case .sheet:
            return named(isStrong(weight) ? "Baskerville-SemiBold" : "Baskerville", size * 1.06, italic)
        case .stadium: return named("AvenirNextCondensed-Heavy", size * 1.08, italic)
        case .chalk: return named("ChalkboardSE-Bold", size, italic)
        case .pit: return named("DINAlternate-Bold", size * 1.02, italic)
        case .school: return named("Rockwell-Bold", size, italic)
        case .valentine: return named("Cochin-BoldItalic", size * 1.08, italic)
        case .stpatrick: return named("HoeflerText-Black", size * 1.02, italic)
        case .easter: return named("ArialRoundedMTBold", size, italic)
        case .july4: return named("Superclarendon-Black", size * 0.95, italic)
        case .halloween: return named("AmericanTypewriter-CondensedBold", size * 1.08, italic)
        case .thanksgiving: return named("Marion-Bold", size * 1.06, italic)
        case .hanukkah: return named("TrebuchetMS-Bold", size * 0.98, italic)
        case .christmas: return named("Palatino-Bold", size * 1.04, italic)
        case .newyear: return named("Didot-Bold", size * 1.02, italic)
        case .winter: return named("Optima-Bold", size * 1.04, italic)
        case .spring: return named("GillSans-SemiBold", size * 1.1, italic)
        case .summer: return named("Futura-Bold", size, italic)
        case .autumn: return named("IowanOldStyle-Bold", size * 1.04, italic)
        }
    }

    /// Buttons, labels and explanations.
    static func label(_ id: ThemeID, _ size: CGFloat, weight: Font.Weight, italic: Bool = false) -> Font {
        let strong = isStrong(weight)
        switch id {
        case .hall: return italic ? .system(size: size, weight: weight).italic() : .system(size: size, weight: weight)
        case .sheet: return named(strong ? "Baskerville-SemiBold" : "Baskerville", size * 1.1, italic)
        case .stadium:
            let name = strong ? "AvenirNextCondensed-Bold" : "AvenirNextCondensed-DemiBold"
            return named(name, size * 1.12, italic)
        case .chalk: return named(strong ? "ChalkboardSE-Bold" : "ChalkboardSE-Regular", size, italic)
        case .pit: return named("DINAlternate-Bold", size, italic)
        case .school: return named(strong ? "Rockwell-Bold" : "Rockwell-Regular", size, italic)
        case .valentine: return named(strong ? "Cochin-Bold" : "Cochin", size * 1.08, italic)
        case .stpatrick: return named(strong ? "HoeflerText-Black" : "HoeflerText-Regular", size * 1.04, italic)
        case .easter: return .system(size: size, weight: weight, design: .rounded)
        case .july4: return named(strong ? "Superclarendon-Bold" : "Superclarendon-Regular", size * 0.96, italic)
        case .halloween: return named(strong ? "AmericanTypewriter-Bold" : "AmericanTypewriter", size * 0.98, italic)
        case .thanksgiving: return named(strong ? "Marion-Bold" : "Marion-Regular", size * 1.1, italic)
        case .hanukkah: return named(strong ? "TrebuchetMS-Bold" : "TrebuchetMS", size * 1.0, italic)
        case .christmas: return named(strong ? "Palatino-Bold" : "Palatino-Roman", size * 1.06, italic)
        case .newyear: return named(strong ? "AvenirNext-DemiBold" : "AvenirNext-Medium", size * 1.02, italic)
        case .winter: return named(strong ? "Optima-Bold" : "Optima-Regular", size * 1.06, italic)
        case .spring: return named(strong ? "GillSans-SemiBold" : "GillSans", size * 1.1, italic)
        case .summer: return named(strong ? "Futura-Bold" : "Futura-Medium", size, italic)
        case .autumn: return named(strong ? "IowanOldStyle-Bold" : "IowanOldStyle-Roman", size * 1.04, italic)
        }
    }
}
