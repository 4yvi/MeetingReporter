import RecorderCore
import SwiftUI

@main
struct MeetingReporterApp: App {
    @StateObject private var controller = RecorderController()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(controller: controller)
        } label: {
            Image(nsImage: TrayIcon.image(for: controller.trayKind))
        }
    }
}

struct MenuContent: View {
    @ObservedObject var controller: RecorderController

    var body: some View {
        callSection
        recordSection
        Divider()
        meetingsSection
        Divider()
        settingsSection
        Divider()
        Button(L10n.quit) { NSApplication.shared.terminate(nil) }
    }

    @ViewBuilder
    private var callSection: some View {
        if controller.callInProgress && !controller.isRecording {
            Button(L10n.callDetectedStart) { Task { await controller.start(trigger: .callDetected) } }
            Divider()
        }
    }

    @ViewBuilder
    private var recordSection: some View {
        Button(controller.isRecording ? L10n.stopRecording : L10n.startRecording) {
            Task { await controller.toggle() }
        }
        Text(controller.isRecording ? "\(L10n.recording) \(format(controller.elapsed))" : L10n.idle)
        if let error = controller.lastError {
            Text(error)
        }
    }

    @ViewBuilder
    private var meetingsSection: some View {
        Text(L10n.meetings)
        if controller.sessions.isEmpty {
            Text(L10n.noMeetings)
        }
        ForEach(controller.sessions) { row in
            Menu(title(for: row)) {
                if row.hasSummary { Button(L10n.openSummary) { controller.open(row.summaryURL) } }
                if row.hasTranscript { Button(L10n.openTranscript) { controller.open(row.transcriptURL) } }
                Button(L10n.showInFinder) { controller.reveal(row.folder) }
                if let error = row.status?.error { Text(error) }
                if canRetry(row) { Button(row.status == nil ? L10n.processNow : L10n.retry) { controller.retry(row) } }
            }
        }
    }

    @ViewBuilder
    private var settingsSection: some View {
        Text("\(L10n.folder): \(controller.folder.lastPathComponent)")
        Button(L10n.chooseFolder) { controller.chooseFolder() }
        Button(L10n.showInFinder) { controller.showInFinder() }
        retentionMenu
        Toggle(L10n.suggestOnCall, isOn: $controller.settings.suggestOnCall)
        Toggle(L10n.summarizeToggle, isOn: $controller.settings.summarize)
        Toggle(L10n.launchAtLogin, isOn: Binding(get: { controller.launchAtLogin },
                                                 set: { controller.setLaunchAtLogin($0) }))
    }

    private var retentionMenu: some View {
        Menu("\(L10n.keepAudio): \(L10n.days(controller.settings.retentionDays))") {
            ForEach(RetentionPolicy.choices, id: \.self) { days in
                Toggle(L10n.days(days), isOn: Binding(get: { controller.settings.retentionDays == days },
                                                      set: { _ in controller.setRetention(days) }))
            }
            if controller.freedBytes > 0 {
                Divider()
                Text(L10n.freed(ByteCountFormatter.string(fromByteCount: controller.freedBytes, countStyle: .file)))
            }
        }
    }

    private func canRetry(_ row: SessionRow) -> Bool {
        if row.audioDeleted { return false }
        guard let status = row.status else { return !row.hasTranscript }
        return status.state == .failed
    }

    private func title(for row: SessionRow) -> String {
        var parts: [String] = []
        if let date = row.startedAt { parts.append(Self.dateFormatter.string(from: date)) }
        if let duration = row.duration { parts.append(TranscriptMerger.timestamp(duration)) }
        if let status = row.status {
            parts.append(L10n.status(status))
        } else if row.hasTranscript {
            parts.append(L10n.done)
        } else if row.audioDeleted {
            parts.append(L10n.audioDeleted)
        }
        return parts.joined(separator: " · ")
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM HH:mm"
        return f
    }()

    private func format(_ seconds: TimeInterval) -> String {
        let s = Int(seconds)
        return String(format: "%02d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
    }
}
