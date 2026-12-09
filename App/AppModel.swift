import SwiftUI

enum AppTab: String, CaseIterable {
    case tuner
    case drone
    case metronome

    var title: String {
        switch self {
        case .tuner: return "Tuner"
        case .drone: return "Drone"
        case .metronome: return "Metronome"
        }
    }

    var symbol: String {
        switch self {
        case .tuner: return "tuningfork"
        case .drone: return "waveform"
        case .metronome: return "metronome"
        }
    }
}

@Observable
final class AppModel {
    var tab = AppTab.tuner
    var choosingTheme = false

    let settings: AppSettings
    let audio: AudioController
    let tuner: TunerModel
    let drone: DroneModel
    let metronome: MetronomeModel

    init() {
        let settings = AppSettings()
        let audio = AudioController()
        self.settings = settings
        self.audio = audio
        tuner = TunerModel(audio: audio, settings: settings)
        drone = DroneModel(audio: audio, settings: settings)
        metronome = MetronomeModel(audio: audio, settings: settings)

        audio.onInterruptionBegan = { [weak self] in
            self?.metronome.stop()
            self?.drone.stop()
            self?.tuner.stop()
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
        case .background: tuner.stop()
        default: break
        }
    }

    var keepsScreenAwake: Bool {
        metronome.isRunning || drone.isPlaying || tuner.status == .listening
    }
}
