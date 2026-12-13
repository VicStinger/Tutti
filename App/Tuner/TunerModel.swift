import SwiftUI
import AVFoundation
import os

struct TracePoint: Equatable {
    let time: Date
    let cents: Double
    let midi: Int
}

/// Collects microphone samples and runs detection on the audio callback thread.
private final class PitchAnalyzer {
    static let hop = 2048

    private var detector: PitchDetector?
    private var tracker = PitchTracker()
    private var window: [Float] = []

    /// One reading per hop of new audio, oldest first.
    func process(_ samples: UnsafeBufferPointer<Float>, sampleRate: Double, a4: Double) -> [TunerReading?] {
        if detector?.sampleRate != sampleRate {
            detector = PitchDetector(sampleRate: sampleRate)
            tracker.reset()
            window = []
        }
        guard let detector else { return [] }

        var readings: [TunerReading?] = []
        var offset = 0
        while offset < samples.count {
            let count = min(Self.hop, samples.count - offset)
            window.append(contentsOf: samples[offset..<offset + count])
            offset += count
            if window.count > detector.windowSize {
                window.removeFirst(window.count - detector.windowSize)
            }
            if window.count == detector.windowSize {
                readings.append(tracker.push(detector.detect(window), a4: a4))
            }
        }
        return readings
    }
}

@Observable
final class TunerModel {
    enum Status: Equatable {
        case idle
        case listening
        case denied
        case failed(String)
    }

    private(set) var status = Status.idle
    /// What is sounding right now, nil in silence.
    private(set) var live: TunerReading?
    /// The last reading, left on screen for a moment after the note stops.
    private(set) var shown: TunerReading?
    private(set) var inTune = false
    private(set) var trace: [TracePoint] = []

    @ObservationIgnored private let audio: AudioController
    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private let calibration = OSAllocatedUnfairLock(initialState: 440.0)
    @ObservationIgnored private var lastHeard = Date.distantPast
    @ObservationIgnored private var wanted = false
    @ObservationIgnored private var asking = false
    @ObservationIgnored private var demoTimer: Timer?
    @ObservationIgnored private var demoStep = 0

    init(audio: AudioController, settings: AppSettings) {
        self.audio = audio
        self.settings = settings
    }

    func start() {
        guard demoTimer == nil else { return }
        wanted = true
        guard status != .listening else { return }
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            listen()
        case .undetermined:
            guard !asking else { return }
            asking = true
            AVAudioApplication.requestRecordPermission { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.asking = false
                    if !granted {
                        self.status = .denied
                    } else if self.wanted {
                        self.listen()
                    }
                }
            }
        default:
            status = .denied
        }
    }

    func stop() {
        guard demoTimer == nil else { return }
        wanted = false
        audio.stopListening()
        if status == .listening { status = .idle }
        live = nil
        shown = nil
        inTune = false
        trace = []
    }

    func calibrationChanged() {
        let a4 = settings.a4
        calibration.withLock { $0 = a4 }
    }

    private func listen() {
        calibrationChanged()
        let calibration = self.calibration
        let analyzer = PitchAnalyzer()
        do {
            try audio.startListening { [weak self] samples, sampleRate in
                let a4 = calibration.withLock { $0 }
                let readings = analyzer.process(samples, sampleRate: sampleRate, a4: a4)
                let spacing = Double(PitchAnalyzer.hop) / sampleRate
                DispatchQueue.main.async { self?.receive(readings, spacing: spacing) }
            }
            status = .listening
        } catch {
            status = .failed(error.localizedDescription)
        }
    }

    private func receive(_ readings: [TunerReading?], spacing: Double) {
        guard status == .listening else { return }
        let now = Date()
        for (index, reading) in readings.enumerated() {
            apply(reading, at: now.addingTimeInterval(-spacing * Double(readings.count - 1 - index)))
        }
    }

    private func apply(_ reading: TunerReading?, at time: Date) {
        if live != reading { live = reading }
        if let reading {
            if shown?.midi != reading.midi { inTune = false }
            if shown != reading { shown = reading }
            lastHeard = time
            // Two thresholds so the green light doesn't flicker at the edge.
            let error = abs(reading.cents)
            if error <= 3, !inTune { inTune = true }
            if error > 5, inTune { inTune = false }
            trace.append(TracePoint(time: time, cents: reading.cents, midi: reading.midi))
        } else {
            if inTune { inTune = false }
            if shown != nil, time.timeIntervalSince(lastHeard) > 1.6 { shown = nil }
        }
        if let first = trace.first, time.timeIntervalSince(first.time) > 8 {
            trace.removeAll { time.timeIntervalSince($0.time) > 7 }
        }
    }

    #if DEBUG
    /// Plays a scripted note into the display, for screenshots.
    func showDemo(midi: Int, cents: Double) {
        demoTimer?.invalidate()
        status = .listening
        demoStep = 0
        demoTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.demoStep += 1
            // Settles onto the note from above, then breathes a little.
            let settling = max(0, 2.5 - Double(self.demoStep) * 0.05) * 7
            let value = cents + settling + sin(Double(self.demoStep) * 0.31) * 0.9
            let frequency = Pitch.frequency(forMidi: Double(midi) + value / 100, a4: self.settings.a4)
            self.apply(TunerReading(midi: midi, cents: value, frequency: frequency), at: Date())
        }
    }
    #endif
}
