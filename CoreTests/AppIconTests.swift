import XCTest
import TuttiCore

final class AppIconTests: XCTestCase {
    /// The folder the package lives in, found from this file.
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    func testEveryThemeHasItsOwnIcon() {
        let names = ThemeID.allCases.map { AppIcons.alternateName(for: $0) }
        XCTAssertEqual(Set(names.map { $0 ?? "app" }).count, ThemeID.allCases.count)
        XCTAssertEqual(ThemeID.allCases.count, 19)
        XCTAssertEqual(AppIcons.alternateNames.count, 18)
    }

    func testConcertHallKeepsTheAppsOwnIcon() {
        XCTAssertNil(AppIcons.alternateName(for: .hall))
        XCTAssertEqual(AppIcons.theme(forAlternateName: nil), .hall)
        XCTAssertFalse(AppIcons.alternateNames.contains("Icon-hall"))
    }

    func testNamesGoThereAndBack() {
        for theme in ThemeID.allCases {
            XCTAssertEqual(AppIcons.theme(forAlternateName: AppIcons.alternateName(for: theme)), theme)
        }
        XCTAssertEqual(AppIcons.alternateName(for: .newyear), "Icon-newyear")
        XCTAssertEqual(AppIcons.alternateName(for: .thanksgiving), "Icon-thanksgiving")
        XCTAssertEqual(AppIcons.alternateName(for: .hanukkah), "Icon-hanukkah")
        XCTAssertNil(AppIcons.theme(forAlternateName: "Icon-nothing"))
    }

    func testTheListFollowsThePickerOrder() {
        XCTAssertEqual(AppIcons.alternateNames.first, "Icon-sheet")
        XCTAssertEqual(AppIcons.alternateNames.last, "Icon-autumn")
        XCTAssertEqual(AppIcons.alternateNames.joined(separator: " "),
                       "Icon-sheet Icon-stadium Icon-chalk Icon-pit Icon-school Icon-valentine Icon-stpatrick "
                       + "Icon-easter Icon-july4 Icon-halloween Icon-thanksgiving Icon-hanukkah Icon-christmas "
                       + "Icon-newyear Icon-winter Icon-spring Icon-summer Icon-autumn")
    }

    /// The project builds exactly the icons the code offers, in both its configurations.
    func testTheBuildSettingListsEveryIcon() throws {
        let project = try String(contentsOf: root.appendingPathComponent("Tutti.xcodeproj/project.pbxproj"),
                                 encoding: .utf8)
        let setting = "ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = \""
            + AppIcons.alternateNames.joined(separator: " ") + "\";"
        XCTAssertEqual(project.components(separatedBy: setting).count - 1, 2,
                       "The app target's Debug and Release settings must list the same icons as AppIcons")
    }

    /// Every icon and every preview is in the asset catalog, and no icon has a see-through corner,
    /// which the App Store and the home screen both refuse.
    func testTheAssetsAreThere() throws {
        let catalog = root.appendingPathComponent("App/Assets.xcassets")
        for name in AppIcons.alternateNames {
            let folder = catalog.appendingPathComponent("\(name).appiconset")
            XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent("Contents.json").path), name)
            let png = try Data(contentsOf: folder.appendingPathComponent("icon.png"))
            XCTAssertEqual(Array(png.prefix(8)), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A], "\(name) is not a PNG")
            // The header chunk: width and height, then the colour type (2 is red, green and blue, with no alpha).
            let width = png[16..<20].reduce(0) { $0 << 8 | Int($1) }
            let height = png[20..<24].reduce(0) { $0 << 8 | Int($1) }
            XCTAssertEqual(width, 1024, name)
            XCTAssertEqual(height, 1024, name)
            XCTAssertEqual(png[25], 2, "\(name) has an alpha channel")
        }
        for theme in ThemeID.allCases {
            let folder = catalog.appendingPathComponent("\(AppIcons.previewName(for: theme)).imageset")
            XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent("preview.jpg").path),
                          theme.rawValue)
        }
    }
}
