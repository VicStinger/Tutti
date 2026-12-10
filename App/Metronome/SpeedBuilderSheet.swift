import SwiftUI

/// The speed builder: from the tempo on the dial, the click moves a little
/// closer to a goal every few bars, then holds there.
struct SpeedBuilderSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = app.settings
        NavigationStack {
            Form {
                Section {
                    Toggle("Speed builder", isOn: $settings.rampOn)
                        .tint(Theme.look.switchTint)
                } footer: {
                    Text(introduction)
                }
                .listRowBackground(Theme.surface)

                if settings.rampOn {
                    Section {
                        Stepper(value: $settings.rampGoal, in: Tempo.range, step: 1) {
                            Text("Goal: \(Int(settings.rampGoal))")
                        }
                        Stepper(value: $settings.rampStep, in: TempoRamp.stepChoices) {
                            Text("\(verb) by \(settings.rampStep)")
                        }
                        Stepper(value: $settings.rampBars, in: TempoRamp.barChoices) {
                            Text(settings.rampBars == 1 ? "Every bar" : "Every \(settings.rampBars) bars")
                        }
                    } header: {
                        Text("Starts at \(Int(settings.bpm))")
                    } footer: {
                        Text(summary)
                    }
                    .listRowBackground(Theme.surface)
                }
            }
            .themedPage("Speed builder")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
        .onChange(of: settings.rampOn) { _, _ in
            app.metronome.speedBuilderChanged()
        }
        .onChange(of: settings.ramp) { _, _ in
            app.metronome.speedBuilderChanged()
        }
    }

    private var verb: String {
        app.settings.rampGoal < app.settings.bpm ? "Slow down" : "Speed up"
    }

    private var introduction: String {
        if app.settings.rampOn {
            return "While it plays, the tempo buttons rest. Stop the metronome to change where it starts."
        }
        return "Start slow, then let the click climb a little at a time until it reaches your goal."
    }

    private var summary: String {
        let settings = app.settings
        let start = settings.bpm
        let steps = settings.ramp.steps(from: start)
        guard steps > 0 else {
            return "Choose a goal above or below \(Int(start)) to give it somewhere to go."
        }
        let seconds = settings.ramp.seconds(from: start, meter: settings.meter)
        let count = steps == 1 ? "1 step" : "\(steps) steps"
        return "\(count) from \(Int(start)) to \(Int(settings.rampGoal)), reached after about \(clock(seconds)). Then it holds."
    }

    private func clock(_ seconds: Double) -> String {
        let whole = Int(seconds.rounded())
        if whole < 60 { return "\(whole) seconds" }
        let minutes = whole / 60
        let rest = whole % 60
        return rest == 0 ? "\(minutes) min" : "\(minutes) min \(rest) s"
    }
}
