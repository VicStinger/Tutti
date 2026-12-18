import Foundation

/// How the page of a score is finished: a plain sheet, or something with a little character.
public enum ScoreFinish: String, Sendable {
    /// Clean printed paper.
    case plain
    /// Uneven chalk lines on a board.
    case chalk
    /// A double gold rule around the page.
    case gilt
    /// Conductor's pencils: red for what you picked, blue for the playhead.
    case pencil
    /// A thin rule inset from the edge, in the theme's trim colour.
    case frame
}

/// The colours of the score page for a theme. Every pair that has to be read against the paper is
/// checked for contrast by the tests, in all nineteen themes.
public struct ScoreStyle: Hashable, Sendable {
    public var paper: RGB
    public var ink: RGB
    /// Staff lines, a touch lighter than the notes.
    public var staff: RGB
    /// Bar numbers and hints.
    public var soft: RGB
    /// What is selected, and the cursor.
    public var accent: RGB
    /// A pale tint of the accent behind a selection.
    public var wash: RGB
    /// The playhead and the notes that are sounding.
    public var playhead: RGB
    /// The rule around the page.
    public var rule: RGB
    public var finish: ScoreFinish

    public var isDark: Bool { paper.luminance < 0.4 }

    /// `classic` swaps the themed paper for plain white paper and black ink, keeping the theme's accent colours.
    public static func of(_ theme: ThemeID, primary: RGB = Palette.defaultPrimary, secondary: RGB = Palette.defaultSecondary,
                          classic: Bool = false) -> ScoreStyle {
        let palette = Palette.of(theme, primary: primary, secondary: secondary)
        let paper = classic ? RGB(0xFFFDF8) : palette.surface
        let rawInk = classic ? RGB(0x1C1915) : palette.text
        let ink = readable(rawInk, on: paper, ratio: 9)

        var accentSource = palette.accent
        var playheadSource = palette.inTune
        if theme == .sheet {
            accentSource = palette.sharp
            playheadSource = palette.flat
        }
        let accent = readable(accentSource, on: paper, ratio: 3.4)
        var playhead = readable(playheadSource, on: paper, ratio: 3.4)
        if apart(playhead, accent) < 0.3 {
            // Keep the two apart: the playhead takes the first of the theme's other colours that differs.
            var chosen = ink
            for source in [palette.second, palette.flat, palette.sharp, palette.inTune] {
                let candidate = readable(source, on: paper, ratio: 3.4)
                if apart(candidate, accent) >= 0.3 {
                    chosen = candidate
                    break
                }
            }
            playhead = chosen
        }
        let staff = readable(ink.mixed(with: paper, by: 0.14), on: paper, ratio: 5)
        let soft = readable(classic ? RGB(0x5A544A) : palette.textSoft, on: paper, ratio: 4.5)

        var finish = ScoreFinish.plain
        switch theme {
        case .hall: finish = .gilt
        case .sheet: finish = .pencil
        case .chalk: finish = .chalk
        case .stadium, .pit, .school: finish = .plain
        default: finish = .frame
        }
        let rule = readable(theme == .hall ? palette.accent : palette.trim, on: paper, ratio: 1.6)
        // A pale tint of the accent, kept light enough for the notes to read on it.
        var share = 0.8
        var wash = accent.mixed(with: paper, by: share)
        while ink.contrast(with: wash) < 7 && share < 0.97 {
            share += 0.03
            wash = accent.mixed(with: paper, by: share)
        }
        return ScoreStyle(paper: paper, ink: ink, staff: staff, soft: soft, accent: accent,
                          wash: wash, playhead: playhead, rule: rule, finish: finish)
    }

    /// How different two colours look, as a distance in RGB.
    static func apart(_ a: RGB, _ b: RGB) -> Double {
        let dr = a.red - b.red
        let dg = a.green - b.green
        let db = a.blue - b.blue
        return (dr * dr + dg * dg + db * db).squareRoot()
    }

    /// Moves `color` towards black or white, whichever reads against `paper`, until the contrast reaches `ratio`.
    static func readable(_ color: RGB, on paper: RGB, ratio: Double) -> RGB {
        var result = color
        let towards: RGB = paper.luminance > 0.4 ? .black : .white
        var steps = 0
        while result.contrast(with: paper) < ratio && steps < 40 {
            result = result.mixed(with: towards, by: 0.08)
            steps += 1
        }
        return result
    }
}
