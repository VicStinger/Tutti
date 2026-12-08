import Foundation

public struct PitchEstimate: Equatable, Sendable {
    public var frequency: Double
    /// 0...1, how periodic the signal was. Sustained wind notes sit near 1.
    public var clarity: Double
    public var rms: Double

    public init(frequency: Double, clarity: Double, rms: Double) {
        self.frequency = frequency
        self.clarity = clarity
        self.rms = rms
    }
}

/// Monophonic pitch detection with the McLeod pitch method: a normalised
/// autocorrelation (computed through an FFT), peak picking, then refinement on
/// later multiples of the period.
///
/// The default range covers a tuba pedal note up to the top of the piccolo.
public final class PitchDetector {
    public let sampleRate: Double
    public let windowSize: Int
    public var minFrequency: Double
    public var maxFrequency: Double
    public var peakThreshold = 0.9
    public var clarityThreshold = 0.75
    public var silenceRMS = 0.002

    private let fft: FFT
    private var re: [Double]
    private var im: [Double]
    /// Running sum of squares, used by the normalisation term.
    private var energy: [Double]

    public init(sampleRate: Double, windowSize: Int = 4096, minFrequency: Double = 27, maxFrequency: Double = 4300) {
        self.sampleRate = sampleRate
        self.windowSize = windowSize
        self.minFrequency = minFrequency
        self.maxFrequency = maxFrequency
        var size = 2
        while size < windowSize * 2 { size *= 2 }
        fft = FFT(size: size)
        re = [Double](repeating: 0, count: size)
        im = [Double](repeating: 0, count: size)
        energy = [Double](repeating: 0, count: windowSize + 1)
    }

    /// Analyses the last `windowSize` samples. Returns nil for silence or noise.
    public func detect(_ samples: [Float]) -> PitchEstimate? {
        let w = windowSize
        guard samples.count >= w else { return nil }
        let start = samples.count - w

        var mean = 0.0
        for i in 0..<w { mean += Double(samples[start + i]) }
        mean /= Double(w)

        energy[0] = 0
        for i in 0..<w {
            let v = Double(samples[start + i]) - mean
            re[i] = v
            energy[i + 1] = energy[i] + v * v
        }
        let rms = (energy[w] / Double(w)).squareRoot()
        guard rms >= silenceRMS else { return nil }

        for i in w..<fft.size { re[i] = 0 }
        for i in 0..<fft.size { im[i] = 0 }
        fft.transform(&re, &im, inverse: false)
        for i in 0..<fft.size {
            re[i] = re[i] * re[i] + im[i] * im[i]
            im[i] = 0
        }
        fft.transform(&re, &im, inverse: true)

        let correlation = re
        let sums = energy
        let scale = 2 / Double(fft.size)
        func nsdf(_ tau: Int) -> Double {
            let m = sums[w - tau] + sums[w] - sums[tau]
            return m > 1e-12 ? scale * correlation[tau] / m : 0
        }

        let minTau = max(2, Int(sampleRate / maxFrequency))
        let maxTau = min(Int(sampleRate / minFrequency) + 2, w - 2)
        let curve = (0...(maxTau + 1)).map(nsdf)

        // One candidate per positive lobe, skipping the lobe around lag zero.
        var peaks: [Int] = []
        var tau = 1
        while tau <= maxTau && curve[tau] > 0 { tau += 1 }
        while tau <= maxTau {
            while tau <= maxTau && curve[tau] <= 0 { tau += 1 }
            var best = -1
            while tau <= maxTau && curve[tau] > 0 {
                if tau >= minTau && curve[tau] > curve[tau - 1] && curve[tau] >= curve[tau + 1] {
                    if best < 0 || curve[tau] > curve[best] { best = tau }
                }
                tau += 1
            }
            if best >= 0 { peaks.append(best) }
        }
        guard !peaks.isEmpty else { return nil }

        let candidates = peaks.map { Self.parabolicPeak(at: $0, nsdf) }
        let top = candidates.map { $0.height }.max() ?? 0
        guard let chosen = candidates.first(where: { $0.height >= peakThreshold * top }),
              chosen.height >= clarityThreshold else { return nil }

        // A peak several periods later pins the period down much more precisely.
        var period = chosen.position
        var multiple = 2
        let limit = Double(min(1600, w / 2))
        while period * Double(multiple) <= limit {
            let centre = Int((period * Double(multiple)).rounded())
            let half = max(2, Int(period / 4))
            let low = max(1, centre - half)
            let high = min(w - 2, centre + half)
            var best = low
            for t in low...high where nsdf(t) > nsdf(best) { best = t }
            if best == low || best == high || nsdf(best) < chosen.height * 0.8 { break }
            period = Self.parabolicPeak(at: best, nsdf).position / Double(multiple)
            multiple *= 2
        }

        return PitchEstimate(frequency: sampleRate / period, clarity: min(1, chosen.height), rms: rms)
    }

    private static func parabolicPeak(at i: Int, _ value: (Int) -> Double) -> (position: Double, height: Double) {
        let a = value(i - 1), b = value(i), c = value(i + 1)
        let curvature = a - 2 * b + c
        if abs(curvature) < 1e-12 { return (Double(i), b) }
        let offset = 0.5 * (a - c) / curvature
        return (Double(i) + offset, b - 0.25 * (a - c) * offset)
    }
}

/// Iterative radix-2 FFT with precomputed tables.
struct FFT {
    let size: Int
    private let cosines: [Double]
    private let sines: [Double]
    private let reversed: [Int]

    init(size: Int) {
        precondition(size > 1 && size & (size - 1) == 0, "FFT size must be a power of two")
        self.size = size
        let bits = size.trailingZeroBitCount
        reversed = (0..<size).map { index in
            var x = index
            var r = 0
            for _ in 0..<bits {
                r = (r << 1) | (x & 1)
                x >>= 1
            }
            return r
        }
        cosines = (0..<size / 2).map { cos(2 * Double.pi * Double($0) / Double(size)) }
        sines = (0..<size / 2).map { sin(2 * Double.pi * Double($0) / Double(size)) }
    }

    /// In-place transform. The inverse is not scaled by 1/size.
    func transform(_ re: inout [Double], _ im: inout [Double], inverse: Bool) {
        let n = size
        let sign: Double = inverse ? 1 : -1
        re.withUnsafeMutableBufferPointer { re in
            im.withUnsafeMutableBufferPointer { im in
                for i in 0..<n {
                    let j = reversed[i]
                    if i < j {
                        let r = re[i]
                        re[i] = re[j]
                        re[j] = r
                        let q = im[i]
                        im[i] = im[j]
                        im[j] = q
                    }
                }
                var half = 1
                while half < n {
                    let step = n / (half * 2)
                    var start = 0
                    while start < n {
                        for k in 0..<half {
                            let wr = cosines[k * step]
                            let wi = sign * sines[k * step]
                            let a = start + k
                            let b = a + half
                            let tr = re[b] * wr - im[b] * wi
                            let ti = re[b] * wi + im[b] * wr
                            re[b] = re[a] - tr
                            im[b] = im[a] - ti
                            re[a] += tr
                            im[a] += ti
                        }
                        start += half * 2
                    }
                    half *= 2
                }
            }
        }
    }
}
