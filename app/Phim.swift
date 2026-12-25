// Phím để nói: mô tả phím, tên hiện cho người dùng, luật nhận/cảnh báo/từ chối, 2 bộ nhận phím (lúc đang dùng, lúc đang chọn), số đo bật nhầm.
// Thuần logic, không mở cửa sổ, không gửi phím -> test riêng được (tests/swift/main.swift).
//   Phím bổ trợ bấm riêng (Shift, Option…): 2 lần để nói, 1 lần để dừng. Không nuốt, vì Shift + A, Option + ← … phải chạy như thường.
//   Phím F và tổ hợp (Ctrl + Option + M): 1 lần để nói, 1 lần để dừng. Nuốt phím, để app đang mở không làm gì với phím đó.
import AppKit
import Carbon

struct Phim: Equatable {
    struct BoTro { let trai: Int64, phai: Int64, co: CGEventFlags, ten: String, ngan: String, kyHieu: String }
    static let BO_TRO = [BoTro(trai: 59, phai: 62, co: .maskControl, ten: "Control (Ctrl)", ngan: "Ctrl", kyHieu: "⌃"),
                         BoTro(trai: 58, phai: 61, co: .maskAlternate, ten: "Option (Alt)", ngan: "Option", kyHieu: "⌥"),
                         BoTro(trai: 56, phai: 60, co: .maskShift, ten: "Shift", ngan: "Shift", kyHieu: "⇧"),
                         BoTro(trai: 55, phai: 54, co: .maskCommand, ten: "Command (phím Windows)", ngan: "Command", kyHieu: "⌘"),
                         BoTro(trai: 63, phai: 63, co: .maskSecondaryFn, ten: "Fn (🌐)", ngan: "Fn", kyHieu: "fn ")]
    static let BON: CGEventFlags = [.maskControl, .maskAlternate, .maskShift, .maskCommand]   // giữ kèm được trong tổ hợp
    static let NAM = BON.union(.maskSecondaryFn)
    static let ESC: Int64 = 53, CAPS: Int64 = 57
    /// Phím không gõ ra chữ nên bấm riêng được: F1–F20, Insert, Menu (cạnh Ctrl phải trên bàn phím Windows).
    static let RIENG: Set<Int64> = [122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, 105, 107, 113, 106, 64, 79, 80, 90, 114, 110]
    static let TEN: [Int64: String] = [
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        105: "Print Screen", 107: "Scroll Lock", 113: "Pause", 106: "F16", 64: "F17", 79: "F18", 80: "F19", 90: "F20", 114: "Insert", 110: "Menu",   // F13–F15 trên bàn phím Windows
        0: "A", 11: "B", 8: "C", 2: "D", 14: "E", 3: "F", 5: "G", 4: "H", 34: "I", 38: "J", 40: "K", 37: "L", 46: "M", 45: "N", 31: "O", 35: "P", 12: "Q",
        15: "R", 1: "S", 17: "T", 32: "U", 9: "V", 13: "W", 7: "X", 16: "Y", 6: "Z",
        29: "0", 18: "1", 19: "2", 20: "3", 21: "4", 23: "5", 22: "6", 26: "7", 28: "8", 25: "9", 27: "-", 24: "=", 33: "[", 30: "]", 42: "\\", 41: ";", 39: "'", 43: ",", 47: ".", 44: "/", 50: "`",
        49: "Space", 36: "Enter", 76: "Enter", 48: "Tab", 51: "Xoá lùi", 117: "Delete", 53: "Esc", 57: "Caps Lock", 71: "Num Lock",
        160: "Mission Control", 131: "Launchpad", 176: "Micro (F5)", 177: "Tìm kiếm (F4)", 178: "Không làm phiền (F6)", 144: "Tăng độ sáng", 145: "Giảm độ sáng",
        123: "←", 124: "→", 125: "↓", 126: "↑", 115: "Home", 119: "End", 116: "Page Up", 121: "Page Down",
        82: "Số 0", 83: "Số 1", 84: "Số 2", 85: "Số 3", 86: "Số 4", 87: "Số 5", 88: "Số 6", 89: "Số 7", 91: "Số 8", 92: "Số 9", 65: "Số .", 67: "Số *", 69: "Số +", 75: "Số /", 78: "Số -"]
    /// Phím âm lượng, độ sáng, nhạc (hàng phím F của bàn phím Apple khi không giữ fn): macOS gửi bằng sự kiện loại 14, không phải nhấn phím thường.
    /// Ghi mã = NHAC + mã NX để đi chung đường với phím thường.
    static let NHAC: Int64 = 1000, LOAI_NHAC = CGEventType(rawValue: 14)!
    static let TEN_NHAC: [Int64: String] = [0: "Tăng âm lượng", 1: "Giảm âm lượng", 2: "Tăng độ sáng", 3: "Giảm độ sáng", 7: "Tắt tiếng", 14: "Đẩy đĩa", 16: "Phát nhạc", 17: "Bài kế", 18: "Bài trước",
                                            19: "Tua tới", 20: "Tua lùi", 21: "Tăng sáng phím", 22: "Giảm sáng phím"]
    static func phimNhac(_ ev: CGEvent) -> (ma: Int64, xuong: Bool, lap: Bool)? {
        guard ev.type == LOAI_NHAC, let e = NSEvent(cgEvent: ev), e.subtype.rawValue == 8 else { return nil }   // 8 = phím; loại 14 còn dùng cho chuột, nguồn điện…
        let nx = Int64(e.data1 >> 16 & 0xFFFF), tt = e.data1 >> 8 & 0xFF
        return TEN_NHAC[nx] != nil && (tt == 0xA || tt == 0xB) ? (NHAC + nx, tt == 0xA, e.data1 & 1 != 0) : nil
    }
    /// Bàn phím Apple: bấm F8 / F9 không giữ fn thì ra Phát nhạc / Bài kế -> người chọn F8, F9 vẫn bấm được.
    static let CUNG_PHIM: [Int64: Set<Int64>] = [100: [NHAC + 16], 101: [NHAC + 17, NHAC + 19]]
    func khop(_ m: Int64) -> Bool { m == ma || Phim.CUNG_PHIM[ma]?.contains(m) == true }
    static let macDinh = Phim(ma: 56)
    static let PHU = Phim(ma: 49, boTro: [.maskControl, .maskAlternate])   // ⌃⌥Space: phím phụ cố định của app (main.swift dangKyPhimTat)
    static let GOI_Y = [macDinh, Phim(ma: 58), Phim(ma: 100), Phim(ma: 101)]

    let ma: Int64              // mã phím macOS; phím bổ trợ lấy mã bên trái, vì trái hay phải đều nhận
    let boTro: CGEventFlags    // phím bổ trợ giữ kèm
    init(ma: Int64, boTro: CGEventFlags = []) {
        let d = Phim.BO_TRO.first { $0.trai == ma || $0.phai == ma }
        self.ma = d?.trai ?? ma; self.boTro = d == nil ? boTro.intersection(Phim.BON) : []   // bỏ cờ Fn: macOS tự gắn vào mọi phím F và phím mũi tên
    }
    /// Khác nil = phím bổ trợ bấm riêng (kiểu 2 lần / 1 lần).
    var don: BoTro? { Phim.BO_TRO.first { $0.trai == ma } }
    private var giuKem: [BoTro] { Phim.BO_TRO.filter { boTro.contains($0.co) } }
    private var tenPhim: String { Phim.TEN[ma] ?? Phim.TEN_NHAC[ma - Phim.NHAC] ?? "Phím số \(ma)" }
    /// Từng nút để vẽ: ["Ctrl", "Option", "M"].
    var nut: [String] { don.map { [$0.ngan] } ?? giuKem.map { $0.ngan } + [tenPhim] }
    var ten: String { don?.ten ?? nut.joined(separator: " + ") }
    var tenNgan: String { don?.ngan ?? giuKem.map { $0.kyHieu }.joined() + tenPhim }
    var cachBam: String { don == nil ? "Bấm 1 lần để nói, bấm lần nữa để dừng" : "Bấm 2 lần để nói, 1 lần để dừng" }
    var cachNoi: String { don == nil ? "bấm \(tenNgan)" : "bấm \(tenNgan) 2 lần" }

    enum Muc { case duoc, canhBao, tuChoi }
    /// Phím nào người dùng thích cũng cho chọn; có hệ quả thì cảnh báo để tự quyết. Chỉ từ chối phím chắc chắn không chạy được. cau = nil khi dùng được ngay.
    func xet(heThong: [Phim], haiLan: CGEventFlags) -> (muc: Muc, cau: String?) {
        if let d = don { return haiLan.contains(d.co) ? (.canhBao, "Dùng được, nhưng macOS cũng chạy khi bấm 2 lần.") : (.duoc, nil) }   // phím bổ trợ không nuốt được
        if ma == Phim.CAPS { return (.tuChoi, "Caps Lock không dùng được. Hãy chọn phím khác.") }
        if ma == Phim.ESC { return (.tuChoi, "Esc dùng để huỷ lượt nói. Hãy chọn phím khác.") }
        if self == Phim.PHU { return (.tuChoi, "App đã dùng sẵn phím này. Hãy chọn phím khác.") }   // macOS cũng khai phím này (đổi bộ gõ) nhưng app nhận trước
        if ma >= Phim.NHAC { return (.canhBao, "Dùng được, nhưng phím này thôi việc cũ.") }
        if heThong.contains(self) { return (.canhBao, "Dùng được, nhưng macOS sẽ mất phím tắt này.") }
        if Phim.RIENG.contains(ma) { return (.duoc, nil) }
        if boTro.subtracting(.maskShift).isEmpty { return (.canhBao, "Dùng được, nhưng sẽ không gõ được phím này.") }
        if boTro == .maskCommand || boTro == .maskControl { return (.canhBao, "Dùng được, nhưng các app mất phím tắt này.") }   // ⌘C chép, ⌃C dừng lệnh…
        return (.duoc, nil)
    }

    // ---------- phím macOS trên máy này đang chiếm ----------
    static func tuHeThong(_ ds: [[String: Any]]) -> [Phim] {
        ds.compactMap { d in
            guard d[kHISymbolicHotKeyEnabled as String] as? Bool == true, let ma = d[kHISymbolicHotKeyCode as String] as? Int, ma != 65535,
                  let co = d[kHISymbolicHotKeyModifiers as String] as? Int, ma >= 64 || co & 0x20000 == 0 else { return nil }   // 0x20000 = fn: phím chữ (mã < 64) kèm fn là phím tắt khác, bỏ
            var b: CGEventFlags = []
            for (c, f) in [(cmdKey, CGEventFlags.maskCommand), (shiftKey, .maskShift), (optionKey, .maskAlternate), (controlKey, .maskControl)] where co & c != 0 { b.insert(f) }
            return Phim(ma: Int64(ma), boTro: b)
        }
    }
    /// Kiểu bấm 2 lần phím bổ trợ (đọc chính tả, Siri) không có trong danh sách trên, chỉ nằm trong cấu hình com.apple.symbolichotkeys.
    static func haiLanTu(_ cauHinh: [String: Any]) -> CGEventFlags {
        var r: CGEventFlags = []
        for case let o as [String: Any] in cauHinh.values where (o["enabled"] as? NSNumber)?.boolValue == true {   // ghi bằng số 0/1, không phải true/false
            if let v = o["value"] as? [String: Any], v["type"] as? String == "modifier", let co = (v["parameters"] as? [Any])?.first as? Int { r.formUnion(CGEventFlags(rawValue: UInt64(co))) }
        }
        return r.intersection(NAM)
    }
    /// Đọc lại mỗi lần chọn phím, vì người dùng có thể vừa đổi trong Cài đặt hệ thống.
    static func macOSDangDung() -> (heThong: [Phim], haiLan: CGEventFlags) {
        var ra: Unmanaged<CFArray>?
        let ds = CopySymbolicHotKeys(&ra) == noErr ? ra?.takeRetainedValue() as? [[String: Any]] ?? [] : []
        var hai = haiLanTu(UserDefaults(suiteName: "com.apple.symbolichotkeys")?.dictionary(forKey: "AppleSymbolicHotKeys") ?? [:])
        if UserDefaults(suiteName: "com.apple.HIToolbox")?.object(forKey: "AppleFnUsageType") as? Int != 0 { hai.insert(.maskSecondaryFn) }   // phím 🌐 đang đổi bộ gõ / mở emoji
        return (tuHeThong(ds), hai)
    }
}

/// Nhận phím khi app đang chạy: sự kiện phím -> việc cần làm + có nuốt phím hay không.
struct BoPhim {
    enum Viec { case khong, cham1, cham2, bam, huy }   // chạm phím bổ trợ lần 1 / lần 2 · bấm phím F hoặc tổ hợp · Esc
    var phim: Phim, bat: Bool
    private var bo = BoShift(), dangNuot: Set<Int64> = [], chuotCu: UInt32 = 0
    init(phim: Phim = .macDinh, bat: Bool = true) { self.phim = phim; self.bat = bat }

    /// chuot = tổng số lần bấm chuột từ trước tới giờ; đổi số = vừa bấm chuột xen giữa (⌘-bấm, ⇧-bấm), không phải chạm phím.
    mutating func doiCo(_ ma: Int64, _ co: CGEventFlags, t: Double, chuot: UInt32) -> Viec {
        if chuot != chuotCu { chuotCu = chuot; bo.phimKhac() }
        guard bat, let d = phim.don, ma == d.trai || ma == d.phai else { bo.phimKhac(); return .khong }
        switch bo.shift(xuong: co.contains(d.co), t: t, phimBoTroKhac: !co.intersection(Phim.NAM.subtracting(d.co)).isEmpty) {
        case .khong: return .khong
        case .cham1: return .cham1
        case .cham2: return .cham2
        }
    }
    mutating func xuong(_ ma: Int64, _ co: CGEventFlags, lap: Bool, dangGhi: Bool) -> (Viec, Bool) {
        bo.phimKhac()
        if lap { return (.khong, dangNuot.contains(ma)) }   // giữ phím: các lần lặp đi theo lần nhấn đầu
        dangNuot.remove(ma)
        let viec: Viec = dangGhi && ma == Phim.ESC ? .huy : bat && phim.don == nil && phim.khop(ma) && co.intersection(Phim.BON) == phim.boTro ? .bam : .khong
        if viec != .khong { dangNuot.insert(ma) }
        return (viec, viec != .khong)
    }
    /// Trả true = nuốt lần nhả này (lần nhấn đã bị nuốt).
    mutating func len(_ ma: Int64) -> Bool { dangNuot.remove(ma) != nil }
}

/// Nghe người dùng bấm phím muốn chọn (cửa sổ "Phím để nói").
struct BoChonPhim {
    private var giu: CGEventFlags = [], coPhim = false
    /// Phím bổ trợ bấm riêng chỉ tính khi đã nhả hết mà không bấm kèm phím nào; còn giữ thì có thể đang bấm tổ hợp.
    mutating func doiCo(_ ma: Int64, _ co: CGEventFlags) -> Phim? {
        if ma == Phim.CAPS { return Phim(ma: ma) }
        let nay = co.intersection(Phim.NAM)
        if !nay.isEmpty { if giu.isEmpty { coPhim = false }; giu.formUnion(nay); return nil }
        defer { giu = []; coPhim = false }
        return coPhim ? nil : Phim.BO_TRO.first { $0.co == giu }.map { Phim(ma: $0.trai) }
    }
    mutating func xuong(_ ma: Int64, _ co: CGEventFlags) -> Phim { coPhim = true; giu.formUnion(co.intersection(Phim.BON)); return Phim(ma: ma, boTro: co) }
}

extension Loi {
    // ---------- phím đã chọn (cau-hinh.json "phim") ----------
    static var phimNoi: Phim {
        guard let o = cauHinh()["phim"] as? [String: Any], let ma = o["ma"] as? Int else { return .macDinh }
        let kem = o["bo_tro"] as? [String] ?? []
        let p = Phim(ma: Int64(ma), boTro: Phim.BO_TRO.filter { kem.contains($0.ngan.lowercased()) }.reduce(into: []) { $0.formUnion($1.co) })
        return (0..<256).contains(ma) || Phim.TEN_NHAC[p.ma - Phim.NHAC] != nil ? (p.xet(heThong: [], haiLan: []).muc == .tuChoi ? .macDinh : p) : .macDinh   // tệp hỏng -> Shift
    }
    static func datPhimNoi(_ p: Phim) {
        var c = cauHinh()
        c["phim"] = ["ten": p.ten, "ma": Int(p.ma), "bo_tro": Phim.BO_TRO.filter { p.boTro.contains($0.co) }.map { $0.ngan.lowercased() }] as [String: Any]
        ghiJson(fCauHinh, c)
    }

    // ---------- đo phím: bao nhiêu lần bấm là bật nhầm ----------
    static var fPhim: URL { thuMuc.appendingPathComponent("phim.json") }
    private static func khoaPhim(_ p: Phim) -> String { p.nut.joined(separator: "+").lowercased() }
    /// Ghi kết quả 1 lần bấm phím để nói. Trả true khi nên nhắc đổi phím: ≥6 trong 20 lần gần nhất là bật nhầm,
    /// mỗi phím nhắc tối đa 1 lần / 7 ngày. Tắt nhắc: cau-hinh.json "nhac_phim": false.
    @discardableResult static func demPhim(_ p: Phim, nham: Bool, luc: Date = Date()) -> Bool {
        var so = docJson(fPhim) ?? [:], d = so[khoaPhim(p)] as? [String: Any] ?? [:]
        let gan = Array(((d["gan_day"] as? [Int] ?? []) + [nham ? 1 : 0]).suffix(20)), giay = luc.timeIntervalSince1970
        d["ten"] = p.ten; d["luot"] = (d["luot"] as? Int ?? 0) + 1; d["nham"] = (d["nham"] as? Int ?? 0) + (nham ? 1 : 0); d["gan_day"] = gan; d["t"] = iso()
        let nhac = nham && gan.reduce(0, +) >= 6 && giay - (d["nhac_luc"] as? Double ?? 0) > 7 * 86400 && cauHinh()["nhac_phim"] as? Bool ?? true
        if nhac { d["nhac_luc"] = giay }
        so[khoaPhim(p)] = d; ghiJson(fPhim, so)
        return nhac
    }
    static func soPhim(_ p: Phim) -> (luot: Int, nham: Int) {
        let d = docJson(fPhim)?[khoaPhim(p)] as? [String: Any]
        return (d?["luot"] as? Int ?? 0, d?["nham"] as? Int ?? 0)
    }
}
