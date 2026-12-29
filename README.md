# Meeting Reporter

[![CI](https://github.com/4yvi/MeetingReporter/actions/workflows/ci.yml/badge.svg)](https://github.com/4yvi/MeetingReporter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A macOS menu bar app that records your video calls as **separate audio tracks** (your microphone and everyone else), then writes a **transcript** and a **summary** (topics, decisions, tasks) fully on your Mac. English | [Русский](README.ru.md)

- Lives in the menu bar, notices a call and offers to start recording.
- Start or stop from the menu at any time.
- Two tracks per meeting: `me.m4a` and `others.m4a`, stored by date and time.
- You choose the recordings folder.
- Starts at login (can be turned off in the menu).
- After the call: `transcript.md` (whisper.cpp) and `summary.md` (small local language model), with live progress in the menu.
- Old audio is deleted automatically (30 days by default, configurable in the menu). Texts are kept.
- 100% local: no accounts, no analytics, recordings and texts never leave the Mac. The only network use is the one-time download of the models (about 3 GB).
- Works with any call app: sound is captured from the system, no virtual audio driver.

> **Recording consent.** Many countries and companies require every participant to agree to being recorded. Tell people you are recording. You are responsible for complying with the law.

## Install

Download `MeetingReporter-<version>.dmg` from [Releases](https://github.com/4yvi/MeetingReporter/releases), drag the app to Applications.

The app is ad-hoc signed (no paid Apple Developer ID), so macOS blocks the first launch. Right-click the app → Open, or run:

```sh
xattr -dr com.apple.quarantine /Applications/MeetingReporter.app
```

On the first recording allow **Microphone** and **Screen Recording** in System Settings → Privacy & Security. Screen Recording is required by macOS to capture system audio; no video is stored.

## Recordings

```
<recordings folder>/
  2026-12-15_14-30-05/
    me.m4a          your microphone
    others.m4a      system audio (other participants)
    manifest.json   start, end, trigger, tracks
```

Default folder: `~/Movies/MeetingReporter`. Change it in the menu.

After a recording stops the app adds, in the same folder:

```
    transcription.json   processing status
    transcript.md        who said what and when ([00:12] Me: ... / [00:15] Others: ...)
    summary.md           summary, key points, decisions, tasks, open questions, risks, next steps
```

On the first run it downloads two models into `~/Library/Application Support/MeetingReporter/models`: Whisper large-v3-turbo (q5, about 570 MB) and a small language model, Qwen3-4B-Instruct (Apache-2.0, q4, about 2.5 GB). Progress in percent is shown in the menu. Unfinished work is resumed after a restart.

The summary is written by a small model: check names, numbers and dates against `transcript.md`. Speech of all other participants is one speaker ("Others"), people are not told apart.

**Retention.** Audio files of fully processed recordings are deleted after 30 days (menu: *Keep audio*: 7, 14, 30, 60, 90 days or forever). Audio that has not been processed is never deleted. `transcript.md`, `summary.md` and `manifest.json` stay.

Tip: use headphones, otherwise your microphone also picks up the other participants from the speakers.

## Build

Requires an Apple Silicon Mac, macOS 13+, Xcode 14+ and CMake (`brew install cmake`).

```sh
scripts/build-native.sh # builds whisper.cpp and llama.cpp into Vendor/ (once)
swift build
swift test
scripts/package.sh      # dist/MeetingReporter.app, .dmg, .zip
```

Without `Vendor/` the package still builds and the tests run, but the app cannot transcribe.

Open `Package.swift` in Xcode to run and debug. Architecture: [docs/architecture.md](docs/architecture.md).

## Roadmap

- Telling other participants apart (speaker diarization).
- Choice of models in the menu.
- Automatic stop when the call ends.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md). Security issues: [SECURITY.md](SECURITY.md).

## Credits

[whisper.cpp](https://github.com/ggml-org/whisper.cpp) and [llama.cpp](https://github.com/ggml-org/llama.cpp) (MIT), OpenAI Whisper models (MIT), Qwen3 (Apache-2.0).

## Author

<img src="docs/author.gif" width="113" align="left" alt="">

Meeting Reporter is made by **Alexey Trofimov**.

[4yvi.ru](https://4yvi.ru) · [Other projects](https://github.com/4yvi?tab=repositories) · [Report a bug](https://github.com/4yvi/MeetingReporter/issues)

<br clear="left">

## License

[MIT](LICENSE)
