import AppKit
import AVFoundation
import RecorderCore

/// Owns the recording lifecycle, settings and call detection.
@MainActor
final class RecorderController: ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var lastError: String?
    /// A call was detected and is still going on (shown in the menu and menu bar icon).
    @Published private(set) var callInProgress = false
    @Published private(set) var launchAtLogin = LoginItem.isEnabled
    @Published var settings: RecorderSettings {
        didSet { store.save(settings) }
    }

    private let store = FolderStore()
    private let prompt = PromptPanel()
    private let mic = MicRecorder()
    private let system = SystemAudioRecorder()
    private var detector = MeetingDetector()
    private var timer: Timer?
    private var detectorTimer: Timer?
    private var session: RecordingManifest?
    private var sessionFolder: URL?

    init() {
        settings = store.loadSettings()
        LoginItem.enableOnFirstRun()
        launchAtLogin = LoginItem.isEnabled
        startDetector()
    }

    func setLaunchAtLogin(_ on: Bool) {
        LoginItem.set(on)
        launchAtLogin = LoginItem.isEnabled
    }

    var folder: URL { settings.effectiveFolder }

    func toggle() async {
        if isRecording { await stop() } else { await start(trigger: .manual) }
    }

    func chooseFolder() {
        if let url = store.chooseFolder(current: folder) { settings.recordingsFolder = url }
    }

    func showInFinder() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(folder)
    }

    func start(trigger: RecordingTrigger) async {
        guard !isRecording else { return }
        lastError = nil
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            let existing = Set((try? fm.contentsOfDirectory(atPath: folder.path)) ?? [])
            let name = SessionNaming.uniqueName(SessionNaming.folderName(for: Date()), existing: existing)
            let dir = folder.appendingPathComponent(name, isDirectory: true)
            try fm.createDirectory(at: dir, withIntermediateDirectories: false)
            sessionFolder = dir

            try mic.start(to: dir.appendingPathComponent(SessionNaming.micTrack))
            do {
                try await system.start(to: dir.appendingPathComponent(SessionNaming.systemTrack))
            } catch {
                mic.stop()
                throw error
            }
            session = RecordingManifest(startedAt: Date(), trigger: trigger,
                                        tracks: [SessionNaming.micTrack, SessionNaming.systemTrack])
            writeManifest()
            isRecording = true
            elapsed = 0
            // .common mode so the timer also ticks while the menu is open (event tracking mode).
            let tick = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self = self, let start = self.session?.startedAt else { return }
                    self.elapsed = Date().timeIntervalSince(start)
                }
            }
            RunLoop.main.add(tick, forMode: .common)
            timer = tick
        } catch {
            // Do not leave an empty half-created session folder behind.
            if let dir = sessionFolder { try? fm.removeItem(at: dir) }
            sessionFolder = nil
            lastError = "\(L10n.error): \(error.localizedDescription). \(L10n.permissionHint)"
        }
    }

    func stop() async {
        guard isRecording else { return }
        timer?.invalidate()
        timer = nil
        mic.stop()
        await system.stop()
        session?.endedAt = Date()
        writeManifest()
        session = nil
        isRecording = false
    }

    private func writeManifest() {
        guard let session = session, let dir = sessionFolder,
              let data = try? session.encoded() else { return }
        try? data.write(to: dir.appendingPathComponent(SessionNaming.manifest), options: .atomic)
    }

    private func startDetector() {
        detectorTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.pollDetector() }
        }
    }

    private func pollDetector() {
        let event = detector.update(micActive: CallSignals.micInUse(),
                                    callAppRunning: CallSignals.callAppRunning(), now: Date())
        switch event {
        case .callStarted: callInProgress = true
        case .callEnded: callInProgress = false
        case nil: break
        }
        guard settings.suggestOnCall else { return }
        switch event {
        case .callStarted where !isRecording:
            prompt.show(title: L10n.callDetected, message: L10n.callDetectedBody,
                        actionTitle: L10n.record, dismissTitle: L10n.notNow) { [weak self] in
                Task { @MainActor in await self?.start(trigger: .callDetected) }
            }
        case .callEnded where isRecording:
            prompt.show(title: L10n.callEnded, message: L10n.callEndedBody,
                        actionTitle: L10n.stopRecording, dismissTitle: L10n.keepRecording) { [weak self] in
                Task { @MainActor in await self?.stop() }
            }
        case .callEnded: prompt.close()
        default: break
        }
    }
}
