import SwiftUI

extension Color {
    /// A palette colour. The app has its own spelling of this, which the widgets cannot see.
    init(skin rgb: RGB) {
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
    }
}

/// Where a widget view is drawn. The widget extension turns its family into one
/// of these; the debug gallery in the app draws the same views at the same sizes.
enum WidgetPane: String, CaseIterable {
    case small
    case medium
    case circular
    case rectangular
    case inline

    /// Whether the view sits on the home screen, where it brings its own background.
    var isHomeScreen: Bool { self == .small || self == .medium }
}

/// The colours, type and finish of one theme, for the widgets.
///
/// The app draws from its `Look`. Widgets cannot read the app's settings, so each
/// widget carries its own choice of look and builds its skin from the same palette.
struct WidgetSkin {
    let id: ThemeID
    let palette: Palette

    init(_ id: ThemeID,
         primary: RGB = Palette.defaultPrimary,
         secondary: RGB = Palette.defaultSecondary) {
        self.id = id
        self.palette = Palette.of(id, primary: primary, secondary: secondary)
    }

    var lit: Color { Color(skin: palette.lit) }
    var backdrop: Color { Color(skin: palette.backdrop) }
    var deep: Color { Color(skin: palette.deep) }
    var well: Color { Color(skin: palette.well) }
    var surface: Color { Color(skin: palette.surface) }
    var text: Color { Color(skin: palette.text) }
    var textSoft: Color { Color(skin: palette.textSoft) }
    var accent: Color { Color(skin: palette.accent) }
    var accentDeep: Color { Color(skin: palette.accentDeep) }
    var onAccent: Color { Color(skin: palette.onAccent) }
    var second: Color { Color(skin: palette.second) }

    // MARK: Type

    private func isStrong(_ weight: Font.Weight) -> Bool {
        weight == .semibold || weight == .bold || weight == .heavy
    }

    /// Note names and numbers: whatever would be engraved on a part.
    func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        switch id {
        case .hall: return .system(size: size, weight: weight, design: .serif)
        case .sheet:
            return .custom(isStrong(weight) ? "Baskerville-SemiBold" : "Baskerville", fixedSize: size * 1.06)
        case .stadium: return .custom("AvenirNextCondensed-Heavy", fixedSize: size * 1.08)
        case .chalk: return .custom("ChalkboardSE-Bold", fixedSize: size)
        case .pit: return .custom("DINAlternate-Bold", fixedSize: size * 1.02)
        case .school: return .custom("Rockwell-Bold", fixedSize: size)
        }
    }

    /// Titles and captions.
    func label(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let strong = isStrong(weight)
        switch id {
        case .hall: return .system(size: size, weight: weight)
        case .sheet: return .custom(strong ? "Baskerville-SemiBold" : "Baskerville", fixedSize: size * 1.1)
        case .stadium:
            let name = strong ? "AvenirNextCondensed-Bold" : "AvenirNextCondensed-DemiBold"
            return .custom(name, fixedSize: size * 1.12)
        case .chalk: return .custom(strong ? "ChalkboardSE-Bold" : "ChalkboardSE-Regular", fixedSize: size)
        case .pit: return .custom("DINAlternate-Bold", fixedSize: size)
        case .school: return .custom(strong ? "Rockwell-Bold" : "Rockwell-Regular", fixedSize: size)
        }
    }

    // MARK: Plates

    var corner: CGFloat {
        switch id {
        case .hall: return 14
        case .sheet: return 3
        case .stadium: return 6
        case .chalk: return 10
        case .pit: return 8
        case .school: return 5
        }
    }

    var plateFill: Color {
        switch id {
        case .hall: return text.opacity(0.07)
        case .sheet: return well
        case .stadium: return well.opacity(0.6)
        case .chalk: return text.opacity(0.05)
        case .pit: return surface
        case .school: return text.opacity(0.1)
        }
    }

    var plateStroke: Color {
        switch id {
        case .hall: return accent.opacity(0.4)
        case .sheet: return text.opacity(0.75)
        case .stadium: return Color.white.opacity(0.7)
        case .chalk: return text.opacity(0.7)
        case .pit: return accentDeep.opacity(0.8)
        case .school: return accent.opacity(0.75)
        }
    }

    var lineWidth: CGFloat {
        switch id {
        case .hall, .pit: return 1
        case .sheet: return 1.2
        case .chalk: return 1.6
        case .stadium, .school: return 2
        }
    }
}

/// A rounded plate in the skin's finish, behind a note or a tempo.
struct WidgetPlate: ViewModifier {
    let skin: WidgetSkin

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: skin.corner, style: .continuous)
        return content
            .background(skin.plateFill, in: shape)
            .overlay(shape.strokeBorder(skin.plateStroke, lineWidth: skin.lineWidth))
    }
}

extension View {
    func widgetPlate(_ skin: WidgetSkin) -> some View {
        modifier(WidgetPlate(skin: skin))
    }
}

/// What a home screen widget sits on: the room's colours, with a touch of its scenery.
struct WidgetBackdrop: View {
    let skin: WidgetSkin

    var body: some View {
        ZStack {
            RadialGradient(colors: [skin.lit, skin.backdrop, skin.deep],
                           center: .topLeading, startRadius: 0, endRadius: 380)
            scenery
        }
    }

    @ViewBuilder
    private var scenery: some View {
        switch skin.id {
        case .hall:
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(skin.accent.opacity(0.28), lineWidth: 1)
                .padding(5)
        case .sheet:
            Canvas { context, size in
                for line in 0..<5 {
                    let y: CGFloat = size.height * 0.62 + CGFloat(line) * 8
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: .color(skin.text.opacity(0.09)), lineWidth: 1)
                }
            }
        case .stadium:
            Canvas { context, size in
                var y: CGFloat = 22
                while y < size.height {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: .color(Color.white.opacity(0.1)), lineWidth: 2)
                    y += 34
                }
            }
        case .chalk:
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(skin.text.opacity(0.16), style: StrokeStyle(lineWidth: 1.5, dash: [7, 5]))
                .padding(6)
        case .pit:
            VStack(spacing: 0) {
                Rectangle().fill(skin.accent.opacity(0.9)).frame(height: 2)
                Spacer(minLength: 0)
            }
        case .school:
            Canvas { context, size in
                context.fill(Self.stripe(in: size, distance: 30, thickness: 10),
                             with: .color(skin.second.opacity(0.9)))
                context.fill(Self.stripe(in: size, distance: 50, thickness: 5),
                             with: .color(skin.second.opacity(0.9)))
            }
        }
    }

    /// A diagonal band across the top-right corner, like a letterman stripe.
    private static func stripe(in size: CGSize, distance: CGFloat, thickness: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: size.width, y: distance))
        path.addLine(to: CGPoint(x: size.width - distance, y: 0))
        path.addLine(to: CGPoint(x: size.width - distance - thickness, y: 0))
        path.addLine(to: CGPoint(x: size.width, y: distance + thickness))
        path.closeSubpath()
        return path
    }
}
