import SwiftUI
import WidgetKit
import AppIntents

struct TuneUpIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Tune-up notes"
    static var description = IntentDescription("The notes your band tunes to, written for your instrument.")

    @Parameter(title: "Instrument")
    var instrument: InstrumentChoice?

    @Parameter(title: "Look", default: .hall)
    var look: LookChoice

    @Parameter(title: "School Colors: first color", default: .royal)
    var schoolPrimary: SchoolColor

    @Parameter(title: "School Colors: second color", default: .gold)
    var schoolSecondary: SchoolColor

    init() {}
}

struct TuneUpEntry: TimelineEntry {
    let date: Date
    let configuration: TuneUpIntent
}

struct TuneUpProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> TuneUpEntry {
        TuneUpEntry(date: Date(), configuration: TuneUpIntent())
    }

    func snapshot(for configuration: TuneUpIntent, in context: Context) async -> TuneUpEntry {
        TuneUpEntry(date: Date(), configuration: configuration)
    }

    func timeline(for configuration: TuneUpIntent, in context: Context) async -> Timeline<TuneUpEntry> {
        // Nothing here changes by itself, so there is nothing to refresh.
        Timeline(entries: [TuneUpEntry(date: Date(), configuration: configuration)], policy: .never)
    }
}

struct TuneUpEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TuneUpEntry

    var body: some View {
        let setup = entry.configuration
        let skin = WidgetSkin(setup.look.themeID,
                              primary: setup.schoolPrimary.rgb,
                              secondary: setup.schoolSecondary.rgb)
        let pane = WidgetPane(family)
        let instrument: Instrument? = setup.instrument.map { Instrument.with(id: $0.id) }
        return ZStack {
            if pane == .circular {
                AccessoryWidgetBackground()
            }
            TuneUpWidgetView(pane: pane, instrument: instrument, skin: skin)
        }
        .widgetURL(TuningNote.bFlat.link.url)
        .containerBackground(for: .widget) {
            if pane.isHomeScreen {
                WidgetBackdrop(skin: skin)
            } else {
                Color.clear
            }
        }
    }
}

struct TuneUpWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "TuneUpWidget", intent: TuneUpIntent.self, provider: TuneUpProvider()) { entry in
            TuneUpEntryView(entry: entry)
        }
        .configurationDisplayName("Tune-up notes")
        .description("The notes your band tunes to, written for your instrument. Tap one to hear it.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
