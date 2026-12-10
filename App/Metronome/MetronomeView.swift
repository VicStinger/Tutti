import SwiftUI

struct MetronomeView: View {
    @Environment(AppModel.self) private var app
    @State private var choosingMeter = false

    var body: some View {
        GeometryReader { geometry in
            if geometry.size.width > geometry.size.height {
                HStack(spacing: 24) {
                    VStack(spacing: 8) {
                        stage
                        smallButtons
                    }
                    VStack(spacing: 14) {
                        tempo
                        ruler
                        beats
                        meterRow
                        transport
                    }
                    .frame(width: min(430, geometry.size.width * 0.48))
                }
                .padding(16)
            } else {
                VStack(spacing: 10) {
                    tempo
                    ruler
                    stage
                    smallButtons
                    beats
                    meterRow
                    transport
                }
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 10)
            }
        }
        .background { flash }
        .sensoryFeedback(trigger: app.metronome.beatsPlayed) { _, _ in
            guard app.settings.haptics, app.metronome.isRunning else { return nil }
            return app.metronome.beat == 0 ? .impact(weight: .heavy) : .impact(weight: .light)
        }
        .sheet(isPresented: $choosingMeter) {
            MeterSheet().environment(app)
        }
    }

    private var tempo: some View {
        VStack(spacing: 0) {
            Text(app.metronome.failure ?? Tempo.marking(for: app.metronome.tempo))
                .italic()
                .font(Theme.display(20))
                .foregroundStyle(Theme.accent)
            HStack(spacing: 0) {
                stepButton("minus", by: -1, label: "Slower")
                Spacer(minLength: 4)
                HStack(alignment: .lastTextBaseline, spacing: 10) {
                    BeatUnitGlyph(unit: app.settings.meter.unit, height: 38)
                        .alignmentGuide(.lastTextBaseline) { $0[.bottom] }
                    Text("=")
                        .font(Theme.display(30))
                    Text("\(Int(app.metronome.tempo))")
                        .font(Theme.display(68, weight: .semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                        .frame(minWidth: 116, alignment: .leading)
                }
                Spacer(minLength: 4)
                stepButton("plus", by: 1, label: "Faster")
            }
        }
    }

    private func stepButton(_ symbol: String, by delta: Double, label: String) -> some View {
        Button {
            app.metronome.nudge(delta)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .bold))
                .frame(width: 52, height: 52)
                .background { Plate(role: .quiet, cut: Theme.look.pillCut) }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .disabled(app.metronome.speedBuilderRunning)
        .opacity(app.metronome.speedBuilderRunning ? 0.35 : 1)
        .accessibilityLabel(label)
    }

    private var ruler: some View {
        TempoRuler(bpm: app.metronome.tempo) { app.metronome.setBPM($0) }
            .frame(height: 48)
            .allowsHitTesting(!app.metronome.speedBuilderRunning)
    }

    private var stage: some View {
        ConductorStage(
            meter: app.settings.meter,
            accents: app.settings.accents,
            bpm: app.metronome.tempo,
            mirrored: app.settings.conductorView == .section,
            running: app.metronome.isRunning,
            position: { app.metronome.currentPosition() }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var smallButtons: some View {
        HStack(spacing: 22) {
            viewToggle
            speedBuilderButton
        }
    }

    private var speedBuilderButton: some View {
        let on = app.settings.rampOn
        let start = Int(app.settings.bpm)
        let goal = Int(app.settings.rampGoal)
        let title: String = on ? "\(start) → \(goal)" : "Speed builder"
        let spoken: String = on ? "Speed builder, on. From \(start) to \(goal)" : "Speed builder, off"
        return Button {
            app.editingSpeedBuilder = true
        } label: {
            Label(title, systemImage: "chart.line.uptrend.xyaxis")
                .font(Theme.label(13, weight: .medium))
                .foregroundStyle(on ? Theme.accent : Theme.textSoft)
                .lineLimit(1)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spoken)
    }

    private var viewToggle: some View {
        let fromSection = app.settings.conductorView == .section
        return Button {
            app.settings.conductorView = fromSection ? .podium : .section
        } label: {
            Label(fromSection ? "As the band sees it" : "From the podium", systemImage: "arrow.left.arrow.right")
                .font(Theme.label(13, weight: .medium))
                .foregroundStyle(Theme.textSoft)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Mirrors the conducting pattern")
    }

    private var beats: some View {
        BeatRow(
            meter: app.settings.meter,
            accents: app.settings.accents,
            current: app.metronome.isRunning ? app.metronome.beat : nil,
            onTap: { app.metronome.cycleAccent($0) }
        )
        .frame(height: 42)
    }

    private var meterRow: some View {
        HStack(spacing: 10) {
            Button {
                choosingMeter = true
            } label: {
                HStack(spacing: 7) {
                    TimeSignature(top: app.settings.meter.top, bottom: app.settings.meter.bottom, height: 32)
                    if let grouping = app.settings.meter.grouping {
                        Text(grouping).font(Theme.label(12, weight: .semibold))
                    }
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .bold))
                }
                .frame(minHeight: 46)
            }
            .buttonStyle(PillStyle())
            .accessibilityLabel("Time signature \(app.settings.meter.id)")

            SegmentBar(values: app.settings.meter.divisionChoices, selection: divisions) { value in
                NoteGroupIcon(unit: app.settings.meter.unit, divisions: value,
                              color: app.settings.divisions == value ? Theme.onAccent : Theme.text)
                    .frame(width: 40, height: 28)
            }
        }
    }

    private var divisions: Binding<Int> {
        Binding(get: { app.settings.divisions }, set: { app.metronome.setDivisions($0) })
    }

    private var transport: some View {
        HStack(spacing: 12) {
            Button("Tap tempo") { app.metronome.tap() }
                .buttonStyle(StageButtonStyle(filled: false))
                .disabled(app.metronome.speedBuilderRunning)
                .opacity(app.metronome.speedBuilderRunning ? 0.4 : 1)
            Button {
                app.metronome.toggle()
            } label: {
                Label(app.metronome.isRunning ? "Stop" : "Start",
                      systemImage: app.metronome.isRunning ? "stop.fill" : "play.fill")
            }
            .buttonStyle(StageButtonStyle(filled: true))
        }
    }

    /// An optional screen flash for rehearsals too loud to hear the click.
    @ViewBuilder
    private var flash: some View {
        if app.settings.flash && app.metronome.isRunning {
            TimelineView(.animation) { timeline in
                Theme.accent.opacity(flashStrength(at: timeline.date))
            }
            .ignoresSafeArea()
        }
    }

    private func flashStrength(at _: Date) -> Double {
        let position = app.metronome.currentPosition()
        guard position.running, position.serial >= 0 else { return 0 }
        var timing = app.settings.clickPattern
        timing.bpm = app.metronome.tempo
        let seconds = position.fraction * timing.seconds(ofBeat: position.beat)
        let accents = app.settings.accents
        let accent = accents.indices.contains(position.beat) ? accents[position.beat] : .normal
        guard seconds < 0.12, accent != .mute else { return 0 }
        return (1 - seconds / 0.12) * (position.beat == 0 ? 0.5 : 0.24)
    }
}

/// One bar per beat. Taller means louder; tap to accent or silence it.
struct BeatRow: View {
    let meter: Meter
    let accents: [Accent]
    let current: Int?
    let onTap: (Int) -> Void

    var body: some View {
        GeometryReader { geometry in
            let gap: CGFloat = 8
            let total = CGFloat(meter.beats.reduce(0, +))
            let gaps: CGFloat = gap * CGFloat(meter.beatCount - 1)
            let unit: CGFloat = max(0, geometry.size.width - gaps) / total
            HStack(alignment: .bottom, spacing: gap) {
                // Bars are as wide as the beat is long, so 2+2+3 looks like 2+2+3.
                ForEach(0..<meter.beatCount, id: \.self) { index in
                    Button {
                        onTap(index)
                    } label: {
                        bar(index)
                    }
                    .buttonStyle(.plain)
                    .frame(width: unit * CGFloat(meter.beats[index]))
                }
            }
        }
    }

    private func bar(_ index: Int) -> some View {
        let accent = accents.indices.contains(index) ? accents[index] : .normal
        let lit = current == index
        let height: CGFloat
        let name: String
        switch accent {
        case .strong:
            height = 40
            name = "accented"
        case .medium:
            height = 31
            name = "lightly accented"
        case .normal:
            height = 22
            name = "normal"
        case .mute:
            height = 22
            name = "silent"
        }
        let shape = ControlShape(cut: Theme.look.barCut)
        let fill = accent == .mute ? Color.clear : (lit ? Theme.inTune : Theme.accent.opacity(0.6))
        return VStack(spacing: 0) {
            Spacer(minLength: 0)
            shape
                .fill(fill)
                .overlay(shape.strokeBorder(
                    lit ? Theme.inTune : Theme.accent.opacity(0.75),
                    style: StrokeStyle(lineWidth: 1.5, dash: accent == .mute ? [4, 4] : [])))
                .frame(height: height)
        }
        .contentShape(Rectangle())
        .accessibilityElement()
        .accessibilityLabel("Beat \(index + 1), \(name)")
        .accessibilityAddTraits(.isButton)
    }
}
