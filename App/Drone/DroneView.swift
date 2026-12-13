import SwiftUI

extension Chord {
    var title: String {
        switch self {
        case .unison: return "Unison"
        case .fifth: return "Fifth"
        case .major: return "Major"
        case .minor: return "Minor"
        }
    }
}

extension Timbre {
    var title: String {
        switch self {
        case .warm: return "Brass tone"
        case .reed: return "Reed tone"
        case .pure: return "Pure tone"
        }
    }
}

/// Reference pitches laid out round the circle of fifths.
struct DroneView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        GeometryReader { geometry in
            if geometry.size.width > geometry.size.height {
                HStack(spacing: 24) {
                    circleOfFifths(side: min(geometry.size.height - 16, geometry.size.width * 0.5))
                    VStack(spacing: 0) {
                        ScrollView {
                            controls.padding(.vertical, 8)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        startButton.padding(.bottom, 8)
                    }
                }
                .padding(.horizontal, 16)
                .frame(width: geometry.size.width, height: geometry.size.height)
            } else {
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 14) {
                            circleOfFifths(side: portraitSide(in: geometry.size))
                            controls
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    startButton
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                }
            }
        }
        .onChange(of: app.settings.droneChord) { _, _ in app.drone.refresh() }
        .onChange(of: app.settings.droneTemperament) { _, _ in app.drone.refresh() }
        .onChange(of: app.settings.droneTimbre) { _, _ in app.drone.refresh() }
        .onChange(of: app.settings.droneOctave) { _, _ in app.drone.refresh() }
    }

    private func portraitSide(in size: CGSize) -> CGFloat {
        // Leaves room for the controls and the Start button below them.
        let roomAboveControls: CGFloat = max(250, size.height - 355)
        let widest: CGFloat = min(size.width - 24, 560)
        return min(widest, roomAboveControls)
    }

    private func circleOfFifths(side: CGFloat) -> some View {
        let settings = app.settings
        let root = app.drone.rootMidi
        let chord = settings.droneChord
        let concert = NoteName(midi: root, spelling: settings.spelling)
        let written = NoteName(midi: settings.instrument.writtenMidi(forConcert: root), spelling: settings.spelling)
        let sounding = chord.frequencies(rootMidi: root, temperament: settings.droneTemperament, a4: settings.a4)
        let pure = chord.frequencies(rootMidi: root, temperament: .just, a4: settings.a4)
        let drift = zip(sounding, pure).map { $0 - $1 }
        let button: CGFloat = max(40, min(54, side * 0.14))
        let radius: CGFloat = side / 2 - button / 2 - 2
        let beatless = chord != .unison && settings.droneTemperament == .just

        return ZStack {
            ChordFigure(lobes: chord.lobes, drift: drift, playing: app.drone.isPlaying,
                        colour: beatless ? Theme.inTune : Theme.accent)
                .frame(width: side - button * 2 - 12, height: side - button * 2 - 12)
            VStack(spacing: 0) {
                NoteLabel(note: concert, size: side * 0.13)
                Text(settings.instrument.isTransposing ? "your \(written.text)" : "concert")
                    .font(Theme.label(14, weight: .medium))
                    .foregroundStyle(Theme.textSoft)
            }
            ForEach(0..<12, id: \.self) { step in
                let pitchClass = (step * 7) % 12
                let angle = Double(step) / 12 * 2 * Double.pi - Double.pi / 2
                noteButton(pitchClass, size: button)
                    .offset(x: radius * CGFloat(cos(angle)), y: radius * CGFloat(sin(angle)))
            }
        }
        .frame(width: side, height: side)
    }

    private func noteButton(_ pitchClass: Int, size: CGFloat) -> some View {
        let selected = app.settings.dronePitchClass == pitchClass
        let playing = selected && app.drone.isPlaying
        let name = NoteName(midi: 60 + pitchClass, spelling: app.settings.spelling).name
        let look = Theme.look
        let shape = MarkerShape(kind: look.markerKind)
        let fill = selected ? (playing ? look.inTune : look.accent) : look.well.opacity(0.8)
        let ink = selected ? (playing ? look.onInTune : look.onAccent) : look.text
        return Button {
            app.drone.select(pitchClass: pitchClass)
        } label: {
            Text(name)
                .font(look.display(size * 0.4 * CGFloat(look.markerTextScale), weight: .semibold))
                .foregroundStyle(ink)
                .offset(y: size * CGFloat(look.markerTextShift))
                .frame(width: size, height: size)
                .background { shape.fill(fill) }
                .overlay { shape.strokeBorder(look.markerStroke, lineWidth: look.markerWidth) }
                .shadow(color: playing ? look.inTune.opacity(0.8) : .clear, radius: 12)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Concert \(name)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var controls: some View {
        @Bindable var settings = app.settings
        return VStack(spacing: 12) {
            SegmentBar(values: Chord.allCases, selection: $settings.droneChord) { chord in
                Text(chord.title)
            }

            HStack(spacing: 10) {
                octaveStepper
                Menu {
                    Picker("Tone", selection: $settings.droneTimbre) {
                        ForEach(Timbre.allCases, id: \.self) { timbre in
                            Text(timbre.title).tag(timbre)
                        }
                    }
                } label: {
                    Label(settings.droneTimbre.title, systemImage: "waveform")
                        .frame(maxWidth: .infinity)
                }
                .menuStyle(.button)
                .buttonStyle(PillStyle())
            }

            if settings.droneChord != .unison {
                SegmentBar(values: Temperament.allCases, selection: $settings.droneTemperament) { temperament in
                    Text(temperament == .just ? "Pure (just)" : "Tuner (equal)")
                }
            }

            Text(app.drone.failure ?? explanation)
                .font(Theme.label(14))
                .foregroundStyle(Theme.textSoft)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 36)

            HStack(spacing: 8) {
                Text("Tune to")
                    .font(Theme.label(15, weight: .medium))
                    .foregroundStyle(Theme.textSoft)
                Spacer(minLength: 4)
                tuningButton("B♭", pitchClass: 10, octave: 3)
                tuningButton("F", pitchClass: 5, octave: 3)
                tuningButton("A", pitchClass: 9, octave: 4)
            }
        }
    }

    private var startButton: some View {
        Button {
            app.drone.toggle()
        } label: {
            Label(app.drone.isPlaying ? "Stop drone" : "Start drone",
                  systemImage: app.drone.isPlaying ? "stop.fill" : "play.fill")
        }
        .buttonStyle(StageButtonStyle(filled: true))
    }

    private var octaveStepper: some View {
        HStack(spacing: 0) {
            Button {
                app.settings.droneOctave -= 1
            } label: {
                Image(systemName: "minus").frame(width: 44, height: 40).contentShape(Rectangle())
            }
            .disabled(app.settings.droneOctave <= 1)
            .accessibilityLabel("Octave down")

            Text("Octave \(app.settings.droneOctave)")
                .monospacedDigit()
                .lineLimit(1)
                .frame(maxWidth: .infinity)

            Button {
                app.settings.droneOctave += 1
            } label: {
                Image(systemName: "plus").frame(width: 44, height: 40).contentShape(Rectangle())
            }
            .disabled(app.settings.droneOctave >= 5)
            .accessibilityLabel("Octave up")
        }
        .font(Theme.label(15, weight: .semibold))
        .buttonStyle(.plain)
        .background { Plate(role: .quiet, cut: Theme.look.pillCut) }
        .frame(maxWidth: .infinity)
    }

    private func tuningButton(_ name: String, pitchClass: Int, octave: Int) -> some View {
        let active = app.drone.isPlaying
            && app.settings.droneChord == .unison
            && app.settings.dronePitchClass == pitchClass
            && app.settings.droneOctave == octave
        return Button(name) {
            if active {
                app.drone.stop()
            } else {
                app.drone.tune(to: pitchClass, octave: octave)
            }
        }
        .buttonStyle(PillStyle(selected: active))
        .accessibilityLabel("Tune to concert \(name)")
    }

    /// What the section should listen for.
    private var explanation: String {
        let settings = app.settings
        let chord = settings.droneChord
        guard let adjustment = chord.justAdjustment,
              let beats = chord.equalBeatRate(rootMidi: app.drone.rootMidi, a4: settings.a4)
        else {
            return "Match the drone until the wobble between you disappears."
        }
        let interval = chord == .fifth ? "fifth" : "third"
        switch settings.droneTemperament {
        case .just:
            let cents = Int(abs(adjustment).rounded())
            let direction = adjustment < 0 ? "lower" : "higher"
            return "The \(interval) sits \(cents) cents \(direction) than your tuner says, so nothing beats."
        case .equal:
            let rate = Int(beats.rounded())
            let often = rate <= 1 ? "about once a second" : "about \(rate) times a second"
            return "Listen for the \(interval) beating \(often)."
        }
    }
}
