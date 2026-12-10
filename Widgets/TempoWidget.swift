import SwiftUI
import WidgetKit
import AppIntents

struct TempoIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Metronome tempos"
    static var description = IntentDescription("Tempos to tap to start the metronome. Write 80>120 for a speed builder.")

    @Parameter(title: "Tempos", default: "72 96 120 144")
    var tempos: String

    @Parameter(title: "Meter")
    var meter: MeterChoice?

    @Parameter(title: "Look", default: .hall)
    var look: LookChoice

    @Parameter(title: "School Colors: first color", default: .royal)
    var schoolPrimary: SchoolColor

    @Parameter(title: "School Colors: second color", default: .gold)
    var schoolSecondary: SchoolColor

    init() {}
}

struct TempoEntry: TimelineEntry {
    let date: Date
    let configuration: TempoIntent
}

struct TempoProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> TempoEntry {
        TempoEntry(date: Date(), configuration: TempoIntent())
    }

    func snapshot(for configuration: TempoIntent, in context: Context) async -> TempoEntry {
        TempoEntry(date: Date(), configuration: configuration)
    }

    func timeline(for configuration: TempoIntent, in context: Context) async -> Timeline<TempoEntry> {
        Timeline(entries: [TempoEntry(date: Date(), configuration: configuration)], policy: .never)
    }
}

struct TempoEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TempoEntry

    var body: some View {
        let setup = entry.configuration
        let skin = WidgetSkin(setup.look.themeID,
                              primary: setup.schoolPrimary.rgb,
                              secondary: setup.schoolSecondary.rgb)
        let pane = WidgetPane(family)
        let parsed = TempoPreset.parse(setup.tempos)
        let presets = parsed.isEmpty ? TempoPreset.standard : parsed
        let meter: Meter = setup.meter.map { Meter.with(id: $0.id) } ?? Meter.common
        let tap = (presets.first ?? TempoPreset(bpm: 120)).link(meterID: meter.id)
        return ZStack {
            if pane == .circular {
                AccessoryWidgetBackground()
            }
            TempoWidgetView(pane: pane, presets: presets, meter: meter, skin: skin)
        }
        .widgetURL(tap.url)
        .containerBackground(for: .widget) {
            if pane.isHomeScreen {
                WidgetBackdrop(skin: skin)
            } else {
                Color.clear
            }
        }
    }
}

struct TempoWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "TempoWidget", intent: TempoIntent.self, provider: TempoProvider()) { entry in
            TempoEntryView(entry: entry)
        }
        .configurationDisplayName("Metronome tempos")
        .description("Tempos to tap to start the metronome. Write 80>120 for a speed builder.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
