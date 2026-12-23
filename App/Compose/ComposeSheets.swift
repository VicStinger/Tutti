import SwiftUI
import QuartzCore

// The sheets that open over the editor: tempo, sharing, and the score's own settings.

// MARK: - Tempo

private struct TempoWord: Identifiable {
    let name: String
    let bpm: Double
    var id: String { name }
}

struct TempoSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var taps = TapTempo()

    private let words: [TempoWord] = [
        TempoWord(name: "Largo", bpm: 50),
        TempoWord(name: "Adagio", bpm: 70),
        TempoWord(name: "Andante", bpm: 92),
        TempoWord(name: "Moderato", bpm: 112),
        TempoWord(name: "Allegro", bpm: 132),
        TempoWord(name: "Vivace", bpm: 160),
        TempoWord(name: "Presto", bpm: 188),
    ]

    var body: some View {
        let compose = app.compose
        let tempo = Binding<Double>(get: { compose.score.tempo }, set: { compose.setTempo($0) })
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 10) {
                        TempoMark(time: compose.score.time, tempo: compose.score.tempo, sp: 8,
                                  font: Theme.display(34, weight: .bold))
                            .frame(maxWidth: .infinity)
                        Slider(value: tempo, in: Score.tempoRange, step: 1)
                            .accessibilityLabel("Tempo")
                    }
                    .padding(.vertical, 4)
                    Stepper("Beats per minute", value: tempo, in: Score.tempoRange, step: 1)
                    Button {
                        if let bpm = taps.tap(at: CACurrentMediaTime()) {
                            compose.setTempo(bpm)
                        }
                    } label: {
                        Label("Tap to set the tempo", systemImage: "hand.tap")
                    }
                } footer: {
                    Text("In 6/8 a beat is a dotted quarter note, so the number counts those.")
                }
                .listRowBackground(Theme.surface)

                Section("Usual speeds") {
                    ForEach(words) { word in
                        Button {
                            compose.setTempo(word.bpm)
                        } label: {
                            HStack {
                                Text(word.name)
                                    .foregroundStyle(Theme.text)
                                Spacer()
                                Text("\(Int(word.bpm))")
                                    .foregroundStyle(Theme.textSoft)
                            }
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }
            .themedPage("Tempo")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
    }
}

// MARK: - Sharing

struct ShareSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var midi: URL?
    @State private var file: URL?
    /// The PDFs made so far, by part; the full score is -1.
    @State private var printed: [Int: URL] = [:]

    /// One PDF on offer: everyone's music, or one player's.
    private struct Printable: Identifiable {
        let id: Int
        let title: String
    }

    private var printables: [Printable] {
        let score = app.compose.score
        guard score.parts.count > 1 else { return [Printable(id: -1, title: "Print or send as a PDF")] }
        return [Printable(id: -1, title: "Full score")] + score.parts.indices.map {
            Printable(id: $0, title: ScorePrint.partName(score.parts[$0], number: $0) + " part")
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(printables) { item in
                        if let url = printed[item.id] {
                            ShareLink(item: url) {
                                Label(item.title, systemImage: "printer")
                            }
                        } else {
                            HStack(spacing: 16) {
                                ProgressView()
                                Text(item.title)
                                    .foregroundStyle(Theme.textSoft)
                            }
                        }
                    }
                } header: {
                    Text("Sheet music")
                } footer: {
                    Text(app.compose.score.parts.count > 1
                         ? "A PDF to print or send. Each player's part is written in their own key."
                         : "A PDF to print, AirDrop or send to your section.")
                }
                .listRowBackground(Theme.surface)

                Section {
                    if let midi {
                        ShareLink(item: midi) {
                            Label("Send as a MIDI file", systemImage: "pianokeys")
                        }
                    }
                    if let file {
                        ShareLink(item: file) {
                            Label("Send as a Tutti score", systemImage: "doc.text")
                        }
                    }
                } footer: {
                    Text("MIDI opens in GarageBand, MuseScore and most other music apps. A Tutti score opens in Tutti on another phone: use Import on the Compose tab.")
                }
                .listRowBackground(Theme.surface)
            }
            .themedPage("Share")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                midi = app.compose.midiFile()
                file = app.compose.scoreFile()
            }
            .task { @MainActor in
                // Drawing the pages waits for the sheet to arrive, so that it slides up smoothly.
                try? await Task.sleep(for: .milliseconds(450))
                let score = app.compose.score
                for item in printables {
                    guard !Task.isCancelled else { return }
                    printed[item.id] = ScorePrint.file(for: score, part: item.id < 0 ? nil : item.id)
                    await Task.yield()
                }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
    }
}

// MARK: - Score settings

struct ScoreSettingsSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var movingNotes = true

    var body: some View {
        let compose = app.compose
        let score = compose.score
        let title = Binding<String>(get: { compose.score.title }, set: { compose.setTitle($0) })
        let composer = Binding<String>(get: { compose.score.composer }, set: { compose.setComposer($0) })
        // With one part the key is the one on its page; with more it is the concert key.
        let solo = score.parts.count == 1
        let shift = score.parts.first?.transposition ?? 0
        let key = Binding<ScoreKey>(
            get: { solo ? compose.score.writtenKey(of: 0) : compose.score.key },
            set: { chosen in compose.setKey(solo ? chosen.concert(below: shift) : chosen, movingNotes: movingNotes) }
        )
        let time = Binding<ScoreTime>(get: { compose.score.time }, set: { compose.setTime($0, pickup: compose.score.pickup) })
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Title", text: title)
                    TextField("Composer", text: composer)
                }
                .listRowBackground(Theme.surface)

                Section {
                    Picker("Key", selection: key) {
                        Section("Major") {
                            ForEach(ScoreKey.majors, id: \.self) { option in
                                Text(option.name).tag(option)
                            }
                        }
                        Section("Minor") {
                            ForEach(ScoreKey.minors, id: \.self) { option in
                                Text(option.name).tag(option)
                            }
                        }
                    }
                    Toggle("Move the notes to the new key", isOn: $movingNotes)
                        .tint(Theme.look.switchTint)
                } header: {
                    Text(solo ? "Key" : "Concert key")
                } footer: {
                    Text(keyText(score))
                }
                .listRowBackground(Theme.surface)

                Section {
                    Picker("Time signature", selection: time) {
                        ForEach(timeOptions(score), id: \.self) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    Stepper(value: pickupBinding(compose), in: 0...max(0, score.time.num - 1)) {
                        Text("Pickup: \(pickupText(score))")
                    }
                } header: {
                    Text("Time")
                } footer: {
                    Text("A pickup is a short first bar, for tunes that start before the first beat. Changing the time sets the music again in new bars.")
                }
                .listRowBackground(Theme.surface)

                Section {
                    ForEach(Array(score.parts.indices), id: \.self) { index in
                        NavigationLink {
                            PartSettings(index: index)
                        } label: {
                            partRow(score.parts[index], index: index)
                        }
                    }
                    Button {
                        compose.addPart()
                    } label: {
                        Label("Add a part", systemImage: "plus")
                    }
                    .disabled(score.parts.count >= 8)
                    copyMenu(compose)
                        .disabled(score.parts.count >= 8 || compose.isBlank)
                } header: {
                    Text("Parts")
                } footer: {
                    Text("Each part gets its own staff, and they all play together. A copy for another instrument is already transposed.")
                }
                .listRowBackground(Theme.surface)
            }
            .themedPage("Score settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
    }

    private func partDetail(_ part: ScorePart, index: Int) -> String {
        let score = app.compose.score
        var text = Instrument.with(id: part.instrument).name + " · " + part.clef.title + " clef"
        let written = score.writtenKey(of: index)
        if written.fifths != score.key.fifths { text += " · reads \(written.name)" }
        return text
    }

    /// "Copy a part for another instrument": which part, then which instrument.
    private func copyMenu(_ compose: ComposeModel) -> some View {
        let parts = compose.score.parts
        return Menu {
            if parts.count == 1 {
                instrumentChoices { compose.copyPart(0, for: $0) }
            } else {
                ForEach(Array(parts.indices), id: \.self) { index in
                    Menu(parts[index].name.isEmpty ? "Part \(index + 1)" : parts[index].name) {
                        instrumentChoices { compose.copyPart(index, for: $0) }
                    }
                }
            }
        } label: {
            Label("Copy a part for another instrument", systemImage: "doc.on.doc")
        }
    }

    private func instrumentChoices(_ choose: @escaping (Instrument) -> Void) -> some View {
        ForEach([Instrument.Family.woodwind, .brass, .percussion], id: \.self) { family in
            Section(family.rawValue) {
                ForEach(Instrument.all.filter { $0.family == family }) { instrument in
                    Button(instrument.name) { choose(instrument) }
                }
            }
        }
    }

    private func keyText(_ score: Score) -> String {
        let switchText = " With the switch on, the tune keeps its shape and moves up or down. Off, only the key signature changes."
        if score.parts.count > 1 {
            return "B♭, E♭ and F instruments read their own key signatures." + switchText
        }
        let written = score.writtenKey(of: 0)
        var text = "\(written.name) has \(written.signatureText)."
        if written.fifths != score.key.fifths { text += " It sounds in concert \(score.key.name)." }
        return text + switchText
    }

    private func timeOptions(_ score: Score) -> [ScoreTime] {
        var options = ScoreTime.presets
        if !options.contains(score.time) { options.insert(score.time, at: 0) }
        return options
    }

    private func pickupBinding(_ compose: ComposeModel) -> Binding<Int> {
        Binding<Int>(
            get: {
                let unit = max(1, compose.score.time.unit)
                return compose.score.pickup / unit
            },
            set: { count in
                let unit = max(1, compose.score.time.unit)
                compose.setTime(compose.score.time, pickup: count * unit)
            }
        )
    }

    private func pickupText(_ score: Score) -> String {
        let unit = max(1, score.time.unit)
        let count = score.pickup / unit
        if count == 0 { return "none" }
        let name: String
        switch score.time.den {
        case 1: name = "whole note"
        case 2: name = "half note"
        case 8: name = "eighth note"
        case 16: name = "sixteenth note"
        default: name = "quarter note"
        }
        return "\(count) \(name)" + (count == 1 ? "" : "s")
    }

    private func partRow(_ part: ScorePart, index: Int) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(part.name.isEmpty ? "Part \(index + 1)" : part.name)
                    .foregroundStyle(Theme.text)
                Text(partDetail(part, index: index))
                    .font(Theme.label(13))
                    .foregroundStyle(Theme.textSoft)
            }
            Spacer()
            if part.muted {
                Image(systemName: "speaker.slash")
                    .foregroundStyle(Theme.textSoft)
                    .accessibilityLabel("Muted")
            }
        }
    }
}

// MARK: - One part

extension Instrument {
    /// The clef a part for this instrument is usually written in.
    var suggestedClef: Clef {
        switch id {
        case "tuba", "euphonium", "trombone", "bassoon", "timpani": return .bass
        default: return .treble
        }
    }

    /// The sound that suits the instrument best of the ones the score can play.
    var suggestedSound: ScoreSound {
        switch id {
        case "piccolo", "flute": return .flute
        case "oboe", "english-horn", "bassoon", "eb-clarinet", "bb-clarinet", "alto-clarinet", "bass-clarinet",
             "alto-sax", "tenor-sax", "bari-sax":
            return .clarinet
        case "trumpet", "horn", "trombone", "euphonium", "baritone-tc", "tuba": return .trumpet
        case "timpani": return .marimba
        default: return .piano
        }
    }
}

struct PartSettings: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let index: Int
    /// Whether a new instrument gets the notes rewritten. Unset until the switch is touched.
    @State private var rewrites: Bool?

    var body: some View {
        let compose = app.compose
        if compose.score.parts.indices.contains(index) {
            form(compose, part: compose.score.parts[index])
        } else {
            Color.clear
        }
    }

    private func form(_ compose: ComposeModel, part: ScorePart) -> some View {
        let at = index
        let name = Binding<String>(
            get: { compose.score.parts.indices.contains(at) ? compose.score.parts[at].name : "" },
            set: { text in compose.tunePart(at) { $0.name = text } }
        )
        // In a band score the sound matters; a player on their own usually wants the notes left alone.
        let keepingSound = rewrites ?? (compose.score.parts.count > 1)
        let instrument = Binding<String>(
            get: { compose.score.parts.indices.contains(at) ? compose.score.parts[at].instrument : "concert" },
            set: { id in compose.changeInstrument(at, to: id, keepingSound: keepingSound) }
        )
        let rewrite = Binding<Bool>(get: { keepingSound }, set: { rewrites = $0 })
        let clef = Binding<Clef>(
            get: { compose.score.parts.indices.contains(at) ? compose.score.parts[at].clef : .treble },
            set: { value in compose.changePart(at) { $0.clef = value } }
        )
        let sound = Binding<ScoreSound>(
            get: { compose.score.parts.indices.contains(at) ? compose.score.parts[at].sound : .piano },
            set: { value in compose.tunePart(at) { $0.sound = value } }
        )
        let volume = Binding<Double>(
            get: { compose.score.parts.indices.contains(at) ? compose.score.parts[at].volume : 0.8 },
            set: { value in compose.tunePart(at) { $0.volume = value } }
        )
        let muted = Binding<Bool>(
            get: { compose.score.parts.indices.contains(at) ? compose.score.parts[at].muted : false },
            set: { value in compose.tunePart(at) { $0.muted = value } }
        )
        let chosen = Instrument.with(id: part.instrument)
        return Form {
            Section("Name") {
                TextField("Name", text: name)
            }
            .listRowBackground(Theme.surface)

            Section {
                Picker("Instrument", selection: instrument) {
                    ForEach(Instrument.all) { option in
                        Text(option.name).tag(option.id)
                    }
                }
                Picker("Clef", selection: clef) {
                    ForEach(Clef.allCases, id: \.self) { option in
                        Text(option.title).tag(option)
                    }
                }
                Toggle("Keep the sound when the instrument changes", isOn: rewrite)
                    .tint(Theme.look.switchTint)
            } header: {
                Text("Written for")
            } footer: {
                Text(soundsText(chosen) + " With the switch on, a new instrument gets the notes rewritten.")
            }
            .listRowBackground(Theme.surface)

            Section("Playback") {
                Picker("Sound", selection: sound) {
                    ForEach(ScoreSound.allCases, id: \.self) { option in
                        Text(option.title).tag(option)
                    }
                }
                HStack(spacing: 12) {
                    Image(systemName: "speaker.fill")
                        .foregroundStyle(Theme.textSoft)
                    Slider(value: volume, in: 0.1...1)
                        .accessibilityLabel("Volume")
                    Image(systemName: "speaker.wave.3.fill")
                        .foregroundStyle(Theme.textSoft)
                }
                Toggle("Mute this part", isOn: muted)
                    .tint(Theme.look.switchTint)
            }
            .listRowBackground(Theme.surface)

            if compose.score.parts.count > 1 {
                Section {
                    Button(role: .destructive) {
                        compose.removePart(at)
                        dismiss()
                    } label: {
                        Label("Remove this part", systemImage: "trash")
                    }
                }
                .listRowBackground(Theme.surface)
            }
        }
        .themedPage(part.name.isEmpty ? "Part \(index + 1)" : part.name)
    }

    private func soundsText(_ instrument: Instrument) -> String {
        let offset = instrument.writtenOffset
        if offset == 0 { return "The notes sound as they are written." }
        let amount = abs(offset)
        let size = amount == 12 ? "an octave" : "\(amount) semitones"
        let direction = offset > 0 ? "lower" : "higher"
        return "The notes are written for the \(instrument.name) and sound \(size) \(direction) than written."
    }
}
