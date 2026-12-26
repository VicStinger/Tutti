import SwiftUI

extension View {
    /// A list, form or page dressed in the current theme.
    func themedPage(_ title: String) -> some View {
        scrollContentBackground(.hidden)
            .background { StageBackground() }
            .foregroundStyle(Theme.text)
            .font(Theme.label(17))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(Theme.display(18, weight: .semibold))
                        .foregroundStyle(Theme.text)
                }
            }
    }
}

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
            .themedPage("Your instrument")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
    }

    private func row(_ instrument: Instrument) -> some View {
        let selected = app.settings.instrumentID == instrument.id
        return Button {
            app.settings.instrumentID = instrument.id
            dismiss()
        } label: {
            HStack {
                Text(instrument.name)
                    .foregroundStyle(Theme.text)
                Spacer()
                Text("in \(instrument.key)")
                    .foregroundStyle(Theme.textSoft)
                Image(systemName: "checkmark")
                    .foregroundStyle(Theme.accent)
                    .opacity(selected ? 1 : 0)
            }
        }
        .listRowBackground(Theme.surface)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct SettingsSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = app.settings
        NavigationStack {
            ScrollViewReader { proxy in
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
                    .listRowBackground(Theme.surface)

                    Section {
                        Picker("Sound", selection: $settings.sound) {
                            ForEach(ClickSound.allCases, id: \.self) { sound in
                                Text(sound.title).tag(sound)
                            }
                        }
                        Toggle("Vibrate on each beat", isOn: $settings.haptics)
                            .tint(Theme.look.switchTint)
                        Toggle("Flash on each beat", isOn: $settings.flash)
                            .tint(Theme.look.switchTint)
                    } header: {
                        Text("Metronome")
                    } footer: {
                        Text("Leave the flash off if flashing lights bother you or anyone nearby.")
                    }
                    .listRowBackground(Theme.surface)

                    Section {
                        Text("Pitch is worked out on your device. No sound is recorded or sent anywhere.")
                        Text("Music symbols are set in Bravura by Steinberg, under the SIL Open Font License.")
                    }
                    .font(Theme.label(13))
                    .listRowBackground(Theme.surface)

                    CreditsSection()
                }
                .themedPage("Settings")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
                .onAppear {
                    scrollForScreenshots(proxy)
                }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
        .onChange(of: settings.sound) { _, _ in
            app.metronome.apply()
        }
        .onChange(of: settings.a4) { _, _ in
            app.tuner.calibrationChanged()
            app.drone.refresh()
        }
    }

    /// Debug builds only: a screenshot of the credits starts at the bottom of the list.
    private func scrollForScreenshots(_ proxy: ScrollViewProxy) {
        #if DEBUG
        if app.demoShowsCredits {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                proxy.scrollTo("end", anchor: .bottom)
            }
        }
        #endif
    }
}
