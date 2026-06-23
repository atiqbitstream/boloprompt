import Foundation
import WhisperKit

/// Where Whisper models live on disk, and which one is selected. Both are
/// user-configurable from the menu (persisted in UserDefaults).
enum ModelStorage {
    /// Default Whisper model — full large-v3 (best accuracy for spoken Urdu).
    static let defaultModel = "openai_whisper-large-v3"

    static var modelName: String {
        UserDefaults.standard.string(forKey: "whisperModel") ?? defaultModel
    }

    /// Base download folder. Default matches WhisperKit (~/Documents); the user
    /// can point it elsewhere via "Set Models Folder…".
    static var baseFolder: URL {
        if let p = UserDefaults.standard.string(forKey: "modelsFolder"), !p.isEmpty {
            return URL(fileURLWithPath: p, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Documents")
    }

    /// nil unless the user chose a custom folder (so WhisperKit uses its default).
    static var customBase: URL? {
        (UserDefaults.standard.string(forKey: "modelsFolder")).flatMap {
            $0.isEmpty ? nil : URL(fileURLWithPath: $0, isDirectory: true)
        }
    }

    /// Full path to the currently-selected model's files.
    static var currentModelFolder: URL {
        baseFolder.appendingPathComponent(
            "huggingface/models/argmaxinc/whisperkit-coreml/\(modelName)")
    }
}

/// Wraps WhisperKit. Loads the selected model lazily and runs it on the Apple
/// Neural Engine for low power use. Reloads automatically when the selection
/// or storage folder changes.
actor Transcriber {
    private var pipe: WhisperKit?
    private var loadedKey: String?

    /// Download (first run only) + load the selected model into memory.
    func load() async throws {
        let model = ModelStorage.modelName
        let base = ModelStorage.customBase
        let key = "\(model)|\(base?.path ?? "default")"
        guard pipe == nil || loadedKey != key else { return }

        pipe = nil; loadedKey = nil
        Log.write("loading '\(model)' (downloads if not cached)…")
        pipe = try await WhisperKit(WhisperKitConfig(model: model, downloadBase: base))
        loadedKey = key
        Log.write("model loaded ✓ (\(model))")
    }

    /// Free the memory the model occupies.
    func unload() {
        pipe = nil
        loadedKey = nil
        Log.write("model unloaded")
    }

    /// Transcribe a recorded file as Urdu. VAD chunking lets arbitrarily long
    /// audio be processed in parallel windows — no length cap.
    func transcribeUrdu(fileURL: URL) async throws -> String {
        try await load()
        guard let pipe else { return "" }

        let options = DecodingOptions(
            task: .transcribe,          // keep Urdu; translation happens later in Claude
            language: "ur",             // force Urdu — never auto-detect to English
            chunkingStrategy: .vad
        )

        let results = try await pipe.transcribe(audioPath: fileURL.path, decodeOptions: options)
        let text = results
            .map(\.text)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        Log.write("transcription done: \(text.count) chars")
        return text
    }
}
