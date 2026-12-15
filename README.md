# Meeting Reporter

[![CI](https://github.com/4yvi/MeetingReporter/actions/workflows/ci.yml/badge.svg)](https://github.com/4yvi/MeetingReporter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A tiny macOS menu bar app that records your video calls as **separate audio tracks** (your microphone and everyone else), so you can transcribe and summarize them later. English | [Русский](README.ru.md)

- Lives in the menu bar, notices a call and offers to start recording.
- Start or stop from the menu at any time.
- Two tracks per meeting: `me.m4a` and `others.m4a`, stored by date and time.
- You choose the recordings folder.
- Starts at login (can be turned off in the menu).
- 100% local: no network, no accounts, no analytics.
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

Tip: use headphones, otherwise your microphone also picks up the other participants from the speakers.

## Build

Requires macOS 13+ and Xcode 14+.

```sh
swift build
swift test
scripts/package.sh      # dist/MeetingReporter.app, .dmg, .zip
```

Open `Package.swift` in Xcode to run and debug. Architecture: [docs/architecture.md](docs/architecture.md).

## Roadmap

- Local transcription with speaker labels.
- Automatic stop when the call ends.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md). Security issues: [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE)
