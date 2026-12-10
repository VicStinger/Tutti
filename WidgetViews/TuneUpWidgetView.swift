import SwiftUI

/// The tune-up widget: the notes a band tunes to, written for the player's own
/// instrument. On the home screen, each note opens the app droning that pitch.
struct TuneUpWidgetView: View {
    let pane: WidgetPane
    /// Nil until the player picks one; the widget then shows concert pitch.
    let instrument: Instrument?
    let skin: WidgetSkin

    private var player: Instrument { instrument ?? Instrument.concert }

    var body: some View {
        switch pane {
        case .small: small
        case .medium: medium
        case .circular: circular
        case .rectangular: rectangular
        case .inline: inline
        }
    }

    private func written(_ note: TuningNote) -> String {
        note.writtenName(for: player)
    }

    private func caption(_ note: TuningNote) -> String {
        player.isTransposing ? "concert \(note.concertName)" : "concert pitch"
    }

    // MARK: Home screen

    private var small: some View {
        let note = TuningNote.bFlat
        return VStack(alignment: .leading, spacing: 0) {
            Text("Tune-up")
                .font(skin.label(13, weight: .semibold))
                .foregroundStyle(skin.accent)
            Text(instrument?.name ?? "Concert pitch")
                .font(skin.label(11))
                .foregroundStyle(skin.textSoft)
                .lineLimit(1)
            Spacer(minLength: 0)
            Text(written(note))
                .font(skin.display(58, weight: .semibold))
                .foregroundStyle(skin.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(caption(note))
                .font(skin.label(11))
                .foregroundStyle(skin.textSoft)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Tune-up")
                    .font(skin.label(13, weight: .semibold))
                    .foregroundStyle(skin.accent)
                Text(instrument?.name ?? "Concert pitch")
                    .font(skin.label(12))
                    .foregroundStyle(skin.textSoft)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                ForEach(TuningNote.band, id: \.midi) { note in
                    plate(note)
                }
            }
        }
    }

    private func plate(_ note: TuningNote) -> some View {
        Link(destination: note.link.url) {
            VStack(spacing: 2) {
                Text(written(note))
                    .font(skin.display(36, weight: .semibold))
                    .foregroundStyle(skin.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(caption(note))
                    .font(skin.label(11))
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
            Text("Tune")
                .font(.system(size: 10, weight: .semibold))
            Text(written(TuningNote.bFlat))
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6)
        }
    }

    private var rectangular: some View {
        let who = instrument?.name ?? "Concert pitch"
        let notes = TuningNote.band.map { written($0) }.joined(separator: "   ")
        return VStack(alignment: .leading, spacing: 1) {
            Text("Tune-up · \(who)")
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
            Text(notes)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inline: some View {
        let note = TuningNote.bFlat
        let line: String = player.isTransposing
            ? "Tune to \(note.concertName): play \(written(note))"
            : "Tune to \(note.concertName)"
        return Text(line)
    }
}
