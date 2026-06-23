# Contributing to BoloPrompt

Thanks for your interest in improving BoloPrompt! Contributions of all
kinds are welcome — bug reports, feature ideas, docs, and code.

## Ways to help
- 🐛 **Report bugs** — open an issue with steps to reproduce and your macOS/chip.
- 💡 **Suggest features** — open a discussion or issue describing the use case.
- 🌍 **Languages** — test BoloPrompt with a language you speak and tell us how the
  transcription holds up.
- 📝 **Docs** — typos, clarity, screenshots, and demo GIFs are hugely valuable.
- 🧑‍💻 **Code** — see below.

## Dev setup
You need an Apple Silicon Mac (macOS 14+) and the Xcode Command Line Tools.

```bash
git clone https://github.com/atiqbitstream/boloprompt.git
cd boloprompt
./install.sh        # creates a signing identity, builds, and bundles the app
```

The whole app is a small Swift Package — no Xcode project required.

| File | Responsibility |
|------|----------------|
| `Sources/Bolo/Recorder.swift`     | Microphone capture (unlimited length) |
| `Sources/Bolo/Transcriber.swift`  | WhisperKit transcription on the Neural Engine |
| `Sources/Bolo/PromptBuilder.swift`| Headless Claude Code prompt generation |
| `Sources/Bolo/Injector.swift`     | Paste-at-cursor injection |
| `Sources/Bolo/PromptEditor.swift` | In-app prompt editor window |
| `Sources/Bolo/AppDelegate.swift`  | Menu bar UI, hotkey, orchestration |

## Pull requests
1. Fork and create a branch: `git checkout -b feature/my-change`.
2. Keep changes focused; match the existing code style (small, single-purpose files).
3. Make sure `swift build -c release` succeeds.
4. Open a PR with a clear description and, if it's a UI change, a screenshot.

## Code of conduct
Be kind and constructive. We're all here to build something useful together.
