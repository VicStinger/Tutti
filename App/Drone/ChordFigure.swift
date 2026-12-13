import SwiftUI

/// A standing wave drawn from the chord's frequency ratios. Pure intervals hold
/// still; tempered ones shimmer at the speed they drift apart.
struct ChordFigure: View {
    let lobes: [Int]
    /// How many Hz each note sits away from pure tuning.
    let drift: [Double]
    let playing: Bool
    let colour: Color

    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        let look = Theme.look
        TimelineView(.animation(paused: !playing || reduceMotion)) { timeline in
            Canvas { context, size in
                drawFigure(look, context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawFigure(_ look: Look, _ context: GraphicsContext, size: CGSize, time: Double) {
        let centreX = Double(size.width) / 2
        let centreY = Double(size.height) / 2
        let side = Double(min(size.width, size.height))
        // A single note has no beating to show, so it breathes instead.
        let breathing = playing && lobes.count == 1
        let swell: Double = breathing ? 0.85 + 0.15 * sin(time * 2.4) : 1
        let reach: Double = playing ? 0.085 : 0.045
        let depth: Double = side * reach * swell
        let phases: [Double] = lobes.indices.map { index -> Double in
            guard playing, drift.indices.contains(index) else { return 0 }
            return 2 * Double.pi * (drift[index] * time).truncatingRemainder(dividingBy: 1)
        }

        var points: [CGPoint] = []
        for step in 0...720 {
            let theta = Double(step) / 720 * 2 * Double.pi
            var wave = 0.0
            for (index, count) in lobes.enumerated() {
                wave += sin(Double(count) * theta + phases[index])
            }
            let r = side * 0.385 + depth * (wave / Double(lobes.count)) * 1.25
            points.append(CGPoint(x: centreX + r * cos(theta), y: centreY + r * sin(theta)))
        }

        paint(look, context, points: points, centre: CGPoint(x: centreX, y: centreY))
    }

    private func paint(_ look: Look, _ context: GraphicsContext, points: [CGPoint], centre: CGPoint) {
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        let alpha: Double = playing ? 1.0 : 0.45

        switch look.id {
        case .hall:
            context.stroke(path, with: .color(colour.opacity(0.12 * alpha)), lineWidth: 12)
            context.stroke(path, with: .color(colour.opacity(0.3 * alpha)), lineWidth: 5)
            context.stroke(path, with: .color(colour.opacity(0.95 * alpha)), lineWidth: 1.8)

        case .sheet:
            // Two engraved lines, one inside the other.
            context.stroke(path, with: .color(colour.opacity(alpha)), lineWidth: 2)
            let shrink = CGAffineTransform(translationX: centre.x, y: centre.y)
                .scaledBy(x: 0.955, y: 0.955)
                .translatedBy(x: -centre.x, y: -centre.y)
            context.stroke(path.applying(shrink), with: .color(colour.opacity(0.45 * alpha)), lineWidth: 0.8)

        case .stadium:
            // The band marches the wave.
            context.stroke(path, with: .color(Color.white.opacity(0.2 * alpha)), lineWidth: 1)
            var dots = Path()
            for index in stride(from: 0, to: points.count - 1, by: 12) {
                let point = points[index]
                dots.addEllipse(in: CGRect(x: point.x - 3.4, y: point.y - 3.4, width: 6.8, height: 6.8))
            }
            context.fill(dots, with: .color(colour.opacity(alpha)))

        case .chalk:
            context.stroke(path, with: .color(colour.opacity(0.8 * alpha)),
                           style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            var again = Path()
            for index in stride(from: 0, to: points.count, by: 6) {
                let point = points[index]
                let moved = CGPoint(x: point.x + CGFloat(wobble(index, 4) * 2.6),
                                    y: point.y + CGFloat(wobble(index, 5) * 2.6))
                if index == 0 {
                    again.move(to: moved)
                } else {
                    again.addLine(to: moved)
                }
            }
            context.stroke(again, with: .color(colour.opacity(0.45 * alpha)), lineWidth: 1)

        case .pit:
            context.stroke(path, with: .color(colour.opacity(0.16 * alpha)), lineWidth: 6)
            context.stroke(path, with: .color(colour.opacity(0.9 * alpha)), lineWidth: 1.2)

        case .school:
            context.stroke(path, with: .color(look.trim.opacity(0.9 * alpha)),
                           style: StrokeStyle(lineWidth: 10, lineJoin: .round))
            context.stroke(path, with: .color(colour.opacity(alpha)),
                           style: StrokeStyle(lineWidth: 3, lineJoin: .round))

        default:
            // A thin line with the theme's own picture strung along it.
            guard let flair = look.flair else { return }
            context.stroke(path, with: .color(colour.opacity(0.5 * alpha)),
                           style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            let across: Double = Double(min(centre.x, centre.y)) * 2
            let bead: Double = max(9, across * 0.04)
            for index in stride(from: 0, to: points.count - 1, by: 18) {
                let spot = points[index]
                let dx: Double = Double(spot.x - centre.x)
                let dy: Double = Double(spot.y - centre.y)
                // Every other one is a little fainter, so the string reads as a pattern.
                let fade: Double = (index / 18) % 2 == 0 ? 1 : 0.65
                context.stamp(flair.emblem, at: spot, size: bead, turn: atan2(dy, dx) + Double.pi / 2,
                              colour: colour.opacity(alpha * fade), detail: look.well.opacity(0.6 * alpha))
            }
        }
    }
}
