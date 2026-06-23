import AVFoundation

/// Captures microphone audio to a temp file for as long as recording is active.
/// No time limit — we simply keep writing buffers until `stop()` is called, so
/// long Urdu speech is never truncated. WhisperKit resamples to 16 kHz on load.
final class Recorder {
    private let engine = AVAudioEngine()
    private var file: AVAudioFile?

    /// Where the current take is written. Overwritten on each new recording.
    let outputURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("bolo-take.caf")

    private(set) var isRecording = false

    /// Begin capturing. Returns false if the audio engine could not start.
    @discardableResult
    func start() -> Bool {
        guard !isRecording else { return true }

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        do {
            file = try AVAudioFile(forWriting: outputURL, settings: format.settings)
        } catch {
            NSLog("Bolo: failed to open audio file: \(error)")
            return false
        }

        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            try? self?.file?.write(from: buffer)
        }

        do {
            engine.prepare()
            try engine.start()
        } catch {
            NSLog("Bolo: failed to start engine: \(error)")
            input.removeTap(onBus: 0)
            file = nil
            return false
        }

        isRecording = true
        return true
    }

    /// Stop capturing and finalize the file. Returns the recorded file URL.
    @discardableResult
    func stop() -> URL? {
        guard isRecording else { return nil }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        file = nil            // closing the handle flushes the file
        isRecording = false
        return outputURL
    }
}
