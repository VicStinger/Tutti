import SwiftUI

// The panels under the page, one for each way of putting music in.

/// Which part the notes go to, when there is more than one.
struct PartPicker: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let compose = app.compose
        let binding = Binding<Int>(get: { compose.part }, set: { compose.choose(part: $0) })
        SegmentBar(values: Array(compose.score.parts.indices), selection: binding) { index in
            Text(label(index, compose: compose))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private func label(_ index: Int, compose: ComposeModel) -> String {
        guard compose.score.parts.indices.contains(index) else { return "" }
        let name = compose.score.parts[index].name
        return name.isEmpty ? "Part \(index + 1)" : name
    }
}

private func accidentalKey(_ alter: Int, code: UInt16, name: String, compose: ComposeModel) -> some View {
    KeyCap(name: name, selected: compose.accidental == alter, action: { compose.arm(accidental: alter) }) {
        GlyphIcon(code: code, sp: 7)
    }
}

private func octaveKey(up: Bool, compose: ComposeModel) -> some View {
    KeyCap(name: up ? "Octave up" : "Octave down", action: { compose.shiftReference(octaves: up ? 1 : -1) }) {
        VStack(spacing: 0) {
            Image(systemName: up ? "arrow.up" : "arrow.down")
                .font(.system(size: 13, weight: .bold))
            Text("8va")
                .font(Theme.label(11, weight: .semibold))
        }
    }
}

// MARK: - Type

struct TypePanel: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let compose = app.compose
        VStack(spacing: 6) {
            if compose.score.parts.count > 1 {
                PartPicker()
            }
            ValueRow(selectedValue: compose.value, dotted: compose.dotted, triplet: compose.triplet,
                     pick: { compose.choose(value: $0) }, toggleDot: { compose.toggleDot() },
                     toggleTriplet: { compose.toggleTriplet() })
            HStack(spacing: 5) {
                ForEach(0..<7, id: \.self) { letter in
                    letterKey(letter, compose: compose)
                }
            }
            HStack(spacing: 5) {
                accidentalKey(-1, code: ScoreGlyph.flat, name: "Flat", compose: compose)
                accidentalKey(0, code: ScoreGlyph.natural, name: "Natural", compose: compose)
                accidentalKey(1, code: ScoreGlyph.sharp, name: "Sharp", compose: compose)
                octaveKey(up: false, compose: compose)
                octaveKey(up: true, compose: compose)
                KeyCap(name: "Rest", action: { compose.enterRest() }) {
                    GlyphIcon(code: ScoreGlyph.restQuarter, sp: 7)
                }
            }
            HStack(spacing: 5) {
                KeyCap(name: "Back one", action: { compose.moveCursor(by: -1) }) {
                    Image(systemName: "chevron.left")
                }
                KeyCap(name: "Forward one", action: { compose.moveCursor(by: 1) }) {
                    Image(systemName: "chevron.right")
                }
                KeyCap(name: "Tie to the next note", action: { compose.tieBack() }) {
                    TieIcon()
                }
                KeyCap(name: "Chord", selected: compose.chord, action: { compose.toggleChord() }) {
                    Text("Chord")
                }
                KeyCap(name: "Dynamics and articulation for the last note", action: { compose.markLastNote() }) {
                    Text("Marks")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                KeyCap(name: "Delete the last note", action: { compose.backspace() }) {
                    Image(systemName: "delete.left")
                }
            }
        }
    }

    private func letterKey(_ letter: Int, compose: ComposeModel) -> some View {
        let pitch = compose.pitch(forLetter: letter)
        return KeyCap(name: pitch.name, height: 52, action: { compose.enter(letter: letter) }) {
            VStack(spacing: 0) {
                Text(NotePitch.letterNames[letter])
                    .font(Theme.display(22, weight: .bold))
                Text(pitch.accidentalText + String(pitch.octave))
                    .font(Theme.label(11, weight: .medium))
                    .opacity(0.7)
            }
        }
    }
}

// MARK: - Staff

struct StaffPanel: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let compose = app.compose
        VStack(spacing: 6) {
            if compose.score.parts.count > 1 {
                PartPicker()
            }
            ValueRow(selectedValue: compose.value, dotted: compose.dotted, triplet: compose.triplet,
                     pick: { compose.choose(value: $0) }, toggleDot: { compose.toggleDot() },
                     toggleTriplet: { compose.toggleTriplet() })
            HStack(spacing: 5) {
                accidentalKey(-1, code: ScoreGlyph.flat, name: "Flat", compose: compose)
                accidentalKey(0, code: ScoreGlyph.natural, name: "Natural", compose: compose)
                accidentalKey(1, code: ScoreGlyph.sharp, name: "Sharp", compose: compose)
                KeyCap(name: "Rest", action: { compose.enterRest() }) {
                    GlyphIcon(code: ScoreGlyph.restQuarter, sp: 7)
                }
                KeyCap(name: "Chord", selected: compose.chord, action: { compose.toggleChord() }) {
                    Text("Chord")
                }
                KeyCap(name: "Move the note down", enabled: compose.hasSelection, action: { compose.nudge(steps: -1) }) {
                    Image(systemName: "arrow.down")
                }
                KeyCap(name: "Move the note up", enabled: compose.hasSelection, action: { compose.nudge(steps: 1) }) {
                    Image(systemName: "arrow.up")
                }
            }
            HStack(spacing: 8) {
                KeyCap(name: "Dynamics and articulation for the last note", height: 34, action: { compose.markLastNote() }) {
                    Text("Marks")
                        .font(Theme.label(13, weight: .semibold))
                }
                .frame(width: 84)
                PanelCaption(text: "Tap the staff to place a note. Arrows nudge it.")
            }
        }
    }
}

// MARK: - Edit

struct EditPanel: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let compose = app.compose
        let page = Binding<EditPage>(get: { compose.editPage }, set: { compose.editPage = $0 })
        VStack(spacing: 6) {
            summaryRow(compose)
            SegmentBar(values: EditPage.allCases, selection: page) { Text($0.title) }
            Group {
                switch compose.editPage {
                case .pitch: pitchPage(compose)
                case .length: lengthPage(compose)
                case .marks: marksPage(compose)
                case .bars: barsPage(compose)
                }
            }
            actionRow(compose)
        }
    }

    private func smallKey(_ title: String, selected: Bool = false, enabled: Bool = true,
                          action: @escaping () -> Void) -> some View {
        KeyCap(name: title, selected: selected, enabled: enabled, height: 34, action: action) {
            Text(title)
                .font(Theme.label(13, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private func summaryRow(_ compose: ComposeModel) -> some View {
        HStack(spacing: 5) {
            Text(compose.selectionSummary)
                .font(Theme.label(13, weight: .medium))
                .foregroundStyle(Theme.textSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
            smallKey("Range", selected: compose.extending, enabled: compose.hasSelection) {
                compose.extending.toggle()
            }
            .frame(width: 66)
            smallKey("Bar") { compose.selectBar() }
                .frame(width: 52)
            smallKey("All") { compose.selectAll() }
                .frame(width: 48)
        }
    }

    private func pitchPage(_ compose: ComposeModel) -> some View {
        let on = compose.hasSelection
        return VStack(spacing: 6) {
            HStack(spacing: 5) {
                KeyCap(name: "Down a step", enabled: on, action: { compose.nudge(steps: -1) }) {
                    Image(systemName: "arrow.down")
                }
                KeyCap(name: "Up a step", enabled: on, action: { compose.nudge(steps: 1) }) {
                    Image(systemName: "arrow.up")
                }
                KeyCap(name: "Flat", enabled: on, action: { compose.respell(-1) }) {
                    GlyphIcon(code: ScoreGlyph.flat, sp: 7)
                }
                KeyCap(name: "Natural", enabled: on, action: { compose.respell(0) }) {
                    GlyphIcon(code: ScoreGlyph.natural, sp: 7)
                }
                KeyCap(name: "Sharp", enabled: on, action: { compose.respell(1) }) {
                    GlyphIcon(code: ScoreGlyph.sharp, sp: 7)
                }
                octaveEditKey(up: false, compose: compose)
                octaveEditKey(up: true, compose: compose)
            }
            HStack(spacing: 5) {
                KeyCap(name: "Down a half step", enabled: on, height: 38, action: { compose.nudge(semitones: -1) }) {
                    Text("½ step ▼")
                }
                KeyCap(name: "Up a half step", enabled: on, height: 38, action: { compose.nudge(semitones: 1) }) {
                    Text("½ step ▲")
                }
            }
        }
    }

    private func octaveEditKey(up: Bool, compose: ComposeModel) -> some View {
        KeyCap(name: up ? "Up an octave" : "Down an octave", enabled: compose.hasSelection,
               action: { compose.nudge(semitones: up ? 12 : -12) }) {
            VStack(spacing: 0) {
                Image(systemName: up ? "arrow.up" : "arrow.down")
                    .font(.system(size: 13, weight: .bold))
                Text("8va")
                    .font(Theme.label(11, weight: .semibold))
            }
        }
    }

    private func lengthPage(_ compose: ComposeModel) -> some View {
        let single = compose.selectsOneEvent
        let known = compose.selectedValue
        let dots = known?.dots ?? 0
        let isTriplet = compose.selectedTriplet
        return VStack(spacing: 6) {
            ValueRow(selectedValue: known?.value, dotted: dots > 0, triplet: isTriplet, enabled: single,
                     pick: { compose.changeLength(value: $0, dotted: dots > 0, triplet: isTriplet) },
                     toggleDot: {
                         if let known { compose.changeLength(value: known.value, dotted: dots == 0, triplet: false) }
                     },
                     toggleTriplet: {
                         if let known { compose.changeLength(value: known.value, dotted: false, triplet: !isTriplet) }
                     })
            HStack(spacing: 5) {
                KeyCap(name: "Tie to the next note", selected: compose.isTied, enabled: compose.canTie || compose.isTied,
                       height: 38, action: { compose.toggleTie() }) {
                    HStack(spacing: 6) {
                        TieIcon()
                        Text("Tie")
                    }
                }
                PanelCaption(text: single ? "Lengthening a note writes over what follows it."
                                          : "Pick one note to change its length.")
            }
        }
    }

    private func marksPage(_ compose: ComposeModel) -> some View {
        let group = Binding<MarkPage>(get: { compose.markPage }, set: { compose.markPage = $0 })
        return VStack(spacing: 6) {
            SegmentBar(values: MarkPage.allCases, selection: group) {
                Text($0.title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            switch compose.markPage {
            case .articulations: articulationKeys(compose)
            case .dynamics: dynamicKeys(compose)
            case .spans: spanKeys(compose)
            }
        }
    }

    private func articulationKeys(_ compose: ComposeModel) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                markKey(.staccato, code: ScoreGlyph.staccatoAbove, size: 16, name: "Staccato",
                        replacing: .staccatissimo, compose: compose)
                markKey(.staccatissimo, code: ScoreGlyph.staccatissimoAbove, size: 12, name: "Staccatissimo",
                        replacing: .staccato, compose: compose)
                markKey(.tenuto, code: ScoreGlyph.tenutoAbove, size: 14, name: "Tenuto", compose: compose)
                markKey(.accent, code: ScoreGlyph.accentAbove, size: 10, name: "Accent",
                        replacing: .marcato, compose: compose)
            }
            HStack(spacing: 5) {
                markKey(.marcato, code: ScoreGlyph.marcatoAbove, size: 10, name: "Marcato",
                        replacing: .accent, compose: compose)
                markKey(.trill, code: ScoreGlyph.trill, size: 7, name: "Trill", compose: compose)
                markKey(.breath, code: ScoreGlyph.breath, size: 14, name: "Breath mark", compose: compose)
                markKey(.fermata, code: ScoreGlyph.fermataAbove, size: 8, name: "Fermata", compose: compose)
            }
        }
    }

    private func markKey(_ mark: ScoreMarks, code: UInt16, size: CGFloat, name: String, replacing others: ScoreMarks = [],
                         compose: ComposeModel) -> some View {
        KeyCap(name: name, selected: compose.has(mark: mark), enabled: compose.hasSelection, height: 46,
               action: { compose.toggle(mark: mark, replacing: others) }) {
            VStack(spacing: 2) {
                GlyphIcon(code: code, sp: size)
                    .frame(height: 20)
                Text(name)
                    .font(Theme.label(10, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }

    private func dynamicKeys(_ compose: ComposeModel) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                ForEach([ScoreDynamic.ppp, .pp, .p, .mp, .mf], id: \.self) { dynamic in
                    dynamicKey(dynamic, compose: compose)
                }
            }
            HStack(spacing: 5) {
                ForEach([ScoreDynamic.f, .ff, .fff, .sfz], id: \.self) { dynamic in
                    dynamicKey(dynamic, compose: compose)
                }
                KeyCap(name: "No dynamic", enabled: compose.selectedDynamic != nil, height: 40,
                       action: { compose.set(dynamic: nil) }) {
                    Image(systemName: "xmark")
                }
            }
        }
    }

    private func dynamicKey(_ dynamic: ScoreDynamic, compose: ComposeModel) -> some View {
        KeyCap(name: "Dynamic \(dynamic.name)", selected: compose.selectedDynamic == dynamic,
               enabled: compose.hasSelection, height: 40,
               action: { compose.set(dynamic: compose.selectedDynamic == dynamic ? nil : dynamic) }) {
            GlyphIcon(code: ScoreGlyph.dynamic(dynamic), sp: 6)
        }
    }

    private func spanKeys(_ compose: ComposeModel) -> some View {
        let ready = compose.pickedNoteCount >= 2
        return VStack(spacing: 6) {
            HStack(spacing: 5) {
                spanKey("Crescendo", selected: compose.has(hairpin: .crescendo), enabled: ready,
                        icon: HairpinIcon(opening: true), action: { compose.toggle(hairpin: .crescendo) })
                spanKey("Diminuendo", selected: compose.has(hairpin: .diminuendo), enabled: ready,
                        icon: HairpinIcon(opening: false), action: { compose.toggle(hairpin: .diminuendo) })
                spanKey("Slur", selected: compose.hasSlur, enabled: ready,
                        icon: SlurIcon(), action: { compose.toggleSlur() })
                spanKey("Remove", selected: false, enabled: compose.hasSelection,
                        icon: Image(systemName: "xmark"), action: { compose.clearSpans() })
            }
            PanelCaption(text: ready ? "Over the \(compose.pickedNoteCount) picked notes."
                                     : "Pick two or more notes: tap one, turn on Range, tap another.")
        }
    }

    private func spanKey<Icon: View>(_ title: String, selected: Bool, enabled: Bool, icon: Icon,
                                     action: @escaping () -> Void) -> some View {
        KeyCap(name: title, selected: selected, enabled: enabled, height: 46, action: action) {
            VStack(spacing: 2) {
                icon
                    .frame(height: 20)
                Text(title)
                    .font(Theme.label(10, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }

    private func barsPage(_ compose: ComposeModel) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                smallKey("Add before") { compose.insertBar(after: false) }
                smallKey("Add after") { compose.insertBar(after: true) }
                smallKey("Delete bar") { compose.deleteBar() }
                smallKey("Clear bar") { compose.clearBar() }
            }
            HStack(spacing: 5) {
                smallKey("Add a bar at the end") { compose.addBarAtEnd() }
                PanelCaption(text: "Bar \(compose.focusBar) of \(compose.score.measureCount)")
                    .frame(width: 96)
            }
        }
    }

    private func actionRow(_ compose: ComposeModel) -> some View {
        HStack(spacing: 5) {
            smallKey("Copy", enabled: compose.hasSelection) { compose.copySelection() }
            smallKey("Cut", enabled: compose.hasSelection) { compose.cutSelection() }
            smallKey("Paste", enabled: !compose.clipboard.isEmpty) { compose.paste() }
            smallKey("Delete", enabled: compose.hasSelection) { compose.deleteSelection() }
            smallKey("Done", enabled: compose.hasSelection) { compose.clearSelection() }
        }
    }
}
