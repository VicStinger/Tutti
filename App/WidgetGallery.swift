#if DEBUG
import SwiftUI

/// Debug builds only: the widgets' own views, drawn at the sizes the home screen
/// and lock screen give them, so CI can photograph them without a device.
/// It reads the look from the `-theme` and `-colors` demo arguments.
struct WidgetGallery: View {
    private let skin: WidgetSkin
    private let instrument = Instrument.with(id: "bb-clarinet")
    private let presets = TempoPreset.parse("72 96 120 80>132 144 168")
    private let meter = Meter.common

    init() {
        let themes = ThemeStore.shared
        skin = WidgetSkin(themes.theme, primary: themes.primary, secondary: themes.secondary)
    }

    private let small = CGSize(width: 158, height: 158)
    private let medium = CGSize(width: 338, height: 158)

    var body: some View {
        ZStack {
            Color(white: 0.09).ignoresSafeArea()
            VStack(spacing: 14) {
                HStack(spacing: 22) {
                    home(small) { TuneUpWidgetView(pane: .small, instrument: instrument, skin: skin) }
                    home(small) { TempoWidgetView(pane: .small, presets: presets, meter: meter, skin: skin) }
                }
                home(medium) { TuneUpWidgetView(pane: .medium, instrument: instrument, skin: skin) }
                home(medium) { TempoWidgetView(pane: .medium, presets: presets, meter: meter, skin: skin) }
                lockScreen
            }
        }
        .preferredColorScheme(.dark)
    }

    private func home<Content: View>(_ size: CGSize, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .frame(width: size.width, height: size.height)
            .background { WidgetBackdrop(skin: skin) }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    /// The lock screen's own sizes, on a stand-in for a wallpaper.
    private var lockScreen: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                circle { TuneUpWidgetView(pane: .circular, instrument: instrument, skin: skin) }
                circle { TempoWidgetView(pane: .circular, presets: presets, meter: meter, skin: skin) }
                strip { TuneUpWidgetView(pane: .rectangular, instrument: instrument, skin: skin) }
            }
            HStack(spacing: 12) {
                strip { TempoWidgetView(pane: .rectangular, presets: presets, meter: meter, skin: skin) }
                VStack(alignment: .leading, spacing: 8) {
                    TuneUpWidgetView(pane: .inline, instrument: instrument, skin: skin)
                    TempoWidgetView(pane: .inline, presets: presets, meter: meter, skin: skin)
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
            }
        }
        .padding(12)
        .background(
            LinearGradient(colors: [Color(red: 0.16, green: 0.2, blue: 0.34), Color(red: 0.34, green: 0.2, blue: 0.3)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func circle<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .foregroundStyle(.white)
            .frame(width: 76, height: 76)
            .background(Color.white.opacity(0.2), in: Circle())
    }

    private func strip<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .frame(width: 172, height: 76)
            .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
#endif
