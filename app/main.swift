// Nguyễn Đức Mic 2.4 — nói thành chữ, dán vào đúng chỗ con trỏ.
// Bắt đầu: bấm Shift 2 lần (hoặc ⌃⌥Space) -> ô micro hiện cạnh con trỏ. Bấm icon = menu chọn bộ máy (Claude / ChatGPT) và đổi phím để nói.
// Dừng: bấm Shift 1 lần (hoặc bấm icon / ⌃⌥Space). Esc = huỷ. Chép lời ~1s qua micro Claude hoặc ChatGPT rồi tự dán.
// Shift là phím mặc định; người dùng đổi được sang phím khác (Phim.swift: luật + bộ nhận phím, ChonPhim.swift: cửa sổ chọn).
import AppKit
import AVFoundation
import Carbon.HIToolbox

let CO = CGFloat(68)
let ANH: NSImage? = Bundle.main.url(forResource: "anh-dai-dien", withExtension: "png").flatMap { NSImage(contentsOf: $0) }   // ảnh chân dung; thiếu thì vẽ micro như cũ
let XANH = NSColor(calibratedRed: 0.10, green: 0.45, blue: 0.98, alpha: 1)
let XANH_DAM = NSColor(calibratedRed: 0.05, green: 0.28, blue: 0.75, alpha: 1)
let DAU_APP: Int64 = 0x4D49_4343   // đánh dấu phím do app tự gửi lại, để không bắt lại chính nó
let TIN_MO = "com.nguyenduc.mic.mo"
let NHAN_LAUNCHD = "com.nguyenduc.mic"   // LaunchAgent giữ app luôn chạy (KeepAlive), cài bởi cai-dat.sh

func veBieuTuong(_ ten: String, _ o: NSRect, co: CGFloat) {
    guard let img = NSImage(systemSymbolName: ten, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: co, weight: .semibold)) else { return }
    let t = NSImage(size: img.size, flipped: false) { r in img.draw(in: r); NSColor.white.set(); r.fill(using: .sourceAtop); return true }
    t.draw(in: NSRect(x: o.midX - img.size.width / 2, y: o.midY - img.size.height / 2, width: img.size.width, height: img.size.height))
}

final class Panel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    static func tao(_ r: NSRect) -> Panel {
        let p = Panel(contentRect: r, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.level = .statusBar; p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false
        p.hidesOnDeactivate = false; p.becomesKeyOnlyIfNeeded = true; p.ignoresMouseEvents = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        return p
    }
}

enum TT { case nghi, ghi, chep, xong, loi, thay }   // thay = chép được nhưng bằng bộ máy dự phòng

// ---------- icon nổi (xanh dương) ----------
final class MicView: NSView {
    var tt: TT = .nghi { didSet { needsDisplay = true } }
    var nhan = "" { didSet { needsDisplay = true } }
    var nhip: CGFloat = 0
    var bam: ((NSEvent) -> Void)?, menuFn: (() -> NSMenu)?
    private var diemDau: NSPoint = .zero, keo = false
    override func draw(_ r: NSRect) {
        let o = NSRect(x: (bounds.width - CO) / 2, y: bounds.height - CO - 4, width: CO, height: CO)
        let mau: NSColor = tt == .ghi ? .systemRed : tt == .chep || tt == .thay ? .systemOrange : tt == .xong ? .systemGreen : tt == .loi ? .systemYellow : XANH
        if tt == .ghi { let d = 4 + 5 * nhip; mau.withAlphaComponent(0.3).setFill(); NSBezierPath(ovalIn: o.insetBy(dx: -d / 2, dy: -d / 2)).fill() }
        let tron = NSBezierPath(ovalIn: o)
        if tt == .nghi { NSGradient(starting: XANH, ending: XANH_DAM)!.draw(in: tron, angle: -90) } else { mau.setFill(); tron.fill() }
        NSColor.white.withAlphaComponent(0.55).setStroke(); let v = NSBezierPath(ovalIn: o.insetBy(dx: 1, dy: 1)); v.lineWidth = 1.5; v.stroke()
        let ten = ["mic.fill", "stop.fill", "ellipsis", "checkmark", "exclamationmark", "exclamationmark"][[TT.nghi, .ghi, .chep, .xong, .loi, .thay].firstIndex(of: tt)!]
        if let anh = ANH {   // ảnh chân dung + viền màu trạng thái + huy hiệu micro ở góc dưới phải
            NSColor.white.setFill(); NSBezierPath(ovalIn: o.insetBy(dx: 3.5, dy: 3.5)).fill()
            let h = o.insetBy(dx: 5, dy: 5)
            NSGraphicsContext.saveGraphicsState(); NSBezierPath(ovalIn: h).addClip()
            anh.draw(in: h, from: .zero, operation: .sourceOver, fraction: 1); NSGraphicsContext.restoreGraphicsState()
            let hieu = NSRect(x: o.maxX - 25, y: o.minY, width: 25, height: 25)
            NSColor.white.setFill(); NSBezierPath(ovalIn: hieu).fill()
            mau.setFill(); NSBezierPath(ovalIn: hieu.insetBy(dx: 2, dy: 2)).fill()
            veBieuTuong(ten, hieu, co: 12)
        } else { veBieuTuong(ten, o, co: 24) }
        if !nhan.isEmpty {
            let s = NSAttributedString(string: nhan, attributes: [.font: NSFont.systemFont(ofSize: 10, weight: .semibold), .foregroundColor: NSColor.white]), sz = s.size()
            let k = NSRect(x: (bounds.width - sz.width) / 2 - 6, y: 2, width: sz.width + 12, height: sz.height + 4)
            NSColor.black.withAlphaComponent(0.7).setFill(); NSBezierPath(roundedRect: k, xRadius: 7, yRadius: 7).fill()
            s.draw(at: NSPoint(x: k.minX + 6, y: k.minY + 2))
        }
    }
    override func mouseDown(with e: NSEvent) { diemDau = NSEvent.mouseLocation; keo = false }
    override func mouseDragged(with e: NSEvent) {
        let p = NSEvent.mouseLocation, dx = p.x - diemDau.x, dy = p.y - diemDau.y
        if !keo && abs(dx) + abs(dy) < 4 { return }
        keo = true; guard let w = window else { return }
        w.setFrameOrigin(NSPoint(x: w.frame.origin.x + dx, y: w.frame.origin.y + dy)); diemDau = p
    }
    override func mouseUp(with e: NSEvent) {
        if keo, let w = window { UserDefaults.standard.set(NSStringFromPoint(w.frame.origin), forKey: "viTri"); return }
        bam?(e)
    }
    override func rightMouseDown(with e: NSEvent) { if let m = menuFn?() { NSMenu.popUpContextMenu(m, with: e, for: self) } }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
}

// ---------- ô micro nhỏ cạnh con trỏ ----------
final class PillView: NSView {
    var tt: TT = .ghi { didSet { needsDisplay = true } }
    var chu = "" { didSet { needsDisplay = true } }
    var nhip: CGFloat = 0.5
    override func draw(_ r: NSRect) {
        let k = bounds.insetBy(dx: 1, dy: 1)
        let mau: NSColor = tt == .chep || tt == .thay ? .systemOrange : tt == .xong ? .systemGreen : tt == .loi ? .systemRed : XANH
        mau.withAlphaComponent(0.96).setFill(); NSBezierPath(roundedRect: k, xRadius: k.height / 2, yRadius: k.height / 2).fill()
        let tron = NSRect(x: 5, y: (bounds.height - 22) / 2, width: 22, height: 22)
        NSColor.white.withAlphaComponent(tt == .ghi ? 0.25 + 0.35 * nhip : 0.25).setFill(); NSBezierPath(ovalIn: tron).fill()
        veBieuTuong(tt == .xong ? "checkmark" : tt == .loi || tt == .thay ? "exclamationmark" : tt == .chep ? "ellipsis" : "mic.fill", tron, co: 12)
        NSAttributedString(string: chu, attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.white])
            .draw(at: NSPoint(x: 33, y: (bounds.height - 15) / 2))
    }
}

// ---------- cửa sổ hướng dẫn lần đầu ----------
final class HuongDan: NSObject {
    var w: NSWindow!, dong: [(NSTextField, NSButton)] = [], hen: Timer?
    let tieu = NSTextField(wrappingLabelWithString: "")
    weak var app: App?
    func hien() {
        if w == nil {
            w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 300), styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = "Nguyễn Đức Mic — cài đặt lần đầu"; w.isReleasedWhenClosed = false
            let st = NSStackView(); st.orientation = .vertical; st.alignment = .leading; st.spacing = 14
            st.edgeInsets = NSEdgeInsets(top: 20, left: 22, bottom: 20, right: 22)
            tieu.font = .systemFont(ofSize: 13); st.addArrangedSubview(tieu); tieu.widthAnchor.constraint(equalToConstant: 476).isActive = true
            for (i, (ten, nut)) in [("1. Tài khoản Claude hoặc ChatGPT", "Đăng nhập"), ("2. Cho phép dùng Micro", "Cho phép"),
                                    ("3. Cho phép Trợ năng (để nghe phím và dán chữ)", "Mở Cài đặt")].enumerated() {
                let hang = NSStackView(); hang.orientation = .horizontal; hang.spacing = 10
                let nhan = NSTextField(labelWithString: ten); nhan.font = .systemFont(ofSize: 13, weight: .medium)
                nhan.widthAnchor.constraint(equalToConstant: 360).isActive = true
                let b = NSButton(title: nut, target: self, action: #selector(bam(_:))); b.tag = i; b.bezelStyle = .rounded
                hang.addArrangedSubview(nhan); hang.addArrangedSubview(b); st.addArrangedSubview(hang); dong.append((nhan, b))
            }
            let xong = NSButton(title: "Xong", target: self, action: #selector(dongCuaSo)); xong.bezelStyle = .rounded; xong.keyEquivalent = "\r"
            st.addArrangedSubview(xong)
            w.contentView = st; w.center()
        }
        capNhat(); NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
        hen?.invalidate(); hen = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.capNhat() }
    }
    func capNhat() {
        let ok = [Loi.daDangNhap || Loi.coMay(.claude), AVCaptureDevice.authorizationStatus(for: .audio) == .authorized, AXIsProcessTrusted()]
        let p = app?.phim ?? .macDinh
        tieu.stringValue = "Nói thành chữ ở bất kỳ ô nhập nào: \(p.cachNoi) để bắt đầu nói, bấm \(p.tenNgan) \(p.don == nil ? "lần nữa" : "1 lần") để dừng — chữ tự điền vào chỗ con trỏ. Muốn đổi phím: bấm icon micro › Phím để nói.\nCần 3 bước dưới đây (làm 1 lần):"
        let goc = [Loi.coMay(.claude) ? "1. Micro Claude đã có token" + (Loi.daDangNhap ? " · ChatGPT đã đăng nhập" : "") : "1. Đăng nhập tài khoản ChatGPT (hoặc thêm token Claude ở menu)", "2. Cho phép dùng Micro", "3. Cho phép Trợ năng (để nghe phím và dán chữ)"]
        for (i, (n, b)) in dong.enumerated() { n.stringValue = (ok[i] ? "✅ " : "⬜️ ") + goc[i]; b.isEnabled = !ok[i] || i == 0
            if i == 0 { b.title = Loi.daDangNhap ? "ChatGPT lại" : (app?.dangDangNhap == true ? "Đang chờ…" : "Đăng nhập ChatGPT") } }
        app?.thuBatPhim()
    }
    @objc func bam(_ b: NSButton) {
        switch b.tag {
        case 0: app?.dangNhap()
        case 1:
            if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined { AVCaptureDevice.requestAccess(for: .audio) { _ in } }
            else { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!) }
        default:
            _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        }
    }
    @objc func dongCuaSo() { hen?.invalidate(); w.close() }
}

// ---------- app ----------
final class App: NSObject, NSApplicationDelegate {
    var icon: Panel!, view: MicView!, pill: Panel!, pillV: PillView!, menuBar: NSStatusItem!
    var rec: AVAudioRecorder?, fileGhi: URL?, batDau = Date(), nhipT: Timer?, hen: Timer?
    var luotCuoi: [String: Any]?
    var tap: CFMachPort?, boPhim = BoPhim(), lanPhimCuoi: String?, henPhim: Timer?
    var phimBat: Phim?   // phím đã bật lượt nói đang ghi (nil = bật từ menu)
    let chonPhim = ChonPhim()
    var phim: Phim { boPhim.phim }
    var phienLogin: Loi.CodexPhien?, dangDangNhap = false
    var claudeKN: Loi.ClaudeKetNoi?, henTamTat: Timer?
    let huongDan = HuongDan()
    var tt: TT = .nghi { didSet { view.tt = tt; pillV.tt = tt } }
    let ud = UserDefaults.standard

    func applicationDidFinishLaunching(_ n: Notification) {
        ud.register(defaults: ["phimShift": true, "hienIcon": true])
        let w = CGFloat(110), h = CO + 30, man = NSScreen.main!.visibleFrame
        var o = NSPoint(x: man.maxX - w - 24, y: man.minY + 120)
        if let s = ud.string(forKey: "viTri") { o = NSPointFromString(s) }
        icon = Panel.tao(NSRect(origin: o, size: NSSize(width: w, height: h)))
        view = MicView(frame: NSRect(x: 0, y: 0, width: w, height: h))
        view.bam = { [weak self] e in self?.bamIcon(e) }; view.menuFn = { [weak self] in self?.taoMenu() ?? NSMenu() }
        apPhim(Loi.phimNoi); chonPhim.xong = { [weak self] p in self?.datPhim(p) }
        icon.contentView = view
        if !NSScreen.screens.contains(where: { $0.frame.intersects(icon.frame) }) { icon.setFrameOrigin(NSPoint(x: man.maxX - w - 24, y: man.minY + 120)) }
        if ud.bool(forKey: "hienIcon") { icon.orderFrontRegardless() }

        pill = Panel.tao(NSRect(x: 0, y: 0, width: 190, height: 32)); pill.ignoresMouseEvents = true
        pillV = PillView(frame: NSRect(x: 0, y: 0, width: 190, height: 32)); pill.contentView = pillV

        menuBar = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        menuBar.button?.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Nguyễn Đức Mic")
        menuBar.button?.target = self; menuBar.button?.action = #selector(moMenuBar)

        dangKyPhimTat(); huongDan.app = self; thuBatPhim()
        henPhim = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.thuBatPhim()   // vừa cấp quyền là chạy, không cần mở lại app
            let p = Loi.phimNoi; if let s = self, p != s.phim { s.apPhim(p) }   // cau-hinh.json vừa được sửa từ ngoài
        }
        // Mở app lần nữa (Finder/Spotlight) khi đang chạy = bật lại ngay nếu đang tạm tắt.
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name(TIN_MO), object: nil, queue: .main) { [weak self] _ in self?.moLai() }
        if ud.double(forKey: "tamTatDen") > Date().timeIntervalSince1970 { apTamTat(); return }
        if !(Loi.daDangNhap || Loi.coMay(.claude)) || AVCaptureDevice.authorizationStatus(for: .audio) != .authorized || !AXIsProcessTrusted() { huongDan.hien() }
    }
    /// Mở app từ Finder/Spotlight khi đang chạy: macOS không chạy bản thứ 2 (nên không có TIN_MO) mà gọi vào đây.
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { moLai(); return false }
    var dangTamTat: Bool { ud.double(forKey: "tamTatDen") > Date().timeIntervalSince1970 }
    /// Bấm icon: đang nghe thì dừng & điền; còn lại mở menu (chọn bộ máy, dạy từ, …).
    func bamIcon(_ e: NSEvent) {
        if tt == .ghi { dungGhi(); return }
        NSMenu.popUpContextMenu(taoMenu(), with: e, for: view)
    }
    // ----- tạm tắt (app luôn được launchd chạy lại khi bị tắt, nên "tắt" = ẩn có hẹn giờ) -----
    @objc func tamTat1h() { ud.set(Date().timeIntervalSince1970 + 3600, forKey: "tamTatDen"); apTamTat() }
    func apTamTat() {
        if tt == .ghi { huyGhi() }
        icon.orderOut(nil); menuBar.isVisible = false
        henTamTat?.invalidate()
        henTamTat = Timer.scheduledTimer(withTimeInterval: max(1, ud.double(forKey: "tamTatDen") - Date().timeIntervalSince1970), repeats: false) { [weak self] _ in self?.moLai() }
    }
    func moLai() {
        henTamTat?.invalidate(); ud.removeObject(forKey: "tamTatDen")
        menuBar.isVisible = true; if ud.bool(forKey: "hienIcon") { icon.orderFrontRegardless() }
    }
    @objc func moMenuBar() { menuBar.menu = taoMenu(); menuBar.button?.performClick(nil); menuBar.menu = nil }

    // ----- ⌃⌥Space -----
    func dangKyPhimTat() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, u in
            let me = Unmanaged<App>.fromOpaque(u!).takeUnretainedValue(); DispatchQueue.main.async { if !me.dangTamTat && !me.chonPhim.dangNghe { me.batTat(.PHU) } }; return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
        var ref: EventHotKeyRef?
        RegisterEventHotKey(UInt32(kVK_Space), UInt32(controlKey | optionKey), EventHotKeyID(signature: 0x4D49_4343, id: 1), GetApplicationEventTarget(), 0, &ref)
    }

    // ----- phím để nói: mặc định Shift ×2 = nói, Shift ×1 = dừng & điền (cần quyền Trợ năng) -----
    func apPhim(_ p: Phim) {
        boPhim = BoPhim(phim: p, bat: ud.bool(forKey: "phimShift"))   // "phimShift" = bật/tắt phím, giữ tên cũ để không mất lựa chọn của người dùng
        datChuThich(); ghiChanDoan()
    }
    func datChuThich() { view.toolTip = "\(phim.ten): \(phim.cachBam.lowercased()) · bấm icon để chọn bộ máy Claude/ChatGPT và đổi phím" }
    func datPhim(_ p: Phim) {
        Loi.datPhimNoi(p); ud.set(true, forKey: "phimShift"); apPhim(p)
        if tt != .ghi && tt != .chep { baoXong("Phím: \(p.tenNgan)", loi: false) }
    }
    /// Ghi kết quả lượt vừa bật bằng phím (nhầm = bật rồi huỷ ngay, hoặc không có tiếng nói). Trả câu nhắc khi phím này hay bị bật nhầm.
    func doPhim(nham: Bool) -> String? {
        guard let p = phimBat else { return nil }
        phimBat = nil; return Loi.demPhim(p, nham: nham) ? "\(p.tenNgan) hay bật nhầm, bấm icon để đổi" : nil
    }
    func nhacDoiPhim(_ s: String) { baoXong(s, loi: true); view.nhan = "đổi phím?" }   // câu dài nằm ở ô cạnh con trỏ, nhãn dưới icon chỉ đủ chỗ vài chữ
    var cachDung: String { (boPhim.bat && tap != nil ? phim.tenNgan : "bấm icon") + " để dừng" }   // chữ trong ô micro
    func thuBatPhim() {
        defer { ghiChanDoan() }
        guard tap == nil, AXIsProcessTrusted() else { return }
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue) | CGEventMask(1 << CGEventType.keyUp.rawValue) | CGEventMask(1 << CGEventType.flagsChanged.rawValue) | CGEventMask(1 << Phim.LOAI_NHAC.rawValue)
        tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask, callback: { _, type, ev, u in
            let me = Unmanaged<App>.fromOpaque(u!).takeUnretainedValue()
            return me.xuLyPhim(type, ev)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque())
        guard let t = tap else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, t, 0), .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
    }
    /// Bằng chứng cho người hỗ trợ: app đang có quyền gì, đã nghe được phím chưa.
    var chanDoanCu = ""
    func ghiChanDoan() {
        let khoa = "\(AXIsProcessTrusted())\(tap != nil)\(boPhim.bat)\(phim.ten)\(AVCaptureDevice.authorizationStatus(for: .audio).rawValue)\(Loi.daDangNhap)\(lanPhimCuoi ?? "")"
        guard khoa != chanDoanCu else { return }   // chỉ ghi khi có thay đổi
        chanDoanCu = khoa
        Loi.ghiJson(Loi.thuMuc.appendingPathComponent("chan-doan-app.json"), [
            "t": Loi.iso(), "tro_nang": AXIsProcessTrusted(), "nghe_phim": tap != nil, "phim": phim.ten, "phim_bat": boPhim.bat,
            "micro": AVCaptureDevice.authorizationStatus(for: .audio) == .authorized, "dang_nhap": Loi.daDangNhap,
            "phim_nhan_lan_cuoi": lanPhimCuoi ?? ""])
    }
    func gui(_ e: CGEvent) { e.setIntegerValueField(.eventSourceUserData, value: DAU_APP); e.post(tap: .cgSessionEventTap) }
    func xuLyPhim(_ type: CGEventType, _ ev: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }; return Unmanaged.passUnretained(ev) }
        if ev.getIntegerValueField(.eventSourceUserData) == DAU_APP || dangTamTat { return Unmanaged.passUnretained(ev) }
        if chonPhim.dangNghe { return chonPhim.nhan(type, ev) ? nil : Unmanaged.passUnretained(ev) }   // đang mở cửa sổ chọn phím
        var viec = BoPhim.Viec.khong, nuot = false
        if type == Phim.LOAI_NHAC {   // phím âm lượng, độ sáng, nhạc
            guard let n = Phim.phimNhac(ev) else { return Unmanaged.passUnretained(ev) }
            if n.xuong { (viec, nuot) = boPhim.xuong(n.ma, ev.flags, lap: n.lap, dangGhi: tt == .ghi) } else { nuot = boPhim.len(n.ma) }
            if viec != .khong { DispatchQueue.main.async { self.lam(viec) } }
            return nuot ? nil : Unmanaged.passUnretained(ev)
        }
        let ma = ev.getIntegerValueField(.keyboardEventKeycode)
        switch type {
        case .flagsChanged: viec = boPhim.doiCo(ma, ev.flags, t: ProcessInfo.processInfo.systemUptime, chuot: soLanBamChuot())
        case .keyUp: nuot = boPhim.len(ma)
        default: (viec, nuot) = boPhim.xuong(ma, ev.flags, lap: ev.getIntegerValueField(.keyboardEventAutorepeat) != 0, dangGhi: tt == .ghi)
        }
        if viec != .khong { DispatchQueue.main.async { self.lam(viec) } }
        return nuot ? nil : Unmanaged.passUnretained(ev)
    }
    func soLanBamChuot() -> UInt32 {
        [CGEventType.leftMouseDown, .rightMouseDown, .otherMouseDown].reduce(0) { $0 &+ CGEventSource.counterForEventType(.combinedSessionState, eventType: $1) }
    }
    func lam(_ viec: BoPhim.Viec) {
        if viec == .huy { huyGhi(); return }                                   // Esc
        lanPhimCuoi = Loi.iso(); ghiChanDoan()
        if viec == .bam { batTat(phim) }                                       // phím F / tổ hợp: 1 lần = nói, 1 lần nữa = dừng & điền
        else if tt == .ghi { dungGhi() }                                       // Shift 1 lần khi đang nghe = dừng & điền
        else if viec == .cham2 && tt != .chep { batGhi(phim) }                 // Shift 2 lần = bắt đầu nói
    }

    // ----- vị trí con trỏ chữ (Trợ năng); không có thì cạnh chuột -----
    func viTriConTro() -> NSRect {
        let sys = AXUIElementCreateSystemWide(), H = NSScreen.screens.first?.frame.height ?? 0
        func doi(_ r: CGRect) -> NSRect { NSRect(x: r.minX, y: H - r.maxY, width: r.width, height: r.height) }
        var f: CFTypeRef?
        if AXUIElementCopyAttributeValue(sys, kAXFocusedUIElementAttribute as CFString, &f) == .success, let f = f, CFGetTypeID(f) == AXUIElementGetTypeID() {
            let el = f as! AXUIElement
            var rg: CFTypeRef?, b: CFTypeRef?
            if AXUIElementCopyAttributeValue(el, kAXSelectedTextRangeAttribute as CFString, &rg) == .success, let rg = rg,
               AXUIElementCopyParameterizedAttributeValue(el, kAXBoundsForRangeParameterizedAttribute as CFString, rg, &b) == .success, let b = b,
               CFGetTypeID(b) == AXValueGetTypeID() {
                var r = CGRect.zero
                if AXValueGetValue(b as! AXValue, .cgRect, &r), r.height > 0, r.origin != .zero { return doi(r) }
            }
            var p: CFTypeRef?, s: CFTypeRef?, pt = CGPoint.zero, sz = CGSize.zero
            if AXUIElementCopyAttributeValue(el, kAXPositionAttribute as CFString, &p) == .success, let p = p,
               AXUIElementCopyAttributeValue(el, kAXSizeAttribute as CFString, &s) == .success, let s = s,
               AXValueGetValue(p as! AXValue, .cgPoint, &pt), AXValueGetValue(s as! AXValue, .cgSize, &sz), sz.height > 0, sz.height < 400 {
                return doi(CGRect(x: pt.x + 4, y: pt.y, width: 2, height: sz.height))
            }
        }
        let m = NSEvent.mouseLocation; return NSRect(x: m.x + 12, y: m.y - 24, width: 2, height: 18)
    }
    func hienPill(_ chu: String) {
        pillV.chu = chu
        let rong = min(480, (chu as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 12, weight: .semibold)]).width + 46)
        if !pill.isVisible {
            let c = viTriConTro(), man = NSScreen.screens.first { $0.frame.contains(c.origin) }?.visibleFrame ?? NSScreen.main!.visibleFrame
            var o = NSPoint(x: c.minX - 4, y: c.maxY + 6)
            if o.y + 32 > man.maxY { o.y = c.minY - 38 }
            o.x = min(max(o.x, man.minX + 4), man.maxX - rong - 4)
            pill.setFrame(NSRect(x: o.x, y: o.y, width: rong, height: 32), display: true); pill.orderFrontRegardless()
        } else {   // chữ dài ra thì ô nở sang phải: kéo lại để không tràn mép màn hình
            var f = pill.frame; f.size.width = rong
            if let man = pill.screen?.visibleFrame { f.origin.x = max(man.minX + 4, min(f.origin.x, man.maxX - rong - 4)) }
            pill.setFrame(f, display: true)
        }
        pillV.frame = NSRect(x: 0, y: 0, width: rong, height: 32)
    }

    // ----- ghi âm -----
    func batTat(_ bang: Phim) { switch tt { case .ghi: dungGhi(); case .chep: NSSound.beep(); default: batGhi(bang) } }
    func batGhi(_ bang: Phim? = nil) {   // bang: phím đã bấm; nil = bật từ menu
        guard Loi.daDangNhap || Loi.coMay(.claude) || Loi.timWhisper() != nil else { huongDan.hien(); return }
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else {
            if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
                AVCaptureDevice.requestAccess(for: .audio) { ok in DispatchQueue.main.async { if ok { self.batGhi(bang) } } }
            } else { huongDan.hien() }
            return
        }
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("mic-\(UUID().uuidString).wav")
        let set: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16000, AVNumberOfChannelsKey: 1,
                                  AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false]
        guard let r = try? AVAudioRecorder(url: f, settings: set), r.record() else { baoXong("Không mở được micro", loi: true); return }
        rec = r; r.isMeteringEnabled = true; fileGhi = f; batDau = Date(); hen?.invalidate(); tt = .ghi; phimBat = bang
        claudeKN?.dong(); claudeKN = Loi.mayChon == .claude ? Loi.ClaudeKetNoi() : nil   // mở sẵn kết nối Claude trong lúc nói -> dừng là có chữ ngay
        view.nhan = "0s"; hienPill("Đang nghe… " + cachDung)
        nhipT?.invalidate()
        nhipT = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            guard let s = self, let r = s.rec else { return }
            r.updateMeters(); let m = CGFloat(max(0, min(1, (r.averagePower(forChannel: 0) + 50) / 50)))
            s.view.nhip = m; s.pillV.nhip = m; s.pillV.needsDisplay = true
            let g = Int(Date().timeIntervalSince(s.batDau)); s.view.nhan = "\(g)s · bấm để dừng"
            s.pillV.chu = String(format: "%d:%02d · ", g / 60, g % 60) + s.cachDung
            if g >= 300 { s.dungGhi() }   // tối đa 5 phút
        }
    }
    @objc func huyGhi() {
        nhipT?.invalidate(); rec?.stop(); rec = nil; claudeKN?.dong(); claudeKN = nil
        if let f = fileGhi { try? FileManager.default.removeItem(at: f) }
        let nhac = doPhim(nham: Date().timeIntervalSince(batDau) <= 2)   // nói lâu hơn rồi mới huỷ là đổi ý, không phải bật nhầm
        tt = .nghi; view.nhan = ""; pill.orderOut(nil)
        if let n = nhac { nhacDoiPhim(n) }
    }
    func dungGhi() {
        nhipT?.invalidate(); rec?.stop(); rec = nil
        guard let f = fileGhi else { return }
        if Date().timeIntervalSince(batDau) < 0.6 { huyGhi(); return }
        tt = .chep; view.nhan = "đang chép…"; hienPill("Đang chép lời…")
        let appDich = NSWorkspace.shared.frontmostApplication, kn = claudeKN, bang = phimBat?.ten ?? "menu"; claudeKN = nil
        DispatchQueue.global().async {
            let j = Loi.chep(f, app: appDich?.localizedName ?? "", phim: bang, ketNoi: kn)
            try? FileManager.default.removeItem(at: f)
            DispatchQueue.main.async {
                guard j["ok"] as? Bool == true, let text = j["text"] as? String, !text.isEmpty else {
                    let loi = (j["loi"] as? String) ?? "Không nghe rõ", nhac = self.doPhim(nham: loi == "Không nghe rõ"); self.view.toolTip = loi
                    if let n = nhac { self.nhacDoiPhim(n) } else { self.baoXong(loi.count > 30 ? "Lỗi chép lời — xem menu Trạng thái" : loi, loi: true) }
                    return
                }
                self.luotCuoi = j; _ = self.doPhim(nham: false)
                let thay = (j["thay"] as? [Any])?.count ?? 0, nhan = Loi.nhanLuot(j)
                let daDan = self.dan(text, vao: appDich)
                self.baoXong(nhan.chu + (thay > 0 ? " · áp \(thay) từ" : "") + (daDan ? "" : " · ⌘V để dán"), loi: false, thay: nhan.thay)
                if nhan.thay, let m = Loi.May(rawValue: j["may_chon"] as? String ?? "") {   // nhãn dưới icon chỉ đủ chỗ vài chữ
                    self.view.nhan = "\(m.ten) lỗi"; self.view.toolTip = j["loi_" + m.duong] as? String
                } else { self.datChuThich() }
            }
        }
    }
    func dan(_ text: String, vao app: NSRunningApplication?) -> Bool {
        let pb = NSPasteboard.general
        let cu = (pb.pasteboardItems ?? []).map { it -> NSPasteboardItem in
            let m = NSPasteboardItem(); for t in it.types { if let d = it.data(forType: t) { m.setData(d, forType: t) } }; return m }
        pb.clearContents(); pb.setString(text, forType: .string)
        guard AXIsProcessTrusted() else { return false }   // chưa có Trợ năng: chữ nằm sẵn trong clipboard
        if let a = app, a != NSWorkspace.shared.frontmostApplication { a.activate() }
        let xuong = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true)
        let len = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false)
        xuong?.flags = .maskCommand; len?.flags = .maskCommand
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            if let x = xuong { self.gui(x) }; if let l = len { self.gui(l) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { if !cu.isEmpty { pb.clearContents(); pb.writeObjects(cu) } }
        }
        return true
    }
    func baoXong(_ s: String, loi: Bool, thay: Bool = false) {
        tt = loi ? .loi : thay ? .thay : .xong; view.nhan = s
        if pill.isVisible || loi || thay { hienPill(loi || thay ? s : "✓ " + s) }
        hen?.invalidate()
        hen = Timer.scheduledTimer(withTimeInterval: loi || thay ? 4 : 1.6, repeats: false) { [weak self] _ in
            guard let me = self, me.tt != .ghi else { return }
            me.tt = .nghi; me.view.nhan = ""; me.pill.orderOut(nil) }
    }

    // ----- đăng nhập ChatGPT (qua Codex — client chính thức của OpenAI) -----
    func dangNhap() {
        guard let bin = Loi.timCodex() else {
            thongBao("Cần app ChatGPT hoặc Codex", "Nguyễn Đức Mic đăng nhập ChatGPT qua Codex của OpenAI.\n\nCài 1 trong 2:\n• App ChatGPT cho Mac (bản mới): https://chatgpt.com/download\n• Hoặc trong Terminal: npm i -g @openai/codex\n\nCài xong bấm Đăng nhập lại.")
            return
        }
        phienLogin?.dong()
        guard let c = Loi.CodexPhien(bin) else { thongBao("Không mở được Codex", bin); return }
        phienLogin = c; dangDangNhap = true
        c.nhan = { [weak self] e in
            guard e["method"] as? String == "account/login/completed" else { return }
            let ok = (e["params"] as? [String: Any])?["success"] as? Bool == true
            DispatchQueue.main.async {
                self?.dangDangNhap = false; self?.phienLogin?.dong(); self?.phienLogin = nil
                self?.thongBao(ok ? "Đã đăng nhập ChatGPT ✅" : "Đăng nhập chưa xong", ok ? "Giờ \(self?.phim.cachNoi ?? "") ở ô nhập bất kỳ để nói." : ((e["params"] as? [String: Any])?["error"] as? String ?? "Thử lại."))
                self?.huongDan.capNhat()
            }
        }
        c.khoiDong {
            c.goi("account/login/start", ["type": "chatgpt"]) { [weak self] e in
                DispatchQueue.main.async {
                    if let u = (e["result"] as? [String: Any])?["authUrl"] as? String, let url = URL(string: u) { NSWorkspace.shared.open(url) }
                    else { self?.dangDangNhap = false; self?.thongBao("Không bắt đầu được đăng nhập", ((e["error"] as? [String: Any])?["message"] as? String) ?? "Thử lại.") }
                }
            }
        }
    }

    // ----- menu -----
    func taoMenu() -> NSMenu {
        let m = NSMenu()
        func muc(_ t: String, _ s: Selector?, bat: Bool = true, on: Bool? = nil) {
            let i = NSMenuItem(title: t, action: s, keyEquivalent: ""); i.target = self; i.isEnabled = bat && s != nil
            if let o = on { i.state = o ? .on : .off }; m.addItem(i)
        }
        if tt == .ghi { muc("Huỷ ghi âm (Esc)", #selector(huyGhi)); m.addItem(.separator()) }
        muc("Bộ máy chép lời:", nil)
        let chon = Loi.mayChon
        for may in Loi.May.allCases {
            let ghiChu = Loi.coMay(may) ? (may == .claude ? "Anthropic" : "OpenAI") : (may == .claude ? "chưa có token" : "chưa đăng nhập")
            let i = NSMenuItem(title: "   \(may.ten)  (\(ghiChu))", action: #selector(chonMay(_:)), keyEquivalent: ""); i.target = self
            i.representedObject = may.rawValue; i.state = may == chon ? .on : .off; m.addItem(i)
        }
        muc("   Hỏng thì tự dùng \(chon.khac.ten)" + (Loi.timWhisper() != nil ? ", rồi whisper tại máy" : " (chưa cài whisper tại máy)"), nil)
        m.addItem(.separator())
        if tap == nil { muc("⚠️ Phím để nói chưa chạy — cần quyền Trợ năng", #selector(moHuongDan)) }
        else if tt != .ghi {   // không gắn việc cho dòng này: có việc thì bấm vào là chạy việc đó, không mở menu con
            let i = NSMenuItem(title: "Phím để nói: " + (boPhim.bat ? phim.ten : "đang tắt"), action: nil, keyEquivalent: ""); i.submenu = menuPhim(); m.addItem(i)
        }
        if tt != .ghi { muc("Bắt đầu nói" + (boPhim.bat && tap != nil ? " (\(phim.cachNoi))" : ""), #selector(batGhiMenu)) }
        if let t = luotCuoi?["text"] as? String {
            muc("Lượt vừa rồi: " + String(t.prefix(40)) + (t.count > 40 ? "…" : ""), nil)
            muc("Chép lại lượt vừa rồi", #selector(chepLai))
        }
        muc("Dạy từ (sai → đúng)…", #selector(dayTu))
        muc("Sổ bài học…", #selector(soBaiHoc))
        muc("Trạng thái vòng học…", #selector(trangThai))
        m.addItem(.separator())
        muc("Phím tắt khác: ⌃⌥Space", nil)
        muc("Bỏ dấu chấm cuối câu", #selector(doiCham), on: Loi.boChamCuoi)
        muc("Hiện icon nổi", #selector(doiIcon), on: ud.bool(forKey: "hienIcon"))
        muc(FileManager.default.fileExists(atPath: NSHomeDirectory() + "/Library/LaunchAgents/\(NHAN_LAUNCHD).plist") ? "Tự chạy lại khi bị tắt: đang bật" : "⚠️ Tự chạy lại: chưa cài (chạy lại cai-dat.sh)", nil)
        muc(Loi.coMay(.claude) ? "Đổi token Claude…" : "⚠️ Thêm token Claude…", #selector(nhapTokenClaude))
        muc(Loi.daDangNhap ? "Đăng nhập ChatGPT lại…" : "⚠️ Đăng nhập ChatGPT…", #selector(moDangNhap))
        if !AXIsProcessTrusted() || AVCaptureDevice.authorizationStatus(for: .audio) != .authorized { muc("⚠️ Cấp quyền Micro / Trợ năng…", #selector(moHuongDan)) }
        else { muc("Hướng dẫn & quyền…", #selector(moHuongDan)) }
        m.addItem(.separator())
        muc("Quà tặng từ Nguyễn Đức · Công Ty Triệu Đô 1 Người", nil)
        muc("Tạm tắt 1 giờ (mở app lại để bật ngay)", #selector(tamTat1h))
        return m
    }
    @objc func moDangNhap() { dangNhap() }
    @objc func moHuongDan() { huongDan.hien() }
    /// Menu con "Phím để nói": chọn nhanh, bấm phím tuỳ ý, hoặc tắt phím.
    func menuPhim() -> NSMenu {
        let m = NSMenu(), may = Phim.macOSDangDung()
        func muc(_ t: String, _ s: Selector, on: Bool = false, _ p: Phim? = nil) {
            let i = NSMenuItem(title: t, action: s, keyEquivalent: ""); i.target = self; i.state = on ? .on : .off; i.representedObject = p; m.addItem(i)
        }
        muc("Bấm phím bạn thích…", #selector(moChonPhim)); m.addItem(.separator())
        for p in Phim.GOI_Y + (Phim.GOI_Y.contains(phim) ? [] : [phim]) where p == phim || p.xet(heThong: may.heThong, haiLan: may.haiLan).muc == .duoc {
            muc("\(p.ten):  \(p.cachBam.lowercased())", #selector(chonPhimNhanh(_:)), on: boPhim.bat && p == phim, p)
        }
        m.addItem(.separator())
        muc("Tắt phím, chỉ bấm icon", #selector(tatPhim), on: !boPhim.bat)
        return m
    }
    @objc func chonPhimNhanh(_ i: NSMenuItem) { if let p = i.representedObject as? Phim { datPhim(p) } }
    @objc func moChonPhim() { chonPhim.hien(phim) }
    @objc func tatPhim() { ud.set(false, forKey: "phimShift"); apPhim(phim); baoXong("Đã tắt phím", loi: false) }
    @objc func doiIcon() { let h = !ud.bool(forKey: "hienIcon"); ud.set(h, forKey: "hienIcon"); h ? icon.orderFrontRegardless() : icon.orderOut(nil) }
    @objc func chepLai() { if let t = luotCuoi?["text"] as? String { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(t, forType: .string); baoXong("Đã chép", loi: false) } }
    @objc func batGhiMenu() { batGhi() }
    @objc func doiCham() { Loi.datBoChamCuoi(!Loi.boChamCuoi); baoXong(Loi.boChamCuoi ? "Bỏ chấm cuối: bật" : "Giữ chấm cuối", loi: false) }
    @objc func chonMay(_ i: NSMenuItem) {
        guard let r = i.representedObject as? String, let may = Loi.May(rawValue: r) else { return }
        Loi.datMay(may)
        if !Loi.coMay(may) { may == .claude ? nhapTokenClaude() : dangNhap() } else { baoXong("Dùng \(may.ten)", loi: false) }
    }
    @objc func nhapTokenClaude() {
        guard let t = hoi("Token micro Claude", "Dán token OAuth của tài khoản Claude (gói Pro/Max).\nTạo bằng lệnh trong Terminal:  claude setup-token\nToken lưu ở \(Loi.fClaudeToken.path) (chỉ tài khoản máy này đọc được).", goiY: "sk-ant-oat01-…"), !t.isEmpty else { return }
        view.nhan = "thử token…"
        DispatchQueue.global().async {   // chờ mạng tối đa ~8 giây, không làm đứng app
            let loi = Loi.thuVaLuuClaudeToken(t)
            DispatchQueue.main.async {
                self.huongDan.capNhat()
                let ranh = self.tt != .ghi && self.tt != .chep   // đang nói thì không đè lên lượt đó
                if ranh { self.view.nhan = "" }
                if let l = loi {
                    self.thongBao("Chưa lưu token Claude", "Thử kết nối không được: \(l)\n\n" + (l.contains("401") || l.contains("403") ? "Token sai hoặc hết hạn. Tạo lại bằng lệnh claude setup-token rồi dán lại." : "Kiểm tra mạng rồi dán lại.") + "\nToken cũ (nếu có) vẫn giữ nguyên.")
                } else if ranh { self.baoXong("Token Claude chạy tốt, đã lưu", loi: false) }
            }
        }
    }
    func hoi(_ td: String, _ nd: String, goiY: String) -> String? {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = td; a.informativeText = nd; a.addButton(withTitle: "Lưu"); a.addButton(withTitle: "Huỷ")
        let tf = NSTextField(frame: NSRect(x: 0, y: 0, width: 320, height: 24)); tf.placeholderString = goiY
        a.accessoryView = tf; a.window.initialFirstResponder = tf
        return a.runModal() == .alertFirstButtonReturn ? tf.stringValue.trimmingCharacters(in: .whitespaces) : nil
    }
    func thongBao(_ t: String, _ s: String) { NSApp.activate(ignoringOtherApps: true); let a = NSAlert(); a.messageText = t; a.informativeText = s; a.runModal() }
    @objc func dayTu() {
        let ctx = (luotCuoi?["text"] as? String).map { "Lượt vừa rồi: “\($0)”\n\n" } ?? ""
        guard let s = hoi("Dạy Nguyễn Đức Mic", ctx + "Viết: chữ máy nghe sai → chữ đúng. Từ lượt sau máy tự sửa.", goiY: "Kiều My → Tiểu Mỹ"), !s.isEmpty else { return }
        do { let (b, gop) = try Loi.day(s, nguon: luotCuoi?["id"].map { "Dạy sau lượt \($0)" } ?? "Người dùng dạy"); baoXong((gop ? "Đã cập nhật #" : "Đã học #") + "\(b.id)", loi: false) }
        catch { thongBao("Chưa lưu được", error.localizedDescription) }
    }
    @objc func soBaiHoc() {
        let ds = Loi.docSo()
        let txt = ds.isEmpty ? "(chưa có bài nào — chọn Dạy từ để thêm)" : ds.map { "#\($0.id) \($0.bat ? "BẬT" : "tắt")  \($0.sai) → \($0.dung)  (áp \($0.dem) lần · \($0.ngay.prefix(10)))" }.joined(separator: "\n")
        guard let nhap = hoi("Sổ bài học", txt + "\n\nGõ “tat 3”, “bat 3” hoặc “xoa 3” để đổi bài số 3.", goiY: "tat 3"), !nhap.isEmpty else { return }
        let p = nhap.split(separator: " ").map(String.init)
        guard p.count == 2, ["tat", "bat", "xoa"].contains(p[0]), let id = Int(p[1]) else { thongBao("Sai cú pháp", "Ví dụ: tat 3"); return }
        do { try Loi.doiBai(p[0], id); baoXong("Đã \(p[0]) #\(id)", loi: false) } catch { thongBao("Lỗi", error.localizedDescription) }
    }
    @objc func trangThai() {
        let j = Loi.trangThai()
        let ms = (j["ms_tb"] as? Int).map { String(format: "%.1f giây", Double($0) / 1000) } ?? "—"
        let may = (j["may"] as? [String: [String: Int]] ?? [:]).sorted { $0.key < $1.key }.map { k, v in
            "  • \(["claude": "Claude", "chatgpt": "ChatGPT", "whisper": "whisper"][k] ?? k): \(v["luot"] ?? 0) lượt, TB \(String(format: "%.1f", Double(v["ms_tb"] ?? 0) / 1000))s, hỏng \(v["hong"] ?? 0)" }.joined(separator: "\n")
        thongBao("Nguyễn Đức Mic — vòng phản hồi",
                 "Bộ máy đang chọn: \(Loi.mayChon.ten)\nTổng lượt: \(j["tong_luot"] ?? 0)\nThời gian trung bình: \(ms)\nTừng bộ máy (200 lượt gần nhất):\n\(may.isEmpty ? "  —" : may)\n"
                 + "Phím để nói: \(phim.ten), đã bấm \((j["phim"] as? [String: Any])?["luot"] ?? 0) lần, bật nhầm \((j["phim"] as? [String: Any])?["nham"] ?? 0)\n"
                 + "Bài học đang bật: \(j["bai_bat"] ?? 0)/\(j["bai_tong"] ?? 0)\nHọc lần cuối: \((j["hoc_cuoi"] as? String)?.prefix(16).replacingOccurrences(of: "T", with: " ") ?? "chưa")\n"
                 + "Token Claude: \(Loi.coMay(.claude) ? "có" : "CHƯA") · Đăng nhập ChatGPT: \(Loi.daDangNhap ? "có" : "CHƯA")\nNhật ký: \(Loi.fLuot.path)")
    }
}

// ---------- chế độ dòng lệnh (dùng cho test / người rành máy) ----------
let a = CommandLine.arguments
func inJson(_ o: Any) { if let d = try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys]) { print(String(data: d, encoding: .utf8)!) } }
if a.count > 1 && a[1].hasPrefix("--") {
    switch a[1] {
    case "--chep" where a.count > 2:
        if a.count > 3 { setenv("MIC_BO_MAY", a[3], 1) }   // --chep <wav> [claude|chatgpt]
        // MIC_MO_SAN=<giây>: giống app thật — mở kết nối Claude lúc bắt đầu nói, "nói" chừng ấy giây rồi mới chép (đo độ trễ sau khi dừng)
        var kn: Loi.ClaudeKetNoi?
        if let g = Double(ProcessInfo.processInfo.environment["MIC_MO_SAN"] ?? ""), Loi.mayChon == .claude { kn = Loi.ClaudeKetNoi(); Thread.sleep(forTimeInterval: g) }
        inJson(Loi.chep(URL(fileURLWithPath: a[2]), app: "dòng lệnh", ketNoi: kn))
    case "--may" where a.count > 2:
        guard let m = Loi.May(rawValue: a[2]) else { print("Dùng: --may claude|chatgpt"); exit(2) }
        Loi.datMay(m); inJson(["ok": true, "bo_may": m.rawValue, "co_san": Loi.coMay(m)])
    case "--day" where a.count > 2: do { let (b, g) = try Loi.day(a[2]); inJson(["ok": true, "id": b.id, "gop": g]) } catch { inJson(["ok": false, "loi": error.localizedDescription]); exit(1) }
    case "--so" where a.count > 1:
        if a.count > 3 { do { try Loi.doiBai(a[2], Int(a[3]) ?? -1); inJson(["ok": true]) } catch { inJson(["ok": false, "loi": error.localizedDescription]); exit(1) } }
        else { for b in Loi.docSo() { print("#\(b.id) \(b.bat ? "BẬT" : "tắt")  \(b.sai) → \(b.dung)  (áp \(b.dem) lần · \(b.ngay.prefix(10)) · \(b.nguon))") } }
    case "--trang-thai": inJson(Loi.trangThai().merging(["dang_nhap": Loi.daDangNhap, "codex": Loi.timCodex() ?? ""]) { $1 })
    default: print("Dùng: --chep <wav> [claude|chatgpt] | --may claude|chatgpt | --day \"sai → đúng\" | --so [bat|tat|xoa <id>] | --trang-thai"); exit(2)
    }
    exit(0)
}
// Chỉ 1 bản chạy: bản thứ 2 (mở từ Finder/Spotlight/launchd) báo bản đang chạy "bật lại" rồi thoát.
func banKhac() -> Bool { NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? NHAN_LAUNCHD).contains { $0.processIdentifier != getpid() } }
if banKhac() {
    if ProcessInfo.processInfo.environment["XPC_SERVICE_NAME"] == NHAN_LAUNCHD {
        while banKhac() { Thread.sleep(forTimeInterval: 2) }   // bản do launchd giữ: chờ bản kia tắt rồi tự thay (không thoát, tránh vòng mở lại liên tục)
    } else {
        DistributedNotificationCenter.default().postNotificationName(Notification.Name(TIN_MO), object: nil, userInfo: nil, deliverImmediately: true)
        exit(0)
    }
}
let app = NSApplication.shared, d = App()
app.delegate = d; app.setActivationPolicy(.accessory); app.run()
