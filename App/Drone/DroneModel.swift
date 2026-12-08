import SwiftUI

@Observable
final class DroneModel {
    private(set) var isPlaying = false
    private(set) var failure: String?

    @ObservationIgnored private let audio: AudioController
    @ObservationIgnored private let settings: AppSettings

    init(audio: AudioController, settings: AppSettings) {
        self.audio = audio
        self.settings = settings
    }

    /// The root of the drone, in concert pitch.
    var rootMidi: Int { (settings.droneOctave + 1) * 12 + settings.dronePitchClass }

    func toggle() {
        if isPlaying { stop() } else { play() }
    }

    /// Tapping the note that is already sounding stops it.
    func select(pitchClass: Int) {
        if isPlaying && settings.dronePitchClass == pitchClass {
            stop()
        } else {
            settings.dronePitchClass = pitchClass
            play()
        }
    }

    /// One of the notes a band tunes to.
    func tune(to pitchClass: Int, octave: Int) {
        settings.droneChord = .unison
        settings.droneOctave = octave
        settings.dronePitchClass = pitchClass
        play()
    }

    func play() {
        let frequencies = settings.droneChord.frequencies(
            rootMidi: rootMidi, temperament: settings.droneTemperament, a4: settings.a4)
        do {
            try audio.playDrone(frequencies, timbre: settings.droneTimbre)
            isPlaying = true
            failure = nil
        } catch {
            isPlaying = false
            failure = "The drone couldn't start. \(error.localizedDescription)"
        }
    }

    /// Re-voices a sounding drone after a setting changes.
    func refresh() {
        if isPlaying { play() }
    }

    func stop() {
        audio.stopDrone()
        isPlaying = false
    }

    #if DEBUG
    func showDemo() {
        isPlaying = true
    }
    #endif
}
