<div align="center">

<img src="docs/logo.svg" alt="BoloPrompt logo" width="120"/>

# BoloPrompt

### Talk, don't type. Offline voice dictation for Mac that **never cuts you off** — speak Urdu (or 90+ languages) and get a polished English prompt for Claude Code, Cursor, and any AI tool.

[![CI](https://img.shields.io/github/actions/workflow/status/atiqbitstream/boloprompt/ci.yml?branch=main&style=flat-square&label=build)](https://github.com/atiqbitstream/boloprompt/actions)
[![License: MIT](https://img.shields.io/github/license/atiqbitstream/boloprompt?style=flat-square)](LICENSE)
[![Stars](https://img.shields.io/github/stars/atiqbitstream/boloprompt?style=flat-square)](https://github.com/atiqbitstream/boloprompt/stargazers)
[![macOS](https://img.shields.io/badge/macOS-14.0+-000000?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-M1%E2%80%93M4-FA7343?style=flat-square&logo=apple&logoColor=white)](#requirements)
[![Swift](https://img.shields.io/badge/Swift-5.10+-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org/)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-7C5CFF?style=flat-square)](CONTRIBUTING.md)

<img src="docs/hero.svg" alt="BoloPrompt flow: speak in Urdu, transcribe on-device, get a polished English prompt" width="760"/>

<a href="#-quick-start-one-command"><b>⚡ Quick Start</b></a> ·
<a href="#-how-it-works"><b>How it works</b></a> ·
<a href="#%EF%B8%8F-configuration"><b>Configuration</b></a> ·
<a href="#-vs-superwhisper--wispr-flow--macwhisper"><b>Comparison</b></a> ·
<a href="#-faq"><b>FAQ</b></a>

</div>

---

**BoloPrompt** is a free, open-source macOS menu-bar app for **unlimited-length voice dictation** that runs **100% offline** on Apple Silicon. Press a hotkey, speak for as long as you want — there's **no 40-second cutoff like ChatGPT voice mode** — and it transcribes your speech locally with **OpenAI Whisper Large-v3** (via [WhisperKit](https://github.com/argmaxinc/WhisperKit) on the Neural Engine). Then it runs your words through a headless **Claude Code** call and drops a clean, detailed **English prompt** right at your cursor.

It was built for a specific pain: *thinking in Urdu, but needing polished English prompts for AI coding tools.* It works just as well for **any of 90+ languages** — or plain English dictation that doesn't send your voice to the cloud.

> 🎙️ Speak naturally → 🧠 transcribe on-device → ✨ get a polished English prompt → 📋 pasted into Claude Code.

## ✨ Why BoloPrompt?

- 🔒 **100% private & offline** — your voice never leaves your Mac. No cloud, no account, no telemetry, no subscription.
- ⏱️ **No cutoff, ever** — dictate for 10 seconds or 10 minutes. Long, rambling thoughts are captured in full.
- 🌍 **Urdu + 90+ languages** — accurate non-English speech-to-text on Apple Silicon, a genuinely under-served niche.
- 🤖 **Speech → polished prompt** — not just raw text: your own prompt template turns messy speech into a detailed English prompt for **Claude Code, Cursor, Copilot,** or ChatGPT.
- 🍎 **Lightweight & native** — a tiny Swift menu-bar app that runs on the Neural Engine. Loads the model on demand; unload it to reclaim RAM.
- ⌨️ **Works everywhere** — pastes at your cursor in any app: terminal, editor, browser, notes.

## ⚡ Quick Start (one command)

> **Requirements:** an Apple Silicon Mac (M1–M4), macOS 14+, the Xcode Command Line Tools (`xcode-select --install`), and the [Claude Code CLI](https://docs.claude.com/en/docs/claude-code) for the prompt-building step.

```bash
git clone https://github.com/atiqbitstream/boloprompt.git
cd boloprompt
./install.sh
```

That single command creates a local code-signing identity, builds the app, and bundles `BoloPrompt.app`. Then:

1. **Open the app:** `open BoloPrompt.app`
2. **Grant permissions** when prompted: **Microphone** and **Accessibility** (System Settings → Privacy & Security → Accessibility → enable BoloPrompt), then relaunch once.
3. **Press `⌥Space`**, speak, press `⌥Space` again. The first run downloads the Whisper model once (~1.5–3 GB) — after that it's instant.

That's it. 🎉

## 🧠 How it works

```
⌥Space ─▶ record (unlimited) ─▶ WhisperKit large-v3 (Neural Engine) ─▶ Urdu text
       └▶ headless `claude -p` (your prompt template) ─▶ polished English prompt ─▶ pasted at cursor
```

1. **Capture** — `AVAudioEngine` records to a file for as long as you hold the session. No time limit.
2. **Transcribe** — [WhisperKit](https://github.com/argmaxinc/WhisperKit) runs Whisper Large-v3 on the Apple Neural Engine, fully offline, with the language pinned (so Urdu never falls back to English).
3. **Build the prompt** — your editable prompt template + the transcript are sent to a headless `claude -p` call, which returns a clean, detailed English prompt.
4. **Inject** — the result is pasted at your cursor via the clipboard, landing directly in the Claude Code / Cursor / editor input.

Toggle **"Make English Prompt"** off and BoloPrompt becomes a plain, private, unlimited dictation tool that pastes raw transcription anywhere.

## 🎛️ Configuration

Everything is in the menu-bar icon — no config files to hand-edit.

| Setting | What it does |
|--------|--------------|
| **Edit Prompt…** | Edit the template that turns your speech into a prompt — in a real in-app editor. |
| **Claude Settings → Model** | Haiku (fastest) · Sonnet (balanced) · Opus (best). |
| **Claude Settings → Thinking Effort** | Low → Max. Higher = more thorough, slower. |
| **Claude Settings → Mode** | Plain (recommended) · Auto · Plan. |
| **Whisper Model** | Large-v3 (best accuracy) · Large-v3 Turbo (faster) · Small / Base (fastest). |
| **Model Storage** | Show the model folder in Finder, or move it to another disk. |
| **Make English Prompt** | Toggle the Claude step on/off (off = paste raw transcription). |

The prompt template lives at `~/Library/Application Support/BoloPrompt/prompt.md` and is fully yours to customize.

<details>
<summary><b>Optional: launch at login</b></summary>

```bash
./install.sh --autostart
```

This installs a per-user LaunchAgent so BoloPrompt starts automatically when you log in.
</details>

## 📊 vs Superwhisper / Wispr Flow / MacWhisper

| | **BoloPrompt** | Superwhisper | Wispr Flow | MacWhisper |
|---|:---:|:---:|:---:|:---:|
| Open source | ✅ | ❌ | ❌ | ❌ |
| Free / no subscription | ✅ | Partly | ❌ | Partly |
| 100% offline (local Whisper) | ✅ | ✅ | ❌ | ✅ |
| Unlimited-length dictation | ✅ | ✅ | ✅ | ✅ |
| Strong Urdu / non-English focus | ✅ | ⚠️ | ⚠️ | ⚠️ |
| Speech → **polished AI prompt** | ✅ | ❌ | ❌ | ❌ |
| Built for Claude Code / AI coding | ✅ | ❌ | ❌ | ❌ |

> BoloPrompt isn't trying to be a general dictation suite — its edge is **turning non-English speech into a ready-to-run English prompt for AI coding tools**, fully offline.

## ❓ FAQ

<details>
<summary><b>Why does ChatGPT voice cut off after ~40 seconds, and does BoloPrompt fix that?</b></summary>

Yes. ChatGPT's voice input truncates long speech. BoloPrompt records to a local file with **no time limit**, so a 10-minute monologue is captured in full and transcribed completely.
</details>

<details>
<summary><b>Is my voice sent to any server?</b></summary>

Transcription is **100% on-device** (WhisperKit on the Neural Engine) — nothing leaves your Mac. The optional "Make English Prompt" step calls Claude Code on your machine using *your* Claude account; turn it off for a fully local, raw-dictation workflow.
</details>

<details>
<summary><b>How good is the Urdu speech-to-text?</b></summary>

It uses **Whisper Large-v3**, the strongest open model for spoken Urdu. Expect very usable results; the Claude prompt step also cleans up minor transcription slips. Smaller models are faster but less accurate for Urdu — Large-v3 is the default for a reason.
</details>

<details>
<summary><b>Can I use it for plain English dictation, or other languages?</b></summary>

Absolutely. It supports **90+ languages**, and toggling off the prompt step gives you a private, unlimited, system-wide dictation tool that types wherever your cursor is.
</details>

<details>
<summary><b>Do I need Claude Code?</b></summary>

Only for the speech → English-prompt feature. For raw offline dictation, you don't need it at all.
</details>

<details>
<summary><b>"BoloPrompt is from an unidentified developer" — how do I open it?</b></summary>

It's a locally-built, self-signed app. Right-click `BoloPrompt.app` → **Open** the first time, or allow it in System Settings → Privacy & Security. See [Troubleshooting](#-troubleshooting).
</details>

## 🛠️ Troubleshooting

<details>
<summary><b>Nothing pastes after I speak</b></summary>

Accessibility permission isn't active. Enable **BoloPrompt** in System Settings → Privacy & Security → Accessibility, then **quit and relaunch** the app (macOS only grants keystroke access to apps that were trusted at launch).
</details>

<details>
<summary><b>The hotkey doesn't start recording</b></summary>

Make sure only one instance is running, and that you're pressing **`⌥Space`** (Option + Space). You can also use the menu-bar icon → **Start / Stop Recording**.
</details>

<details>
<summary><b>A model download stalls</b></summary>

Run the resilient downloader, which resumes through network drops:

```bash
./download-model.sh openai_whisper-large-v3
```
</details>

<details>
<summary><b>Permissions broke after rebuilding</b></summary>

```bash
tccutil reset Accessibility com.cnitsolution.bolo
```
Then relaunch and re-grant once. (The included signing identity keeps permissions stable across normal rebuilds.)
</details>

## 🗺️ Roadmap
- [ ] Notarized, signed `.dmg` in Releases + Homebrew cask
- [ ] Live, streaming transcription display
- [ ] Per-app prompt templates
- [ ] Push-to-talk (hold) mode in addition to toggle
- [ ] Auto-fallback to the resilient downloader inside the app

## 🤝 Contributing
Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Bug reports, language testing, docs, and PRs all help.

## 📄 License
[MIT](LICENSE) © 2026 atiqbitstream. Whisper models are © OpenAI under their respective licenses; CoreML conversions are provided by [Argmax / WhisperKit](https://github.com/argmaxinc/WhisperKit).

## 🙏 Acknowledgements
- [WhisperKit](https://github.com/argmaxinc/WhisperKit) by Argmax — on-device Whisper for Apple Silicon
- [OpenAI Whisper](https://github.com/openai/whisper) — the speech recognition model
- [Claude Code](https://docs.claude.com/en/docs/claude-code) — the prompt-building engine
- [HotKey](https://github.com/soffes/HotKey) — global keyboard shortcuts

---

<div align="center">

If BoloPrompt saves you some typing, please ⭐ **star the repo** — it genuinely helps others find it.

### Star History

[![Star History Chart](https://api.star-history.com/svg?repos=atiqbitstream/boloprompt&type=Date)](https://star-history.com/#atiqbitstream/boloprompt&Date)

</div>
