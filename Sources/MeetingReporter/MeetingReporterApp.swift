import SwiftUI

@main
struct MeetingReporterApp: App {
    @StateObject private var controller = RecorderController()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(controller: controller)
        } label: {
            Image(systemName: controller.isRecording ? "record.circle.fill"
                  : controller.callInProgress ? "phone.circle.fill" : "waveform.circle")
        }
    }
}

struct MenuContent: View {
    @ObservedObject var controller: RecorderController

    var body: some View {
        if controller.callInProgress && !controller.isRecording {
            Button(L10n.callDetectedStart) { Task { await controller.start(trigger: .callDetected) } }
            Divider()
        }
        Button(controller.isRecording ? L10n.stopRecording : L10n.startRecording) {
            Task { await controller.toggle() }
        }
        Text(controller.isRecording ? "\(L10n.recording) \(format(controller.elapsed))" : L10n.idle)
        if let error = controller.lastError {
            Text(error)
        }
        folderSection
        Divider()
        Button(L10n.quit) { NSApplication.shared.terminate(nil) }
    }

    @ViewBuilder
    private var folderSection: some View {
        Divider()
        Text("\(L10n.folder): \(controller.folder.lastPathComponent)")
        Button(L10n.chooseFolder) { controller.chooseFolder() }
        Button(L10n.showInFinder) { controller.showInFinder() }
        Toggle(L10n.suggestOnCall, isOn: $controller.settings.suggestOnCall)
        Toggle(L10n.launchAtLogin, isOn: Binding(get: { controller.launchAtLogin },
                                                 set: { controller.setLaunchAtLogin($0) }))
    }

    private func format(_ seconds: TimeInterval) -> String {
        let s = Int(seconds)
        return String(format: "%02d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
    }
}
