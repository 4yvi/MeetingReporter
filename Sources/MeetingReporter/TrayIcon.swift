import AppKit

/// The three menu bar icons, drawn in code: a head in profile (idle), with circuit nodes (recording)
/// and with a cloud (transcribing). Template images, so they follow the light or dark menu bar.
enum TrayIcon {
    enum Kind { case idle, recording, processing }

    static let idle = make(.idle)
    static let recording = make(.recording)
    static let processing = make(.processing)

    static func image(for kind: Kind) -> NSImage {
        switch kind {
        case .idle: return idle
        case .recording: return recording
        case .processing: return processing
        }
    }

    /// Draws the icon at any pixel size (the menu bar uses 18 pt).
    static func make(_ kind: Kind, side: CGFloat = 18) -> NSImage {
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { _ in
            draw(kind, side: side)
            return true
        }
        image.isTemplate = true
        return image
    }

    // Shapes are designed on a 330 x 330 canvas, origin top-left, then scaled into the icon.
    private static func draw(_ kind: Kind, side: CGFloat) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState()
        let k = side / 330
        ctx.translateBy(x: 0, y: side)
        ctx.scaleBy(x: k, y: -k)

        let ink = NSColor.black
        ink.setFill()
        ink.setStroke()

        func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> NSBezierPath {
            NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
        }
        func rounded(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> NSBezierPath {
            NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
        }

        // Head silhouette: skull, neck, jaw and nose.
        circle(142, 140, 128).fill()
        rounded(48, 190, 170, 130, 36).fill()
        rounded(150, 150, 104, 120, 40).fill()
        let nose = NSBezierPath()
        nose.move(to: NSPoint(x: 238, y: 98))
        nose.line(to: NSPoint(x: 296, y: 160))
        nose.line(to: NSPoint(x: 290, y: 188))
        nose.line(to: NSPoint(x: 256, y: 196))
        nose.line(to: NSPoint(x: 220, y: 196))
        nose.close()
        nose.lineJoinStyle = .round
        nose.lineWidth = 22
        nose.fill()
        nose.stroke()

        // Cut-outs are drawn with the clear operator.
        ctx.setBlendMode(.clear)
        switch kind {
        case .idle:
            circle(212, 118, 21).fill()
        case .recording:
            for node in [(142, 82), (82, 134), (202, 134), (142, 192)] {
                circle(CGFloat(node.0), CGFloat(node.1), 24).fill()
            }
            let wires = NSBezierPath()
            wires.move(to: NSPoint(x: 142, y: 82)); wires.line(to: NSPoint(x: 142, y: -10))
            wires.move(to: NSPoint(x: 82, y: 134)); wires.line(to: NSPoint(x: 82, y: 96))
            wires.line(to: NSPoint(x: 50, y: 56)); wires.line(to: NSPoint(x: 30, y: 30))
            wires.move(to: NSPoint(x: 202, y: 134)); wires.line(to: NSPoint(x: 202, y: 96))
            wires.line(to: NSPoint(x: 234, y: 56)); wires.line(to: NSPoint(x: 254, y: 30))
            wires.lineWidth = 20
            wires.lineCapStyle = .butt
            wires.lineJoinStyle = .round
            wires.stroke()
        case .processing:
            for c in [(86, 106, 32), (118, 70, 28), (160, 66, 24), (198, 98, 30), (130, 136, 36)] {
                circle(CGFloat(c.0), CGFloat(c.1), CGFloat(c.2)).fill()
            }
            rounded(106, 72, 92, 62, 4).fill()
        }
        ctx.restoreGState()
    }
}
