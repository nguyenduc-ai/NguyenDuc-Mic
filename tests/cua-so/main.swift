// Test cửa sổ "Phím để nói" — chạy từ tests/chay-test.sh. Cửa sổ không hiện lên màn hình, sự kiện phím chỉ đưa thẳng vào hàm nhận, không gửi ra máy.
// MIC_ANH=<thư mục> thì lưu ảnh từng trạng thái (2x) để so với ảnh mẫu.
import AppKit
var n = 0, hong = 0
func ok(_ ten: String, _ f: () throws -> Void) { do { try f(); n += 1; print("✓", ten) } catch { hong += 1; print("✗", ten, "—", error.localizedDescription) } }
func kiem(_ c: Bool, _ m: String = "") throws { if !c { throw NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: m]) } }
_ = NSApplication.shared
let CTRL = CGEventFlags.maskControl, OPT = CGEventFlags.maskAlternate, FN = CGEventFlags.maskSecondaryFn
let F8 = Phim(ma: 100), F9 = Phim(ma: 101), OPTION = Phim(ma: 58)

func suKien(_ loai: CGEventType, _ ma: Int64, _ co: CGEventFlags = [], lap: Bool = false) -> CGEvent {
    let e = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(ma), keyDown: loai != .keyUp)!
    e.type = loai; e.flags = co; if lap { e.setIntegerValueField(.keyboardEventAutorepeat, value: 1) }
    return e
}
var daChon: [Phim] = []
func mo(_ nay: Phim = .macDinh) -> ChonPhim {
    let c = ChonPhim(); daChon = []
    c.docMay = { ([Phim(ma: 49, boTro: CTRL)], CTRL) }   // như Mac mini: ⌃Space đổi bộ gõ, Ctrl 2 lần = đọc chính tả
    c.xong = { daChon.append($0) }; c.dung(nay); return c
}
/// Bấm 1 phím như người thật: nhấn từng phím bổ trợ, nhấn + nhả phím, rồi nhả từng phím bổ trợ. Trả về phím có bị nuốt không.
@discardableResult func bam(_ c: ChonPhim, _ ma: Int64, _ co: CGEventFlags = []) -> Bool {
    let kem = Phim.BO_TRO.filter { co.intersection(Phim.BON).contains($0.co) }; var giu: CGEventFlags = []
    for b in kem { giu.formUnion(b.co); _ = c.nhan(.flagsChanged, suKien(.flagsChanged, b.trai, giu)) }
    let r = c.nhan(.keyDown, suKien(.keyDown, ma, co)); _ = c.nhan(.keyUp, suKien(.keyUp, ma, co))
    for b in kem { giu.subtract(b.co); _ = c.nhan(.flagsChanged, suKien(.flagsChanged, b.trai, giu)) }
    return r
}
func cham(_ c: ChonPhim, _ ma: Int64, _ co: CGEventFlags) { _ = c.nhan(.flagsChanged, suKien(.flagsChanged, ma, co)); _ = c.nhan(.flagsChanged, suKien(.flagsChanged, ma)) }
func dangSang(_ c: ChonPhim) -> [String] { c.nutNhanh.filter { $0.state == .on }.map { $0.title } }
func chup(_ c: ChonPhim, _ ten: String) {
    guard let d = ProcessInfo.processInfo.environment["MIC_ANH"], let v = c.w.contentView else { return }
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(v.bounds.width) * 2, pixelsHigh: Int(v.bounds.height) * 2, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    r.size = v.bounds.size; v.cacheDisplay(in: v.bounds, to: r)
    try? r.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: d + "/" + ten + ".png"))
}

ok("mở ra thấy phím đang dùng") {
    let c = mo(F8); try kiem(c.chon == F8 && dangSang(c) == ["F8"] && c.nutDung.isEnabled, "\(c.chon.ten) \(dangSang(c))"); chup(c, "f8")
    let d = mo(Phim(ma: 46, boTro: [CTRL, OPT])); try kiem(d.chon.ten == "Ctrl + Option + M" && dangSang(d).isEmpty); chup(d, "ctrl-option-m")
}
ok("bấm F9 trên bàn phím rồi bấm Dùng phím này -> trả đúng F9") {
    let c = mo(); try kiem(bam(c, 101, FN)); try kiem(c.chon == F9 && dangSang(c) == ["F9"]); try kiem(daChon.isEmpty)
    c.nutDung.performClick(nil); try kiem(daChon == [F9], "\(daChon)")
}
ok("bấm Option rồi nhả -> chọn Option; bấm nút nhanh Shift -> về Shift") {
    let c = mo(F8); cham(c, 61, OPT); try kiem(c.chon == OPTION && dangSang(c) == ["Option (Alt)"]); chup(c, "option")
    c.nutNhanh[0].performClick(nil); try kiem(c.chon == .macDinh && dangSang(c) == ["Shift"]); try kiem(daChon.isEmpty)
}
ok("phím bất kỳ (chữ A, Ctrl + Space, Ctrl đứng riêng): cảnh báo vàng nhưng vẫn dùng được") {
    let c = mo(); bam(c, 49, CTRL); try kiem(c.khung.muc == .canhBao && c.nutDung.isEnabled); cham(c, 59, CTRL); try kiem(c.khung.muc == .canhBao && c.nutDung.isEnabled)
    bam(c, 0); try kiem(c.khung.muc == .canhBao && c.chon == Phim(ma: 0)); chup(c, "canh-bao"); c.nutDung.performClick(nil); try kiem(daChon == [Phim(ma: 0)], "\(daChon)")
}
ok("phím không thể dùng: báo đỏ, khoá nút, bấm phím khác thì dùng lại được") {
    let c = mo(); bam(c, 49, [CTRL, OPT]); try kiem(c.khung.muc == .tuChoi && !c.nutDung.isEnabled && dangSang(c).isEmpty); chup(c, "bi-tu-choi")
    c.nutDung.performClick(nil); try kiem(daChon.isEmpty)
    bam(c, 100, FN); try kiem(c.khung.muc == .duoc && c.nutDung.isEnabled && c.chon == F8)
}
ok("phím âm lượng / phát nhạc: nhận được và nuốt, sự kiện hệ thống khác thì để yên") {
    func nx(_ kieu: Int16) -> CGEvent { NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: kieu, data1: 16 << 16 | 0xA << 8, data2: -1)!.cgEvent! }
    let c = mo(); try kiem(!c.nhan(Phim.LOAI_NHAC, nx(7)) && c.chon == .macDinh); try kiem(c.nhan(Phim.LOAI_NHAC, nx(8)) && c.chon == Phim(ma: Phim.NHAC + 16)); chup(c, "phat-nhac")
}
ok("đang chọn thì nuốt mọi phím, trừ Esc và Enter để dành cho nút Huỷ và Dùng phím này") {
    let c = mo(F8)
    try kiem(!bam(c, 53) && !bam(c, 36) && c.chon == F8); try kiem(bam(c, 12, .maskCommand))   // ⌘Q không được thoát app
    try kiem(c.nutHuy.keyEquivalent == "\u{1b}" && c.nutDung.keyEquivalent == "\r")
    try kiem(c.nhan(.keyDown, suKien(.keyDown, 101, FN, lap: true)) && c.chon.ma == 12)        // giữ phím: lần lặp không đổi lựa chọn
}
ok("Huỷ: đóng lại, không đổi phím") {
    let c = mo(); bam(c, 100, FN); c.nutHuy.performClick(nil); try kiem(daChon.isEmpty)
}
ok("mọi câu lý do đều nằm gọn trong khung với chữ từ 16pt") {
    let c = mo()
    for p in [Phim(ma: 0), Phim(ma: 8, boTro: .maskCommand), Phim(ma: 49, boTro: CTRL), Phim(ma: 59), Phim(ma: 57), Phim(ma: 53, boTro: CTRL), Phim(ma: 49, boTro: [CTRL, OPT]), F8, OPTION] {
        if p.don != nil { cham(c, p.ma, p.don!.co) } else if p.ma == Phim.CAPS { _ = c.nhan(.flagsChanged, suKien(.flagsChanged, 57, .maskAlphaShift)) } else { bam(c, p.ma, p.boTro) }
        try kiem(c.chon == p, "\(c.chon.ten) khác \(p.ten)"); try kiem(c.khung.coChu >= 16, "\(c.khung.cau): \(c.khung.coChu)")
    }
    bam(c, 121, [CTRL, OPT, .maskShift, .maskCommand]); chup(c, "to-hop-dai")
}
print(hong == 0 ? "XANH \(n) phép (cửa sổ chọn phím)" : "ĐỎ: \(hong) phép hỏng, \(n) phép đạt"); exit(hong == 0 ? 0 : 1)
