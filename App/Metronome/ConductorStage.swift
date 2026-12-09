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
        let look = Theme.look
        TimelineView(.animation(paused: !running)) { timeline in
            Canvas { context, size in
                drawStage(look, context, size: size, date: timeline.date)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawStage(_ look: Look, _ context: GraphicsContext, size: CGSize, date _: Date) {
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

        var route: [CGPoint] = []
        for index in 0..<count {
            for step in 0...32 {
                route.append(place(pattern.position(beat: index, fraction: Double(step) / 32)))
            }
        }
        BatonArt.route(look, context, points: route)

        let marker = min(17.0, max(11.0, height * 0.058))
        for (index, ictus) in pattern.ictus.enumerated() {
            BatonArt.marker(look, context, centre: place(ictus), radius: marker,
                            number: index + 1, current: playing && index == beat)
        }

        // A ring spreads from the ictus as the beat lands.
        let accent = accents.indices.contains(beat) ? accents[beat] : .normal
        if playing && !reduceMotion && accent != .mute && now.fraction < 0.45 {
            let t = now.fraction / 0.45
            let reach = accent == .strong ? 56.0 : 32.0
            context.stroke(Path.circle(center: place(pattern.ictus[beat]), radius: marker + t * reach),
                           with: .color(look.accent.opacity((1 - t) * 0.9)),
                           lineWidth: 3.5 * (1 - t) + 0.5)
        }

        let tip = place(playing ? pattern.position(beat: beat, fraction: now.fraction) : pattern.rest)

        if playing && !reduceMotion {
            let timing = ClickPattern(bpm: bpm, meter: meter, divisions: 1, accents: [])
            var trail = [tip]
            for k in 1...22 {
                let past = now.advanced(by: -Double(k) * 0.013, in: timing)
                trail.append(place(pattern.position(beat: past.beat, fraction: past.fraction)))
            }
            BatonArt.trail(look, context, points: trail)
        }

        let grip = hand(tip: tip, width: width, height: height, left: left, canvas: size)
        BatonArt.baton(look, context, tip: tip, grip: grip)
    }

    /// Where the hand holds the baton: below the stage and to the conductor's
    /// right, but never off the edge of the screen.
    private func hand(tip: CGPoint, width: Double, height: Double, left: Double, canvas: CGSize) -> CGPoint {
        let handX = mirrored ? left - width * 0.2 : left + width * 1.2
        let handY = height * 1.35
        let dx = handX - Double(tip.x)
        let dy = handY - Double(tip.y)
        let distance = max(1, (dx * dx + dy * dy).squareRoot())
        let length: Double = min(width * 0.36, height * 0.46)

        // Room for the grip itself.
        let margin = 16.0
        let right: Double = Double(canvas.width) - margin
        let floor: Double = Double(canvas.height) - margin
        let side: Double = dx < 0 ? -1 : 1

        var y: Double = min(Double(tip.y) + dy / distance * length, floor)
        let drop: Double = y - Double(tip.y)
        let across: Double = max(0, length * length - drop * drop).squareRoot()
        let x: Double = min(max(Double(tip.x) + side * across, margin), right)
        // Where the edge pulled the hand in, the stick hangs more steeply instead.
        let run: Double = x - Double(tip.x)
        let down: Double = max(0, length * length - run * run).squareRoot()
        y = min(Double(tip.y) + down, floor)
        return CGPoint(x: x, y: y)
    }
}
