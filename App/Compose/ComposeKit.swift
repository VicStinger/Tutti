import SwiftUI

/// A music symbol at a fixed size: `sp` is the number of points in one staff space, so a whole note and a
/// sixty-fourth keep their proportions side by side.
struct GlyphIcon: View {
    let code: UniChar
    let sp: CGFloat

    var body: some View {
        let box = MusicFont.outline(code).boundingRect
        let unit: CGFloat = sp / 250
        FixedGlyphShape(code: code, unit: unit)
            .frame(width: max(1, box.width * unit), height: max(1, box.height * unit))
    }
}

private struct FixedGlyphShape: Shape {
    let code: UniChar
    let unit: CGFloat

    func path(in rect: CGRect) -> Path {
        let outline = MusicFont.outline(code)
        let box = outline.boundingRect
        guard box.width > 0, box.height > 0 else { return Path() }
        let transform = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .scaledBy(x: unit, y: unit)
            .translatedBy(x: -box.midX, y: -box.midY)
        return outline.applying(transform)
    }
}

/// A tie, for the button that ties one note to the next.
struct TieIcon: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: 1, y: size.height * 0.3))
            path.addQuadCurve(to: CGPoint(x: size.width - 1, y: size.height * 0.3),
                              control: CGPoint(x: size.width / 2, y: size.height * 1.05))
            context.stroke(path, with: .foreground, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        }
        .frame(width: 24, height: 16)
    }
}

/// A slur, for the key that joins several notes under one.
struct SlurIcon: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: 1, y: size.height * 0.8))
            path.addQuadCurve(to: CGPoint(x: size.width - 1, y: size.height * 0.8),
                              control: CGPoint(x: size.width / 2, y: -size.height * 0.2))
            context.stroke(path, with: .foreground, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        }
        .frame(width: 28, height: 16)
    }
}

/// A hairpin, for the keys that make a stretch of notes louder or softer.
struct HairpinIcon: View {
    /// Opening is a crescendo, closing a diminuendo.
    var opening: Bool

    var body: some View {
        Canvas { context, size in
            let mid = size.height / 2
            var path = Path()
            if opening {
                path.move(to: CGPoint(x: 1, y: mid))
                path.addLine(to: CGPoint(x: size.width - 1, y: 1))
                path.move(to: CGPoint(x: 1, y: mid))
                path.addLine(to: CGPoint(x: size.width - 1, y: size.height - 1))
            } else {
                path.move(to: CGPoint(x: 1, y: 1))
                path.addLine(to: CGPoint(x: size.width - 1, y: mid))
                path.move(to: CGPoint(x: 1, y: size.height - 1))
                path.addLine(to: CGPoint(x: size.width - 1, y: mid))
            }
            context.stroke(path, with: .foreground, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .frame(width: 30, height: 16)
    }
}

/// The face of a key on the entry panels.
struct KeyStyle: ButtonStyle {
    var selected = false
    var height: CGFloat = 42

    func makeBody(configuration: Configuration) -> some View {
        let look = Theme.look
        return configuration.label
            .font(look.label(14, weight: .semibold))
            .foregroundStyle(selected ? look.onAccent : look.text)
            .frame(maxWidth: .infinity, minHeight: height)
            .background { Plate(role: selected ? .chosen : .quiet, cut: look.tileCut, look: look) }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// One key: its face, whether it is on, and what it does.
struct KeyCap<Label: View>: View {
    let name: String
    var selected = false
    var enabled = true
    var height: CGFloat = 42
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
        }
        .buttonStyle(KeyStyle(selected: selected, height: height))
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A note length that can be chosen on the panels.
struct DurationChoice: Identifiable {
    let value: Int
    let code: UniChar
    let name: String

    var id: Int { value }

    static let all: [DurationChoice] = [
        DurationChoice(value: 1920, code: Smufl.wholeNote, name: "Whole note"),
        DurationChoice(value: 960, code: Smufl.halfNote, name: "Half note"),
        DurationChoice(value: 480, code: Smufl.quarterNote, name: "Quarter note"),
        DurationChoice(value: 240, code: Smufl.eighthNote, name: "Eighth note"),
        DurationChoice(value: 120, code: Smufl.sixteenthNote, name: "Sixteenth note"),
        DurationChoice(value: 60, code: Smufl.thirtySecondNote, name: "Thirty-second note"),
        DurationChoice(value: 30, code: Smufl.sixtyFourthNote, name: "Sixty-fourth note"),
    ]
}

/// The row of note lengths, with a dot and a triplet.
struct ValueRow: View {
    var selectedValue: Int?
    var dotted: Bool
    var triplet = false
    var enabled = true
    let pick: (Int) -> Void
    let toggleDot: () -> Void
    let toggleTriplet: () -> Void

    var body: some View {
        HStack(spacing: 5) {
            ForEach(DurationChoice.all) { choice in
                KeyCap(name: choice.name, selected: selectedValue == choice.value, enabled: enabled, height: 44,
                       action: { pick(choice.value) }) {
                    GlyphIcon(code: choice.code, sp: 6.6)
                }
            }
            KeyCap(name: "Dotted", selected: dotted, enabled: enabled && (selectedValue ?? 480) >= 60, height: 44,
                   action: toggleDot) {
                GlyphIcon(code: Smufl.augmentationDot, sp: 18)
            }
            KeyCap(name: "Triplet", selected: triplet,
                   enabled: enabled && ScoreDuration.tripletLength(of: selectedValue ?? 480) != nil, height: 44,
                   action: toggleTriplet) {
                GlyphIcon(code: ScoreGlyph.tuplet3, sp: 9)
            }
        }
    }
}

/// A small caption above a row of keys.
struct PanelCaption: View {
    let text: String

    var body: some View {
        Text(text)
            .font(Theme.label(12, weight: .medium))
            .foregroundStyle(Theme.textSoft)
            .frame(maxWidth: .infinity, alignment: .leading)
            .lineLimit(1)
    }
}

/// A note and a speed, like ♩ = 108. The note is the beat the tempo is counted in.
struct TempoMark: View {
    let time: ScoreTime
    let tempo: Double
    var sp: CGFloat = 5
    var font: Font = Theme.display(14, weight: .semibold)

    var body: some View {
        let known = ScoreDuration.valueAndDots(time.beatTicks)
        let dotted = (known?.dots ?? 0) > 0
        let speed = Int(tempo.rounded())
        return HStack(spacing: 3) {
            GlyphIcon(code: code(for: known?.value ?? 480), sp: sp)
            if dotted {
                GlyphIcon(code: Smufl.augmentationDot, sp: sp * 2.4)
            }
            Text("= \(speed)")
                .font(font)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tempo \(speed) beats per minute")
    }

    private func code(for value: Int) -> UniChar {
        switch value {
        case 1920: return Smufl.wholeNote
        case 960: return Smufl.halfNote
        case 240: return Smufl.eighthNote
        case 120: return Smufl.sixteenthNote
        default: return Smufl.quarterNote
        }
    }
}

/// The play button: a plate in the theme's strongest colour.
struct PlayStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let look = Theme.look
        return configuration.label
            .font(look.label(16, weight: .bold))
            .foregroundStyle(look.onAccent)
            .lineLimit(1)
            .frame(maxWidth: 170, minHeight: 40)
            .background { Plate(role: .primary, cut: look.pillCut, look: look) }
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

/// A short message that drops in over the top of the page and goes again.
struct NoticeBanner: View {
    let text: String?

    var body: some View {
        let look = Theme.look
        return ZStack {
            if let text {
                Text(text)
                    .font(look.label(14, weight: .semibold))
                    .foregroundStyle(look.onAccent)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background { Plate(role: .chosen, cut: look.tileCut, look: look) }
                    .padding(.top, 8)
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: text)
        .allowsHitTesting(false)
    }
}
