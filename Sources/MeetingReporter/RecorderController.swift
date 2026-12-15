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
    /// Latest recordings with their processing status, for the menu.
    @Published private(set) var sessions: [SessionRow] = []
    @Published private(set) var isProcessing = false
    @Published private(set) var freedBytes: Int64 = 0
    @Published var settings: RecorderSettings {
        didSet { store.save(settings) }
    }

    private let store = FolderStore()
    private let prompt = PromptPanel()
    private let transcriber = Transcriber()
    private var maintenanceTimer: Timer?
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
        startPipeline()
    }

    // MARK: transcription pipeline

    private func startPipeline() {
        LlamaServer.killStale()
        transcriber.settings = { [weak self] in self?.settings ?? RecorderSettings() }
        transcriber.onChange = { [weak self] in self?.refreshSessions() }
        transcriber.onFinished = { [weak self] folder, success in self?.processingFinished(folder, success: success) }
        maintenance()
        let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.maintenance() }
        }
        RunLoop.main.add(timer, forMode: .common)
        maintenanceTimer = timer
    }

    /// At launch and every minute: pick up unfinished recordings, delete old audio, refresh the list.
    private func maintenance() {
        let root = folder
        let runID = transcriber.runID
        let retention = settings.retentionDays
        let owner = self
        Task.detached(priority: .utility) {
            let infos = SessionStore.sessionFolders(in: root).map { SessionStore.info(for: $0) }
            let pending = SessionScanner.pending(infos, currentRunID: runID)
            let freed = RetentionCleaner.run(root: root, retentionDays: retention)
            await MainActor.run {
                owner.freedBytes += freed
                for name in pending where !owner.transcriber.isBusy(name) {
                    owner.transcriber.enqueue(root.appendingPathComponent(name, isDirectory: true))
                }
                owner.refreshSessions()
            }
        }
    }

    func refreshSessions() {
        var rows = SessionStore.rows(in: folder)
        for index in rows.indices {
            if let live = transcriber.live[rows[index].name] { rows[index].status = live }
        }
        sessions = rows
        isProcessing = transcriber.isProcessing
    }

    var processingTooltip: String? {
        guard let active = transcriber.live.values.first(where: { $0.isActive }) else { return nil }
        return L10n.status(active)
    }

    func retry(_ row: SessionRow) {
        transcriber.enqueue(row.folder)
    }

    func open(_ url: URL) { NSWorkspace.shared.open(url) }

    func reveal(_ url: URL) { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    func setRetention(_ days: Int) {
        settings.retentionDays = days
        maintenance()
    }

    private func processingFinished(_ folder: URL, success: Bool) {
        refreshSessions()
        guard success else { return }
        let summary = folder.appendingPathComponent(SessionStore.summaryFile)
        let hasSummary = FileManager.default.fileExists(atPath: summary.path)
        let target = hasSummary ? summary : folder.appendingPathComponent(SessionStore.transcriptFile)
        prompt.show(title: hasSummary ? L10n.summaryReady : L10n.transcriptReady, message: folder.lastPathComponent,
                    actionTitle: L10n.open, dismissTitle: L10n.dismiss, timeout: 20) {
            NSWorkspace.shared.open(target)
        }
    }

    var trayKind: TrayIcon.Kind {
        isRecording ? .recording : (isProcessing ? .processing : .idle)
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
        if let dir = sessionFolder { transcriber.enqueue(dir) }
        refreshSessions()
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
