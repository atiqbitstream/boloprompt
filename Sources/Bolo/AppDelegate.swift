import AppKit
import AVFoundation
import HotKey

/// A selectable menu choice: which UserDefaults `key` it sets, to what `value`.
private final class Choice: NSObject {
    let key: String, value: String
    init(key: String, value: String) { self.key = key; self.value = value }
}

/// Orchestrates the whole flow: hotkey → record → transcribe (Urdu) →
/// (optionally) build an English prompt via headless Claude → paste at cursor.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let recorder = Recorder()
    private let transcriber = Transcriber()
    private let promptEditor = PromptEditor()

    private var statusItem: NSStatusItem!
    private var statusMenuItem: NSMenuItem!
    private var buildModeItem: NSMenuItem!
    private var hotKey: HotKey!

    /// true: Urdu → headless Claude → polished English. false: paste raw Urdu.
    private var buildWithClaude = true

    private enum State { case idle, recording, transcribing }
    private var state: State = .idle {
        didSet {
            switch state {
            case .idle:         statusItem.button?.title = "🎙️"
            case .recording:    statusItem.button?.title = "🔴"
            case .transcribing: statusItem.button?.title = "⏳"
            }
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Log.write("launched")
        setupMainMenu()       // enables ⌘C/⌘V/⌘X in the prompt editor
        setupStatusItem()
        requestPermissions()

        hotKey = HotKey(key: .space, modifiers: [.option])   // ⌥Space, global
        hotKey.keyDownHandler = { [weak self] in self?.toggle() }
        Log.write("hotkey registered: ⌥Space")

        PromptBuilder.ensureTemplate()
        Task { await prewarm() }
    }

    // MARK: - Menu bar

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        state = .idle

        let menu = NSMenu()
        statusMenuItem = item("Starting…", action: nil, symbol: "info.circle")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)

        menu.addItem(.sectionHeader(title: "Dictation"))
        menu.addItem(item("Start / Stop Recording  ⌥Space", action: #selector(toggle), symbol: "mic.circle"))
        buildModeItem = item("Make English Prompt", action: #selector(toggleBuildMode), symbol: "sparkles")
        buildModeItem.state = buildWithClaude ? .on : .off
        menu.addItem(buildModeItem)

        menu.addItem(.sectionHeader(title: "Prompt & AI"))
        menu.addItem(item("Edit Prompt…", action: #selector(editPrompt), symbol: "square.and.pencil"))
        let aiItem = item("Claude Settings", action: nil, symbol: "slider.horizontal.3")
        aiItem.submenu = makeClaudeMenu()
        menu.addItem(aiItem)

        menu.addItem(.sectionHeader(title: "Speech Model"))
        let whisperItem = item("Whisper Model", action: nil, symbol: "waveform")
        whisperItem.submenu = makeWhisperMenu()
        menu.addItem(whisperItem)
        menu.addItem(item("Download / Load Now", action: #selector(downloadModel), symbol: "arrow.down.circle"))
        menu.addItem(item("Unload (free RAM)", action: #selector(unloadModel), symbol: "memorychip"))
        let storageItem = item("Model Storage", action: nil, symbol: "folder")
        let storage = NSMenu()
        storage.addItem(item("Show in Finder", action: #selector(showModelFolder)))
        storage.addItem(item("Set Folder…", action: #selector(setModelsFolder)))
        storageItem.submenu = storage
        menu.addItem(storageItem)

        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: "Quit Bolo",
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        statusItem.menu = menu
    }

    private func makeClaudeMenu() -> NSMenu {
        let ai = NSMenu()
        ai.addItem(.sectionHeader(title: "Model"))
        addChoices(to: ai, key: "model", current: PromptBuilder.model,
                   [("Haiku (fastest)", "haiku"), ("Sonnet (balanced)", "sonnet"), ("Opus (best)", "opus")])
        ai.addItem(.sectionHeader(title: "Thinking Effort"))
        addChoices(to: ai, key: "effort", current: PromptBuilder.effort,
                   [("Low (fastest)", "low"), ("Medium", "medium"), ("High", "high"),
                    ("Extra High", "xhigh"), ("Max (slowest)", "max")])
        ai.addItem(.sectionHeader(title: "Mode"))
        addChoices(to: ai, key: "mode", current: PromptBuilder.mode,
                   [("Plain (default)", "default"), ("Auto", "auto"), ("Plan", "plan")])
        return ai
    }

    private func makeWhisperMenu() -> NSMenu {
        let wm = NSMenu()
        addChoices(to: wm, key: "whisperModel", current: ModelStorage.modelName,
                   [("Large-v3 (best Urdu, ~3 GB)", "openai_whisper-large-v3"),
                    ("Large-v3 Turbo (faster, ~1.5 GB)", "openai_whisper-large-v3-v20240930"),
                    ("Small (fast, weak Urdu)", "openai_whisper-small"),
                    ("Base (fastest, poor Urdu)", "openai_whisper-base")])
        return wm
    }

    /// Standard app/Edit menu so ⌘C/⌘V/⌘X/⌘A work in the prompt editor.
    private func setupMainMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit Bolo", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        let editItem = NSMenuItem()
        main.addItem(editItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit

        NSApp.mainMenu = main
    }

    /// Make a menu item targeted at self, optionally with an SF Symbol icon.
    private func item(_ title: String, action: Selector?, symbol: String? = nil) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: "")
        i.target = self
        if let symbol { i.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
        return i
    }

    /// Add a group of single-choice items (checkmark on the current value).
    /// All groups share `pick(_:)`; the `key` ties each item to its setting.
    private func addChoices(to menu: NSMenu, key: String, current: String,
                            _ choices: [(String, String)]) {
        for (title, value) in choices {
            let i = item(title, action: #selector(pick(_:)))
            i.representedObject = Choice(key: key, value: value)
            i.state = (value == current) ? .on : .off
            menu.addItem(i)
        }
    }

    private func setStatus(_ text: String) {
        statusMenuItem?.title = "Status: \(text)"
        Log.write("status: \(text)")
    }

    // MARK: - Permissions

    private func requestPermissions() {
        AVCaptureDevice.requestAccess(for: .audio) { Log.write("microphone access granted=\($0)") }
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        Log.write("accessibility trusted=\(AXIsProcessTrustedWithOptions(opts as CFDictionary))")
    }

    // MARK: - Model

    private func prewarm() async {
        setStatus("loading Whisper Large-v3 — first run downloads ~3 GB, can take a few minutes…")
        do {
            try await transcriber.load()
            setStatus("model ready ✓ — press ⌥Space (or menu) to record")
        } catch {
            setStatus("model load FAILED: \(error.localizedDescription)")
        }
    }

    @objc private func downloadModel() { Task { await prewarm() } }

    @objc private func unloadModel() {
        Task {
            await transcriber.unload()
            setStatus("model unloaded (RAM freed)")
        }
    }

    // MARK: - Settings

    @objc private func toggleBuildMode() {
        buildWithClaude.toggle()
        buildModeItem.state = buildWithClaude ? .on : .off
        setStatus(buildWithClaude ? "mode: Urdu → English prompt" : "mode: paste raw transcription")
    }

    @objc private func editPrompt() { promptEditor.show() }

    /// Single handler for every choice item (model, effort, mode, whisperModel).
    @objc private func pick(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? Choice else { return }
        UserDefaults.standard.set(choice.value, forKey: choice.key)
        // Update checkmarks only within the same group (same key).
        sender.menu?.items.forEach { mi in
            if let c = mi.representedObject as? Choice, c.key == choice.key {
                mi.state = (c.value == choice.value) ? .on : .off
            }
        }
        setStatus("\(choice.key) → \(choice.value)")
        if choice.key == "whisperModel" { Task { await prewarm() } }  // (re)download/load
    }

    // MARK: - Storage

    @objc private func showModelFolder() {
        let target = ModelStorage.currentModelFolder
        let fm = FileManager.default
        var reveal = target
        while !fm.fileExists(atPath: reveal.path) && reveal.pathComponents.count > 1 {
            reveal = reveal.deletingLastPathComponent()
        }
        NSWorkspace.shared.activateFileViewerSelecting([reveal])
        setStatus("model folder: \(target.path)")
    }

    @objc private func setModelsFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Use Folder"
        panel.message = "Choose where Bolo stores Whisper models"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        UserDefaults.standard.set(url.path, forKey: "modelsFolder")
        setStatus("models folder → \(url.path) (downloads there if not present)")
        Task { await prewarm() }
    }

    // MARK: - Flow

    @objc private func toggle() {
        switch state {
        case .idle:         startRecording()
        case .recording:    stopAndTranscribe()
        case .transcribing: break   // busy
        }
    }

    private func startRecording() {
        guard recorder.start() else {
            setStatus("could not start microphone — check Mic permission")
            return
        }
        state = .recording
        setStatus("recording… press ⌥Space again to stop")
    }

    private func stopAndTranscribe() {
        guard let url = recorder.stop() else { state = .idle; return }
        state = .transcribing
        setStatus("transcribing…")

        Task {
            defer { state = .idle }
            do {
                let urdu = try await transcriber.transcribeUrdu(fileURL: url)
                guard !urdu.isEmpty else {
                    setStatus("got empty transcription (silence? wrong mic?)")
                    return
                }
                guard buildWithClaude else {
                    deliver(urdu, status: "pasted ✓ (\(urdu.count) chars)")
                    return
                }
                setStatus("building English prompt via Claude…")
                do {
                    let english = try await PromptBuilder.build(urdu: urdu)
                    deliver(english, status: "pasted English prompt ✓ (\(english.count) chars)")
                } catch {
                    // Fallback: at least give the user their Urdu.
                    deliver(urdu, status: "Claude step failed — pasted raw Urdu (\(error.localizedDescription))")
                }
            } catch {
                setStatus("transcription FAILED: \(error.localizedDescription)")
            }
        }
    }

    /// Paste text at the cursor and report status.
    private func deliver(_ text: String, status: String) {
        Injector.paste(text)
        setStatus(status)
    }
}
