// Cửa sổ "Phím để nói": bấm thẳng phím muốn dùng trên bàn phím, hoặc bấm nút chọn nhanh. Bố cục theo ảnh mẫu vẽ 24/12/2026 (520×509 điểm).
// Phím do App chuyển tới từ bộ nghe phím (hàm nhan), nên thấy được cả phím macOS đang chiếm mà không làm macOS chạy theo phím đó.
import AppKit

private enum Mau {
    static func m(_ h: Int) -> NSColor { NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1) }
    static let chu = m(0x0B1220), phu = m(0x4B5563), vien = m(0x9CA3AF), mo = m(0xA7AFBD)
    static let xanh = m(0x0A6CFF), nenXanh = m(0xDBEBFE), vienXanh = m(0x0F62E6), chuXanh = m(0x0B2A8A)
    static let nenDo = m(0xFEE2E4), vienDo = m(0xD92027), chuDo = m(0xB80D12)
    static let nenVang = m(0xFEF3C7), vienVang = m(0xD97706), chuVang = m(0x92400E)
}
private func chuVe(_ s: String, _ co: CGFloat, _ dam: NSFont.Weight, _ mau: NSColor) -> NSAttributedString {
    NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: co, weight: dam), .foregroundColor: mau])
}
private func veGiua(_ s: NSAttributedString, _ x: CGFloat, _ y: CGFloat) { let z = s.size(); s.draw(at: NSPoint(x: x - z.width / 2, y: y - z.height / 2)) }

/// Nút to bo góc: viền xám (nút phụ, nút nhanh) hoặc nền xanh (nút chính, nút nhanh đang chọn).
final class NutTo: NSButton {
    private let chinh: Bool, viec: () -> Void
    init(_ ten: String, _ o: NSRect, chinh: Bool = false, _ viec: @escaping () -> Void) {
        self.chinh = chinh; self.viec = viec
        super.init(frame: o)
        title = ten; isBordered = false; setButtonType(.momentaryChange); target = self; action = #selector(bam)
    }
    required init?(coder: NSCoder) { nil }
    @objc private func bam() { viec() }
    override func draw(_ r: NSRect) {
        let dac = chinh || state == .on, o = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 10, yRadius: 10)
        let nen = !dac ? NSColor.white : isEnabled ? Mau.xanh : Mau.mo
        (isHighlighted ? nen.blended(withFraction: 0.12, of: .black) ?? nen : nen).setFill(); o.fill()
        if !dac { Mau.vien.setStroke(); o.lineWidth = 1.2; o.stroke() }
        veGiua(chuVe(title, 19, chinh ? .bold : .medium, dac ? .white : Mau.chu), bounds.midX, bounds.midY)
    }
}

/// Khung lớn: hình các phím + 1 câu bên dưới (xanh = cách bấm, vàng = dùng được nhưng có hệ quả, đỏ = không dùng được).
final class KhungPhim: NSView {
    private(set) var nut: [String] = [], cau = "", muc = Phim.Muc.duoc, coChu: CGFloat = 22
    override var isFlipped: Bool { true }
    func dat(_ nut: [String], _ cau: String, _ muc: Phim.Muc) {
        self.nut = nut; self.cau = cau; self.muc = muc
        coChu = min(22, 22 * (bounds.width - 32) / chuVe(cau, 22, .bold, .black).size().width)   // câu dài thì chữ nhỏ lại vừa đủ 1 dòng
        setAccessibilityElement(true); setAccessibilityRole(.staticText); setAccessibilityLabel(nut.joined(separator: " + ") + ". " + cau)
        needsDisplay = true
    }
    override func draw(_ r: NSRect) {
        let o = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 13, yRadius: 13)
        let (nen, vien, mauChu) = muc == .duoc ? (Mau.nenXanh, Mau.vienXanh, Mau.chuXanh) : muc == .canhBao ? (Mau.nenVang, Mau.vienVang, Mau.chuVang) : (Mau.nenDo, Mau.vienDo, Mau.chuDo)
        nen.setFill(); o.fill(); vien.setStroke(); o.lineWidth = 2; o.stroke()
        let mot = nut.count == 1, co: CGFloat = mot ? 48 : 38, cong: CGFloat = 62
        let rong = nut.map { max(mot ? 137 : 86, chuVe($0, co, .bold, .black).size().width + 68) }
        let tong = rong.reduce(0, +) + cong * CGFloat(max(0, nut.count - 1)), k = min(1, (bounds.width - 40) / max(1, tong)), cao = (mot ? 98 : 86) * k
        var x = bounds.midX - tong * k / 2; let y: CGFloat = 77
        for (i, s) in nut.enumerated() {
            if i > 0 { veGiua(chuVe("+", 40 * k, .medium, Mau.chu), x + cong * k / 2, y - 6 * k); x += cong * k }
            vePhim(NSRect(x: x, y: y - cao / 2, width: rong[i] * k, height: cao), chuVe(s, co * k, .bold, Mau.chu), k)
            x += rong[i] * k
        }
        veGiua(chuVe(cau, coChu, .bold, mauChu), bounds.midX, 160)
    }
    private func vePhim(_ o: NSRect, _ chu: NSAttributedString, _ k: CGFloat) {
        let bo = 17 * k, day = 6 * k
        NSGraphicsContext.saveGraphicsState()
        let bong = NSShadow(); bong.shadowColor = NSColor.black.withAlphaComponent(0.28); bong.shadowBlurRadius = 7 * k; bong.shadowOffset = NSSize(width: 0, height: -3 * k); bong.set()
        Mau.m(0xCBD0D8).setFill(); NSBezierPath(roundedRect: o, xRadius: bo, yRadius: bo).fill()   // chân phím
        NSGraphicsContext.restoreGraphicsState()
        let mat = NSRect(x: o.minX, y: o.minY, width: o.width, height: o.height - day), p = NSBezierPath(roundedRect: mat.insetBy(dx: 0.5, dy: 0.5), xRadius: bo, yRadius: bo)
        NSGradient(starting: .white, ending: Mau.m(0xF1F3F6))!.draw(in: p, angle: 90)
        Mau.m(0xB6BCC6).setStroke(); p.lineWidth = 1; p.stroke()
        veGiua(chu, mat.midX, mat.midY)
    }
}

private final class Nen: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ r: NSRect) { NSColor.white.setFill(); r.fill() }
}

final class ChonPhim: NSObject, NSWindowDelegate {
    var docMay = Phim.macOSDangDung          // phím macOS đang chiếm trên máy này
    var xong: (Phim) -> Void = { _ in }      // người dùng bấm "Dùng phím này"
    private(set) var w: NSWindow!, chon = Phim.macDinh
    let khung = KhungPhim(frame: NSRect(x: 15, y: 124, width: 490, height: 194))
    private(set) var nutDung: NutTo!, nutHuy: NutTo!, nutNhanh: [NutTo] = []
    private var bo = BoChonPhim(), may: (heThong: [Phim], haiLan: CGEventFlags) = ([], []), appTruoc: NSRunningApplication?
    /// Đang được gõ vào -> App chuyển mọi phím về nhan() thay vì xử lý như thường.
    var dangNghe: Bool { w?.isKeyWindow == true }

    func hien(_ nay: Phim) {
        dung(nay); if !w.isVisible { w.center() }
        if let a = NSWorkspace.shared.frontmostApplication, a.processIdentifier != getpid() { appTruoc = a }
        NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
    }
    func dung(_ nay: Phim) {
        if w == nil { dungCuaSo() }
        bo = BoChonPhim(); may = docMay(); xem(nay)
    }
    private func dungCuaSo() {
        w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 509), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Phím để nói"; w.isReleasedWhenClosed = false; w.delegate = self; w.appearance = NSAppearance(named: .aqua)
        let v = Nen(frame: NSRect(x: 0, y: 0, width: 520, height: 509)); w.contentView = v
        func nhan(_ s: String, _ y: CGFloat, _ cao: CGFloat, _ co: CGFloat, _ dam: NSFont.Weight, _ mau: NSColor, giua: Bool = true) {
            let t = NSTextField(labelWithString: s); t.font = .systemFont(ofSize: co, weight: dam); t.textColor = mau; t.alignment = giua ? .center : .left
            t.frame = NSRect(x: 16, y: y, width: 488, height: cao); v.addSubview(t)
        }
        nhan("Bấm phím bạn muốn dùng", 25, 44, 34, .bold, Mau.chu)
        nhan("Phím nào cũng được, bấm thẳng trên bàn phím", 74, 28, 20, .regular, Mau.phu)
        v.addSubview(khung)
        nhan("Chọn nhanh", 337, 28, 20, .semibold, Mau.chu, giua: false)
        for (p, (x, rong)) in zip(Phim.GOI_Y, [(16, 114), (141, 126), (278, 110), (399, 106)]) {
            nutNhanh.append(NutTo(p.ten, NSRect(x: x, y: 376, width: rong, height: 44)) { [weak self] in self?.xem(p) })
        }
        nutHuy = NutTo("Huỷ", NSRect(x: 236, y: 450, width: 86, height: 41)) { [weak self] in self?.w.close() }
        nutDung = NutTo("Dùng phím này", NSRect(x: 333, y: 450, width: 172, height: 41), chinh: true) { [weak self] in
            guard let s = self else { return }
            s.w.close(); s.xong(s.chon)
        }
        nutHuy.keyEquivalent = "\u{1b}"; nutDung.keyEquivalent = "\r"
        (nutNhanh + [nutHuy, nutDung]).forEach { v.addSubview($0) }
    }
    private func xem(_ p: Phim) {
        chon = p; let (muc, cau) = p.xet(heThong: may.heThong, haiLan: may.haiLan)
        khung.dat(p.don.map { [$0.ten] } ?? p.nut, cau ?? p.cachBam, muc)   // phím đứng riêng ghi đủ "Option (Alt)": bàn phím Windows in chữ Alt
        nutDung.isEnabled = muc != .tuChoi
        for (nut, q) in zip(nutNhanh, Phim.GOI_Y) { nut.state = muc != .tuChoi && q == p ? .on : .off }
    }
    /// Nhận 1 sự kiện phím. Trả true = nuốt; Esc và Enter để đi tiếp vì là phím tắt của nút Huỷ và Dùng phím này.
    func nhan(_ loai: CGEventType, _ ev: CGEvent) -> Bool {
        if loai == Phim.LOAI_NHAC {
            guard let n = Phim.phimNhac(ev) else { return false }
            if n.xuong && !n.lap { xem(bo.xuong(n.ma, ev.flags)) }; return true
        }
        let ma = ev.getIntegerValueField(.keyboardEventKeycode)
        if loai == .flagsChanged { if let p = bo.doiCo(ma, ev.flags) { xem(p) }; return true }
        if [Phim.ESC, 36].contains(ma) && ev.flags.intersection(Phim.BON).isEmpty { return false }
        if loai == .keyDown && ev.getIntegerValueField(.keyboardEventAutorepeat) == 0 { xem(bo.xuong(ma, ev.flags)) }
        return true
    }
    func windowDidBecomeKey(_ n: Notification) { bo = BoChonPhim(); may = docMay(); xem(chon) }   // có thể vừa đổi phím trong Cài đặt hệ thống
    func windowWillClose(_ n: Notification) { appTruoc?.activate(); appTruoc = nil }              // trả con trỏ về app đang gõ để thử phím được ngay
}
