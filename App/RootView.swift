import SwiftUI
import UIKit

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var app = app
        let themes = ThemeStore.shared
        let look = themes.look
        VStack(spacing: 0) {
            header
            Group {
                switch app.tab {
                case .tuner: TunerView()
                case .drone: DroneView()
                case .metronome: MetronomeView()
                case .compose: ComposeView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            tabBar
        }
        .foregroundStyle(look.text)
        .background { StageBackground() }
        // A new theme redraws every screen from scratch. The sheets and the
        // handlers below sit outside, so they carry on undisturbed.
        .id(themes.key)
        .sheet(isPresented: $app.choosingInstrument) {
            InstrumentSheet().environment(app)
        }
        .sheet(isPresented: $app.showingSettings) {
            SettingsSheet().environment(app)
        }
        .sheet(isPresented: $app.editingSpeedBuilder) {
            SpeedBuilderSheet().environment(app)
        }
        .sheet(isPresented: $app.showingPitchReport) {
            PitchReportSheet().environment(app)
        }
        .sheet(isPresented: $app.choosingTheme) {
            ThemeSheet()
        }
        #if DEBUG
        .fullScreenCover(isPresented: $app.showingWidgetGallery) {
            WidgetGallery()
        }
        .fullScreenCover(isPresented: Binding(get: { app.demoPDF != nil }, set: { if !$0 { app.demoPDF = nil } })) {
            PrintPreview(data: app.demoPDF ?? Data())
        }
        #endif
        .tint(look.accent)
        .preferredColorScheme(look.scheme)
        .onChange(of: app.tab, initial: true) { _, tab in
            app.tabChanged(to: tab)
        }
        .onChange(of: scenePhase) { _, phase in
            app.scenePhaseChanged(to: phase)
        }
        .onOpenURL { url in
            if let link = DeepLink(url: url) { app.open(link) }
        }
        .onChange(of: app.keepsScreenAwake, initial: true) { _, awake in
            UIApplication.shared.isIdleTimerDisabled = awake
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Wordmark()
                .fixedSize()
            Spacer(minLength: 6)
            if app.tab != .metronome && app.tab != .compose {
                Button {
                    app.choosingInstrument = true
                } label: {
                    HStack(spacing: 6) {
                        Text(app.settings.instrument.name)
                            .minimumScaleFactor(0.7)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                    }
                }
                .buttonStyle(PillStyle())
                .accessibilityLabel("Instrument: \(app.settings.instrument.name)")
            }
            Button {
                app.choosingTheme = true
            } label: {
                Image(systemName: "paintpalette")
            }
            .buttonStyle(PillStyle(narrow: true))
            .accessibilityLabel("Theme")
            Button {
                app.showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(PillStyle(narrow: true))
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }

    private var tabBar: some View {
        let look = Theme.look
        return HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button {
                    app.tab = tab
                } label: {
                    tabLabel(tab, look: look)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(app.tab == tab ? .isSelected : [])
            }
        }
        .overlay(alignment: .top) {
            TabEdge(look: look)
        }
        .background(look.deep.opacity(0.82), ignoresSafeAreaEdges: .bottom)
    }

    private func tabLabel(_ tab: AppTab, look: Look) -> some View {
        let selected = app.tab == tab
        // Two of the themes put the chosen tab on a plate; chalk circles it.
        let plated = selected && (look.id == .stadium || look.id == .school)
        let circled = selected && look.id == .chalk
        let quiet = look.text.opacity(0.5)
        return VStack(spacing: 3) {
            Image(systemName: tab.symbol)
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(plated ? look.onAccent : (selected ? look.accent : quiet))
                .frame(width: 58, height: 28)
                .background {
                    if plated {
                        Plate(role: .chosen, cut: look.pillCut, look: look)
                    }
                    if circled {
                        MarkerShape(kind: .sketch)
                            .stroke(look.accent, lineWidth: 1.5)
                            .frame(width: 36, height: 36)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if isSounding(tab) {
                        Circle()
                            .fill(look.inTune)
                            .frame(width: 7, height: 7)
                    }
                }
            Text(tab.title)
                .underline(selected && look.id == .sheet)
                .font(look.label(12, weight: .semibold))
        }
        .foregroundStyle(selected ? look.accent : quiet)
        .frame(maxWidth: .infinity)
        .padding(.top, 9)
        .padding(.bottom, 5)
        .contentShape(Rectangle())
    }

    /// A dot on the tab shows that something is still playing over there.
    private func isSounding(_ tab: AppTab) -> Bool {
        switch tab {
        case .tuner: return false
        case .drone: return app.drone.isPlaying
        case .metronome: return app.metronome.isRunning
        case .compose: return app.compose.isPlaying
        }
    }
}
