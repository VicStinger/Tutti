import Foundation

/// The app's icons: one for every theme, to be picked from the bottom of the theme sheet.
///
/// Concert Hall's icon is the one the app ships with. Every other theme's is an alternate icon
/// in the asset catalog, named `Icon-` and the theme's id. The project's build setting
/// `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` lists the same names, and a test keeps the two in step.
public enum AppIcons {
    /// The theme whose icon is the app's own.
    public static let standard: ThemeID = .hall

    /// What `UIApplication.setAlternateIconName` takes for a theme's icon. `nil` goes back to the app's own icon.
    public static func alternateName(for theme: ThemeID) -> String? {
        theme == standard ? nil : "Icon-\(theme.rawValue)"
    }

    /// The theme an alternate icon belongs to. `nil`, the app's own icon, belongs to Concert Hall.
    public static func theme(forAlternateName name: String?) -> ThemeID? {
        guard let name else { return standard }
        return ThemeID.allCases.first { alternateName(for: $0) == name }
    }

    /// Every alternate icon's name, in the order of the picker.
    public static var alternateNames: [String] {
        ThemeID.allCases.compactMap { alternateName(for: $0) }
    }

    /// The picture of a theme's icon that the picker shows.
    public static func previewName(for theme: ThemeID) -> String {
        "IconPreview-\(theme.rawValue)"
    }
}
