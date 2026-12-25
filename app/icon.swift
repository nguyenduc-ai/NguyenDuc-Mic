import AppKit
let out = CommandLine.arguments[1]
let anh = CommandLine.arguments.count > 2 ? NSImage(contentsOfFile: CommandLine.arguments[2]) : nil   // ảnh chân dung (tuỳ chọn)
let s = CGFloat(1024)
let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { r in
    let o = r.insetBy(dx: 80, dy: 80)
    NSGradient(starting: NSColor(calibratedRed: 0.25, green: 0.62, blue: 1.0, alpha: 1), ending: NSColor(calibratedRed: 0.04, green: 0.26, blue: 0.72, alpha: 1))!
        .draw(in: NSBezierPath(roundedRect: o, xRadius: 200, yRadius: 200), angle: -90)
    var o2 = r, coMic = CGFloat(480)
    if let a = anh {
        NSGraphicsContext.saveGraphicsState(); NSBezierPath(roundedRect: o.insetBy(dx: 36, dy: 36), xRadius: 168, yRadius: 168).addClip()
        a.draw(in: o.insetBy(dx: 36, dy: 36), from: .zero, operation: .sourceOver, fraction: 1); NSGraphicsContext.restoreGraphicsState()
        o2 = NSRect(x: o.maxX - 350, y: o.minY + 10, width: 340, height: 340); coMic = 170
        NSColor.white.setFill(); NSBezierPath(ovalIn: o2).fill()
        NSColor(calibratedRed: 0.10, green: 0.45, blue: 0.98, alpha: 1).setFill(); NSBezierPath(ovalIn: o2.insetBy(dx: 22, dy: 22)).fill()
    }
    if let m = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: coMic, weight: .bold)) {
        let t = NSImage(size: m.size, flipped: false) { rr in m.draw(in: rr); NSColor.white.set(); rr.fill(using: .sourceAtop); return true }
        t.draw(in: NSRect(x: o2.midX - m.size.width / 2, y: o2.midY - m.size.height / 2, width: m.size.width, height: m.size.height))
    }
    return true
}
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
