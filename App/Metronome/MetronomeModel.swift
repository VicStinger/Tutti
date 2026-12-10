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
    /// The tempo being played. While a speed builder climbs it is ahead of the dial.
    private(set) var liveTempo = 120.0

    @ObservationIgnored private let audio: AudioController
    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var lastSerial = -1
    @ObservationIgnored private var tapTempo = TapTempo()
    @ObservationIgnored private var frozenPosition: ClickPosition?

    init(audio: AudioController, settings: AppSettings) {
        self.audio = audio
        self.settings = settings
        liveTempo = settings.bpm
    }

    /// The tempo to show: what is playing while it runs, the dial when it doesn't.
    var tempo: Double { isRunning ? liveTempo : settings.bpm }

    /// While a speed builder runs it sets the tempo, so the tempo controls rest.
    var speedBuilderRunning: Bool { isRunning && settings.rampOn }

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
        liveTempo = settings.bpm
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
        liveTempo = settings.bpm
    }

    private func follow() {
        let position = currentPosition()
        // Only ever forwards: timing jitter at a beat line must not buzz twice.
        guard position.running, position.serial >= 0, position.serial > lastSerial else { return }
        lastSerial = position.serial
        beat = position.beat
        beatsPlayed += 1
        if settings.rampOn {
            let now = audio.clickTempo()
            if now != liveTempo { liveTempo = now }
        }
    }

    // MARK: - Changes

    func setBPM(_ value: Double) {
        guard !speedBuilderRunning else { return }
        let bpm = Tempo.clamp(value)
        guard bpm != settings.bpm else { return }
        settings.bpm = bpm
        liveTempo = bpm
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

    /// The speed builder was switched on or off, or its numbers changed. It
    /// starts over from the tempo on the dial.
    func speedBuilderChanged() {
        liveTempo = settings.bpm
        apply()
    }

    /// A widget or link asked for this: set the metronome up and start it from the top.
    func open(bpm: Double, meterID: String?, ramp: TempoRamp?) {
        if isRunning { stop() }
        settings.bpm = Tempo.clamp(bpm)
        if let meterID, meterID != settings.meterID, let meter = Meter.all.first(where: { $0.id == meterID }) {
            setMeter(meter)
        }
        if let ramp {
            settings.rampGoal = ramp.goal
            settings.rampStep = ramp.step
            settings.rampBars = ramp.every
            settings.rampOn = true
        } else {
            settings.rampOn = false
        }
        liveTempo = settings.bpm
        start()
    }

    /// Sends the current settings to the audio thread.
    func apply() {
        audio.updateMetronome(settings.clickPattern, sound: settings.sound)
    }

    #if DEBUG
    /// Holds the display mid-beat, for screenshots.
    func showDemo(beat: Int, fraction: Double, tempo: Double? = nil) {
        frozenPosition = ClickPosition(running: true, beat: beat, fraction: fraction, serial: 4 + beat)
        self.beat = beat
        isRunning = true
        liveTempo = tempo ?? settings.bpm
    }
    #endif
}
