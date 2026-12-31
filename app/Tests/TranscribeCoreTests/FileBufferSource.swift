import AVFoundation
import Foundation
import TranscribeCore

/// File reader for verification/bench: paces chunks at realtime × speed so
/// latency numbers mirror live-mic conditions (recognition frontier near the
/// playback head, short volatile tail at stop).
public final class FileBufferSource: DictationAudioSource, @unchecked Sendable {
    private let url: URL
    private let chunkFrames: AVAudioFrameCount
    private let speed: Double
    private let lock = NSLock()
    private var _rawFormat: AVAudioFormat?
    private var feedTask: Task<Void, Never>?

    public init(url: URL, chunkFrames: AVAudioFrameCount = 4096, speed: Double = 1.0) {
        self.url = url
        self.chunkFrames = chunkFrames
        self.speed = speed
    }

    public var rawFormat: AVAudioFormat? { lock.lock(); defer { lock.unlock() }; return _rawFormat }

    public func start(sink: @escaping @Sendable (AVAudioPCMBuffer) -> Void,
                      onLost: @escaping @Sendable () -> Void) throws {
        let file = try AVAudioFile(forReading: url)
        let fmt = file.processingFormat
        lock.lock(); _rawFormat = fmt; lock.unlock()
        let chunkDur = Double(chunkFrames) / fmt.sampleRate
        feedTask = Task { [chunkFrames, speed] in
            while !Task.isCancelled {
                guard let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: chunkFrames) else { break }
                do { try file.read(into: buf, frameCount: chunkFrames) } catch { break }
                guard buf.frameLength > 0 else { break }
                sink(buf)
                if speed > 0 {
                    try? await Task.sleep(for: Duration.seconds(chunkDur / speed))
                }
            }
        }
    }

    public func stop() { feedTask?.cancel(); feedTask = nil }
}
