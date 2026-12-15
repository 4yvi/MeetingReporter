# Contributing

Thanks for helping! Bug reports, ideas and pull requests are welcome.

## Setup

Requires macOS 13+ and Xcode 14+ (Swift 5.7+).

```sh
swift build
swift test
```

## Guidelines

- Pure logic (call detection, session naming, manifest, settings) lives in `Sources/RecorderCore` and must stay free of AppKit, AVFoundation and ScreenCaptureKit so it can be tested. Add or update tests in `Tests/RecorderCoreTests` for every behaviour change.
- Privacy is the core promise: audio never leaves the machine. No network code, no analytics, no telemetry.
- Never log meeting content, file contents or participant names.
- Keep UI strings bilingual via `L10n`; other languages are welcome as follow-ups.
- Follow [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`...), update `CHANGELOG.md` under *Unreleased*.
- Run `swiftlint` if you have it installed.

## Pull requests

1. Fork, create a branch, make your change with tests.
2. Make sure `swift test` passes.
3. Open a PR and describe what and why.

By contributing you agree that your contributions are licensed under the MIT License.
