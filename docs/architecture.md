# Architecture

Meeting Reporter is a Swift Package with a pure core and a thin system shell.

```
Sources/RecorderCore/        no system APIs, fully unit-tested
  MeetingDetector.swift      debounced "is a call in progress" state machine
  CallApps.swift             bundle ids of call apps and browsers
  SessionNaming.swift        folder and track names, collision-free
  RecordingSession.swift     manifest.json model
  Settings.swift             user settings model
Sources/MeetingReporter/     AppKit, AVFoundation, ScreenCaptureKit, SwiftUI
  MeetingReporterApp.swift   MenuBarExtra UI
  RecorderController.swift   recording lifecycle, settings, detector polling
  MicRecorder.swift          AVAudioEngine tap -> me.m4a
  SystemAudioRecorder.swift  SCStream audio -> others.m4a (video discarded)
  CallSignals.swift          running apps + CoreAudio "device is running somewhere"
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
