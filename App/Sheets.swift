import SwiftUI

extension ClickSound {
    var title: String {
        switch self {
        case .woodblock: return "Woodblock"
        case .click: return "Click"
        case .cowbell: return "Cowbell"
        }
    }
}

struct InstrumentSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Instrument.Family.allCases, id: \.self) { family in
                    Section(family.rawValue) {
                        ForEach(Instrument.all.filter { $0.family == family }) { instrument in
                            row(instrument)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.velvet)
            .navigationTitle("Your instrument")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .tint(Theme.brass)
    }

    private func row(_ instrument: Instrument) -> some View {
        let selected = app.settings.instrumentID == instrument.id
        return Button {
            app.settings.instrumentID = instrument.id
            dismiss()
        } label: {
            HStack {
                Text(instrument.name)
                    .foregroundStyle(Theme.ivory)
                Spacer()
                Text("in \(instrument.key)")
                    .foregroundStyle(Theme.ivorySoft)
                Image(systemName: "checkmark")
                    .foregroundStyle(Theme.brass)
                    .opacity(selected ? 1 : 0)
            }
        }
        .listRowBackground(Theme.velvetLit.opacity(0.6))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct SettingsSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = app.settings
        NavigationStack {
            Form {
                Section("Tuning") {
                    Stepper(value: $settings.a4, in: 415...466, step: 1) {
                        Text("A = \(Int(settings.a4)) Hz")
                    }
                    Picker("Note names", selection: $settings.spelling) {
                        Text("Band mix").tag(Spelling.band)
                        Text("All flats").tag(Spelling.flats)
                        Text("All sharps").tag(Spelling.sharps)
                    }
                }
                .listRowBackground(Theme.velvetLit.opacity(0.6))

                Section {
                    Picker("Sound", selection: $settings.sound) {
                        ForEach(ClickSound.allCases, id: \.self) { sound in
                            Text(sound.title).tag(sound)
                        }
                    }
                    Toggle("Vibrate on each beat", isOn: $settings.haptics)
                    Toggle("Flash on each beat", isOn: $settings.flash)
                } header: {
                    Text("Metronome")
                } footer: {
                    Text("Leave the flash off if flashing lights bother you or anyone nearby.")
                }
                .listRowBackground(Theme.velvetLit.opacity(0.6))

                Section {
                    Text("Pitch is worked out on your device. Nothing is recorded or sent anywhere.")
                    Text("Music symbols are set in Bravura by Steinberg, under the SIL Open Font License.")
                }
                .font(.footnote)
                .listRowBackground(Theme.velvetLit.opacity(0.6))
            }
            .scrollContentBackground(.hidden)
            .background(Theme.velvet)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Theme.brass)
        .onChange(of: settings.sound) { _, _ in
            app.metronome.apply()
        }
        .onChange(of: settings.a4) { _, _ in
            app.tuner.calibrationChanged()
            app.drone.refresh()
        }
    }
}
