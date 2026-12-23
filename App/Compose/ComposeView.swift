import SwiftUI

/// The Compose tab: the shelf of scores, or the score being written.
struct ComposeView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        if app.compose.isOpen {
            ComposeEditor()
        } else {
            ComposeLibrary()
        }
    }
}

/// The score on its page, with the controls to write and play it.
struct ComposeEditor: View {
    @Environment(AppModel.self) private var app
    @State private var keysShown = true
    @State private var showingTempo = false
    @State private var showingSettings = false
    @State private var showingShare = false

    var body: some View {
        let compose = app.compose
        VStack(spacing: 0) {
            ComposeTransport(
                showTempo: { showingTempo = true },
                showSettings: { showingSettings = true },
                showShare: { showingShare = true }
            )
            GeometryReader { proxy in
                ScorePageView(width: proxy.size.width, onTitleTap: { showingSettings = true })
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .overlay(alignment: .top) {
                NoticeBanner(text: compose.notice)
            }
            keyboard(compose)
        }
        .sheet(isPresented: $showingTempo) {
            TempoSheet()
                .environment(app)
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showingSettings) {
            ScoreSettingsSheet()
                .environment(app)
        }
        .sheet(isPresented: $showingShare) {
            ShareSheet()
                .environment(app)
                .presentationDetents([.medium, .large])
        }
        #if DEBUG
        .onChange(of: app.demoShowsShare, initial: true) { _, show in
            if show { showingShare = true }
        }
        #endif
    }

    // MARK: The keys

    private func keyboard(_ compose: ComposeModel) -> some View {
        let look = Theme.look
        let mode = Binding<ComposeMode>(get: { compose.mode }, set: { compose.choose(mode: $0) })
        return VStack(spacing: 6) {
            HStack(spacing: 8) {
                SegmentBar(values: ComposeMode.allCases, selection: mode) { Text($0.title) }
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { keysShown.toggle() }
                } label: {
                    Image(systemName: keysShown ? "chevron.down" : "chevron.up")
                }
                .buttonStyle(PillStyle(narrow: true))
                .accessibilityLabel(keysShown ? "Hide the keys" : "Show the keys")
            }
            if keysShown {
                panel(compose)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        // Nearly solid, so the theme's scenery doesn't muddle the keys.
        .background(look.deep.opacity(0.94), ignoresSafeAreaEdges: [])
        .overlay(alignment: .top) {
            Rectangle()
                .fill(look.plateStroke)
                .frame(height: 1)
        }
    }

    @ViewBuilder
    private func panel(_ compose: ComposeModel) -> some View {
        switch compose.mode {
        case .type: TypePanel()
        case .staff: StaffPanel()
        case .edit: EditPanel()
        }
    }
}

// MARK: - The bar along the top

private struct ComposeTransport: View {
    @Environment(AppModel.self) private var app
    let showTempo: () -> Void
    let showSettings: () -> Void
    let showShare: () -> Void

    var body: some View {
        @Bindable var compose = app.compose
        @Bindable var settings = app.settings
        HStack(spacing: 6) {
            Button {
                compose.close()
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(PillStyle(narrow: true))
            .accessibilityLabel("Back to your scores")

            Button {
                compose.togglePlay()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: compose.isPlaying ? "stop.fill" : "play.fill")
                    Text(compose.isPlaying ? "Stop" : "Play")
                }
            }
            .buttonStyle(PlayStyle())
            .accessibilityLabel(compose.isPlaying ? "Stop" : "Play")

            Button(action: showTempo) {
                TempoMark(time: compose.score.time, tempo: compose.score.tempo)
            }
            .buttonStyle(PillStyle())
            .accessibilityHint("Changes the tempo")

            Button {
                compose.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
            }
            .buttonStyle(PillStyle(narrow: true))
            .disabled(!compose.canUndo)
            .opacity(compose.canUndo ? 1 : 0.4)
            .accessibilityLabel("Undo")

            Button {
                compose.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
            }
            .buttonStyle(PillStyle(narrow: true))
            .disabled(!compose.canRedo)
            .opacity(compose.canRedo ? 1 : 0.4)
            .accessibilityLabel("Redo")

            Menu {
                Button(action: showSettings) {
                    Label("Score settings", systemImage: "gearshape")
                }
                Button(action: showShare) {
                    Label("Share or export", systemImage: "square.and.arrow.up")
                }
                Section("Playback") {
                    Toggle(isOn: $compose.looping) {
                        Label("Loop", systemImage: "repeat")
                    }
                    Toggle(isOn: $settings.composeClick) {
                        Label("Metronome click", systemImage: "metronome")
                    }
                    Toggle(isOn: $settings.composeCountIn) {
                        Label("Count in", systemImage: "1.circle")
                    }
                    Toggle(isOn: $settings.composeFollow) {
                        Label("Follow the music", systemImage: "scope")
                    }
                }
                Section("Page") {
                    Picker("Page size", selection: $settings.composeZoom) {
                        Text("Small").tag(0)
                        Text("Medium").tag(1)
                        Text("Large").tag(2)
                    }
                    Toggle(isOn: $settings.composeClassic) {
                        Label("White paper", systemImage: "doc")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
            }
            .buttonStyle(PillStyle(narrow: true))
            .accessibilityLabel("More")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
    }
}
