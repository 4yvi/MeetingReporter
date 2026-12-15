# Changelog

All notable changes are documented here. Format: [Keep a Changelog](https://keepachangelog.com/), versioning: [SemVer](https://semver.org/).

## [Unreleased]

### Added
- Automatic transcript (`transcript.md`) after a recording stops, using whisper.cpp with Metal. The model is downloaded on first use.
- Automatic summary (`summary.md`: topics, key points, decisions, tasks, open questions, risks, next steps) written by a small local language model (llama.cpp, `llama-server`), downloaded on first use. Nothing leaves the Mac.
- Menu: list of recent meetings with live percent status (queued, downloading model, transcribing, summary, done, failed), open summary/transcript, retry. Unfinished work is picked up after a restart.
- Audio retention: audio of processed recordings is deleted after 30 days by default (7/14/30/60/90 days or never, in the menu). Transcripts, summaries and manifests are kept.
- Menu bar icon with three states (idle, recording, processing), drawn in code.
- `scripts/build-native.sh` builds the native engines into `Vendor/`.
- The menu offers "start recording" while a call is detected.
- Launch at login (enabled on first run, toggle in the menu).
- App icon (drawn from code by `scripts/make-icon.swift`, no third-party artwork).

### Changed
- The "call detected, record?" offer is now an on-screen card in the top-right corner (Record / Not now) instead of a system notification. It also asks to stop when the call ends.
- Apple Silicon only (Metal acceleration for both engines).

### Fixed
- The elapsed-time timer now keeps ticking while the menu is open.
- A failed recording start no longer leaves an empty session folder behind.

## [0.1.0]

### Added
- Menu bar app: start/stop recording, elapsed time, choice of the recordings folder.
- Two separate tracks per meeting: `me.m4a` (microphone) and `others.m4a` (system audio via ScreenCaptureKit), plus `manifest.json`.
- Recordings stored as `<folder>/YYYY-MM-DD_HH-mm-ss/`, existing recordings are never overwritten.
- Call detection (microphone in use + a known call app running) with a notification offering to start, and one offering to stop when the call ends.
- `scripts/package.sh` producing an ad-hoc signed `.app`, `.dmg` and `.zip`.
