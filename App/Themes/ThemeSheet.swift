import SwiftUI

/// Pick a theme. Each card is drawn with that theme's own paint.
struct ThemeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var store = ThemeStore.shared
    /// The seasonal themes that suit today, which get a badge.
    private let inSeason: [ThemeID] = ThemeCalendar.inSeason(on: Date())

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroller in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        heading("Band", note: "Made for rehearsals and concerts.", prominent: false)
                        grid(ThemeGroup.band.themes)
                        if store.theme == .school {
                            schoolColours
                                .id("colours")
                        }
                        seasonal
                        appIcons
                    }
                    .padding(16)
                }
                .onAppear {
                    reveal(scroller)
                    scrollForScreenshots(scroller)
                }
                .onChange(of: store.theme) { _, _ in reveal(scroller) }
            }
            .themedPage("Theme")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(Theme.look.scheme)
    }

    private var divider: some View {
        Rectangle()
            .fill(Theme.text.opacity(0.18))
            .frame(height: 1)
            .accessibilityHidden(true)
    }

    /// Holidays and seasons, kept apart from the band's own themes.
    private var seasonal: some View {
        VStack(alignment: .leading, spacing: 14) {
            divider
            heading("Seasonal", note: "Holidays and the seasons. The ones that suit today are marked.",
                    prominent: true)
            subheading(ThemeGroup.holidays.title)
            grid(ThemeGroup.holidays.themes)
            subheading(ThemeGroup.seasons.title)
                .id("seasons")
            grid(ThemeGroup.seasons.themes)
        }
        .id("seasonal")
    }

    /// The icon on the home screen: one for every theme, to use with any theme.
    private var appIcons: some View {
        VStack(alignment: .leading, spacing: 14) {
            divider
            heading("App icon", note: "Pick the icon on your home screen. Every theme has one, and any goes with any theme.",
                    prominent: true)
            AppIconPicker()
            Text("iOS shows a short notice when the icon changes.")
                .font(Theme.label(12))
                .foregroundStyle(Theme.textSoft)
        }
        .id("icons")
    }

    /// Debug builds only: a screenshot of the picker can start further down the list.
    private func scrollForScreenshots(_ scroller: ScrollViewProxy) {
        #if DEBUG
        if let anchor = DemoFlags.pickerAnchor {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                if let theme = ThemeID(rawValue: anchor) {
                    scroller.scrollTo(theme, anchor: .center)
                } else {
                    scroller.scrollTo(anchor, anchor: .top)
                }
            }
        }
        #endif
    }

    private func heading(_ title: String, note: String, prominent: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(Theme.display(prominent ? 26 : 20, weight: .bold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            Text(note)
                .font(Theme.label(13))
                .foregroundStyle(Theme.textSoft)
        }
    }

    private func subheading(_ title: String) -> some View {
        Text(title)
            .font(Theme.display(17, weight: .semibold))
            .foregroundStyle(Theme.accent)
            .padding(.top, 2)
            .accessibilityAddTraits(.isHeader)
    }

    private func grid(_ themes: [ThemeID]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
            ForEach(themes, id: \.self) { id in
                card(id)
            }
        }
    }

    /// The colour choices appear below the cards, so bring them into view.
    private func reveal(_ scroller: ScrollViewProxy) {
        guard store.theme == .school else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation {
                scroller.scrollTo("colours", anchor: .bottom)
            }
        }
    }

    private func card(_ id: ThemeID) -> some View {
        let look = Look(id, primary: store.primary, secondary: store.secondary)
        let chosen = store.theme == id
        let suits = inSeason.contains(id)
        let frame = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            store.theme = id
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                preview(look)
                VStack(alignment: .leading, spacing: 1) {
                    Text(id.name)
                        .font(look.display(16, weight: .semibold))
                        .foregroundStyle(look.text)
                    Text(id.summary)
                        .font(look.label(12))
                        .foregroundStyle(look.textSoft)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(look.deep)
            }
            .clipShape(frame)
            .overlay {
                frame.strokeBorder(chosen ? Theme.accent : Theme.text.opacity(0.22), lineWidth: chosen ? 3 : 1)
            }
            .overlay(alignment: .topTrailing) {
                if chosen {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(look.onAccent, look.accent)
                        .padding(6)
                }
            }
            .overlay(alignment: .topLeading) {
                if suits {
                    Text("In season")
                        .font(look.label(10, weight: .bold))
                        .foregroundStyle(look.onAccent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(look.accent, in: Capsule())
                        .padding(6)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(suits ? "\(id.name). \(id.summary). In season." : "\(id.name). \(id.summary)")
        .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
    }

    /// A corner of the stage: scenery, disc, lettering and a button.
    private func preview(_ look: Look) -> some View {
        ZStack {
            BackdropArt(look: look, scale: 0.42)
            HStack(spacing: 8) {
                Canvas { context, size in
                    let state = DiscState(turn: 0.2, needle: -9, active: true, inTune: false)
                    DiscArt.paint(look, context, size: size, state: state)
                }
                .frame(width: 76, height: 76)
                VStack(spacing: 8) {
                    Wordmark(look: look, size: 19)
                        .fixedSize()
                    Plate(role: .primary, cut: look.buttonCut, look: look)
                        .frame(width: 52, height: 17)
                }
            }
        }
        .frame(height: 98)
        .clipped()
    }

    private var schoolColours: some View {
        VStack(alignment: .leading, spacing: 16) {
            swatchRow("First color", selection: $store.primary)
            swatchRow("Second color", selection: $store.secondary)
            Text("The first color fills the room and the second leads the buttons. "
                 + "Pairs that would be hard to read are adjusted.")
                .font(Theme.label(13))
                .foregroundStyle(Theme.textSoft)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func swatchRow(_ title: String, selection: Binding<RGB>) -> some View {
        let custom = Binding<Color>(
            get: { Color(selection.wrappedValue) },
            set: { selection.wrappedValue = RGB(color: $0) })
        return VStack(alignment: .leading, spacing: 8) {
            ColorPicker(title, selection: custom, supportsOpacity: false)
                .font(Theme.label(16, weight: .semibold))
                .foregroundStyle(Theme.text)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Palette.swatches.indices, id: \.self) { index in
                        swatch(Palette.swatches[index].name, Palette.swatches[index].colour,
                               selection: selection)
                    }
                }
            }
        }
    }

    private func swatch(_ name: String, _ colour: RGB, selection: Binding<RGB>) -> some View {
        let chosen = selection.wrappedValue == colour
        return Button {
            selection.wrappedValue = colour
        } label: {
            Circle()
                .fill(Color(colour))
                .frame(width: 34, height: 34)
                .overlay { Circle().strokeBorder(Theme.text.opacity(0.35), lineWidth: 1) }
                .padding(4)
                .overlay { Circle().strokeBorder(Theme.accent, lineWidth: chosen ? 2.5 : 0) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}
