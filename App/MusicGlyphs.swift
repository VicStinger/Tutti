import SwiftUI
import CoreText

/// Code points from the Standard Music Font Layout (SMuFL).
enum Smufl {
    static let gClef: UniChar = 0xE050
    static let flat: UniChar = 0xE260
    static let sharp: UniChar = 0xE262
    static let wholeNote: UniChar = 0xECA2
    static let halfNote: UniChar = 0xECA3
    static let quarterNote: UniChar = 0xECA5
    static let eighthNote: UniChar = 0xECA7
    static let sixteenthNote: UniChar = 0xECA9
    static let thirtySecondNote: UniChar = 0xECAB
    static let sixtyFourthNote: UniChar = 0xECAD
    static let augmentationDot: UniChar = 0xECB7

    static func timeSignatureDigit(_ digit: Int) -> UniChar {
        0xE080 + UniChar(digit)
    }
}

/// Outlines from Bravura (SIL Open Font License), read once from the bundle.
enum MusicFont {
    private static let outlines: [UniChar: Path] = load()

    /// Glyph outline in font units (1000 per em) with y pointing down.
    static func outline(_ code: UniChar) -> Path {
        outlines[code] ?? Path()
    }

    private static func load() -> [UniChar: Path] {
        guard let url = Bundle.main.url(forResource: "bravura", withExtension: "otf"),
              let provider = CGDataProvider(url: url as CFURL),
              let graphicsFont = CGFont(provider)
        else { return [:] }
        let font = CTFontCreateWithGraphicsFont(graphicsFont, 1000, nil, nil)
        var codes: [UniChar] = [Smufl.gClef, Smufl.flat, Smufl.sharp, Smufl.halfNote, Smufl.quarterNote,
                                Smufl.eighthNote, Smufl.augmentationDot]
        codes += (0...9).map { Smufl.timeSignatureDigit($0) }
        codes += [Smufl.wholeNote, Smufl.sixteenthNote, Smufl.thirtySecondNote, Smufl.sixtyFourthNote]
        codes += ScoreGlyph.all

        var result: [UniChar: Path] = [:]
        for code in codes {
            var character = code
            var glyph: CGGlyph = 0
            guard CTFontGetGlyphsForCharacters(font, &character, &glyph, 1),
                  let outline = CTFontCreatePathForGlyph(font, glyph, nil)
            else { continue }
            var flip = CGAffineTransform(scaleX: 1, y: -1)
            result[code] = Path(outline.copy(using: &flip) ?? outline)
        }
        return result
    }
}

/// A music glyph scaled to fit its frame.
struct GlyphShape: Shape {
    let code: UniChar

    func path(in rect: CGRect) -> Path {
        let outline = MusicFont.outline(code)
        let box = outline.boundingRect
        guard box.width > 0, box.height > 0 else { return Path() }
        let scale = min(rect.width / box.width, rect.height / box.height)
        let transform = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: -box.midX, y: -box.midY)
        return outline.applying(transform)
    }
}

/// A glyph sized by its height.
struct MusicGlyph: View {
    let code: UniChar
    let height: CGFloat

    var body: some View {
        let box = MusicFont.outline(code).boundingRect
        GlyphShape(code: code)
            .frame(width: box.height > 0 ? height * box.width / box.height : 0, height: height)
    }
}

/// The note value in a metronome mark, as in "♩ = 120".
struct BeatUnitGlyph: View {
    let unit: BeatUnit
    let height: CGFloat

    var body: some View {
        HStack(alignment: .bottom, spacing: height * 0.07) {
            MusicGlyph(code: code, height: height)
            if unit == .dottedQuarter {
                MusicGlyph(code: Smufl.augmentationDot, height: height * 0.13)
                    .padding(.bottom, height * 0.1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenName)
    }

    private var code: UniChar {
        switch unit {
        case .half: return Smufl.halfNote
        case .quarter, .dottedQuarter: return Smufl.quarterNote
        case .eighth: return Smufl.eighthNote
        }
    }

    private var spokenName: String {
        switch unit {
        case .half: return "half note"
        case .quarter: return "quarter note"
        case .dottedQuarter: return "dotted quarter note"
        case .eighth: return "eighth note"
        }
    }
}

struct TimeSignature: View {
    let top: Int
    let bottom: Int
    /// Combined height of the two numbers.
    let height: CGFloat

    var body: some View {
        VStack(spacing: 1) {
            number(top)
            number(bottom)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(top) \(bottom) time")
    }

    private func number(_ value: Int) -> some View {
        let digits = String(value).compactMap(\.wholeNumberValue)
        return HStack(spacing: 1) {
            ForEach(digits.indices, id: \.self) { index in
                MusicGlyph(code: Smufl.timeSignatureDigit(digits[index]), height: height / 2)
            }
        }
    }
}

/// A note name set like a printed part: letter, engraved accidental, small octave.
struct NoteLabel: View {
    let note: NoteName
    let size: CGFloat
    var showsOctave = true

    var body: some View {
        HStack(alignment: .center, spacing: size * 0.04) {
            Text(note.letter)
                .font(Theme.display(size, weight: .semibold))
            if showsOctave || note.accidental != .natural {
                VStack(spacing: size * 0.07) {
                    accidental
                        .frame(width: size * 0.22, height: size * 0.46)
                    if showsOctave {
                        Text(String(note.octave))
                            .font(Theme.display(size * 0.26, weight: .medium))
                            .frame(height: size * 0.26)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    @ViewBuilder private var accidental: some View {
        switch note.accidental {
        case .flat: MusicGlyph(code: Smufl.flat, height: size * 0.42)
        case .sharp: MusicGlyph(code: Smufl.sharp, height: size * 0.46)
        case .natural: Color.clear
        }
    }

    private var spoken: String {
        var words = note.letter
        if note.accidental == .flat { words += " flat" }
        if note.accidental == .sharp { words += " sharp" }
        if showsOctave { words += " \(note.octave)" }
        return words
    }
}

/// Small drawings of the subdivisions: a beat, eighths, a triplet, sixteenths.
struct NoteGroupIcon: View {
    let unit: BeatUnit
    let divisions: Int
    let color: Color

    var body: some View {
        Canvas { context, size in
            let count = max(1, divisions)
            var beams = 0
            var hollow = false
            var tuplet = false
            if unit == .dottedQuarter {
                beams = divisions == 1 ? 0 : (divisions == 3 ? 1 : 2)
            } else {
                let base = unit == .half ? 2 : (unit == .quarter ? 4 : 8)
                let value = divisions <= 1 ? base : (divisions == 4 ? base * 4 : base * 2)
                beams = value >= 32 ? 3 : (value == 16 ? 2 : (value == 8 ? 1 : 0))
                hollow = value == 2
                tuplet = divisions == 3
            }

            let slot: CGFloat = size.width / CGFloat(count)
            let headWidth: CGFloat = min(slot * 0.74, size.height * 0.3)
            let headHeight: CGFloat = headWidth * 0.74
            var step: CGFloat = 0
            if count > 1 {
                let spread: CGFloat = (size.width - headWidth - 2) / CGFloat(count - 1)
                step = min(spread, headWidth * 2.3)
            }
            let used: CGFloat = step * CGFloat(count - 1) + headWidth
            let start: CGFloat = (size.width - used) / 2
            let stemTop: CGFloat = size.height * (tuplet ? 0.34 : 0.1)
            let headY: CGFloat = size.height - headHeight - 1

            var stems: [CGFloat] = []
            for index in 0..<count {
                let x = start + step * CGFloat(index)
                let tilt = CGAffineTransform(rotationAngle: -0.35)
                    .concatenating(CGAffineTransform(translationX: x + headWidth / 2, y: headY + headHeight / 2))
                let head = Path(ellipseIn: CGRect(x: -headWidth / 2, y: -headHeight / 2, width: headWidth, height: headHeight))
                    .applying(tilt)
                if hollow {
                    context.stroke(head, with: .color(color), lineWidth: 1.6)
                } else {
                    context.fill(head, with: .color(color))
                }
                let stemX = x + headWidth - 0.7
                stems.append(stemX)
                var stem = Path()
                stem.move(to: CGPoint(x: stemX, y: headY + headHeight * 0.4))
                stem.addLine(to: CGPoint(x: stemX, y: stemTop))
                context.stroke(stem, with: .color(color), lineWidth: 1.3)
            }

            for beam in 0..<beams {
                let y = stemTop + CGFloat(beam) * 4.4
                if let first = stems.first, let last = stems.last, count > 1 {
                    context.fill(Path(CGRect(x: first - 0.6, y: y, width: last - first + 1.2, height: 2.6)), with: .color(color))
                } else if let stemX = stems.first {
                    var flag = Path()
                    flag.move(to: CGPoint(x: stemX, y: y))
                    flag.addQuadCurve(to: CGPoint(x: stemX + 5, y: y + 10), control: CGPoint(x: stemX + 7, y: y + 3))
                    context.stroke(flag, with: .color(color), lineWidth: 1.8)
                }
            }

            if unit == .dottedQuarter && divisions == 1 {
                let dot = CGPoint(x: start + headWidth + 4, y: headY + headHeight / 2)
                context.fill(Path.circle(center: dot, radius: 1.8), with: .color(color))
            }
            if tuplet, let first = stems.first, let last = stems.last {
                context.draw(Text("3").font(Theme.display(9, weight: .bold)).foregroundColor(color),
                             at: CGPoint(x: (first + last) / 2, y: stemTop - 5))
            }
        }
        .accessibilityElement()
        .accessibilityLabel(divisions <= 1 ? "Beats only" : "\(divisions) clicks per beat")
    }
}
