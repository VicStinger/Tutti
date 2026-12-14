import SwiftUI

/// The pictures a seasonal theme draws on the tuner dial, on the chord figure
/// and behind the baton. The band themes have none, so they are drawn as they were.
struct Flair {
    /// How the bands of the dial are made.
    enum Bands {
        /// Two colours side by side, like a flag or a barber's pole.
        case stripes
        /// Rounded bars.
        case pills
        /// Rows of dots.
        case beads
        /// Fine arcs.
        case arcs
    }

    /// How the edge of the dial is dressed.
    enum Rim {
        /// A bright line with a glow round it.
        case glow
        /// Two lines, one outside the other.
        case double
        /// A string of beads.
        case beads
    }

    /// The theme's own picture: the pointer on the dial, the beads on the chord figure.
    let emblem: Glyph
    let bands: Bands
    /// The second colour on the dial's bands.
    let gaps: Color
    let rim: Rim
    /// The colours on the dial's edge. A glow takes the line and then the glow,
    /// a double line the inner and then the outer, and beads take turns.
    let rimColours: [Color]
    /// Little pictures round the edge in place of dots.
    let rimBead: Glyph?
    /// What falls behind the baton, and in what colour.
    let trail: Glyph
    let trailColour: Color
    /// Whether the trail's pictures tumble as they fall.
    let tumbles: Bool
    /// The faint line that shows where the bar goes.
    let route: Color
    let routeDash: [CGFloat]
}

extension Flair {
    init?(_ look: Look) {
        switch look.id {
        case .hall, .sheet, .stadium, .chalk, .pit, .school:
            return nil
        case .valentine:
            self.init(emblem: .heart, bands: .pills, gaps: look.trim, rim: .beads,
                      rimColours: [look.accent, look.trim], rimBead: .heart,
                      trail: .heart, trailColour: look.accent, tumbles: false,
                      route: look.accent.opacity(0.5), routeDash: [1, 7])
        case .stpatrick:
            self.init(emblem: .shamrock, bands: .beads, gaps: look.trim, rim: .double,
                      rimColours: [look.accent, look.trim], rimBead: nil,
                      trail: .shamrock, trailColour: look.accent, tumbles: true,
                      route: look.accent.opacity(0.55), routeDash: [1, 7])
        case .easter:
            // The pale pink of the palette all but vanishes on the white dial, so the
            // second colour on the bands is a stronger pink.
            self.init(emblem: .egg, bands: .pills, gaps: Color(hex: 0xF06CA6), rim: .beads,
                      rimColours: [look.accent, look.trim, look.second], rimBead: nil,
                      trail: .egg, trailColour: look.accent, tumbles: false,
                      route: look.accent.opacity(0.45), routeDash: [1, 8])
        case .july4:
            self.init(emblem: .star, bands: .stripes, gaps: Color.white, rim: .double,
                      rimColours: [Color.white, look.second], rimBead: nil,
                      trail: .sparkle, trailColour: Color.white, tumbles: true,
                      route: Color.white.opacity(0.45), routeDash: [8, 6])
        case .halloween:
            self.init(emblem: .pumpkin, bands: .stripes, gaps: look.second, rim: .glow,
                      rimColours: [look.accent, look.accent], rimBead: nil,
                      trail: .bat, trailColour: look.second, tumbles: false,
                      route: look.accent.opacity(0.45), routeDash: [2, 7])
        case .thanksgiving:
            self.init(emblem: .acorn, bands: .stripes, gaps: look.second, rim: .beads,
                      rimColours: [look.accent, look.trim, look.second], rimBead: .leaf,
                      trail: .feather, trailColour: look.trim, tumbles: true,
                      route: look.accent.opacity(0.5), routeDash: [2, 7])
        case .hanukkah:
            // The silver lamp shows gold at the edge of the dial, like a flame behind a candle.
            self.init(emblem: .starOfDavid, bands: .beads, gaps: look.second, rim: .glow,
                      rimColours: [look.accent, look.trim], rimBead: nil,
                      trail: .sparkle, trailColour: look.trim, tumbles: true,
                      route: look.accent.opacity(0.45), routeDash: [1, 7])
        case .christmas:
            self.init(emblem: .bauble, bands: .beads, gaps: look.trim, rim: .beads,
                      rimColours: [look.trim, look.second, look.accent], rimBead: nil,
                      trail: .snowflake, trailColour: Color.white, tumbles: true,
                      route: Color.white.opacity(0.4), routeDash: [1, 8])
        case .newyear:
            self.init(emblem: .ball, bands: .stripes, gaps: look.trim, rim: .beads,
                      rimColours: [look.accent, look.trim, look.second], rimBead: .sparkle,
                      trail: .confetti, trailColour: look.second, tumbles: true,
                      route: look.accent.opacity(0.5), routeDash: [1, 8])
        case .winter:
            // Pale ice blue disappears on the white dial; the lighter accent blue does not.
            self.init(emblem: .snowflake, bands: .arcs, gaps: look.accentLight, rim: .double,
                      rimColours: [look.accent, look.trim], rimBead: nil,
                      trail: .snowflake, trailColour: look.accent, tumbles: true,
                      route: look.accent.opacity(0.45), routeDash: [1, 6])
        case .spring:
            self.init(emblem: .flower, bands: .pills, gaps: look.trim, rim: .beads,
                      rimColours: [look.trim, look.second], rimBead: .flower,
                      trail: .flower, trailColour: look.trim, tumbles: true,
                      route: look.accent.opacity(0.5), routeDash: [1, 8])
        case .summer:
            self.init(emblem: .sun, bands: .stripes, gaps: look.trim, rim: .glow,
                      rimColours: [look.accent, look.second], rimBead: nil,
                      trail: .sparkle, trailColour: look.accent, tumbles: true,
                      route: look.accent.opacity(0.5), routeDash: [8, 6])
        case .autumn:
            self.init(emblem: .leaf, bands: .pills, gaps: look.trim, rim: .double,
                      rimColours: [look.accent, look.trim], rimBead: nil,
                      trail: .leaf, trailColour: look.accent, tumbles: true,
                      route: look.accent.opacity(0.45), routeDash: [3, 7])
        }
    }
}

extension Look {
    /// The seasonal extras, if this is a seasonal theme.
    var flair: Flair? { Flair(self) }
}
