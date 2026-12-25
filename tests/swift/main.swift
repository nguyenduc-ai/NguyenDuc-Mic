// Test lõi Nguyễn Đức Mic — chạy: bash tests/chay-test.sh (không gọi mạng thật, không báo thật)
import AppKit
import Carbon
var n = 0, hong = 0
func ok(_ ten: String, _ f: () throws -> Void) { do { try f(); n += 1; print("✓", ten) } catch { hong += 1; print("✗", ten, "—", error.localizedDescription) } }
func kiem(_ c: Bool, _ m: String = "") throws { if !c { throw NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: m]) } }
var baoDaGui: [String] = []
Loi.baoFn = { baoDaGui.append($0) }
let env = ProcessInfo.processInfo.environment
let wav = URL(fileURLWithPath: env["MIC_DU_LIEU"]! + "/a.wav")
try! Data(count: 44 + 32000).write(to: wav)
Loi.datBoChamCuoi(false)   // các phép cũ kiểm chữ nguyên bản; phép "bỏ dấu chấm cuối" ở dưới kiểm khi bật

ok("tách bài sai → đúng / thành / sai dạng / chỉ đổi hoa thường") {
    try kiem(Loi.tachBai("Kiều My → Tiểu Mỹ")! == ("Kiều My", "Tiểu Mỹ"))
    try kiem(Loi.tachBai("shin su thành Shin Su")! == ("shin su", "Shin Su"))
    try kiem(Loi.tachBai("nói chậm thôi") == nil); try kiem(Loi.tachBai("a → a") == nil)
}
ok("dạy + gộp trùng + sao lưu") {
    try Loi.day("Kiều My → Tiểu Mỹ"); try Loi.day("shin su -> Shin Su"); let (_, gop) = try Loi.day("kiều my => Tiểu Mỹ")
    try kiem(gop); try kiem(Loi.docSo().count == 2); try kiem(FileManager.default.fileExists(atPath: Loi.fSo.path + ".bak"))
}
ok("áp bài: không phân biệt hoa thường, không đổi giữa chữ") {
    let (t, thay) = Loi.apBai("kiều my à, Kiều Myx, shin su", Loi.docSo())
    try kiem(t == "Tiểu Mỹ à, Kiều Myx, Shin Su", t); try kiem(Set(thay) == [1, 2])
}
ok("đường nhanh: đúng chữ + áp bài + đếm + nhật ký") {
    let l = Loi.chep(wav, app: "Zalo")
    try kiem(l["duong"] as? String == "nhanh", "\(l)"); try kiem(l["text"] as? String == "Tiểu Mỹ ơi, gọi Shin Su.", "\(l)")
    try kiem(Loi.docSo().first!.dem == 1); try kiem(Loi.trangThai()["tong_luot"] as? Int == 1)
}
ok("tắt bài thì không áp") {
    try Loi.doiBai("tat", 2); try kiem(Loi.chep(wav)["text"] as? String == "Tiểu Mỹ ơi, gọi shin su.")
}
ok("cổng 401 -> dự phòng whisper; 2 lượt hỏng liền -> báo 1 lần") {
    setenv("MIC_TRANSCRIBE_URL", env["MIC_URL_LOI"]!, 1)
    let l = Loi.chep(wav); try kiem(l["duong"] as? String == "whisper", "\(l)"); try kiem((l["loi_nhanh"] as? String ?? "").contains("401"))
    try kiem(baoDaGui.isEmpty); _ = Loi.chep(wav); try kiem(baoDaGui.count == 1, "\(baoDaGui)"); _ = Loi.chep(wav); try kiem(baoDaGui.count == 1)
}
ok("chưa đăng nhập + không whisper -> lượt hỏng, có ghi lỗi") {
    setenv("MIC_CODEX_AUTH", "/khong/co", 1); setenv("MIC_WHISPER_BIN", "/khong/co", 1)
    let l = Loi.chep(wav); try kiem(l["ok"] as? Bool == false); try kiem((l["loi"] as? String ?? "").contains("Chưa đăng nhập"))
}
ok("Shift: 2 lần nhanh = cham2, 1 lần = cham1") {
    var b = BoShift()
    try kiem(b.shift(xuong: true, t: 0) == .khong); try kiem(b.shift(xuong: false, t: 0.1) == .cham1)
    _ = b.shift(xuong: true, t: 0.25); try kiem(b.shift(xuong: false, t: 0.33) == .cham2)
    _ = b.shift(xuong: true, t: 0.5); try kiem(b.shift(xuong: false, t: 0.55) == .cham1)   // lần thứ 3 bắt đầu cặp mới
}
ok("Shift: gõ chữ hoa / giữ lâu / cách xa / kèm ⌘ không tính") {
    var b = BoShift()
    _ = b.shift(xuong: true, t: 0); b.phimKhac(); try kiem(b.shift(xuong: false, t: 0.1) == .khong)       // Shift+A
    _ = b.shift(xuong: true, t: 1); try kiem(b.shift(xuong: false, t: 1.6) == .khong)                    // giữ 0,6s
    _ = b.shift(xuong: true, t: 2); _ = b.shift(xuong: false, t: 2.1); _ = b.shift(xuong: true, t: 2.8)
    try kiem(b.shift(xuong: false, t: 2.9) == .cham1)                                                    // cách 0,8s
    _ = b.shift(xuong: true, t: 3.0); b.phimKhac(); _ = b.shift(xuong: false, t: 3.05)
    _ = b.shift(xuong: true, t: 3.1); try kiem(b.shift(xuong: false, t: 3.15) == .cham1)                 // có gõ ở giữa
    _ = b.shift(xuong: true, t: 4, phimBoTroKhac: true); try kiem(b.shift(xuong: false, t: 4.1) == .khong) // ⌘⇧
}

// ---------- micro Claude (máy chủ WebSocket giả trong chay-test.sh) ----------
func wavMacOS(_ giay: Double) -> Data {   // WAV kiểu AVAudioRecorder: có khối đệm FLLR trước "data"
    var d = Data("RIFF".utf8); d.append(contentsOf: [0, 0, 0, 0]); d.append(Data("WAVE".utf8))
    func khoi(_ ten: String, _ n: Int, _ noi: Data) { d.append(Data(ten.utf8)); var x = UInt32(n).littleEndian; d.append(Data(bytes: &x, count: 4)); d.append(noi) }
    khoi("fmt ", 16, Data(count: 16)); khoi("FLLR", 4000, Data(count: 4000)); let am = Int(giay * 32000); khoi("data", am, Data(repeating: 7, count: am))
    return d
}
let wavMac = URL(fileURLWithPath: env["MIC_DU_LIEU"]! + "/mac.wav"); try! wavMacOS(1.5).write(to: wavMac)
ok("đọc PCM đúng khối data (WAV macOS có khối FLLR)") {
    let p = Loi.pcm(try Data(contentsOf: wavMac)); try kiem(p.count == 48000 && p.allSatisfy { $0 == 7 }, "\(p.count)")
    try kiem(Loi.pcm(Data([1, 2, 3])) == Data([1, 2, 3]))
}
ok("token Claude: biến môi trường › tệp claude-token › tệp env cấu hình") {
    unsetenv("MIC_CLAUDE_TOKEN"); unsetenv("CLAUDE_CODE_OAUTH_TOKEN")
    try kiem(Loi.claudeToken() == nil)
    let f = env["MIC_DU_LIEU"]! + "/x.env"; try "A=1\nCLAUDE_CODE_OAUTH_TOKEN=\"tk-env\"\n".write(toFile: f, atomically: true, encoding: .utf8)
    Loi.ghiJson(Loi.fCauHinh, ["claude_env_file": f, "bo_cham_cuoi": false]); try kiem(Loi.claudeToken() == "tk-env")
    Loi.luuClaudeToken(" tk-tep \n"); try kiem(Loi.claudeToken() == "tk-tep")
    try kiem(((try FileManager.default.attributesOfItem(atPath: Loi.fClaudeToken.path))[.posixPermissions] as? Int) == 0o600)
    setenv("MIC_CLAUDE_TOKEN", "ctk", 1); try kiem(Loi.claudeToken() == "ctk")
    try? FileManager.default.removeItem(at: Loi.fClaudeToken)
}
ok("token Claude dính xuống dòng/dấu cách ở GIỮA (copy từ Terminal) -> tự dọn, cả tệp đã lưu từ trước") {
    unsetenv("MIC_CLAUDE_TOKEN")
    Loi.luuClaudeToken(" sk-ant-oat01-ab\n cd\u{00A0}e\u{200B}f\r\n")
    try kiem(try String(contentsOf: Loi.fClaudeToken, encoding: .utf8) == "sk-ant-oat01-abcdef")
    try "sk-ant-oat01-ab\n cd".write(to: Loi.fClaudeToken, atomically: true, encoding: .utf8); try kiem(Loi.claudeToken() == "sk-ant-oat01-abcd", Loi.claudeToken() ?? "nil")
    try " \n ".write(to: Loi.fClaudeToken, atomically: true, encoding: .utf8); try kiem(Loi.claudeToken() == "tk-env", "tệp rỗng thì dùng nguồn kế tiếp")
    try? FileManager.default.removeItem(at: Loi.fClaudeToken); setenv("MIC_CLAUDE_TOKEN", "ctk", 1)
}
ok("lưu token Claude: thử kết nối trước, đúng mới lưu; sai, rỗng hoặc mất mạng thì giữ token cũ và nói lý do") {
    func tep() -> String? { try? String(contentsOf: Loi.fClaudeToken, encoding: .utf8) }
    try kiem(Loi.thuVaLuuClaudeToken(" c\ntk ") == nil); try kiem(tep() == "ctk", tep() ?? "nil")
    let sai = Loi.thuVaLuuClaudeToken("token-sai"); try kiem((sai ?? "").contains("401"), sai ?? "nil"); try kiem(tep() == "ctk")
    try kiem(Loi.thuVaLuuClaudeToken(" \n") != nil && tep() == "ctk")
    setenv("MIC_CLAUDE_URL", "ws://127.0.0.1:1/ws-ok", 1); let mat = Loi.thuVaLuuClaudeToken("ctk2"); setenv("MIC_CLAUDE_URL", env["MIC_CLAUDE_URL"]!, 1)
    try kiem(mat != nil && !mat!.contains("401") && tep() == "ctk", mat ?? "nil")
    try? FileManager.default.removeItem(at: Loi.fClaudeToken)
}
ok("nhãn sau lượt nói: bộ máy đã chọn hỏng thì nói rõ lý do và bộ máy chép thay") {
    let d = Loi.nhanLuot(["may_chon": "claude", "duong": "claude", "ms": 1400]); try kiem(d.chu == "1,4s · Claude" && !d.thay, d.chu)
    for (loi, y) in [("Cổng chép lời Claude trả HTTP 401", "token sai/hết hạn"), ("Cổng chép lời Claude trả HTTP 429", "hết lượt"), ("Cổng chép lời Claude trả HTTP 503", "HTTP 503"),
                     ("Chưa có token Claude", "chưa có token"), ("Micro Claude mất kết nối: x", "mất kết nối"), ("Micro Claude không trả chữ sau 12s", "quá lâu"), ("Micro Claude: The Internet connection appears to be offline.", "mất kết nối"), ("Micro Claude báo lỗi: x", "máy chủ báo lỗi"), ("lạ", "lỗi lạ")] {
        let k = Loi.nhanLuot(["may_chon": "claude", "duong": "nhanh", "ms": 1400, "loi_claude": loi]); try kiem(k.chu == "Claude lỗi: \(y) → ChatGPT" && k.thay, k.chu)
    }
    let g = Loi.nhanLuot(["may_chon": "chatgpt", "duong": "claude", "ms": 900, "loi_nhanh": "Cổng chép lời ChatGPT trả HTTP 401"]); try kiem(g.chu == "ChatGPT lỗi: phiên hết hạn → Claude" && g.thay, g.chu)
    let m = Loi.nhanLuot(["may_chon": "chatgpt", "duong": "claude", "ms": 900, "loi_nhanh": "The Internet connection appears to be offline."]); try kiem(m.chu == "ChatGPT lỗi: mất kết nối → Claude", m.chu)
    let w = Loi.nhanLuot(["may_chon": "claude", "duong": "whisper", "ms": 900, "loi_claude": "Chưa có token Claude"]); try kiem(w.chu.hasSuffix("→ whisper") && w.thay, w.chu)
}
ok("chọn bộ máy: lưu ở cau-hinh.json, mặc định Claude") {
    unsetenv("MIC_BO_MAY"); Loi.ghiJson(Loi.fCauHinh, [:]); try kiem(Loi.mayChon == .claude && Loi.boChamCuoi)   // mặc định: Claude, bỏ chấm cuối
    Loi.datBoChamCuoi(false)
    Loi.datMay(.chatgpt); try kiem(Loi.mayChon == .chatgpt); Loi.datMay(.claude); try kiem(Loi.mayChon == .claude)
}
ok("micro Claude: ghép 2 câu, áp bài, ghi nhật ký đường claude") {
    let l = Loi.chep(wavMac, app: "Zalo")
    try kiem(l["duong"] as? String == "claude", "\(l)"); try kiem(l["text"] as? String == "Tiểu Mỹ ơi, gọi shin su.", "\(l)")
    try kiem(l["may_chon"] as? String == "claude"); try kiem(l["loi_claude"] == nil)
}
ok("micro Claude: kết nối mở sẵn lúc bắt đầu nói vẫn chép đúng") {
    guard let kn = Loi.ClaudeKetNoi() else { throw NSError(domain: "test", code: 1) }
    Thread.sleep(forTimeInterval: 0.3)
    let l = Loi.chep(wavMac, ketNoi: kn); try kiem(l["duong"] as? String == "claude" && l["ok"] as? Bool == true, "\(l)")
}
ok("micro Claude: im lặng/quá ngắn -> 'Không nghe rõ', không bịa chữ") {
    let f = URL(fileURLWithPath: env["MIC_DU_LIEU"]! + "/ngan.wav"); try wavMacOS(0.5).write(to: f)
    let l = Loi.chep(f); try kiem(l["ok"] as? Bool == false && l["loi"] as? String == "Không nghe rõ", "\(l)")
}
ok("Claude HTTP 401 -> tự dùng ChatGPT; 2 lượt liền -> báo đúng micro Claude 1 lần") {
    setenv("MIC_CLAUDE_URL", env["MIC_URL_WS_LOI"]!, 1); setenv("MIC_TRANSCRIBE_URL", env["MIC_TRANSCRIBE_URL"]!, 1)
    let auth = env["MIC_DU_LIEU"]! + "/auth.json"; setenv("MIC_CODEX_AUTH", auth, 1)
    let truoc = baoDaGui.count
    let l = Loi.chep(wavMac); try kiem(l["duong"] as? String == "nhanh", "\(l)"); try kiem((l["loi_claude"] as? String ?? "").contains("401"), "\(l)")
    try kiem(baoDaGui.count == truoc); _ = Loi.chep(wavMac)
    try kiem(baoDaGui.count == truoc + 1 && baoDaGui.last!.contains("micro Claude"), "\(baoDaGui)")
    setenv("MIC_CLAUDE_URL", env["MIC_CLAUDE_URL"]!, 1)
}
ok("chọn ChatGPT: ChatGPT hỏng -> tự dùng Claude") {
    Loi.datMay(.chatgpt); setenv("MIC_TRANSCRIBE_URL", env["MIC_URL_LOI"]!, 1)
    let l = Loi.chep(wavMac); try kiem(l["duong"] as? String == "claude" && l["may_chon"] as? String == "chatgpt", "\(l)")
    try kiem((l["loi_nhanh"] as? String ?? "").contains("401")); Loi.datMay(.claude)
}
ok("trạng thái vòng: số lượt / TB / hỏng của từng bộ máy") {
    let t = Loi.trangThai(), m = t["may"] as? [String: [String: Int]] ?? [:]
    try kiem((m["claude"]?["luot"] ?? 0) >= 3 && (m["claude"]?["hong"] ?? 0) >= 2, "\(m)")
    try kiem((m["chatgpt"]?["luot"] ?? 0) >= 2 && t["may_chon"] as? String == "claude", "\(t)")
}
ok("bỏ dấu chấm cuối: mặc định bật, giữ ?/! và chấm giữa câu, tắt được") {
    try kiem(Loi.boCham("Cảm ơn em. ") == "Cảm ơn em"); try kiem(Loi.boCham("A. B...") == "A. B")
    try kiem(Loi.boCham("Được chưa?") == "Được chưa?"); try kiem(Loi.boCham("Ồ!") == "Ồ!"); try kiem(Loi.boCham("3.5") == "3.5")
    setenv("MIC_TRANSCRIBE_URL", env["MIC_TRANSCRIBE_URL"]!, 1); Loi.datMay(.chatgpt); Loi.datBoChamCuoi(true)
    let l = Loi.chep(wavMac); try kiem(l["text"] as? String == "Tiểu Mỹ ơi, gọi shin su" && l["bo_cham"] as? Bool == true, "\(l)")
    try kiem((l["goc"] as? String ?? "").hasSuffix("."))   // nhật ký vẫn giữ chữ gốc để đo
    Loi.datBoChamCuoi(false); try kiem(Loi.chep(wavMac)["text"] as? String == "Tiểu Mỹ ơi, gọi shin su."); Loi.datBoChamCuoi(true); Loi.datMay(.claude)
}

// ---------- phím để nói (chọn ở menu icon) ----------
let CTRL = CGEventFlags.maskControl, OPT = CGEventFlags.maskAlternate, CMD = CGEventFlags.maskCommand, SHIFT = CGEventFlags.maskShift, FN = CGEventFlags.maskSecondaryFn
let F8 = Phim(ma: 100), OPTION = Phim(ma: 58), CTRL_OPT_M = Phim(ma: 46, boTro: [CTRL, OPT])
ok("phím: trái/phải là một, bỏ cờ Fn mà macOS tự gắn vào phím F") {
    try kiem(Phim(ma: 60) == Phim.macDinh && Phim(ma: 61) == OPTION); try kiem(Phim(ma: 100, boTro: FN) == F8)
    try kiem(Phim.macDinh != OPTION && F8 != Phim(ma: 100, boTro: CTRL))
}
ok("phím: tên hiện ra đúng phím trên bàn phím") {
    for (p, ten, ngan) in [(Phim(ma: 60), "Shift", "Shift"), (Phim(ma: 61), "Option (Alt)", "Option"), (F8, "F8", "F8"), (Phim(ma: 101), "F9", "F9"),
                           (CTRL_OPT_M, "Ctrl + Option + M", "⌃⌥M"), (Phim(ma: 49, boTro: OPT), "Option + Space", "⌥Space")] {
        try kiem(p.ten == ten && p.tenNgan == ngan, "\(p.ten) / \(p.tenNgan)")
    }
}
ok("phím đã chọn: mặc định Shift, lưu rồi đọc lại đúng, không đụng cấu hình khác") {
    Loi.ghiJson(Loi.fCauHinh, ["bo_may": "chatgpt"]); try kiem(Loi.phimNoi == Phim.macDinh)
    for p in [F8, OPTION, Phim(ma: 46, boTro: [CTRL, OPT, CMD, SHIFT])] { Loi.datPhimNoi(p); try kiem(Loi.phimNoi == p, "\(Loi.phimNoi)") }
    try kiem(Loi.mayChon == .chatgpt)
}
ok("cấu hình phím hỏng hoặc phím không thể dùng -> về Shift") {
    Loi.datPhimNoi(F8); try kiem(Loi.phimNoi == F8)
    for x in [["ma": 53], ["ma": 57], ["ma": -5], ["ma": 99999], ["ma": "F8"], "f8", ["bo_tro": ["ctrl"]]] as [Any] {
        Loi.ghiJson(Loi.fCauHinh, ["phim": x]); try kiem(Loi.phimNoi == Phim.macDinh, "\(x)")
    }
    Loi.ghiJson(Loi.fCauHinh, ["bo_cham_cuoi": false])
}
let heThongMau = [Phim(ma: 49, boTro: CTRL), Phim(ma: 103), Phim(ma: 48, boTro: CMD)]   // ⌃Space đổi bộ gõ, F11, ⌘Tab
let AM_LUONG = Phim(ma: Phim.NHAC + 0), PHAT_NHAC = Phim(ma: Phim.NHAC + 16)
func xet(_ p: Phim, haiLan: CGEventFlags = []) -> Phim.Muc { p.xet(heThong: heThongMau, haiLan: haiLan).muc }
ok("dùng được ngay: phím bổ trợ, phím F, Option + phím, tổ hợp từ 2 phím bổ trợ") {
    for p in [Phim.macDinh, OPTION, F8, Phim(ma: 105), Phim(ma: 49, boTro: OPT), CTRL_OPT_M, Phim(ma: 46, boTro: [CMD, SHIFT]), Phim(ma: 100, boTro: SHIFT)] { try kiem(xet(p) == .duoc, p.ten) }
}
ok("chọn được nhưng cảnh báo: phím gõ chữ, ⌘C/⌃C, phím macOS đang dùng, phím âm lượng/nhạc") {
    for p in [Phim(ma: 0), Phim(ma: 0, boTro: SHIFT), Phim(ma: 49), Phim(ma: 50), Phim(ma: 123), Phim(ma: 8, boTro: CMD), Phim(ma: 8, boTro: CTRL), Phim(ma: 103), Phim(ma: 49, boTro: CTRL), AM_LUONG, PHAT_NHAC] { try kiem(xet(p) == .canhBao, p.ten) }
    for p in [Phim(ma: 0), Phim(ma: 103), PHAT_NHAC] { Loi.datPhimNoi(p); try kiem(Loi.phimNoi == p, p.ten) }   // lưu rồi đọc lại vẫn là phím đó
    Loi.ghiJson(Loi.fCauHinh, ["bo_cham_cuoi": false])
}
ok("không chọn được: Esc (huỷ lượt nói), Caps Lock, ⌃⌥Space (app đã dùng sẵn)") {
    for p in [Phim(ma: 53), Phim(ma: 53, boTro: [CTRL, OPT]), Phim(ma: 57), Phim(ma: 49, boTro: [CTRL, OPT])] { try kiem(xet(p) == .tuChoi, p.ten) }
}
ok("Ctrl bấm 2 lần: cảnh báo khi macOS cũng dùng nó để đọc chính tả") {
    try kiem(xet(Phim(ma: 59)) == .duoc); try kiem(xet(Phim(ma: 59), haiLan: CTRL) == .canhBao); try kiem(xet(OPTION, haiLan: CTRL) == .duoc)
}
/// Sự kiện thật của phím âm lượng/nhạc: loại 14, mã nằm trong data1 (0xA = nhấn, 0xB = nhả).
func suKienNhac(_ nx: Int, xuong: Bool, lap: Bool = false, kieu: Int16 = 8) -> CGEvent {
    NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: kieu, data1: nx << 16 | (xuong ? 0xA : 0xB) << 8 | (lap ? 1 : 0), data2: -1)!.cgEvent!
}
ok("đọc phím âm lượng, độ sáng, nhạc (hàng phím F của bàn phím Apple); bỏ sự kiện hệ thống khác") {
    let a = Phim.phimNhac(suKienNhac(16, xuong: true)), b = Phim.phimNhac(suKienNhac(0, xuong: false)), c = Phim.phimNhac(suKienNhac(7, xuong: true, lap: true))
    try kiem(a?.ma == PHAT_NHAC.ma && a?.xuong == true && a?.lap == false); try kiem(b?.ma == AM_LUONG.ma && b?.xuong == false); try kiem(c?.lap == true)
    try kiem(Phim.phimNhac(suKienNhac(16, xuong: true, kieu: 7)) == nil)      // bấm chuột cũng sinh loại 14
    try kiem(PHAT_NHAC.ten.contains("Phát"), PHAT_NHAC.ten); try kiem(AM_LUONG.ten.contains("lượng"), AM_LUONG.ten)
}
ok("đọc phím tắt macOS đang bật (số thật trên Mac mini), bỏ mục đang tắt và mục trống") {
    func muc(_ ma: Int, _ co: Int, _ bat: Bool = true) -> [String: Any] { [kHISymbolicHotKeyCode as String: ma, kHISymbolicHotKeyModifiers as String: co, kHISymbolicHotKeyEnabled as String: bat] }
    let ds = Phim.tuHeThong([muc(49, 4096), muc(103, 131072), muc(49, 6144), muc(20, 768), muc(100, 0, false), muc(65535, 512)])
    try kiem(ds == [Phim(ma: 49, boTro: CTRL), Phim(ma: 103), Phim(ma: 49, boTro: [CTRL, OPT]), Phim(ma: 20, boTro: [CMD, SHIFT])], "\(ds.map { $0.ten })")
    // fn + A, fn + Option + \ là phím tắt riêng của bàn phím Apple: không được hiểu thành A, Option + \ ; còn ⌃← thì luôn kèm cờ fn
    try kiem(Phim.tuHeThong([muc(0, 131072), muc(42, 133120), muc(123, 135168)]) == [Phim(ma: 123, boTro: CTRL)])
}
ok("đọc phím macOS dùng kiểu bấm 2 lần (cấu hình thật của Mac mini: Ctrl 2 lần = đọc chính tả)") {
    func doc(_ bat: Int, _ co: Int, _ kieu: String = "modifier") -> CGEventFlags { Phim.haiLanTu(["164": ["enabled": bat, "value": ["parameters": [co, 4_294_705_151], "type": kieu] as [String: Any]] as [String: Any], "79": ["enabled": 1]]) }
    try kiem(doc(1, 262_144) == CTRL); try kiem(doc(0, 262_144) == []); try kiem(doc(1, 0x100010) == CMD)     // ⌘ phải 2 lần (Siri)
    try kiem(doc(1, 32, "standard") == [])
}
/// Chạm 1 phím bổ trợ như sự kiện thật: có cờ khi nhấn, hết cờ khi nhả sau 0,08 giây.
func cham(_ b: inout BoPhim, _ ma: Int64, _ co: CGEventFlags, _ t: Double, chuot: UInt32 = 0, chuotKhiNha: UInt32? = nil) -> BoPhim.Viec {
    _ = b.doiCo(ma, co, t: t, chuot: chuot); return b.doiCo(ma, [], t: t + 0.08, chuot: chuotKhiNha ?? chuot)
}
ok("Shift mặc định vẫn như cũ: 2 lần = nói, 1 lần = dừng, trái hay phải đều được") {
    var b = BoPhim(); try kiem(cham(&b, 56, SHIFT, 0) == .cham1); try kiem(cham(&b, 60, SHIFT, 0.2) == .cham2)
    _ = b.doiCo(56, SHIFT, t: 1, chuot: 0); try kiem(b.xuong(0, SHIFT, lap: false, dangGhi: false) == (.khong, false)); try kiem(b.doiCo(56, [], t: 1.1, chuot: 0) == .khong)   // gõ chữ hoa
}
ok("đổi sang Option: Option 2 lần = nói, Shift hết tác dụng, kèm ⌘ thì không tính") {
    var b = BoPhim(phim: OPTION)
    try kiem(cham(&b, 56, SHIFT, 0) == .khong && cham(&b, 56, SHIFT, 0.2) == .khong)
    try kiem(cham(&b, 58, OPT, 1) == .cham1); try kiem(cham(&b, 61, OPT, 1.2) == .cham2)
    try kiem(cham(&b, 58, [OPT, CMD], 3) == .khong)
}
ok("phím F: 1 lần bấm = 1 việc, nuốt cả nhấn lẫn nhả, giữ phím không lặp lại") {
    var b = BoPhim(phim: F8)
    try kiem(b.xuong(100, FN, lap: false, dangGhi: false) == (.bam, true)); try kiem(b.xuong(100, FN, lap: true, dangGhi: true) == (.khong, true))
    try kiem(b.len(100) && !b.len(100))
    try kiem(b.xuong(101, FN, lap: false, dangGhi: false) == (.khong, false) && !b.len(101))   // F9 để yên cho app khác
    try kiem(b.xuong(100, [FN, SHIFT], lap: false, dangGhi: false) == (.khong, false))         // Shift + F8 cũng vậy
    try kiem(cham(&b, 56, SHIFT, 0) == .khong && cham(&b, 56, SHIFT, 0.2) == .khong)
}
ok("chọn F8 trên bàn phím Apple: bấm không giữ fn (ra Phát nhạc) vẫn nhận; chọn phím khác thì phím nhạc chạy như thường") {
    var b = BoPhim(phim: F8); try kiem(b.xuong(PHAT_NHAC.ma, [], lap: false, dangGhi: false) == (.bam, true) && b.len(PHAT_NHAC.ma)); try kiem(b.xuong(AM_LUONG.ma, [], lap: false, dangGhi: false) == (.khong, false))
    var c = BoPhim(phim: OPTION); try kiem(c.xuong(PHAT_NHAC.ma, [], lap: false, dangGhi: false) == (.khong, false))
    var d = BoPhim(phim: AM_LUONG); try kiem(d.xuong(AM_LUONG.ma, [], lap: false, dangGhi: false) == (.bam, true))
}
ok("tổ hợp: đúng hết phím bổ trợ mới nhận, gõ chữ m bình thường vẫn ra chữ") {
    var b = BoPhim(phim: CTRL_OPT_M)
    for co in [[], CTRL, [CTRL, OPT, CMD]] as [CGEventFlags] { try kiem(b.xuong(46, co, lap: false, dangGhi: false) == (.khong, false) && !b.len(46), "\(co.rawValue)") }
    try kiem(b.xuong(46, [CTRL, OPT], lap: false, dangGhi: false) == (.bam, true)); try kiem(b.len(46))
}
ok("Esc: đang ghi thì huỷ và nuốt tới khi nhả; không ghi thì để yên") {
    var b = BoPhim(phim: F8)
    try kiem(b.xuong(53, [], lap: false, dangGhi: false) == (.khong, false) && !b.len(53))
    try kiem(b.xuong(53, [], lap: false, dangGhi: true) == (.huy, true)); try kiem(b.xuong(53, [], lap: true, dangGhi: false) == (.khong, true))
    try kiem(b.len(53) && !b.len(53))
}
ok("tắt phím: không nhận, không nuốt; Esc vẫn huỷ được lượt đang ghi") {
    var a = BoPhim(phim: OPTION, bat: false), b = BoPhim(phim: F8, bat: false)
    try kiem(cham(&a, 58, OPT, 0) == .khong && cham(&a, 58, OPT, 0.2) == .khong)
    try kiem(b.xuong(100, FN, lap: false, dangGhi: false) == (.khong, false)); try kiem(b.xuong(53, [], lap: false, dangGhi: true) == (.huy, true))
}
ok("bấm chuột lúc giữ phím hoặc giữa 2 lần chạm (⌘-bấm mở thẻ mới) thì không tính") {
    var b = BoPhim(phim: Phim(ma: 55))
    try kiem(cham(&b, 55, CMD, 0, chuot: 7, chuotKhiNha: 8) == .khong)
    try kiem(cham(&b, 55, CMD, 1, chuot: 8) == .cham1); try kiem(cham(&b, 55, CMD, 1.2, chuot: 9) == .cham1); try kiem(cham(&b, 55, CMD, 1.4, chuot: 9) == .cham2)
}
ok("chọn phím: phím bổ trợ chỉ tính khi nhả ra mà không bấm kèm gì") {
    var c = BoChonPhim()
    try kiem(c.doiCo(61, OPT) == nil); try kiem(c.doiCo(61, []) == OPTION)
    _ = c.doiCo(59, CTRL); _ = c.doiCo(58, [CTRL, OPT]); try kiem(c.xuong(46, [CTRL, OPT]) == CTRL_OPT_M)
    try kiem(c.doiCo(58, CTRL) == nil && c.doiCo(59, []) == nil)                                   // nhả tổ hợp: không hiểu nhầm thành Ctrl
    _ = c.doiCo(59, CTRL); _ = c.doiCo(58, [CTRL, OPT]); try kiem(c.doiCo(59, OPT) == nil && c.doiCo(58, []) == nil)   // giữ 2 phím bổ trợ rồi nhả: chưa đủ
    try kiem(c.xuong(100, FN) == F8); try kiem(c.doiCo(57, .maskAlphaShift) == Phim(ma: 57))       // Caps Lock báo ngay để cửa sổ nói lý do
}
ok("chọn phím: đã bấm F8 rồi đổi ý bấm Option thì nhận ngay lần đầu") {
    var c = BoChonPhim(); _ = c.xuong(100, FN); _ = c.doiCo(58, OPT); try kiem(c.doiCo(58, []) == OPTION)
    // cửa sổ vừa mở khi đang giữ sẵn Ctrl + Option: nhả ra không được đè mất tổ hợp vừa bấm
    var d = BoChonPhim(); try kiem(d.xuong(46, [CTRL, OPT]) == CTRL_OPT_M); try kiem(d.doiCo(58, CTRL) == nil && d.doiCo(59, []) == nil)
}
let NGAY0 = Date(timeIntervalSince1970: 1_800_000_000)
ok("đo phím: hay bật nhầm (6 trong 20 lần gần nhất) thì nhắc đổi, mỗi phím tối đa 1 lần / 7 ngày") {
    for _ in 0..<5 { try kiem(!Loi.demPhim(OPTION, nham: true, luc: NGAY0)) }
    for _ in 0..<10 { try kiem(!Loi.demPhim(OPTION, nham: false, luc: NGAY0)) }
    try kiem(Loi.demPhim(OPTION, nham: true, luc: NGAY0)); try kiem(!Loi.demPhim(OPTION, nham: true, luc: NGAY0 + 86400)); try kiem(Loi.demPhim(OPTION, nham: true, luc: NGAY0 + 8 * 86400))
    try kiem(Loi.soPhim(OPTION) == (18, 8), "\(Loi.soPhim(OPTION))"); try kiem(Loi.soPhim(F8) == (0, 0))
}
ok("đo phím: lần nhầm cũ đã trôi khỏi 20 lần gần nhất thì không nhắc; tắt nhắc được ở cấu hình") {
    for _ in 0..<5 { _ = Loi.demPhim(F8, nham: true, luc: NGAY0) }; for _ in 0..<20 { _ = Loi.demPhim(F8, nham: false, luc: NGAY0) }
    try kiem(!Loi.demPhim(F8, nham: true, luc: NGAY0))
    var c = Loi.cauHinh(); c["nhac_phim"] = false; Loi.ghiJson(Loi.fCauHinh, c)
    for _ in 0..<10 { try kiem(!Loi.demPhim(CTRL_OPT_M, nham: true, luc: NGAY0)) }
    try kiem(Loi.soPhim(CTRL_OPT_M) == (10, 10)); c["nhac_phim"] = nil; Loi.ghiJson(Loi.fCauHinh, c)
}
ok("nhật ký ghi phím đã bật lượt nói; trạng thái vòng có số của phím đang chọn") {
    _ = Loi.chep(wavMac, phim: "F8"); try kiem(Loi.luotGanDay(1).first?["phim"] as? String == "F8")
    Loi.datPhimNoi(OPTION); let p = Loi.trangThai()["phim"] as? [String: Any] ?? [:]
    try kiem(p["ten"] as? String == "Option (Alt)" && p["luot"] as? Int == 18 && p["nham"] as? Int == 8, "\(p)")
}
print(hong == 0 ? "XANH \(n) phép (chép lời + phím để nói)" : "ĐỎ: \(hong) phép hỏng, \(n) phép đạt"); exit(hong == 0 ? 0 : 1)
