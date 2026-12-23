import SwiftUI

enum AppTab: String, CaseIterable {
    case tuner
    case drone
    case metronome
    case compose

    var title: String {
        switch self {
        case .tuner: return "Tuner"
        case .drone: return "Drone"
        case .metronome: return "Metronome"
        case .compose: return "Compose"
        }
    }

    var symbol: String {
        switch self {
        case .tuner: return "tuningfork"
        case .drone: return "waveform"
        case .metronome: return "metronome"
        case .compose: return "music.note.list"
        }
    }
}

@Observable
final class AppModel {
    var tab = AppTab.tuner
    var choosingTheme = false
    var choosingInstrument = false
    var showingSettings = false
    var editingSpeedBuilder = false
    /// Only set by the screenshot demos in debug builds.
    var showingWidgetGallery = false
    var demoShowsCredits = false
    var demoShowsShare = false
    var demoPDF: Data?
    var showingPitchReport = false

    let settings: AppSettings
    let audio: AudioController
    let tuner: TunerModel
    let drone: DroneModel
    let metronome: MetronomeModel
    let compose: ComposeModel

    init() {
        let settings = AppSettings()
        let audio = AudioController()
        self.settings = settings
        self.audio = audio
        tuner = TunerModel(audio: audio, settings: settings)
        drone = DroneModel(audio: audio, settings: settings)
        metronome = MetronomeModel(audio: audio, settings: settings)
        compose = ComposeModel(audio: audio, settings: settings)
        tuner.drownedOut = { [weak self] in
            self?.drone.isPlaying == true || self?.compose.isPlaying == true
        }

        audio.onInterruptionBegan = { [weak self] in
            self?.metronome.stop()
            self?.drone.stop()
            self?.tuner.stop()
            self?.compose.stopPlayback()
        }
        audio.onInterruptionEnded = { [weak self] in
            self?.resumeTuner()
        }
        audio.onInputReset = { [weak self] in
            self?.tuner.stop()
            self?.resumeTuner()
        }

        #if DEBUG
        applyDemoArguments()
        #endif
    }

    private func resumeTuner() {
        if tab == .tuner { tuner.start() }
    }

    /// The microphone is only open while the tuner is on screen.
    func tabChanged(to tab: AppTab) {
        if tab == .tuner { tuner.start() } else { tuner.stop() }
    }

    /// The metronome and drone carry on in the background; the tuner does not.
    func scenePhaseChanged(to phase: ScenePhase) {
        switch phase {
        case .active: resumeTuner()
        case .background:
            tuner.stop()
            compose.saveNow()
        case .inactive: compose.saveNow()
        @unknown default: break
        }
    }

    /// A widget, or any link that starts with `tutti://`, opened the app.
    func open(_ link: DeepLink) {
        choosingTheme = false
        choosingInstrument = false
        showingSettings = false
        editingSpeedBuilder = false
        showingPitchReport = false
        switch link {
        case .tuner:
            tab = .tuner
        case let .drone(pitchClass, octave):
            tab = .drone
            drone.tune(to: pitchClass, octave: octave)
        case let .metronome(bpm, meterID, ramp):
            tab = .metronome
            metronome.open(bpm: bpm, meterID: meterID, ramp: ramp)
        }
    }

    var keepsScreenAwake: Bool {
        metronome.isRunning || drone.isPlaying || compose.isPlaying || tuner.status == .listening
    }
}
