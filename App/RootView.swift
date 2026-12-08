import SwiftUI
import UIKit

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @State private var choosingInstrument = false
    @State private var showingSettings = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch app.tab {
                case .tuner: TunerView()
                case .drone: DroneView()
                case .metronome: MetronomeView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            tabBar
        }
        .foregroundStyle(Theme.ivory)
        .background { StageBackground() }
        .sheet(isPresented: $choosingInstrument) {
            InstrumentSheet().environment(app)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsSheet().environment(app)
        }
        .onChange(of: app.tab, initial: true) { _, tab in
            app.tabChanged(to: tab)
        }
        .onChange(of: scenePhase) { _, phase in
            app.scenePhaseChanged(to: phase)
        }
        .onChange(of: app.keepsScreenAwake, initial: true) { _, awake in
            UIApplication.shared.isIdleTimerDisabled = awake
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("Tutti")
                .italic()
                .font(.score(30, weight: .bold))
                .foregroundStyle(Theme.brassSheen)
            Spacer(minLength: 8)
            if app.tab != .metronome {
                Button {
                    choosingInstrument = true
                } label: {
                    HStack(spacing: 6) {
                        Text(app.settings.instrument.name)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                    }
                }
                .buttonStyle(PillStyle())
                .accessibilityLabel("Instrument: \(app.settings.instrument.name)")
            }
            Button {
                showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(PillStyle())
            .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button {
                    app.tab = tab
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 21, weight: .medium))
                            .frame(height: 26)
                            .overlay(alignment: .topTrailing) {
                                if isSounding(tab) {
                                    Circle()
                                        .fill(Theme.limelight)
                                        .frame(width: 7, height: 7)
                                        .offset(x: 7)
                                }
                            }
                        Text(tab.title)
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(app.tab == tab ? Theme.brass : Theme.ivory.opacity(0.45))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 9)
                    .padding(.bottom, 5)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(app.tab == tab ? .isSelected : [])
            }
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Theme.brass.opacity(0.2))
                .frame(height: 1)
        }
        .background(Theme.velvetDeep.opacity(0.75), ignoresSafeAreaEdges: .bottom)
    }

    /// A dot on the tab shows that something is still playing over there.
    private func isSounding(_ tab: AppTab) -> Bool {
        switch tab {
        case .tuner: return false
        case .drone: return app.drone.isPlaying
        case .metronome: return app.metronome.isRunning
        }
    }
}
