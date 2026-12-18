import AVFoundation
import QuartzCore
import os

enum AudioError: LocalizedError {
    case noInput

    var errorDescription: String? {
        "No microphone is available right now."
    }
}

/// Where a score is as heard right now.
struct ScoreHead {
    var running = false
    var countingIn = false
    /// Seconds into the piece. Negative during the count-in.
    var seconds = 0.0

    static let stopped = ScoreHead()
}

/// Owns the audio hardware: one engine that makes sound (metronome, drone and
/// scores) and a second one that only exists while the tuner is listening, so
/// the microphone is never open unless the tuner is on screen.
final class AudioController {
    private struct RenderState {
        var clicks: ClickSequencer
        var drone: DroneSynth
        var score: ScorePlayer
        /// Where the metronome was at the start of the latest buffer, and when that was.
        var snapshot = ClickPosition.stopped
        var snapshotTime = 0.0
        /// The same for the score.
        var scoreHead = ScoreHead.stopped
        var scoreTime = 0.0
    }

    var onInterruptionBegan: (() -> Void)?
    var onInterruptionEnded: (() -> Void)?
    var onInputReset: (() -> Void)?

    private static let sampleRate = 48000.0
    private let output = AVAudioEngine()
    private var input: AVAudioEngine?
    private var sourceAttached = false
    private let state: OSAllocatedUnfairLock<RenderState>

    private var session: AVAudioSession { AVAudioSession.sharedInstance() }

    init() {
        let pattern = ClickPattern(bpm: 120, meter: .common, divisions: 1, accents: Meter.common.defaultAccents)
        state = OSAllocatedUnfairLock(uncheckedState: RenderState(
            clicks: ClickSequencer(sampleRate: Self.sampleRate, pattern: pattern),
            drone: DroneSynth(sampleRate: Self.sampleRate),
            score: ScorePlayer(sampleRate: Self.sampleRate)
        ))
        observeSession()
    }

    // MARK: - Metronome

    func startMetronome(_ pattern: ClickPattern, sound: ClickSound) throws {
        try startOutput()
        state.withLockUnchecked { state in
            state.snapshot = .stopped
            state.clicks.stop()
            state.clicks.sound = sound
            state.clicks.update(pattern)
            state.clicks.start()
        }
    }

    func updateMetronome(_ pattern: ClickPattern, sound: ClickSound) {
        state.withLockUnchecked { state in
            state.clicks.sound = sound
            state.clicks.update(pattern)
        }
    }

    /// The tempo being played right now. It differs from the dial while a speed builder is climbing.
    func clickTempo() -> Double {
        state.withLockUnchecked { $0.clicks.pattern.bpm }
    }

    func stopMetronome() {
        state.withLockUnchecked { state in
            state.clicks.stop()
            state.snapshot = .stopped
        }
        pauseOutputWhenIdle()
    }

    /// Where the metronome is as heard at `time` (the `CACurrentMediaTime` clock),
    /// allowing for output latency such as Bluetooth headphones.
    func clickPosition(at time: Double = CACurrentMediaTime()) -> ClickPosition {
        let (snapshot, snapshotTime, pattern, running) = state.withLockUnchecked { state in
            (state.snapshot, state.snapshotTime, state.clicks.pattern, state.clicks.isRunning)
        }
        guard running, snapshot.running else { return .stopped }
        let elapsed = time - snapshotTime - session.outputLatency
        if snapshot.serial == 0 && snapshot.fraction * pattern.seconds(ofBeat: snapshot.beat) + elapsed < 0 {
            return ClickPosition(running: true, beat: 0, fraction: 0, serial: -1)
        }
        return snapshot.advanced(by: elapsed, in: pattern)
    }

    // MARK: - Drone

    func playDrone(_ frequencies: [Double], timbre: Timbre) throws {
        try startOutput()
        state.withLockUnchecked { $0.drone.play(frequencies, timbre: timbre) }
    }

    func stopDrone() {
        state.withLockUnchecked { $0.drone.stop() }
        pauseOutputWhenIdle()
    }

    // MARK: - Scores

    /// Plays a score from `seconds`, after `countIn` clicks, and optionally round and round a stretch of it.
    func playScore(_ timeline: ScoreTimeline, from seconds: Double, countIn: Int, click: Bool,
                   loop: (start: Double, end: Double)?) throws {
        try startOutput()
        state.withLockUnchecked { state in
            state.score.start(timeline, from: seconds, countIn: countIn, click: click, loop: loop)
            state.scoreHead = ScoreHead(running: true, countingIn: countIn > 0, seconds: state.score.songSeconds)
            state.scoreTime = CACurrentMediaTime()
        }
    }

    func stopScore() {
        state.withLockUnchecked { state in
            state.score.stop()
            state.scoreHead = .stopped
        }
        pauseOutputWhenIdle()
    }

    var scoreIsRunning: Bool {
        state.withLockUnchecked { $0.score.isRunning }
    }

    /// Where the score is as heard at `time` (the `CACurrentMediaTime` clock), allowing for output latency.
    func scoreHead(at time: Double = CACurrentMediaTime()) -> ScoreHead {
        let (head, headTime) = state.withLockUnchecked { ($0.scoreHead, $0.scoreTime) }
        guard head.running else { return .stopped }
        var heard = head
        heard.seconds += time - headTime - session.outputLatency
        return heard
    }

    /// One note, to hear what was just entered.
    func auditionNote(midi: Int, sound: ScoreSound, velocity: Int = 80) {
        do {
            try startOutput()
        } catch {
            return
        }
        state.withLockUnchecked { $0.score.audition(midi: midi, sound: sound, velocity: velocity) }
        pauseOutputWhenIdle()
    }

    // MARK: - Microphone

    /// Starts the microphone. `onSamples` is called off the main thread with mono samples.
    func startListening(_ onSamples: @escaping (UnsafeBufferPointer<Float>, Double) -> Void) throws {
        stopListening()
        try activateSession()
        let engine = AVAudioEngine()
        let node = engine.inputNode
        let format = node.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw AudioError.noInput }
        node.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
            guard let channels = buffer.floatChannelData else { return }
            onSamples(UnsafeBufferPointer(start: channels[0], count: Int(buffer.frameLength)), format.sampleRate)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            node.removeTap(onBus: 0)
            throw error
        }
        input = engine
    }

    func stopListening() {
        guard let engine = input else { return }
        input = nil
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    // MARK: - Plumbing

    private func activateSession() throws {
        let canRecord = AVAudioApplication.shared.recordPermission == .granted
        let category: AVAudioSession.Category = canRecord ? .playAndRecord : .playback
        if session.category != category {
            var options: AVAudioSession.CategoryOptions = [.mixWithOthers]
            if canRecord { options.formUnion([.defaultToSpeaker, .allowBluetoothA2DP]) }
            try session.setCategory(category, mode: .default, options: options)
            if canRecord { try? session.setAllowHapticsAndSystemSoundsDuringRecording(true) }
            try? session.setPreferredIOBufferDuration(0.01)
        }
        try session.setActive(true)
    }

    private func startOutput() throws {
        try activateSession()
        attachSourceIfNeeded()
        if !output.isRunning {
            output.prepare()
            try output.start()
        }
    }

    private var isMakingSound: Bool {
        state.withLockUnchecked { $0.clicks.isRunning || $0.drone.isSounding || $0.score.isSounding }
    }

    private func pauseOutputWhenIdle() {
        // Give the release tail time to finish.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self, !self.isMakingSound else { return }
            self.output.pause()
        }
    }

    private func attachSourceIfNeeded() {
        guard !sourceAttached,
              let format = AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1)
        else { return }
        let lock = state
        let node = AVAudioSourceNode(format: format) { _, timestamp, frameCount, bufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
            guard let first = buffers.first, let data = first.mData else { return noErr }
            let samples = UnsafeMutableBufferPointer(start: data.assumingMemoryBound(to: Float.self),
                                                     count: Int(frameCount))
            samples.initialize(repeating: 0)
            let time = AVAudioTime.seconds(forHostTime: timestamp.pointee.mHostTime)
            lock.withLockUnchecked { state in
                state.snapshot = state.clicks.position
                state.snapshotTime = time
                state.scoreHead = ScoreHead(running: state.score.isRunning, countingIn: state.score.isCountingIn,
                                            seconds: state.score.songSeconds)
                state.scoreTime = time
                state.clicks.render(into: samples)
                state.drone.render(into: samples)
                state.score.render(into: samples)
            }
            for i in 0..<samples.count {
                samples[i] = max(-1, min(1, samples[i]))
            }
            return noErr
        }
        output.attach(node)
        output.connect(node, to: output.mainMixerNode, format: format)
        sourceAttached = true
    }

    private func observeSession() {
        let center = NotificationCenter.default
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            if type == .began {
                self?.onInterruptionBegan?()
            } else {
                self?.onInterruptionEnded?()
            }
        }
        // Plugging in headphones or changing category stops an engine.
        center.addObserver(forName: .AVAudioEngineConfigurationChange, object: nil, queue: .main) { [weak self] note in
            guard let self, let engine = note.object as? AVAudioEngine else { return }
            if engine === self.output {
                if self.isMakingSound && !self.output.isRunning { try? self.startOutput() }
            } else if engine === self.input {
                self.onInputReset?()
            }
        }
    }
}
