import SwiftUI

/// A baton tracing the conducting pattern, landing on each beat as it sounds.
struct ConductorStage: View {
    let meter: Meter
    let accents: [Accent]
    let bpm: Double
    /// True draws the pattern the way the players see it.
    let mirrored: Bool
    let running: Bool
    let position: () -> ClickPosition

    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: !running)) { timeline in
            Canvas { context, size in
                drawStage(context, size: size, date: timeline.date)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawStage(_ context: GraphicsContext, size: CGSize, date _: Date) {
        let height = Double(size.height)
        let width = min(Double(size.width), height * 1.35)
        let left = (Double(size.width) - width) / 2
        let count = max(1, meter.beatCount)
        let pattern = ConductingPattern(beats: count, firstGroup: meter.grouping == "2+3" ? 2 : 3, mirrored: mirrored)

        func place(_ p: StagePoint) -> CGPoint {
            CGPoint(x: left + p.x * width, y: p.y * height)
        }

        let now = position()
        let playing = now.running && now.serial >= 0
        let beat = ((now.beat % count) + count) % count

        // The whole bar, faintly, so you can see where it is going.
        var route = Path()
        for index in 0..<count {
            for step in 0...32 {
                let point = place(pattern.position(beat: index, fraction: Double(step) / 32))
                if index == 0 && step == 0 {
                    route.move(to: point)
                } else {
                    route.addLine(to: point)
                }
            }
        }
        context.stroke(route, with: .color(Theme.ivory.opacity(0.16)),
                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2, 6]))

        let marker = min(17.0, max(11.0, height * 0.058))
        for (index, ictus) in pattern.ictus.enumerated() {
            let centre = place(ictus)
            let current = playing && index == beat
            let circle = Path.circle(center: centre, radius: marker)
            context.fill(circle, with: .color(current ? Theme.brass : Theme.velvetDeep.opacity(0.85)))
            context.stroke(circle, with: .color(Theme.brass.opacity(0.6)), lineWidth: 1.5)
            context.draw(Text("\(index + 1)")
                            .font(.score(marker * 1.05, weight: .bold))
                            .foregroundColor(current ? Theme.velvetDeep : Theme.ivory),
                         at: centre)
        }

        // A ring spreads from the ictus as the beat lands.
        let accent = accents.indices.contains(beat) ? accents[beat] : .normal
        if playing && !reduceMotion && accent != .mute && now.fraction < 0.45 {
            let t = now.fraction / 0.45
            let reach = accent == .strong ? 56.0 : 32.0
            context.stroke(Path.circle(center: place(pattern.ictus[beat]), radius: marker + t * reach),
                           with: .color(Theme.brass.opacity((1 - t) * 0.9)),
                           lineWidth: 3.5 * (1 - t) + 0.5)
        }

        let tip = place(playing ? pattern.position(beat: beat, fraction: now.fraction) : pattern.rest)

        if playing && !reduceMotion {
            let timing = ClickPattern(bpm: bpm, meter: meter, divisions: 1, accents: [])
            var previous = tip
            for k in 1...22 {
                let past = now.advanced(by: -Double(k) * 0.013, in: timing)
                let point = place(pattern.position(beat: past.beat, fraction: past.fraction))
                let strength = 1 - Double(k) / 23
                var segment = Path()
                segment.move(to: previous)
                segment.addLine(to: point)
                context.stroke(segment, with: .color(Theme.brass.opacity(strength * 0.85)),
                               style: StrokeStyle(lineWidth: 1 + 9 * strength, lineCap: .round))
                previous = point
            }
        }

        drawBaton(context, tip: tip, width: width, height: height, left: left)
    }

    private func drawBaton(_ context: GraphicsContext, tip: CGPoint, width: Double, height: Double, left: Double) {
        // The hand sits below the stage, to the conductor's right.
        let handX = mirrored ? left - width * 0.2 : left + width * 1.2
        let handY = height * 1.35
        let dx = handX - Double(tip.x)
        let dy = handY - Double(tip.y)
        let distance = max(1, (dx * dx + dy * dy).squareRoot())
        let ux = dx / distance
        let uy = dy / distance
        let length = min(width * 0.36, height * 0.46)
        let grip = CGPoint(x: Double(tip.x) + ux * length, y: Double(tip.y) + uy * length)

        func side(_ base: CGPoint, _ half: Double) -> CGPoint {
            CGPoint(x: Double(base.x) - uy * half, y: Double(base.y) + ux * half)
        }

        var stick = Path()
        stick.move(to: side(grip, 3.2))
        stick.addLine(to: side(tip, 1))
        stick.addLine(to: side(tip, -1))
        stick.addLine(to: side(grip, -3.2))
        stick.closeSubpath()
        context.fill(stick, with: .color(Theme.ivory))

        let turn = CGAffineTransform(rotationAngle: atan2(uy, ux))
            .concatenating(CGAffineTransform(translationX: grip.x, y: grip.y))
        let cork = Path(ellipseIn: CGRect(x: -13, y: -7.5, width: 26, height: 15)).applying(turn)
        context.fill(cork, with: .color(Theme.cork))

        var glow = context
        glow.addFilter(.shadow(color: Theme.brass, radius: 11))
        glow.fill(Path.circle(center: tip, radius: 6.5), with: .color(Theme.ivory))
    }
}
