import Foundation

/// Runs the transcribed Urdu through a headless Claude Code (`claude -p`),
/// wrapped in the user's prompt template, and returns the polished English
/// prompt. This is the "background Claude" step — the Urdu is never shown; only
/// Claude's English result is pasted into the input bar.
enum PromptBuilder {
    /// Model + effort are user-configurable from the menu bar (persisted in
    /// UserDefaults). Defaults: Sonnet, medium effort.
    static var model: String { UserDefaults.standard.string(forKey: "model") ?? "sonnet" }
    static var effort: String { UserDefaults.standard.string(forKey: "effort") ?? "medium" }
    /// Claude permission mode: "default" (plain), "auto", or "plan".
    static var mode: String { UserDefaults.standard.string(forKey: "mode") ?? "default" }
    /// Hard cap on the prompt-build call so the app never hangs.
    static let timeoutSeconds: Double = 120

    /// User-editable prompt template. Put your own custom prompt here.
    static var templateURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/BoloPrompt/prompt.md")
    }

    /// Locate the `claude` CLI (GUI apps don't inherit your shell PATH).
    private static var claudePath: String? {
        let home = NSHomeDirectory()
        let candidates = [
            "\(home)/.local/bin/claude",
            "/opt/homebrew/bin/claude",
            "/usr/local/bin/claude",
        ]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// Create the template with a sensible default the first time.
    static func ensureTemplate() {
        let url = templateURL
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? defaultTemplate.data(using: .utf8)?.write(to: url)
        Log.write("seeded prompt template at \(url.path)")
    }

    /// Build the English prompt from dictated Urdu. Throws on failure so the
    /// caller can fall back to pasting the raw Urdu.
    static func build(urdu: String) async throws -> String {
        guard let claudePath else { throw Err.claudeNotFound }
        ensureTemplate()
        let template = (try? String(contentsOf: templateURL, encoding: .utf8)) ?? defaultTemplate
        let fullPrompt = template + "\n\n----- DICTATED URDU -----\n" + urdu

        return try await withCheckedThrowingContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                do { cont.resume(returning: try runClaude(claudePath, prompt: fullPrompt)) }
                catch { cont.resume(throwing: error) }
            }
        }
    }

    // MARK: - Private

    private static func runClaude(_ path: String, prompt: String) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = [
            "-p", prompt,
            "--model", model,
            "--effort", effort,
            "--permission-mode", mode,
            "--output-format", "text",
            "--no-session-persistence",
        ]
        // Run in a neutral dir so it doesn't load a project's CLAUDE.md / MCP.
        process.currentDirectoryURL = FileManager.default.temporaryDirectory

        // GUI apps start with a bare PATH — give claude a usable one.
        let home = NSHomeDirectory()
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "\(home)/.local/bin:/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
        process.environment = env

        let out = Pipe(), err = Pipe()
        process.standardOutput = out
        process.standardError = err

        Log.write("running claude (model=\(model), effort=\(effort), mode=\(mode))…")
        try process.run()

        // Watchdog: never let a slow/stuck call hang forever. On timeout we
        // terminate it; the caller then falls back to pasting the raw Urdu.
        let timeout = DispatchWorkItem {
            if process.isRunning {
                Log.write("claude timed out after \(timeoutSeconds)s — terminating")
                process.terminate()
            }
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeoutSeconds, execute: timeout)

        let data = out.fileHandleForReading.readDataToEndOfFile()
        let errData = err.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        timeout.cancel()

        let text = String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        guard process.terminationStatus == 0 else {
            let msg = String(data: errData, encoding: .utf8) ?? "exit \(process.terminationStatus)"
            Log.write("claude failed: \(msg.prefix(300))")
            throw Err.claudeFailed(msg)
        }
        guard !text.isEmpty else { throw Err.emptyOutput }
        Log.write("claude returned \(text.count) chars")
        return text
    }

    enum Err: LocalizedError {
        case claudeNotFound, emptyOutput, claudeFailed(String)
        var errorDescription: String? {
            switch self {
            case .claudeNotFound: return "claude CLI not found"
            case .emptyOutput:    return "claude returned nothing"
            case .claudeFailed(let m): return "claude error: \(m.prefix(120))"
            }
        }
    }

    /// Default template — replace the body with your own custom prompt by
    /// editing ~/Library/Application Support/Bolo/prompt.md
    static let defaultTemplate = """
    You are a senior prompt engineer. The text under "DICTATED URDU" was spoken \
    in Urdu by a developer and auto-transcribed (it may contain minor \
    transcription errors — infer intent and fix obvious mistakes).

    Produce a single, polished, detailed prompt IN ENGLISH that can be handed to \
    Claude Code to do the work. Be specific and unambiguous. Preserve every \
    requirement and constraint the developer mentioned; do not invent scope they \
    did not ask for. Structure it clearly (goal, context, concrete requirements, \
    acceptance criteria) — concise but complete.

    Output ONLY the final English prompt. No preamble, no explanation, no code fences.
    """
}
