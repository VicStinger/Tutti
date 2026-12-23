import SwiftUI
import UIKit

struct TunerView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
        GeometryReader { geometry in
            let wide = geometry.size.width > geometry.size.height
            let layout = wide ? AnyLayout(HStackLayout(spacing: 24)) : AnyLayout(VStackLayout(spacing: 10))
            let side: CGFloat = discSide(in: geometry.size)
            layout {
                disc(side: max(200, side))
                VStack(spacing: 10) {
                    verdict
                    Spacer(minLength: 0)
                    droneNotice
                    PitchTrace(points: app.tuner.trace)
                        .frame(height: min(120, max(60, geometry.size.height * 0.15)))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .onChange(of: app.settings.a4) { _, _ in
            app.tuner.calibrationChanged()
        }
    }

    private func discSide(in size: CGSize) -> CGFloat {
        if size.width > size.height {
            return min(size.height - 16, size.width * 0.55)
        }
        let tallest: CGFloat = min(size.height * 0.62, 600)
        return min(size.width - 20, tallest)
    }

    private func disc(side: CGFloat) -> some View {
        ZStack {
            StrobeDisc(cents: app.tuner.live?.cents, inTune: app.tuner.inTune)
            centre(side: side)
                .frame(width: side * 0.44, height: side * 0.44)
        }
        .frame(width: side, height: side)
        // In the corner the disc leaves free.
        .overlay(alignment: .topTrailing) {
            Button {
                app.showingPitchReport = true
            } label: {
                Image(systemName: "chart.bar.xaxis")
            }
            .buttonStyle(PillStyle(narrow: true))
            .accessibilityLabel("Pitch report")
        }
    }

    @ViewBuilder
    private func centre(side: CGFloat) -> some View {
        switch app.tuner.status {
        case .denied:
            VStack(spacing: side * 0.025) {
                Image(systemName: "mic.slash")
                    .font(.system(size: side * 0.07))
                    .foregroundStyle(Theme.accent)
                Text("The microphone is off")
                    .font(Theme.label(side * 0.036, weight: .medium))
                    .multilineTextAlignment(.center)
                Button("Turn it on") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(PillStyle(selected: true))
            }
        case .failed(let message):
            VStack(spacing: side * 0.025) {
                Text(message)
                    .font(Theme.label(side * 0.034))
                    .multilineTextAlignment(.center)
                Button("Try again") { app.tuner.start() }
                    .buttonStyle(PillStyle(selected: true))
            }
        default:
            if let reading = app.tuner.shown {
                note(reading, side: side)
            } else {
                VStack(spacing: side * 0.03) {
                    Image(systemName: "tuningfork")
                        .font(.system(size: side * 0.11, weight: .light))
                        .foregroundStyle(Theme.accent)
                    Text("Play a long tone")
                        .italic()
                        .font(Theme.display(side * 0.048))
                        .foregroundStyle(Theme.textSoft)
                }
            }
        }
    }

    /// The note as it appears on the player's own part.
    private func note(_ reading: TunerReading, side: CGFloat) -> some View {
        let settings = app.settings
        let instrument = settings.instrument
        let written = NoteName(midi: instrument.writtenMidi(forConcert: reading.midi), spelling: settings.spelling)
        let concert = NoteName(midi: reading.midi, spelling: settings.spelling)
        let caption = instrument.isTransposing
            ? "concert \(concert.text)"
            : String(format: "%.1f Hz", reading.frequency)
        return VStack(spacing: side * 0.004) {
            NoteLabel(note: written, size: side * 0.2)
            Text(caption)
                .font(Theme.label(side * 0.042, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Theme.textSoft)
        }
        .opacity(app.tuner.live == nil ? 0.45 : 1)
    }

    private var verdict: some View {
        VStack(spacing: 2) {
            if let reading = app.tuner.live {
                let cents = Int(abs(reading.cents).rounded())
                let unit = cents == 1 ? "cent" : "cents"
                if app.tuner.inTune {
                    headline("In tune", colour: Theme.inTune)
                    detail("Hold it right there", reading: reading)
                } else if reading.cents < 0 {
                    headline("\(cents) \(unit) flat", colour: Theme.flat)
                    detail(app.settings.instrument.flatAdvice, reading: reading)
                } else {
                    headline("\(cents) \(unit) sharp", colour: Theme.sharp)
                    detail(app.settings.instrument.sharpAdvice, reading: reading)
                }
            } else {
                headline(app.tuner.status == .listening ? "Listening" : " ", colour: Theme.textSoft.opacity(0.8))
                Text(app.settings.instrument.isTransposing ? "Notes are shown as written for you" : "Notes are shown in concert pitch")
                    .font(Theme.label(15))
                    .foregroundStyle(Theme.textSoft.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity, minHeight: 70)
    }

    private func headline(_ text: String, colour: Color) -> some View {
        Text(text)
            .font(Theme.display(34, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(colour)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private func detail(_ advice: String, reading: TunerReading) -> some View {
        HStack(spacing: 16) {
            Text(advice)
                .font(Theme.label(17, weight: .semibold))
            if app.settings.instrument.isTransposing {
                Text(String(format: "%.1f Hz", reading.frequency))
                    .font(Theme.label(15))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSoft)
            }
        }
    }

    @ViewBuilder
    private var droneNotice: some View {
        if app.drone.isPlaying {
            Button {
                app.drone.stop()
            } label: {
                Label("Drone is on. Tap to stop", systemImage: "speaker.wave.2.fill")
            }
            .buttonStyle(PillStyle())
        }
    }
}
