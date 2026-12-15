# Architecture

Meeting Reporter is a Swift Package with a pure core and a thin system shell.

```
Sources/RecorderCore/        no system APIs, fully unit-tested
  MeetingDetector.swift      debounced "is a call in progress" state machine
  CallApps.swift             bundle ids of call apps and browsers
  SessionNaming.swift        folder and track names, collision-free
  RecordingSession.swift     manifest.json model
  Settings.swift             user settings model (folder, offer on call, retention days, summary)
  Transcription.swift        pipeline states and transcription.json
  SessionScanner.swift       which recordings still need processing
  TranscriptMerger.swift     merges both tracks into transcript lines, drops Whisper hallucinations
  TranscriptChunker.swift    splits long transcripts for the language model
  SummaryPrompt.swift        prompts and summary sections
  ModelCatalog.swift         model files and URLs
  RetentionPolicy.swift      which audio may be deleted
Sources/MeetingReporter/     AppKit, AVFoundation, ScreenCaptureKit, SwiftUI
  MeetingReporterApp.swift   MenuBarExtra UI
  RecorderController.swift   recording lifecycle, settings, detector polling
  MicRecorder.swift          AVAudioEngine tap -> me.m4a
  SystemAudioRecorder.swift  SCStream audio -> others.m4a (video discarded)
  CallSignals.swift          running apps + CoreAudio "device is running somewhere"
  Transcriber.swift          queue: transcript (whisper.cpp) then summary (llama-server), live status
  WhisperEngine.swift        whisper.cpp C API wrapper, AudioLoader.swift decodes to 16 kHz mono
  LlamaServer.swift          starts the bundled llama-server on a local port, chat completions over HTTP
  ModelDownloader.swift      first-use model download into Application Support
  SessionStore.swift         reads/writes per-session files, RetentionCleaner.swift deletes old audio
  TrayIcon.swift             three menu bar icons drawn in code
  PromptPanel.swift          floating top-right card "call detected, record?" (no focus steal)
  FolderStore.swift          folder picker and persistence
  Localization.swift         en/ru strings
```

## Why two tracks

The microphone is you, system audio is everyone else. Keeping them as separate files gives a clean "me / others" split without any speech model, and makes later transcription more accurate.

## Call detection

A call is reported when the default input device is in use by some process **and** a known call app (or a browser, for web calls) is running, continuously for a few seconds. It is a heuristic: starting from the menu always works.

## Permissions

- Microphone, for `me.m4a`.
- Screen Recording, required by ScreenCaptureKit even though only audio is kept.

Builds are ad-hoc signed, so macOS may ask for the permissions again after an update.

## Privacy

Everything stays on disk in the chosen folder. There is no network code.

## App icon

`scripts/make-icon.swift` draws the icon with AppKit (soft, glossy "jelly" style) and writes `Resources/AppIcon.icns`. It is original artwork under the project license, no third-party icon sets are used.

## Processing pipeline

After `stop()` the session folder is queued. `Transcriber` runs one session at a time:

1. Download the Whisper model if missing, decode each track to 16 kHz mono, run whisper.cpp (Metal), merge both tracks by time into `transcript.md`.
2. Download the language model if missing, start `llama-server`, write `summary.md` (one call for short meetings; long ones are cut into chunks, summarised separately and merged), stop the server.

Status and percent live in `transcription.json` and are shown in the menu. At launch and every minute `SessionScanner` picks up sessions whose work was interrupted. A failed session is retried only by hand.

### Why two engines in two ways

whisper.cpp and llama.cpp both embed ggml, so they cannot be linked into one binary. whisper.cpp is a static library linked into the app (`Vendor/whisper.xcframework`), llama.cpp runs as a separate `llama-server` process bundled in `Contents/Resources/bin`. Both are built by `scripts/build-native.sh` with Xcode 14 (`GGML_NATIVE=OFF`, Metal shaders embedded).

### Retention

`RetentionPolicy` allows deleting only `me.m4a` and `others.m4a` of sessions that are older than the chosen period **and** fully processed. Everything else is kept.
