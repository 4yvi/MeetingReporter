#!/usr/bin/env swift
// Draws the app icon (soft "jelly" style: rounded glossy shapes) and writes Resources/AppIcon.icns.
// Usage: swift scripts/make-icon.swift      (needs macOS, uses AppKit and iconutil)
import AppKit

func draw(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    let s = size / 1024
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: s, y: s)

    func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: a)
    }
    func shadow(_ blur: CGFloat, _ dy: CGFloat, _ a: CGFloat) -> NSShadow {
        let sh = NSShadow()
        sh.shadowBlurRadius = blur
        sh.shadowOffset = NSSize(width: 0, height: -dy)
        sh.shadowColor = NSColor.black.withAlphaComponent(a)
        return sh
    }

    // Background squircle with a soft drop shadow.
    let bg = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 190, yRadius: 190)
    NSGraphicsContext.saveGraphicsState()
    shadow(30, 14, 0.35).set()
    color(0x5B4BE8).setFill()
    bg.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(colors: [color(0x4A3DDB), color(0x9A86FF)])!.draw(in: bg, angle: 90)

    // Glossy highlight over the upper half.
    NSGraphicsContext.saveGraphicsState()
    bg.addClip()
    let gloss = NSBezierPath(ovalIn: NSRect(x: 40, y: 560, width: 944, height: 700))
    color(0xFFFFFF, 0.16).setFill()
    gloss.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Microphone, all parts soft and rounded.
    NSGraphicsContext.saveGraphicsState()
    shadow(24, 10, 0.28).set()
    let capsule = NSBezierPath(roundedRect: NSRect(x: 392, y: 430, width: 240, height: 340), xRadius: 120, yRadius: 120)
    NSGradient(colors: [color(0xD9D2FF), color(0xFFFFFF)])!.draw(in: capsule, angle: 90)

    let stand = NSBezierPath()
    stand.appendArc(withCenter: NSPoint(x: 512, y: 520), radius: 176, startAngle: 180, endAngle: 360)
    stand.move(to: NSPoint(x: 512, y: 344))
    stand.line(to: NSPoint(x: 512, y: 288))
    stand.move(to: NSPoint(x: 424, y: 272))
    stand.line(to: NSPoint(x: 600, y: 272))
    stand.lineWidth = 44
    stand.lineCapStyle = .round
    color(0xFFFFFF, 0.96).setStroke()
    stand.stroke()
    NSGraphicsContext.restoreGraphicsState()

    // Glint on the capsule.
    color(0xFFFFFF, 0.95).setFill()
    NSBezierPath(roundedRect: NSRect(x: 428, y: 560, width: 34, height: 170), xRadius: 17, yRadius: 17).fill()

    // Red "recording" jelly dot.
    NSGraphicsContext.saveGraphicsState()
    shadow(20, 8, 0.35).set()
    let dot = NSBezierPath(ovalIn: NSRect(x: 628, y: 676, width: 150, height: 150))
    NSGradient(colors: [color(0xFF3B4E), color(0xFF8A8F)])!.draw(in: dot, angle: 90)
    NSGraphicsContext.restoreGraphicsState()
    color(0xFFFFFF, 0.75).setFill()
    NSBezierPath(ovalIn: NSRect(x: 654, y: 748, width: 46, height: 30)).fill()

    image.unlockFocus()
    return image
}

func png(_ image: NSImage, pixels: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let root = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().deletingLastPathComponent()
let set = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: set)
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
let master = draw(size: 1024)
for base in [16, 32, 128, 256, 512] {
    try png(master, pixels: base).write(to: set.appendingPathComponent("icon_\(base)x\(base).png"))
    try png(master, pixels: base * 2).write(to: set.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
let out = root.appendingPathComponent("Resources/AppIcon.icns")
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", set.path, "-o", out.path]
try p.run(); p.waitUntilExit()
try png(master, pixels: 1024).write(to: root.appendingPathComponent("docs/icon.png"))
print("wrote", out.path)
