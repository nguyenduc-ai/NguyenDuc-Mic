// Lõi Nguyễn Đức Mic: chép lời (micro Claude hoặc ChatGPT, dự phòng whisper), sổ bài học, nhật ký từng lượt, đếm lỗi + báo,
// đăng nhập/làm mới phiên ChatGPT qua Codex.
// Không phụ thuộc giao diện để test riêng được (tests/test_loi.swift).
import Foundation

enum Loi {
    // ---------- đường dẫn ----------
    static var thuMuc: URL = {
        if let p = ProcessInfo.processInfo.environment["MIC_DU_LIEU"] { return URL(fileURLWithPath: p) }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("NguyenDucMic")
    }()
    static var fSo: URL { thuMuc.appendingPathComponent("so-bai-hoc.json") }
    static var fLuot: URL { thuMuc.appendingPathComponent("luot.jsonl") }
    static var fTT: URL { thuMuc.appendingPathComponent("trang-thai.json") }
    static var fCauHinh: URL { thuMuc.appendingPathComponent("cau-hinh.json") }
    static var codexHome: String {
        ProcessInfo.processInfo.environment["CODEX_HOME"] ?? (NSHomeDirectory() + "/.codex")
    }
    static var fAuth: String { ProcessInfo.processInfo.environment["MIC_CODEX_AUTH"] ?? codexHome + "/auth.json" }
    static var urlNhanh: URL { URL(string: ProcessInfo.processInfo.environment["MIC_TRANSCRIBE_URL"] ?? "https://chatgpt.com/backend-api/transcribe")! }
    static let tranBai = 300

    static func chuanBi() { try? FileManager.default.createDirectory(at: thuMuc, withIntermediateDirectories: true) }
    static func docJson(_ u: URL) -> [String: Any]? {
        guard let d = try? Data(contentsOf: u) else { return nil }
        return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
    }
    static func ghiJson(_ u: URL, _ o: Any) {
        chuanBi()
        if let d = try? JSONSerialization.data(withJSONObject: o, options: [.prettyPrinted, .sortedKeys]) { try? d.write(to: u, options: .atomic) }
    }
    static func cauHinh() -> [String: Any] { docJson(fCauHinh) ?? [:] }

    // ---------- sổ bài học ----------
    struct Bai { var id: Int; var sai: String; var dung: String; var nguon: String; var ngay: String; var bat: Bool; var dem: Int }
    static func docSo() -> [Bai] {
        ((docJson(fSo)?["bai"] as? [[String: Any]]) ?? []).map {
            Bai(id: $0["id"] as? Int ?? 0, sai: $0["sai"] as? String ?? "", dung: $0["dung"] as? String ?? "", nguon: $0["nguon"] as? String ?? "",
                ngay: $0["ngay"] as? String ?? "", bat: $0["bat"] as? Bool ?? true, dem: $0["dem"] as? Int ?? 0)
        }
    }
    static func ghiSo(_ ds: [Bai], saoLuu: Bool = true) {
        chuanBi()
        if saoLuu, FileManager.default.fileExists(atPath: fSo.path) {   // giữ bản sao trước khi ghi
            let bak = fSo.appendingPathExtension("bak"); try? FileManager.default.removeItem(at: bak); try? FileManager.default.copyItem(at: fSo, to: bak)
        }
        ghiJson(fSo, ["bai": ds.map { ["id": $0.id, "sai": $0.sai, "dung": $0.dung, "nguon": $0.nguon, "ngay": $0.ngay, "bat": $0.bat, "dem": $0.dem] }])
    }
    static func tachBai(_ cau: String) -> (String, String)? {
        let re = try! NSRegularExpression(pattern: "^[\"“']?(.+?)[\"”']?\\s*(?:→|->|=>|\\bthành\\b)\\s*[\"“']?(.+?)[\"”']?\\s*\\.?$", options: [.caseInsensitive])
        let s = cau.trimmingCharacters(in: .whitespacesAndNewlines), ns = s as NSString
        guard let m = re.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else { return nil }
        let sai = ns.substring(with: m.range(at: 1)).trimmingCharacters(in: .whitespaces), dung = ns.substring(with: m.range(at: 2)).trimmingCharacters(in: .whitespaces)
        if sai.isEmpty || dung.isEmpty || sai.count > 60 || dung.count > 60 || sai == dung { return nil }
        return (sai, dung)
    }
    static func iso() -> String { ISO8601DateFormatter().string(from: Date()) }
    @discardableResult
    static func day(_ cau: String, nguon: String = "Người dùng dạy") throws -> (Bai, Bool) {
        guard let (sai, dung) = tachBai(cau) else { throw NSError(domain: "mic", code: 1, userInfo: [NSLocalizedDescriptionKey: "Viết theo mẫu: chữ sai → chữ đúng (vd: Kiều My → Tiểu Mỹ)"]) }
        var ds = docSo()
        if let i = ds.firstIndex(where: { $0.sai.lowercased() == sai.lowercased() }) {   // gộp trùng theo chữ sai
            ds[i].dung = dung; ds[i].bat = true; ds[i].ngay = iso(); ds[i].nguon = nguon; ghiSo(ds); return (ds[i], true)
        }
        if ds.filter({ $0.bat }).count >= tranBai { throw NSError(domain: "mic", code: 2, userInfo: [NSLocalizedDescriptionKey: "Sổ đã có \(tranBai) bài đang bật, tắt bớt bài cũ trước"]) }
        let b = Bai(id: (ds.map { $0.id }.max() ?? 0) + 1, sai: sai, dung: dung, nguon: nguon, ngay: iso(), bat: true, dem: 0)
        ds.append(b); ghiSo(ds); return (b, false)
    }
    static func doiBai(_ lenh: String, _ id: Int) throws {
        var ds = docSo()
        guard let i = ds.firstIndex(where: { $0.id == id }) else { throw NSError(domain: "mic", code: 3, userInfo: [NSLocalizedDescriptionKey: "Không có bài #\(id)"]) }
        switch lenh { case "xoa": ds.remove(at: i); case "bat": ds[i].bat = true; default: ds[i].bat = false }
        ghiSo(ds)
    }
    // Áp MỌI bài đang bật (không cắt), bài có chữ sai dài trước để không đè nhau.
    static func apBai(_ text: String, _ ds: [Bai]) -> (String, [Int]) {
        var t = text, thay: [Int] = []
        for b in ds.filter({ $0.bat }).sorted(by: { $0.sai.count > $1.sai.count }) {
            let re = try! NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}])" + NSRegularExpression.escapedPattern(for: b.sai) + "(?![\\p{L}\\p{N}])", options: [.caseInsensitive])
            let moi = re.stringByReplacingMatches(in: t, range: NSRange(location: 0, length: (t as NSString).length), withTemplate: NSRegularExpression.escapedTemplate(for: b.dung))
            if moi != t { thay.append(b.id); t = moi }
        }
        return (t, thay)
    }

    // ---------- dấu chấm cuối câu (Sếp 23/12/2026: không muốn dấu chấm ở cuối) ----------
    static var boChamCuoi: Bool { cauHinh()["bo_cham_cuoi"] as? Bool ?? true }
    static func datBoChamCuoi(_ b: Bool) { var c = cauHinh(); c["bo_cham_cuoi"] = b; ghiJson(fCauHinh, c) }
    /// Bỏ dấu chấm ở CUỐI (cả "..." và "。"); giữ "?", "!" và dấu chấm giữa các câu.
    static func boCham(_ t: String) -> String {
        var s = t.trimmingCharacters(in: .whitespacesAndNewlines)
        while let c = s.last, c == "." || c == "。" || c == "…" { s.removeLast(); s = s.trimmingCharacters(in: .whitespaces) }
        return s
    }

    // ---------- phiên ChatGPT ----------
    static func token() -> (String, String?)? {
        guard let d = try? Data(contentsOf: URL(fileURLWithPath: fAuth)),
              let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
              let tk = j["tokens"] as? [String: Any], let a = tk["access_token"] as? String, !a.isEmpty else { return nil }
        return (a, tk["account_id"] as? String)
    }
    static var daDangNhap: Bool { token() != nil }

    static func timCodex() -> String? {
        let fm = FileManager.default
        var ds = [ProcessInfo.processInfo.environment["MIC_CODEX_BIN"] ?? "",
                  "/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex",
                  "/Applications/Codex.app/Contents/Resources/codex",
                  "/opt/homebrew/bin/codex", "/usr/local/bin/codex", NSHomeDirectory() + "/.local/bin/codex"]
        let p = Process(), o = Pipe()
        p.executableURL = URL(fileURLWithPath: "/bin/zsh"); p.arguments = ["-lc", "command -v codex"]; p.standardOutput = o; p.standardError = FileHandle.nullDevice
        if (try? p.run()) != nil { p.waitUntilExit(); ds.append(String(data: o.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") }
        return ds.first { !$0.isEmpty && fm.isExecutableFile(atPath: $0) }
    }

    /// Nói chuyện với `codex app-server` (client chính thức của OpenAI) — dùng để đăng nhập và làm mới phiên.
    final class CodexPhien {
        let p = Process(), vao = Pipe(), ra = Pipe()
        var nhan: (([String: Any]) -> Void)?
        private var dem = 10, cho: [Int: ([String: Any]) -> Void] = [:], dư = Data()
        init?(_ bin: String) {
            p.executableURL = URL(fileURLWithPath: bin); p.arguments = ["app-server", "--listen", "stdio://"]
            p.standardInput = vao; p.standardOutput = ra; p.standardError = FileHandle.nullDevice
            ra.fileHandleForReading.readabilityHandler = { [weak self] h in
                guard let s = self else { return }
                s.dư.append(h.availableData)
                while let i = s.dư.firstIndex(of: 10) {
                    let dong = s.dư.subdata(in: s.dư.startIndex..<i); s.dư.removeSubrange(s.dư.startIndex...i)
                    guard let e = (try? JSONSerialization.jsonObject(with: dong)) as? [String: Any] else { continue }
                    if let id = e["id"] as? Int, let f = s.cho.removeValue(forKey: id) { f(e) } else { s.nhan?(e) }
                }
            }
            do { try p.run() } catch { return nil }
        }
        func goi(_ m: String, _ pa: [String: Any], _ xong: (([String: Any]) -> Void)? = nil) {
            dem += 1; if let x = xong { cho[dem] = x }
            gui(["id": dem, "method": m, "params": pa])
        }
        func gui(_ o: [String: Any]) {
            if var d = try? JSONSerialization.data(withJSONObject: o) { d.append(10); try? vao.fileHandleForWriting.write(contentsOf: d) }
        }
        func khoiDong(_ xong: @escaping () -> Void) {
            goi("initialize", ["clientInfo": ["name": "nguyenduc_mic", "version": "2.0"], "capabilities": ["experimentalApi": true]]) { [weak self] _ in
                self?.gui(["method": "initialized"]); xong() }
        }
        func dong() { ra.fileHandleForReading.readabilityHandler = nil; if p.isRunning { p.terminate() } }
    }

    /// Làm mới phiên (khi cổng trả 401). Chặn tối đa `han` giây.
    static func lamMoiPhien(han: Double = 20) -> Bool {
        guard let bin = timCodex(), let c = CodexPhien(bin) else { return false }
        let sem = DispatchSemaphore(value: 0); var ok = false
        c.khoiDong { c.goi("account/read", ["refreshToken": true]) { e in ok = e["error"] == nil; sem.signal() } }
        _ = sem.wait(timeout: .now() + han); c.dong()
        return ok
    }

    // ---------- bộ máy chép lời (chọn ở menu icon) ----------
    enum May: String, CaseIterable {
        case claude, chatgpt
        var ten: String { self == .claude ? "Claude" : "ChatGPT" }
        var duong: String { self == .claude ? "claude" : "nhanh" }   // "nhanh" = ChatGPT (giữ tên cũ trong nhật ký)
        var khac: May { self == .claude ? .chatgpt : .claude }
    }
    static var mayChon: May {
        if let e = ProcessInfo.processInfo.environment["MIC_BO_MAY"], let m = May(rawValue: e) { return m }
        return May(rawValue: cauHinh()["bo_may"] as? String ?? "") ?? .claude
    }
    static func datMay(_ m: May) { var c = cauHinh(); c["bo_may"] = m.rawValue; ghiJson(fCauHinh, c) }
    static func coMay(_ m: May) -> Bool { m == .claude ? claudeToken() != nil : daDangNhap }

    // ---------- phiên Claude ----------
    static var fClaudeToken: URL { thuMuc.appendingPathComponent("claude-token") }
    static var urlClaude: String { ProcessInfo.processInfo.environment["MIC_CLAUDE_URL"] ?? "wss://api.anthropic.com/api/ws/speech_to_text/voice_stream" }
    /// Token OAuth Claude (gói Pro/Max, tạo bằng `claude setup-token`). Thứ tự: MIC_CLAUDE_TOKEN (test) › CLAUDE_CODE_OAUTH_TOKEN
    /// › tệp claude-token trong thư mục dữ liệu (menu › Token Claude) › dòng CLAUDE_CODE_OAUTH_TOKEN= trong tệp env (cau-hinh.claude_env_file).
    static func claudeToken() -> String? {
        let env = ProcessInfo.processInfo.environment
        func sach(_ s: String?) -> String? { let t = sachToken(s ?? ""); return t.isEmpty ? nil : t }
        if let t = env["MIC_CLAUDE_TOKEN"] { return sach(t) }
        if let t = sach(env["CLAUDE_CODE_OAUTH_TOKEN"]) { return t }
        if let t = sach(try? String(contentsOf: fClaudeToken, encoding: .utf8)) { return t }
        let f = (cauHinh()["claude_env_file"] as? String).map { NSString(string: $0).expandingTildeInPath }
        if let f = f, let s = try? String(contentsOfFile: f, encoding: .utf8),
           let m = try? NSRegularExpression(pattern: "^CLAUDE_CODE_OAUTH_TOKEN=[\"']?([^\"'\\r\\n]+)", options: [.anchorsMatchLines]).firstMatch(in: s, range: NSRange(location: 0, length: (s as NSString).length)) {
            return sach((s as NSString).substring(with: m.range(at: 1)))
        }
        return nil
    }
    /// Bỏ MỌI khoảng trắng, xuống dòng, ký tự ẩn (kể cả ở giữa): copy từ Terminal hay bị ngắt dòng, token hỏng mà nhìn không ra (24/12/2026).
    static func sachToken(_ t: String) -> String { String(String.UnicodeScalarView(t.unicodeScalars.filter { (0x21...0x7E).contains($0.value) })) }
    /// Nối thử tới cổng thật bằng 1 giây im lặng. nil = dùng được, còn lại là lý do.
    static func thuClaudeToken(_ t: String) -> String? {
        guard let kn = ClaudeKetNoi(token: t) else { return "Không mở được kết nối tới Claude" }
        do { _ = try kn.chep(Data(count: 32000), han: 8) } catch { return error.localizedDescription }
        return kn.hoanTat ? nil : (kn.loi ?? "Claude đóng kết nối giữa chừng")
    }
    /// Dọn, thử kết nối, được mới lưu. nil = đã lưu; còn lại là lý do (token cũ giữ nguyên).
    static func thuVaLuuClaudeToken(_ t: String) -> String? {
        let s = sachToken(t)
        if s.isEmpty { return "Chưa có token nào được dán" }
        if let l = thuClaudeToken(s) { return l }
        luuClaudeToken(s)
        return (try? String(contentsOf: fClaudeToken, encoding: .utf8)) == s ? nil : "Không ghi được tệp \(fClaudeToken.path)"
    }
    static func luuClaudeToken(_ t: String) {
        chuanBi(); try? sachToken(t).write(to: fClaudeToken, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fClaudeToken.path)
    }

    /// PCM 16 kHz mono 16-bit trong tệp WAV (đọc đúng khối "data": WAV của macOS có khối đệm FLLR, không phải luôn 44 byte).
    static func pcm(_ d: Data) -> Data {
        guard d.count > 12, d.prefix(4) == Data("RIFF".utf8) else { return d }
        var i = 12
        while i + 8 <= d.count {
            let ten = String(data: d.subdata(in: i..<i + 4), encoding: .ascii) ?? ""
            let n = Int(d.subdata(in: i + 4..<i + 8).withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }.littleEndian)
            if ten == "data" { return d.subdata(in: i + 8..<min(d.count, i + 8 + n)) }
            i += 8 + n + (n & 1)
        }
        return Data()
    }

    /// Micro Claude: cổng chép lời của Claude Code (WebSocket, PCM 16 kHz). Mở sẵn lúc bắt đầu nói để khi dừng chỉ còn chờ chữ.
    final class ClaudeKetNoi: NSObject, URLSessionWebSocketDelegate {
        private var ss: URLSession!, task: URLSessionWebSocketTask!
        private let q = DispatchQueue(label: "mic.claude"), xongSem = DispatchSemaphore(value: 0)
        private var chot: [String] = [], tam = "", xong = false, giu: DispatchSourceTimer?
        private(set) var loi: String?, hoanTat = false   // hoanTat: máy chủ đã nhận đủ và báo hết lượt
        let luc = Date()
        init?(ngonNgu: String = "vi", token: String? = nil) {
            guard let tk = token ?? Loi.claudeToken(),
                  var u = URLComponents(string: Loi.urlClaude) else { return nil }
            u.queryItems = [("encoding", "linear16"), ("sample_rate", "16000"), ("channels", "1"), ("endpointing_ms", "300"),
                            ("utterance_end_ms", "1000"), ("language", ngonNgu), ("use_conversation_engine", "true")].map { URLQueryItem(name: $0.0, value: $0.1) }
            guard let url = u.url else { return nil }
            super.init()
            var rq = URLRequest(url: url, timeoutInterval: 15)
            rq.setValue("Bearer " + tk, forHTTPHeaderField: "Authorization"); rq.setValue("cli", forHTTPHeaderField: "x-app")
            rq.setValue("claude-cli/2 (external, cli)", forHTTPHeaderField: "User-Agent")
            let oq = OperationQueue(); oq.underlyingQueue = q; oq.maxConcurrentOperationCount = 1
            ss = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: oq)
            task = ss.webSocketTask(with: rq); task.resume(); nhan()
            let t = DispatchSource.makeTimerSource(queue: q); t.schedule(deadline: .now() + 4, repeating: 4)   // giữ kết nối trong lúc đang nói
            t.setEventHandler { [weak self] in self?.task.send(.string("{\"type\":\"KeepAlive\"}")) { _ in } }; t.resume(); giu = t
        }
        private func ket(_ l: String? = nil) {   // chỉ chạy trên hàng q
            if xong { return }
            if let l = l, loi == nil { loi = l }
            xong = true; giu?.cancel(); xongSem.signal()
        }
        private func nhan() {
            task.receive { [weak self] r in
                guard let s = self else { return }
                switch r {
                case .success(let m):
                    var d: Data?
                    switch m { case .string(let t): d = Data(t.utf8); case .data(let x): d = x; @unknown default: break }
                    if let d = d, let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] {
                        switch o["type"] as? String {
                        case "TranscriptText": s.tam = (o["data"] as? String) ?? s.tam           // chữ tạm của câu đang nói (cộng dồn)
                        case "TranscriptEndpoint": if !s.tam.isEmpty { s.chot.append(s.tam); s.tam = "" }   // hết 1 câu
                        case "TranscriptStreamEnd": s.hoanTat = true; s.ket()
                        case "TranscriptError", "Error":
                            s.ket("Micro Claude báo lỗi: " + String(((o["description"] ?? o["message"] ?? o["error"]).map { "\($0)" } ?? "\(o)").prefix(150)))
                        default: break
                        }
                    }
                    if !s.xong { s.nhan() }
                case .failure(let e):
                    let ma = (s.task.response as? HTTPURLResponse)?.statusCode ?? 0
                    s.ket(ma >= 300 ? "Cổng chép lời Claude trả HTTP \(ma)" : "Micro Claude mất kết nối: \(e.localizedDescription)")
                }
            }
        }
        func urlSession(_ s: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith c: URLSessionWebSocketTask.CloseCode, reason: Data?) { ket() }
        func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: Error?) {
            let ma = (t.response as? HTTPURLResponse)?.statusCode ?? 0
            ket(ma >= 300 ? "Cổng chép lời Claude trả HTTP \(ma)" : e.map { "Micro Claude: \($0.localizedDescription)" })
        }
        var conDung: Bool { q.sync { !xong } }
        /// Gửi cả đoạn âm thanh rồi chờ chữ (tối đa `han` giây kể từ lúc gửi xong).
        func chep(_ am: Data, han: Double = 12) throws -> String {
            var i = 0
            while i < am.count { let j = min(am.count, i + 6400); task.send(.data(am.subdata(in: i..<j))) { _ in }; i = j }
            task.send(.string("{\"type\":\"CloseStream\"}")) { _ in }
            let het = xongSem.wait(timeout: .now() + han) == .timedOut
            let (text, l): (String, String?) = q.sync {
                if het { ket("Micro Claude không trả chữ sau \(Int(han))s") }
                return ((chot + [tam]).filter { !$0.isEmpty }.joined(separator: " "), loi)
            }
            dong()
            if text.isEmpty, let l = l { throw NSError(domain: "mic", code: l.contains("401") ? 401 : 7, userInfo: [NSLocalizedDescriptionKey: l]) }
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        func dong() { q.async { self.ket() }; task.cancel(with: .normalClosure, reason: nil); ss.finishTasksAndInvalidate() }
    }
    static func chepClaude(_ wav: URL, ketNoi: ClaudeKetNoi? = nil) throws -> String {
        let am = pcm(try Data(contentsOf: wav))
        let kn: ClaudeKetNoi
        if let k = ketNoi, k.conDung { kn = k } else {
            ketNoi?.dong()
            guard let k = ClaudeKetNoi() else { throw NSError(domain: "mic", code: 401, userInfo: [NSLocalizedDescriptionKey: "Chưa có token Claude"]) }
            kn = k
        }
        return try kn.chep(am)
    }

    // ---------- chép lời ----------
    static func chepNhanh(_ wav: URL, thuLai: Bool = true) throws -> String {
        guard let (tk, acc) = token() else { throw NSError(domain: "mic", code: 401, userInfo: [NSLocalizedDescriptionKey: "Chưa đăng nhập ChatGPT"]) }
        let ranh = "NguyenDucMic-" + UUID().uuidString
        var body = Data("--\(ranh)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"audio.wav\"\r\nContent-Type: audio/wav\r\n\r\n".utf8)
        body.append(try Data(contentsOf: wav)); body.append(Data("\r\n--\(ranh)--\r\n".utf8))
        var rq = URLRequest(url: urlNhanh, timeoutInterval: 20); rq.httpMethod = "POST"; rq.httpBody = body
        rq.setValue("multipart/form-data; boundary=\(ranh)", forHTTPHeaderField: "Content-Type")
        rq.setValue("Bearer " + tk, forHTTPHeaderField: "Authorization")
        if let a = acc { rq.setValue(a, forHTTPHeaderField: "ChatGPT-Account-Id") }
        rq.setValue("codex_cli_rs", forHTTPHeaderField: "originator")
        let sem = DispatchSemaphore(value: 0); var kq: (Data?, URLResponse?, Error?)
        URLSession.shared.dataTask(with: rq) { kq = ($0, $1, $2); sem.signal() }.resume(); sem.wait()
        if let e = kq.2 { throw e }
        let ma = (kq.1 as? HTTPURLResponse)?.statusCode ?? 0
        if ma == 401 && thuLai && lamMoiPhien() { return try chepNhanh(wav, thuLai: false) }   // phiên hết hạn -> làm mới 1 lần
        guard ma == 200, let d = kq.0, let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let t = j["text"] as? String else {
            throw NSError(domain: "mic", code: ma, userInfo: [NSLocalizedDescriptionKey: "Cổng chép lời ChatGPT trả HTTP \(ma)"])
        }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static func timWhisper() -> (String, String)? {
        let env = ProcessInfo.processInfo.environment
        let bin = (env["MIC_WHISPER_BIN"].map { [$0] } ?? ["/opt/homebrew/bin/whisper-cli", "/usr/local/bin/whisper-cli"]).first { FileManager.default.isExecutableFile(atPath: $0) }
        let mo = env["MIC_WHISPER_MODEL"] ?? (NSHomeDirectory() + "/.cache/whisper/ggml-large-v3-turbo-q5_0.bin")
        guard let b = bin, env["MIC_WHISPER_BIN"] != nil || FileManager.default.fileExists(atPath: mo) else { return nil }
        return (b, mo)
    }
    static func chepWhisper(_ wav: URL) throws -> String {
        guard let (bin, mo) = timWhisper() else { throw NSError(domain: "mic", code: 5, userInfo: [NSLocalizedDescriptionKey: "Máy không có whisper dự phòng"]) }
        let p = Process(), o = Pipe()
        p.executableURL = URL(fileURLWithPath: bin); p.arguments = ["-m", mo, "-l", "vi", "-nt", "-np", "-f", wav.path]
        p.standardOutput = o; p.standardError = FileHandle.nullDevice
        try p.run(); let d = o.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
        guard p.terminationStatus == 0 else { throw NSError(domain: "mic", code: 6, userInfo: [NSLocalizedDescriptionKey: "whisper lỗi \(p.terminationStatus)"]) }
        return (String(data: d, encoding: .utf8) ?? "").replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    // ---------- đếm lỗi liền + báo ----------
    static var baoFn: (String) -> Void = { s in
        if let lenh = cauHinh()["lenh_bao"] as? String, !lenh.isEmpty {   // lệnh shell tuỳ chọn, nhận nội dung báo ở $1
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/zsh"); p.arguments = ["-lc", lenh + " \"$1\"", "mic", s]; try? p.run()
        }
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", "on run a\ndisplay notification (item 1 of a) with title \"Nguyễn Đức Mic\"\nend run", s]; try? p.run()
    }
    @discardableResult
    static func demLoi(_ khoa: String, _ loi: String?) -> Bool {
        var tt = docJson(fTT) ?? [:]
        var d = tt[khoa] as? [String: Any] ?? ["lien": 0, "bao_luc": 0.0]
        guard let loi = loi else { if (d["lien"] as? Int ?? 0) != 0 { d["lien"] = 0; tt[khoa] = d; ghiJson(fTT, tt) }; return false }
        let lien = (d["lien"] as? Int ?? 0) + 1; d["lien"] = lien; d["loi_cuoi"] = String(loi.prefix(200))
        var bao = false
        if lien >= 2 && Date().timeIntervalSince1970 - (d["bao_luc"] as? Double ?? 0) > 6 * 3600 { d["bao_luc"] = Date().timeIntervalSince1970; bao = true }
        tt[khoa] = d; ghiJson(fTT, tt)
        if bao {
            baoFn("🎤 Nguyễn Đức Mic: " + (khoa == "nhanh"
                ? "cổng chép lời ChatGPT hỏng 2 lượt liền (\(loi)). Đang dùng dự phòng. Nếu do đăng nhập: bấm icon › Đăng nhập ChatGPT."
                : khoa == "claude"
                ? "micro Claude hỏng 2 lượt liền (\(loi)). Đang dùng dự phòng. Nếu do token: bấm icon › Token Claude (tạo bằng lệnh claude setup-token)."
                : "chép lời hỏng 2 lượt liền (\(loi)). Nhật ký: \(fLuot.path)"))
        }
        return bao
    }

    // ---------- 1 lượt ----------
    /// 1 lượt: bộ máy đã chọn trước, hỏng thì bộ máy kia, hỏng nữa thì whisper tại máy.
    static func chep(_ wav: URL, app: String = "", phim: String = "", ketNoi: ClaudeKetNoi? = nil) -> [String: Any] {
        chuanBi()
        let t0 = Date(), kich = (try? FileManager.default.attributesOfItem(atPath: wav.path)[.size] as? Int) ?? 0
        let chon = mayChon
        var l: [String: Any] = ["id": UUID().uuidString.lowercased(), "t": iso(), "app": app, "kb": kich / 1024, "giay": max(0, kich - 44) / 32000, "may_chon": chon.rawValue]
        if !phim.isEmpty { l["phim"] = phim }   // phím đã bật lượt nói này
        var kq: String?, duong = "whisper", loiDs: [String] = []
        for m in [chon, chon.khac] {
            do {
                kq = m == .claude ? try chepClaude(wav, ketNoi: ketNoi) : try chepNhanh(wav)
                duong = m.duong; demLoi(m.duong, nil); break
            } catch {
                let e = String(error.localizedDescription.prefix(200))
                l["loi_" + m.duong] = e; loiDs.append(e)
                if m == chon || coMay(m) { demLoi(m.duong, e) }   // bộ máy dự phòng chưa cài (không token) thì không tính hỏng
            }
        }
        ketNoi?.dong()   // kết nối mở sẵn không dùng tới (vd. Claude không phải bộ máy trả chữ) thì đóng
        if kq == nil {
            do { kq = try chepWhisper(wav); duong = "whisper" } catch let e2 {
                l["ok"] = false; l["ms"] = Int(Date().timeIntervalSince(t0) * 1000); l["loi"] = (loiDs + [e2.localizedDescription]).joined(separator: " · ")
                ghiLuot(l); demLoi("chep", l["loi"] as? String); return l
            }
        }
        let goc = kq ?? ""
        var ds = docSo()
        var (text, thay) = apBai(goc, ds)
        if boChamCuoi { let b = boCham(text); if b != text { l["bo_cham"] = true; text = b } }
        if !thay.isEmpty { for i in ds.indices where thay.contains(ds[i].id) { ds[i].dem += 1 }; ghiSo(ds, saoLuu: false) }
        l.merge(["ok": !text.isEmpty, "duong": duong, "ms": Int(Date().timeIntervalSince(t0) * 1000), "goc": goc, "text": text, "thay": thay,
                 "bai_bat": ds.filter { $0.bat }.count]) { $1 }
        if text.isEmpty { l["loi"] = "Không nghe rõ" }
        ghiLuot(l); demLoi("chep", nil)
        return l
    }
    /// Lý do ngắn đủ chỗ trong ô cạnh con trỏ; câu đầy đủ nằm ở nhật ký và chú thích của icon.
    static func lyDoNgan(_ l: String, _ m: May) -> String {
        if l.contains("HTTP 401") || l.contains("HTTP 403") { return m == .claude ? "token sai/hết hạn" : "phiên hết hạn" }
        if l.contains("HTTP 429") { return "hết lượt" }
        if let r = l.range(of: "HTTP \\d+", options: .regularExpression) { return String(l[r]) }
        if l.hasPrefix("Chưa có token") { return "chưa có token" }
        if l.hasPrefix("Chưa đăng nhập") { return "chưa đăng nhập" }
        if l.contains("không trả chữ") { return "quá lâu" }
        if l.contains("báo lỗi") { return "máy chủ báo lỗi" }
        // Lỗi mạng của macOS là câu tiếng Anh: Claude có tiền tố "Micro Claude: ", ChatGPT thì để nguyên câu.
        if l.contains("mất kết nối") || l.hasPrefix("Micro Claude: ") || (m == .chatgpt && !l.isEmpty) { return "mất kết nối" }
        return "lỗi lạ"
    }
    /// Nhãn sau 1 lượt chép được. thay = bộ máy đã chọn hỏng, bộ máy khác chép thay.
    static func nhanLuot(_ l: [String: Any]) -> (chu: String, thay: Bool) {
        let duong = l["duong"] as? String ?? "", ten = ["claude": "Claude", "nhanh": "ChatGPT", "whisper": "whisper"][duong] ?? duong
        if let m = May(rawValue: l["may_chon"] as? String ?? ""), m.duong != duong {
            return ("\(m.ten) lỗi: \(lyDoNgan(l["loi_" + m.duong] as? String ?? "", m)) → \(ten)", true)
        }
        return (String(format: "%.1fs", Double(l["ms"] as? Int ?? 0) / 1000).replacingOccurrences(of: ".", with: ",") + " · " + ten, false)
    }
    static func ghiLuot(_ l: [String: Any]) {
        guard var d = try? JSONSerialization.data(withJSONObject: l) else { return }
        d.append(10)
        if let h = try? FileHandle(forWritingTo: fLuot) { h.seekToEndOfFile(); h.write(d); try? h.close() } else { try? d.write(to: fLuot) }
    }
    static func luotGanDay(_ n: Int) -> [[String: Any]] {
        guard let s = try? String(contentsOf: fLuot, encoding: .utf8) else { return [] }
        return s.split(separator: "\n").suffix(n).compactMap { (try? JSONSerialization.jsonObject(with: Data($0.utf8))) as? [String: Any] }
    }
    static func trangThai() -> [String: Any] {
        let ls = luotGanDay(200), tot = ls.filter { $0["ok"] as? Bool == true }, nhanh = tot.filter { $0["duong"] as? String == "nhanh" }
        let ds = docSo(), tong = ((try? String(contentsOf: fLuot, encoding: .utf8))?.split(separator: "\n").count) ?? 0
        var r: [String: Any] = ["tong_luot": tong, "bai_bat": ds.filter { $0.bat }.count, "bai_tong": ds.count]
        if let h = ds.map({ $0.ngay }).max() { r["hoc_cuoi"] = h }
        if !tot.isEmpty { r["ms_tb"] = tot.reduce(0) { $0 + ($1["ms"] as? Int ?? 0) } / tot.count; r["ti_le_nhanh"] = 100 * nhanh.count / tot.count }
        // So từng bộ máy bằng số thật (200 lượt gần nhất): số lượt trả chữ, thời gian TB, số lần hỏng.
        var may: [String: Any] = [:]
        for d in ["claude", "nhanh", "whisper"] {
            let ok = tot.filter { $0["duong"] as? String == d }, hong = ls.filter { $0["loi_" + d] != nil }.count
            if ok.isEmpty && hong == 0 { continue }
            may[d == "nhanh" ? "chatgpt" : d] = ["luot": ok.count, "hong": hong, "ms_tb": ok.isEmpty ? 0 : ok.reduce(0) { $0 + ($1["ms"] as? Int ?? 0) } / ok.count]
        }
        r["may"] = may; r["may_chon"] = mayChon.rawValue
        let p = phimNoi, so = soPhim(p); r["phim"] = ["ten": p.ten, "luot": so.luot, "nham": so.nham]
        return r
    }
}

// ---------- Nhận "Shift bấm 2 lần" / "Shift 1 lần" (thuần logic để test) ----------
// 1 lần chạm = nhấn rồi nhả Shift trong ≤0,35s, không kèm phím/phím bổ trợ nào khác.
// 2 lần chạm cách nhau ≤0,4s (không gõ gì ở giữa) = cham2. Gõ chữ có Shift (chữ hoa) không bao giờ tính.
struct BoShift {
    enum Kq { case khong, cham1, cham2 }
    var nhanLuc: Double? = nil, lanLan = false, chamCuoi: Double = -100
    mutating func shift(xuong: Bool, t: Double, phimBoTroKhac: Bool = false) -> Kq {
        if xuong { nhanLuc = t; lanLan = phimBoTroKhac; return .khong }
        guard let n = nhanLuc else { return .khong }
        nhanLuc = nil
        if lanLan || phimBoTroKhac || t - n > 0.35 { chamCuoi = -100; return .khong }
        if t - chamCuoi <= 0.4 { chamCuoi = -100; return .cham2 }
        chamCuoi = t; return .cham1
    }
    mutating func phimKhac() { if nhanLuc != nil { lanLan = true }; chamCuoi = -100 }
}
