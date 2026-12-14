import AppIntents

/// An instrument in the widget's settings, picked from the same list the app uses.
struct InstrumentChoice: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Instrument")
    static var defaultQuery = InstrumentChoiceQuery()

    let id: String
    let name: String

    init(_ instrument: Instrument) {
        id = instrument.id
        name = instrument.name
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct InstrumentChoiceQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [InstrumentChoice] {
        Instrument.all.filter { identifiers.contains($0.id) }.map { InstrumentChoice($0) }
    }

    func suggestedEntities() async throws -> [InstrumentChoice] {
        Instrument.all.map { InstrumentChoice($0) }
    }
}

/// A time signature in the widget's settings.
struct MeterChoice: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Meter")
    static var defaultQuery = MeterChoiceQuery()

    let id: String
    let name: String

    init(_ meter: Meter) {
        id = meter.id
        name = meter.title
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct MeterChoiceQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [MeterChoice] {
        Meter.all.filter { identifiers.contains($0.id) }.map { MeterChoice($0) }
    }

    func suggestedEntities() async throws -> [MeterChoice] {
        Meter.all.map { MeterChoice($0) }
    }
}

/// Every look, named as it is in the app. The band themes come first, then the seasonal ones.
enum LookChoice: String, AppEnum {
    case hall
    case sheet
    case stadium
    case chalk
    case pit
    case school
    case valentine
    case stpatrick
    case easter
    case july4
    case halloween
    case thanksgiving
    case hanukkah
    case christmas
    case newyear
    case winter
    case spring
    case summer
    case autumn

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Look")
    static var caseDisplayRepresentations: [LookChoice: DisplayRepresentation] = [
        .hall: DisplayRepresentation(title: "Concert Hall"),
        .sheet: DisplayRepresentation(title: "Sheet Music"),
        .stadium: DisplayRepresentation(title: "Friday Night"),
        .chalk: DisplayRepresentation(title: "Chalkboard"),
        .pit: DisplayRepresentation(title: "Pit Light"),
        .school: DisplayRepresentation(title: "School Colors"),
        .valentine: DisplayRepresentation(title: "Valentine's Day"),
        .stpatrick: DisplayRepresentation(title: "St. Patrick's Day"),
        .easter: DisplayRepresentation(title: "Easter"),
        .july4: DisplayRepresentation(title: "Fourth of July"),
        .halloween: DisplayRepresentation(title: "Halloween"),
        .thanksgiving: DisplayRepresentation(title: "Thanksgiving"),
        .hanukkah: DisplayRepresentation(title: "Hanukkah"),
        .christmas: DisplayRepresentation(title: "Christmas"),
        .newyear: DisplayRepresentation(title: "New Year's"),
        .winter: DisplayRepresentation(title: "Winter"),
        .spring: DisplayRepresentation(title: "Spring"),
        .summer: DisplayRepresentation(title: "Summer"),
        .autumn: DisplayRepresentation(title: "Autumn"),
    ]

    var themeID: ThemeID { ThemeID(rawValue: rawValue) ?? .hall }
}

/// The fifteen school colours the app offers as swatches.
enum SchoolColor: String, AppEnum {
    case royal
    case navy
    case sky
    case teal
    case kelly
    case forest
    case gold
    case oldGold
    case orange
    case red
    case maroon
    case purple
    case black
    case silver
    case white

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "School color")
    static var caseDisplayRepresentations: [SchoolColor: DisplayRepresentation] = [
        .royal: DisplayRepresentation(title: "Royal"),
        .navy: DisplayRepresentation(title: "Navy"),
        .sky: DisplayRepresentation(title: "Sky"),
        .teal: DisplayRepresentation(title: "Teal"),
        .kelly: DisplayRepresentation(title: "Kelly green"),
        .forest: DisplayRepresentation(title: "Forest"),
        .gold: DisplayRepresentation(title: "Gold"),
        .oldGold: DisplayRepresentation(title: "Old gold"),
        .orange: DisplayRepresentation(title: "Orange"),
        .red: DisplayRepresentation(title: "Red"),
        .maroon: DisplayRepresentation(title: "Maroon"),
        .purple: DisplayRepresentation(title: "Purple"),
        .black: DisplayRepresentation(title: "Black"),
        .silver: DisplayRepresentation(title: "Silver"),
        .white: DisplayRepresentation(title: "White"),
    ]

    /// The swatch of the same name in the app's palette.
    var rgb: RGB {
        let name: String
        switch self {
        case .royal: name = "Royal"
        case .navy: name = "Navy"
        case .sky: name = "Sky"
        case .teal: name = "Teal"
        case .kelly: name = "Kelly green"
        case .forest: name = "Forest"
        case .gold: name = "Gold"
        case .oldGold: name = "Old gold"
        case .orange: name = "Orange"
        case .red: name = "Red"
        case .maroon: name = "Maroon"
        case .purple: name = "Purple"
        case .black: name = "Black"
        case .silver: name = "Silver"
        case .white: name = "White"
        }
        return Palette.swatches.first { $0.name == name }?.colour ?? Palette.defaultPrimary
    }
}
