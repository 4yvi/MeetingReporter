import AppKit
import SwiftUI

/// A small floating card in the top-right corner ("Call detected, record?").
/// Does not steal focus, shows over full-screen apps, disappears by itself.
@MainActor
final class PromptPanel {
    private var panel: NSPanel?
    private var dismissTask: Task<Void, Never>?

    func show(title: String, message: String, actionTitle: String, dismissTitle: String,
              timeout: TimeInterval = 30, onAction: @escaping () -> Void) {
        close()
        let view = PromptView(title: title, message: message, actionTitle: actionTitle, dismissTitle: dismissTitle,
                              onAction: { [weak self] in self?.close(); onAction() },
                              onDismiss: { [weak self] in self?.close() })
        let host = NSHostingView(rootView: view)
        let size = host.fittingSize
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.contentView = host
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        if let frame = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: frame.maxX - size.width - 16, y: frame.maxY - size.height - 12))
        }
        panel.orderFrontRegardless()
        self.panel = panel
        dismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
            if !Task.isCancelled { self?.close() }
        }
    }

    func close() {
        dismissTask?.cancel()
        dismissTask = nil
        panel?.orderOut(nil)
        panel = nil
    }
}

private struct PromptView: View {
    let title: String
    let message: String
    let actionTitle: String
    let dismissTitle: String
    let onAction: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "phone.circle.fill")
                .font(.system(size: 30))
                .foregroundColor(.accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(message).font(.subheadline).foregroundColor(.secondary)
            }
            Spacer(minLength: 8)
            Button(dismissTitle, action: onDismiss)
            Button(actionTitle, action: onAction).keyboardShortcut(.defaultAction)
        }
        .padding(14)
        .frame(width: 400)
        .background(VisualEffect())
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct VisualEffect: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .hudWindow
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
