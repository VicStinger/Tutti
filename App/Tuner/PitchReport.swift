import SwiftUI

/// The tendency chart: for each note, how sharp or flat the player has tended to be.
struct PitchReportSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingClear = false

    var body: some View {
        let instrument = app.settings.instrument
        let report = app.tuner.report
        let entries = report.entries()
        NavigationStack {
            List {
                if entries.isEmpty {
                    nothingYet
                } else {
                    Section {
                        summary(of: entries, average: report.average() ?? 0, for: instrument)
                    }
                    .listRowBackground(Theme.surface)

                    Section {
                        ends
                        ForEach(entries, id: \.midi) { entry in
                            TendencyRow(name: written(entry.midi), cents: entry.cents)
                        }
                    } header: {
                        Text("Note by note")
                    } footer: {
                        Text((instrument.isTransposing ? "Notes are shown as written for your part. " : "")
                             + "Only notes you hold are counted, recent playing most. The report stays on this phone.")
                    }
                    .listRowBackground(Theme.surface)

                    Section {
                        Button(role: .destructive) {
                            confirmingClear = true
                        } label: {
                            Text("Start over")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .themedPage("Pitch report")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Clear the report for \(instrument.name)?", isPresented: $confirmingClear,
                                titleVisibility: .visible) {
                Button("Start over", role: .destructive) { app.tuner.clearReport() }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
    }

    private func written(_ concert: Int) -> String {
        NoteName(midi: app.settings.instrument.writtenMidi(forConcert: concert), spelling: app.settings.spelling).text
    }

    private var nothingYet: some View {
        Section {
            VStack(spacing: 12) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.accent)
                Text("Nothing to report yet")
                    .font(Theme.display(20, weight: .semibold))
                Text("Hold long tones with the tuner open. Each note you hold is added here, showing how sharp or flat you tend to play it.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.textSoft)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
        }
        .listRowBackground(Theme.surface)
    }

    private func summary(of entries: [TendencyLog.Entry], average: Double, for instrument: Instrument) -> some View {
        let cents = Int(abs(average).rounded())
        let strays = entries.filter { abs($0.cents) > 5 }.sorted { abs($0.cents) > abs($1.cents) }.prefix(3)
        let headline: String
        let advice: String
        let colour: Color
        if cents <= 3 {
            headline = "On pitch on average"
            advice = strays.isEmpty ? "Every note is close. Keep it up." : "A few notes stray, though."
            colour = Theme.inTune
        } else if average > 0 {
            headline = "\(cents) cents sharp on average"
            advice = "\(instrument.sharpAdvice) a little, then check your tuning note."
            colour = Theme.sharp
        } else {
            headline = "\(cents) cents flat on average"
            advice = "\(instrument.flatAdvice) a little, then check your tuning note."
            colour = Theme.flat
        }
        return VStack(alignment: .leading, spacing: 6) {
            Text(instrument.name)
                .font(Theme.label(15))
                .foregroundStyle(Theme.textSoft)
            Text(headline)
                .font(Theme.display(24, weight: .semibold))
                .foregroundStyle(colour)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(advice)
            if !strays.isEmpty {
                Text("Furthest off: " + strays.map { "\(written($0.midi)) \($0.cents > 0 ? "sharp" : "flat")" }
                    .joined(separator: ", "))
                    .font(Theme.label(15))
                    .foregroundStyle(Theme.textSoft)
            }
        }
        .padding(.vertical, 4)
    }

    /// Says which side of the middle is which.
    private var ends: some View {
        HStack(spacing: 10) {
            Color.clear.frame(width: TendencyRow.nameWidth, height: 1)
            HStack {
                Text("Flat").foregroundStyle(Theme.flat)
                Spacer()
                Text("Sharp").foregroundStyle(Theme.sharp)
            }
            Color.clear.frame(width: TendencyRow.centsWidth, height: 1)
        }
        .font(Theme.label(13, weight: .semibold))
        .accessibilityHidden(true)
    }
}

/// One note and how far off it tends to be.
private struct TendencyRow: View {
    static let nameWidth: CGFloat = 52
    static let centsWidth: CGFloat = 40
    /// Cents from the middle of the bar to either end.
    private static let reach = 30.0

    let name: String
    let cents: Double

    var body: some View {
        let rounded = Int(cents.rounded())
        let colour = abs(rounded) <= 5 ? Theme.inTune : (rounded > 0 ? Theme.sharp : Theme.flat)
        HStack(spacing: 10) {
            Text(name)
                .font(Theme.display(18, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: Self.nameWidth, alignment: .leading)
            bar(colour)
                .frame(height: 16)
            Text(rounded > 0 ? "+\(rounded)" : (rounded < 0 ? "−\(-rounded)" : "0"))
                .font(Theme.label(16, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(colour)
                .frame(width: Self.centsWidth, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rounded == 0 ? "\(name), in tune" : "\(name), \(abs(rounded)) cents \(rounded > 0 ? "sharp" : "flat")")
    }

    private func bar(_ colour: Color) -> some View {
        let track = Theme.textSoft.opacity(0.2)
        let close = Theme.inTune.opacity(0.2)
        let mark = Theme.text
        let value = cents
        return Canvas { context, size in
            let middle = size.width / 2
            let cent = middle / Self.reach
            context.fill(Path(roundedRect: CGRect(x: 0, y: size.height * 0.34, width: size.width, height: size.height * 0.32),
                              cornerRadius: size.height * 0.16), with: .color(track))
            // The stretch either side that counts as in tune.
            context.fill(Path(CGRect(x: middle - 5 * cent, y: 0, width: 10 * cent, height: size.height)), with: .color(close))
            let length = max(-Self.reach, min(Self.reach, value)) * cent
            context.fill(Path(roundedRect: CGRect(x: min(middle, middle + length), y: size.height * 0.18,
                                                  width: abs(length), height: size.height * 0.64),
                              cornerRadius: 3), with: .color(colour))
            context.fill(Path(CGRect(x: middle - 1, y: 0, width: 2, height: size.height)), with: .color(mark))
        }
    }
}
