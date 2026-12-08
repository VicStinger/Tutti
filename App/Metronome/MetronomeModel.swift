import SwiftUI
import QuartzCore

/// Lets a CADisplayLink call a closure.
private final class DisplayLinkTarget: NSObject {
    private let action: () -> Void

    init(_ action: @escaping () -> Void) {
        self.action = action
    }

    @objc func step() {
        action()
    }
}

@Observable
final class MetronomeModel {
    private(set) var isRunning = false
    /// The beat being heard, counted from zero.
    private(set) var beat = 0
    /// Goes up on every beat; haptics hang off it.
    private(set) var beatsPlayed = 0
    private(set) var failure: String?

    @ObservationIgnored private let audio: AudioController
    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var lastSerial = -1
    @ObservationIgnored private var tapTempo = TapTempo()
    @ObservationIgnored private var frozenPosition: ClickPosition?

    init(audio: AudioController, settings: AppSettings) {
        self.audio = audio
        self.settings = settings
    }

    func currentPosition() -> ClickPosition {
        frozenPosition ?? audio.clickPosition()
    }

    func toggle() {
        if isRunning { stop() } else { start() }
    }

    func start() {
        do {
            try audio.startMetronome(settings.clickPattern, sound: settings.sound)
        } catch {
            failure = "The metronome couldn't start. \(error.localizedDescription)"
            return
        }
        failure = nil
        isRunning = true
        beat = 0
        lastSerial = -1
        let target = DisplayLinkTarget { [weak self] in self?.follow() }
        let link = CADisplayLink(target: target, selector: #selector(DisplayLinkTarget.step))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
        frozenPosition = nil
        audio.stopMetronome()
        isRunning = false
        beat = 0
    }

    private func follow() {
        let position = currentPosition()
        // Only ever forwards: timing jitter at a beat line must not buzz twice.
        guard position.running, position.serial >= 0, position.serial > lastSerial else { return }
        lastSerial = position.serial
        beat = position.beat
        beatsPlayed += 1
    }

    // MARK: - Changes

    func setBPM(_ value: Double) {
        let bpm = Tempo.clamp(value)
        guard bpm != settings.bpm else { return }
        settings.bpm = bpm
        apply()
    }

    func nudge(_ delta: Double) {
        setBPM(settings.bpm + delta)
    }

    func tap() {
        if let bpm = tapTempo.tap(at: CACurrentMediaTime()) {
            setBPM(bpm)
        }
    }

    func setMeter(_ meter: Meter) {
        if !meter.divisionChoices.contains(settings.divisions) { settings.divisions = 1 }
        settings.meterID = meter.id
        settings.accents = meter.defaultAccents
        apply()
    }

    func setDivisions(_ value: Int) {
        settings.divisions = value
        apply()
    }

    func cycleAccent(_ index: Int) {
        guard settings.accents.indices.contains(index) else { return }
        settings.accents[index] = settings.accents[index].next
        apply()
    }

    /// Sends the current settings to the audio thread.
    func apply() {
        audio.updateMetronome(settings.clickPattern, sound: settings.sound)
    }

    #if DEBUG
    /// Holds the display mid-beat, for screenshots.
    func showDemo(beat: Int, fraction: Double) {
        frozenPosition = ClickPosition(running: true, beat: beat, fraction: fraction, serial: 4 + beat)
        self.beat = beat
        isRunning = true
    }
    #endif
}
