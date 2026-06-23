<div align="center">

<img src="docs/logo.svg" alt="BoloPrompt logo" width="110"/>

# BoloPrompt

**Speak in Urdu (or any of 90+ languages) and get a clean English prompt back — all on your Mac, fully offline, with no time limit on how long you talk.**

[![Build](https://img.shields.io/github/actions/workflow/status/atiqbitstream/boloprompt/ci.yml?branch=main&style=flat-square&label=build)](https://github.com/atiqbitstream/boloprompt/actions)
&nbsp;
[![License](https://img.shields.io/github/license/atiqbitstream/boloprompt?style=flat-square)](LICENSE)
&nbsp;
[![Stars](https://img.shields.io/github/stars/atiqbitstream/boloprompt?style=flat-square)](https://github.com/atiqbitstream/boloprompt/stargazers)
&nbsp;
[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-555?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
&nbsp;
[![Swift](https://img.shields.io/badge/Swift-5.10%2B-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org/)

<br/>

<img src="docs/hero.svg" alt="Speak in Urdu, transcribe on-device, get a polished English prompt" width="720"/>

</div>

<br/>

BoloPrompt is a small menu-bar app for macOS. You press a hotkey, talk for as long as you need, press it again, and the text shows up where your cursor is. The speech recognition runs locally on your Mac using Whisper, so nothing you say is sent anywhere.

I built it for a problem I had every day: I think in Urdu, but the AI coding tools I use want detailed prompts in English. ChatGPT's voice input kept cutting me off after about a minute, and typing everything out by hand was slow. So this records as long as I want, transcribes it on-device, and then runs the transcript through Claude Code to turn it into a proper English prompt — which it drops straight into the editor.

It works just as well for plain English dictation, or any of the other languages Whisper supports. And if you don't want the prompt step at all, you can turn it off and use it as a private, no-limit dictation tool that types into any app.

<br/>

## What it does

- Records for as long as you keep talking. There is no 40-second cap like you get with ChatGPT voice.
- Transcribes on your Mac with Whisper Large-v3 through [WhisperKit](https://github.com/argmaxinc/WhisperKit), running on the Neural Engine. Your audio never leaves the machine.
- Handles Urdu and 90+ other languages, which most Mac dictation tools treat as an afterthought.
- Optionally sends the transcript to Claude Code and pastes back a cleaned-up English prompt, ready for Cursor, Copilot, or the Claude Code terminal itself.
- Stays out of the way. It lives in the menu bar, loads the model only when you need it, and you can unload it to free memory.

<br/>

## Requirements

- A Mac with Apple Silicon (M1 through M4).
- macOS 14 or newer.
- The Xcode Command Line Tools. If you don't have them: `xcode-select --install`.
- The [Claude Code CLI](https://docs.claude.com/en/docs/claude-code), but only if you want the speech-to-English-prompt feature. Plain dictation works without it.

<br/>

## Install

Clone the repo and run the setup script:

```bash
git clone https://github.com/atiqbitstream/boloprompt.git
cd boloprompt
./install.sh
```

The script creates a local signing identity, builds the app, and produces `BoloPrompt.app` in the project folder. Then:

1. Open it with `open BoloPrompt.app`.

2. Grant Microphone and Accessibility access when macOS asks. Accessibility lives under System Settings → Privacy & Security → Accessibility — switch BoloPrompt on, then quit and reopen it once. (macOS only hands keystroke access to apps that already had permission when they launched, so the relaunch matters.)

3. Press `Option + Space`, say something, and press it again. The first run downloads the Whisper model once (somewhere between 1.5 and 3 GB depending on the model). After that it loads from disk in a few seconds.

To start it automatically at login, run `./install.sh --autostart`.

<br/>

## How it works

The flow is four steps:

1. **Capture.** An `AVAudioEngine` tap writes your microphone to a file for as long as the session is open. Nothing limits the length.

2. **Transcribe.** WhisperKit runs Whisper Large-v3 on the Neural Engine, fully offline. The language is pinned, so Urdu stays Urdu instead of being guessed as English.

3. **Build the prompt.** The transcript and your prompt template are passed to a headless `claude -p` call, which returns a tidy English prompt.

4. **Paste.** The result goes to the clipboard and is pasted at the cursor, so it lands in whatever you had focused.

Turn off "Make English Prompt" in the menu and step 3 is skipped — you get the raw transcription instead.

<br/>

## Settings

Everything is in the menu-bar icon. There are no config files to edit by hand.

| Setting | What it controls |
| --- | --- |
| Edit Prompt | Opens an editor for the template that turns your speech into a prompt. |
| Claude Settings → Model | Haiku, Sonnet, or Opus. |
| Claude Settings → Thinking Effort | Low through Max. Higher is more thorough and slower. |
| Claude Settings → Mode | Plain (the usual choice), Auto, or Plan. |
| Whisper Model | Large-v3 for accuracy, Large-v3 Turbo for speed, or smaller models. |
| Model Storage | Reveal the model folder in Finder, or move it to another disk. |
| Make English Prompt | Toggle the Claude step. Off means paste the raw transcript. |

The prompt template is stored at `~/Library/Application Support/BoloPrompt/prompt.md` if you'd rather edit it directly.

<br/>

## How it compares

There are several good dictation apps for the Mac. Here's where BoloPrompt sits.

| | BoloPrompt | Superwhisper | Wispr Flow | MacWhisper |
| --- | :---: | :---: | :---: | :---: |
| Open source | Yes | No | No | No |
| Free, no subscription | Yes | Partly | No | Partly |
| Runs fully offline | Yes | Yes | No | Yes |
| No length limit | Yes | Yes | Yes | Yes |
| Built around non-English input | Yes | Partly | Partly | Partly |
| Turns speech into an AI prompt | Yes | No | No | No |

The others are more mature as general dictation tools. What BoloPrompt does differently is the prompt step: taking messy, non-English speech and handing back something you can paste straight into an AI coding assistant.

<br/>

## FAQ

**Why does ChatGPT voice cut off, and does this fix it?**
ChatGPT's voice input stops after a short window and drops the rest. BoloPrompt records to a local file with no limit, so a long, rambling explanation comes through in full.

**Does any of my audio leave the Mac?**
Transcription is entirely on-device. The only thing that touches the network is the optional prompt step, which calls Claude Code using your own account. Turn that off and it's fully local.

**How good is the Urdu?**
It uses Whisper Large-v3, which is the strongest open model for spoken Urdu right now. It's not perfect — expect the occasional wrong word — but the prompt step usually irons out small slips. Smaller models are faster but noticeably worse for Urdu, which is why Large-v3 is the default.

**Can I use it for English, or other languages?**
Yes. It covers 90+ languages. With the prompt step off, it's just a private dictation tool that types wherever your cursor is.

**Do I need Claude Code?**
Only for the prompt feature. Raw dictation needs nothing extra.

**macOS says it's from an unidentified developer.**
It's a locally built app signed with your own identity. The first time, right-click `BoloPrompt.app` and choose Open, or allow it under System Settings → Privacy & Security.

<br/>

## Troubleshooting

**Nothing pastes after I speak.**
Accessibility access isn't active for the current build. Enable BoloPrompt under System Settings → Privacy & Security → Accessibility, then quit and relaunch — the permission only takes effect for an app that had it at launch.

**The hotkey does nothing.**
Make sure only one copy is running and that you're pressing Option + Space. You can also start and stop recording from the menu-bar icon.

**A model download stalls partway.**
Hugging Face's CDN occasionally drops mid-download. The included downloader resumes through that:

```bash
./download-model.sh openai_whisper-large-v3
```

**Permissions broke after a rebuild.**

```bash
tccutil reset Accessibility com.cnitsolution.bolo
```

Then relaunch and grant access once. Normal rebuilds keep the same signing identity, so this shouldn't happen often.

<br/>

## Roadmap

- A signed, notarized `.dmg` in Releases, and a Homebrew cask.
- Live transcription that appears as you speak.
- Per-app prompt templates.
- A press-and-hold mode in addition to the current toggle.
- Fall back to the resilient downloader automatically when the built-in one stalls.

<br/>

## Contributing

Issues, ideas, and pull requests are all welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). If you speak a language I haven't tested, trying it out and reporting how the transcription holds up is genuinely useful.

<br/>

## License

MIT, see [LICENSE](LICENSE). The Whisper models belong to OpenAI under their own license; the CoreML versions come from [Argmax / WhisperKit](https://github.com/argmaxinc/WhisperKit).

<br/>

## Credits

Built on the work of others:

- [WhisperKit](https://github.com/argmaxinc/WhisperKit) for running Whisper on Apple Silicon.
- [OpenAI Whisper](https://github.com/openai/whisper) for the speech model.
- [Claude Code](https://docs.claude.com/en/docs/claude-code) for the prompt step.
- [HotKey](https://github.com/soffes/HotKey) for the global shortcut.

<br/>

<div align="center">

If BoloPrompt saves you some typing, a star helps other people find it.

</div>
