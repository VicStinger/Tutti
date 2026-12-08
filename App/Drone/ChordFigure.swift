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
        TimelineView(.animation(paused: !playing || reduceMotion)) { timeline in
            Canvas { context, size in
                drawFigure(context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawFigure(_ context: GraphicsContext, size: CGSize, time: Double) {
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

        var path = Path()
        for step in 0...720 {
            let theta = Double(step) / 720 * 2 * Double.pi
            var wave = 0.0
            for (index, count) in lobes.enumerated() {
                wave += sin(Double(count) * theta + phases[index])
            }
            let r = side * 0.385 + depth * (wave / Double(lobes.count)) * 1.25
            let point = CGPoint(x: centreX + r * cos(theta), y: centreY + r * sin(theta))
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()

        let alpha = playing ? 1.0 : 0.45
        context.stroke(path, with: .color(colour.opacity(0.12 * alpha)), lineWidth: 12)
        context.stroke(path, with: .color(colour.opacity(0.3 * alpha)), lineWidth: 5)
        context.stroke(path, with: .color(colour.opacity(0.95 * alpha)), lineWidth: 1.8)
    }
}
