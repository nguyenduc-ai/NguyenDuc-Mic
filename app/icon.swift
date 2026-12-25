import AppKit
let out = CommandLine.arguments[1]
let s = CGFloat(1024)
let img = NSImage(size: NSSize(width: s, height: s), flipped: false) { r in
    let o = r.insetBy(dx: 80, dy: 80)
    NSGradient(starting: NSColor(calibratedRed: 0.25, green: 0.62, blue: 1.0, alpha: 1), ending: NSColor(calibratedRed: 0.04, green: 0.26, blue: 0.72, alpha: 1))!
        .draw(in: NSBezierPath(roundedRect: o, xRadius: 200, yRadius: 200), angle: -90)
    if let m = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 480, weight: .bold)) {
        let t = NSImage(size: m.size, flipped: false) { rr in m.draw(in: rr); NSColor.white.set(); rr.fill(using: .sourceAtop); return true }
        t.draw(in: NSRect(x: r.midX - m.size.width / 2, y: r.midY - m.size.height / 2, width: m.size.width, height: m.size.height))
    }
    return true
}
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
