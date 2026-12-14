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
    var accentLight: Color { Color(skin: palette.accentLight) }
    var accentDeep: Color { Color(skin: palette.accentDeep) }
    var onAccent: Color { Color(skin: palette.onAccent) }
    var trim: Color { Color(skin: palette.trim) }
    var second: Color { Color(skin: palette.second) }

    // MARK: Type

    /// Note names and numbers: whatever would be engraved on a part.
    func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        Typeface.display(id, size, weight: weight)
    }

    /// Titles and captions.
    func label(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        Typeface.label(id, size, weight: weight)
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
        case .valentine, .winter: return 12
        case .stpatrick: return 8
        case .easter, .summer, .newyear: return 16
        case .july4: return 3
        case .halloween, .spring: return 10
        case .thanksgiving: return 14
        case .christmas, .autumn, .hanukkah: return 6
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
        case .valentine, .easter, .winter, .spring, .thanksgiving: return well.opacity(0.78)
        case .stpatrick, .halloween: return well.opacity(0.7)
        case .july4: return well.opacity(0.6)
        case .christmas, .autumn, .newyear: return text.opacity(0.07)
        case .summer: return text.opacity(0.08)
        case .hanukkah: return text.opacity(0.09)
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
        case .valentine, .autumn, .newyear: return accent.opacity(0.55)
        case .stpatrick, .spring, .christmas, .summer, .hanukkah: return accent.opacity(0.6)
        case .easter, .thanksgiving: return accent.opacity(0.5)
        case .july4: return Color.white.opacity(0.75)
        case .halloween: return accent.opacity(0.7)
        case .winter: return accent.opacity(0.4)
        }
    }

    var lineWidth: CGFloat {
        switch id {
        case .hall, .pit: return 1
        case .sheet: return 1.2
        case .chalk: return 1.6
        case .stadium, .school, .july4: return 2
        case .valentine: return 1.4
        case .stpatrick, .easter, .christmas, .summer, .autumn, .spring, .thanksgiving, .hanukkah: return 1.5
        case .halloween: return 1.6
        case .winter, .newyear: return 1.2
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
        default:
            Canvas { context, size in
                SeasonalWidgetArt.paint(skin, context, size)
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
