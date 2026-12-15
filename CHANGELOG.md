# Changelog

All notable changes are documented here. Format: [Keep a Changelog](https://keepachangelog.com/), versioning: [SemVer](https://semver.org/).

## [Unreleased]

### Added
- Menu bar icon changes and the menu offers "start recording" while a call is detected.

- Launch at login (enabled on first run, toggle in the menu).

- App icon (drawn from code by `scripts/make-icon.swift`, no third-party artwork).

### Fixed
- The elapsed-time timer now keeps ticking while the menu is open.
- A failed recording start no longer leaves an empty session folder behind.

### Changed
- The "call detected, record?" offer is now an on-screen card in the top-right corner (Record / Not now) instead of a system notification. It also asks to stop when the call ends.

## [0.1.0]

### Added
- Menu bar app: start/stop recording, elapsed time, choice of the recordings folder.
- Two separate tracks per meeting: `me.m4a` (microphone) and `others.m4a` (system audio via ScreenCaptureKit), plus `manifest.json`.
- Recordings stored as `<folder>/YYYY-MM-DD_HH-mm-ss/`, existing recordings are never overwritten.
- Call detection (microphone in use + a known call app running) with a notification offering to start, and one offering to stop when the call ends.
- `scripts/package.sh` producing an ad-hoc signed `.app`, `.dmg` and `.zip`.
