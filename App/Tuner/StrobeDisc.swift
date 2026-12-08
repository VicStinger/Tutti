import SwiftUI

/// Carries the disc's rotation from one frame to the next.
final class StrobeMotion {
    private var last: Date?
    private(set) var phase = 0.0
    /// The cents value, eased so the pointer glides.
    private(set) var needle = 0.0

    func advance(to date: Date, cents: Double?) {
        let dt = last.map { min(0.05, max(0, date.timeIntervalSince($0))) } ?? 0
        last = date
        guard let cents else {
            needle *= exp(-dt / 0.35)
            return
        }
        let target = max(-50, min(50, cents))
        needle += (target - needle) * (needle == 0 ? 1 : 1 - exp(-dt / 0.07))
        phase += needle * 0.045 * dt
    }
}

/// A strobe tuner: the bands turn clockwise when the note is sharp,
/// anticlockwise when flat, and stand still when it is in tune.
struct StrobeDisc: View {
    let cents: Double?
    let inTune: Bool

    @State var motion = StrobeMotion()
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    private static let rings: [(inner: Double, outer: Double, bands: Int)] = [
        (0.505, 0.585, 6), (0.598, 0.678, 12), (0.691, 0.771, 24), (0.784, 0.852, 48),
    ]

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                motion.advance(to: timeline.date, cents: cents)
                drawDisc(context, size: size)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(spoken)
    }

    private var spoken: String {
        guard let cents else { return "Tuner, waiting for a note" }
        if inTune { return "In tune" }
        return "\(Int(abs(cents).rounded())) cents \(cents < 0 ? "flat" : "sharp")"
    }

    private func drawDisc(_ context: GraphicsContext, size: CGSize) {
        let centre = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = Double(min(size.width, size.height)) / 2
        let active = cents != nil
        let lamp = inTune ? Theme.limelight : Theme.brass

        if inTune {
            context.fill(Path.circle(center: centre, radius: radius),
                         with: .radialGradient(
                            Gradient(colors: [Theme.limelight.opacity(0.5), Theme.limelight.opacity(0)]),
                            center: centre, startRadius: radius * 0.8, endRadius: radius))
        }

        context.fill(Path.circle(center: centre, radius: radius * 0.875), with: .color(Theme.velvetDeep))

        // Each ring has twice as many bands as the one inside it.
        let turn = reduceMotion ? 0 : motion.phase
        for (index, ring) in Self.rings.enumerated() {
            let period = 2 * Double.pi / Double(ring.bands)
            var bands = Path()
            for band in 0..<ring.bands {
                let start = turn + Double(band) * period - Double.pi / 2
                let end = start + period / 2
                var sector = Path()
                sector.addArc(center: centre, radius: radius * ring.outer,
                              startAngle: .radians(start), endAngle: .radians(end), clockwise: false)
                sector.addArc(center: centre, radius: radius * ring.inner,
                              startAngle: .radians(end), endAngle: .radians(start), clockwise: true)
                sector.closeSubpath()
                bands.addPath(sector)
            }
            // The outer rings smear away as the note drifts further off.
            let smear = min(1, abs(motion.needle) / 30) * Double(index) / 3
            let strength = active ? 0.95 - 0.6 * smear : 0.16
            context.fill(bands, with: .color(lamp.opacity(strength)))
        }

        context.stroke(Path.circle(center: centre, radius: radius * 0.875),
                       with: .linearGradient(
                        Gradient(colors: [Color(hex: 0xFFE6AE), Theme.brassDeep, Theme.brass]),
                        startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)),
                       lineWidth: radius * 0.022)

        let hub = Path.circle(center: centre, radius: radius * 0.482)
        context.fill(hub, with: .color(Theme.velvetDeep))
        context.stroke(hub, with: .color(lamp.opacity(inTune ? 1 : 0.55)), lineWidth: 2)

        drawScale(context, centre: centre, radius: radius)
    }

    /// The cents arc across the top: flat to the left, sharp to the right.
    private func drawScale(_ context: GraphicsContext, centre: CGPoint, radius: Double) {
        func point(_ value: Double, _ distance: Double) -> CGPoint {
            let angle = -Double.pi / 2 + value / 50 * Double.pi / 3
            return CGPoint(x: Double(centre.x) + distance * cos(angle),
                           y: Double(centre.y) + distance * sin(angle))
        }

        for value in stride(from: -50, through: 50, by: 5) {
            let major = value % 25 == 0
            var tick = Path()
            tick.move(to: point(Double(value), radius * (major ? 0.908 : 0.922)))
            tick.addLine(to: point(Double(value), radius * (major ? 0.985 : 0.966)))
            let colour = value == 0 ? Theme.limelight : Theme.ivory.opacity(major ? 0.7 : 0.35)
            context.stroke(tick, with: .color(colour),
                           style: StrokeStyle(lineWidth: major ? 2.5 : 1.5, lineCap: .round))
        }

        let symbol = Font.system(size: radius * 0.11, weight: .semibold)
        context.draw(Text("♭").font(symbol).foregroundColor(Theme.flat), at: point(-58, radius * 0.945))
        context.draw(Text("♯").font(symbol).foregroundColor(Theme.sharp), at: point(58, radius * 0.945))

        if cents != nil {
            let colour = inTune ? Theme.limelight : (motion.needle < 0 ? Theme.flat : Theme.sharp)
            var glow = context
            glow.addFilter(.shadow(color: colour, radius: 9))
            glow.fill(Path.circle(center: point(motion.needle, radius * 0.945), radius: radius * 0.042),
                      with: .color(colour))
        }
    }
}
