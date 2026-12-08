#if DEBUG
import Foundation

extension AppModel {
    /// Debug builds only: `-demo intune|flat|drone|metronome|mixed` opens a
    /// scripted screen so CI can take screenshots without a microphone, and
    /// `-demo live` runs the real audio code and reports to the system log.
    func applyDemoArguments() {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-demo"), flag + 1 < arguments.count else { return }

        settings.instrumentID = "bb-clarinet"
        settings.spelling = .band
        settings.a4 = 440
        settings.haptics = false
        settings.flash = false
        settings.conductorView = .section

        switch arguments[flag + 1] {
        case "intune":
            tab = .tuner
            tuner.showDemo(midi: 58, cents: 0.8)
        case "flat":
            settings.instrumentID = "alto-sax"
            tab = .tuner
            tuner.showDemo(midi: 63, cents: -17)
        case "drone":
            tab = .drone
            settings.droneChord = .major
            settings.droneTemperament = .just
            settings.dronePitchClass = 10
            settings.droneOctave = 3
            settings.droneTimbre = .warm
            drone.showDemo()
        case "metronome":
            tab = .metronome
            settings.bpm = 120
            settings.meterID = Meter.common.id
            settings.accents = Meter.common.defaultAccents
            settings.divisions = 2
            metronome.showDemo(beat: 2, fraction: 0.2)
        case "mixed":
            let seven = Meter.with(id: "7/8 2+2+3")
            tab = .metronome
            settings.bpm = 138
            settings.meterID = seven.id
            settings.accents = seven.defaultAccents
            settings.divisions = 2
            metronome.showDemo(beat: 1, fraction: 0.55)
        case "live":
            runAudioSmokeTest()
        default:
            break
        }
    }

    /// Starts the metronome, drone and microphone for real.
    private func runAudioSmokeTest() {
        tab = .metronome
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            self.metronome.start()
            self.drone.play()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            NSLog("TUTTI-SMOKE metronome beats=%ld failure=%@",
                  self.metronome.beatsPlayed, self.metronome.failure ?? "none")
            NSLog("TUTTI-SMOKE drone playing=%ld failure=%@",
                  self.drone.isPlaying ? 1 : 0, self.drone.failure ?? "none")
            self.drone.stop()
            self.metronome.stop()
            self.tab = .tuner
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
            NSLog("TUTTI-SMOKE tuner status=%@", String(describing: self.tuner.status))
        }
    }
}
#endif
