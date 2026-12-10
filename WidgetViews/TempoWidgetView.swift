import SwiftUI

/// The tempo widget: a few tempos to tap. Each one opens the app and starts the
/// metronome at that tempo, or the speed builder for a tempo like "80>120".
struct TempoWidgetView: View {
    let pane: WidgetPane
    let presets: [TempoPreset]
    let meter: Meter
    let skin: WidgetSkin

    private var first: TempoPreset { presets.first ?? TempoPreset(bpm: 120) }

    var body: some View {
        switch pane {
        case .small: small
        case .medium: medium
        case .circular: circular
        case .rectangular: rectangular
        case .inline: inline
        }
    }

    private func caption(_ preset: TempoPreset) -> String {
        preset.isSpeedBuilder ? "speed builder" : Tempo.marking(for: preset.bpm)
    }

    // MARK: Home screen

    private var small: some View {
        let preset = first
        return VStack(alignment: .leading, spacing: 0) {
            Text("Metronome")
                .font(skin.label(13, weight: .semibold))
                .foregroundStyle(skin.accent)
            Text(meter.title)
                .font(skin.label(11))
                .foregroundStyle(skin.textSoft)
                .lineLimit(1)
            Spacer(minLength: 0)
            Text(preset.title)
                .font(skin.display(preset.isSpeedBuilder ? 40 : 58, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(skin.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(caption(preset))
                .font(skin.label(11))
                .foregroundStyle(skin.textSoft)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var medium: some View {
        let shown = Array(presets.prefix(6))
        let top = Array(shown.prefix(3))
        let bottom = Array(shown.dropFirst(3))
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Metronome")
                    .font(skin.label(13, weight: .semibold))
                    .foregroundStyle(skin.accent)
                Text(meter.title)
                    .font(skin.label(12))
                    .foregroundStyle(skin.textSoft)
                Spacer(minLength: 0)
            }
            row(top)
            if !bottom.isEmpty {
                row(bottom)
            }
        }
    }

    /// Up to three chips, each as wide as it would be in a full row.
    private func row(_ items: [TempoPreset]) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { index in
                if index < items.count {
                    chip(items[index])
                } else {
                    Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }

    private func chip(_ preset: TempoPreset) -> some View {
        Link(destination: preset.link(meterID: meter.id).url) {
            VStack(spacing: 0) {
                Text(preset.title)
                    .font(skin.display(preset.isSpeedBuilder ? 20 : 26, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(skin.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(caption(preset))
                    .font(skin.label(10))
                    .foregroundStyle(skin.textSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .widgetPlate(skin)
        }
    }

    // MARK: Lock screen

    private var circular: some View {
        VStack(spacing: -2) {
            Text("♩=")
                .font(.system(size: 10, weight: .semibold))
            Text(String(Int(first.bpm)))
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
        }
    }

    private var rectangular: some View {
        let list = presets.prefix(4).map { $0.title }.joined(separator: "  ")
        return VStack(alignment: .leading, spacing: 1) {
            Text("Metronome · \(meter.title)")
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
            Text(list)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inline: some View {
        Text("♩ = \(first.title)")
    }
}
