// Nguyễn Đức Mic cho Windows — GIAO DIỆN. C# 5 / .NET Framework 4.x (csc.exe có sẵn trong Windows 10/11).
// Shift ×2 = bắt đầu nói (ô micro hiện cạnh con trỏ) · Shift ×1 = dừng & điền chữ vào chỗ con trỏ · Esc = huỷ.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

namespace NguyenDucMic
{
    static class W
    {
        [DllImport("winmm.dll", CharSet = CharSet.Unicode)] public static extern int mciSendString(string cmd, StringBuilder ret, int len, IntPtr cb);
        [DllImport("user32.dll")] public static extern IntPtr SetWindowsHookEx(int id, HookProc fn, IntPtr mod, uint thread);
        [DllImport("user32.dll")] public static extern bool UnhookWindowsHookEx(IntPtr h);
        [DllImport("user32.dll")] public static extern IntPtr CallNextHookEx(IntPtr h, int n, IntPtr w, IntPtr l);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr GetModuleHandle(string n);
        [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
        [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint tid, ref GUITHREADINFO gi);
        [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
        [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
        [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
        [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
        [DllImport("kernel32.dll")] public static extern bool AttachConsole(int pid);
        public delegate IntPtr HookProc(int n, IntPtr w, IntPtr l);
        [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
        [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
        [StructLayout(LayoutKind.Sequential)] public struct GUITHREADINFO { public int cbSize, flags; public IntPtr hwndActive, hwndFocus, hwndCapture, hwndMenuOwner, hwndMoveSize, hwndCaret; public RECT rcCaret; }
        [StructLayout(LayoutKind.Sequential)] public struct KBDLLHOOKSTRUCT { public uint vkCode, scanCode, flags, time; public UIntPtr extra; }
        [StructLayout(LayoutKind.Sequential, Pack = 1)] public struct BLENDFUNCTION { public byte Op, Flags, Alpha, Format; }
        [DllImport("user32.dll")] public static extern bool UpdateLayeredWindow(IntPtr h, IntPtr dcMan, IntPtr viTri, ref POINT co, IntPtr dc, ref POINT goc, int mau, ref BLENDFUNCTION b, int co2);
        [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr h);
        [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr h, IntPtr dc);
        [DllImport("gdi32.dll")] public static extern IntPtr CreateCompatibleDC(IntPtr dc);
        [DllImport("gdi32.dll")] public static extern bool DeleteDC(IntPtr dc);
        [DllImport("gdi32.dll")] public static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
        [DllImport("gdi32.dll")] public static extern bool DeleteObject(IntPtr o);
        public const int WH_KEYBOARD_LL = 13, WM_KEYDOWN = 0x100, WM_KEYUP = 0x101, WM_SYSKEYDOWN = 0x104, WM_SYSKEYUP = 0x105;
        public const uint LLKHF_INJECTED = 0x10, KEYUP = 2;
        public static readonly UIntPtr DAU_APP = new UIntPtr(0x4D494343);
    }

    // Cửa sổ không lấy con trỏ của ô đang gõ.
    class KhongLayConTro : Form
    {
        protected override bool ShowWithoutActivation { get { return true; } }
        protected override CreateParams CreateParams
        {
            get { var c = base.CreateParams; c.ExStyle |= 0x08000000 | 0x80 | 0x8 | 0x80000; return c; }   // NOACTIVATE | TOOLWINDOW | TOPMOST | LAYERED
        }
        public KhongLayConTro()
        {
            FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; TopMost = true; StartPosition = FormStartPosition.Manual;
        }
        // Vẽ bằng UpdateLayeredWindow: trong suốt theo từng điểm ảnh nên viền mịn, không răng cưa.
        bool choVe;
        protected virtual void VeNoiDung(Graphics g) { }
        public new void Invalidate()   // gộp các lần gọi liền nhau thành 1 lần vẽ
        {
            if (choVe || !IsHandleCreated || IsDisposed) return;
            choVe = true; BeginInvoke((Action)(() => { choVe = false; VeLai(); }));
        }
        protected override void OnVisibleChanged(EventArgs e) { base.OnVisibleChanged(e); if (Visible) VeLai(); }
        void VeLai()
        {
            if (!IsHandleCreated || IsDisposed || Width < 1 || Height < 1) return;
            using (var bm = new Bitmap(Width, Height, System.Drawing.Imaging.PixelFormat.Format32bppArgb))
            {
                using (var g = Graphics.FromImage(bm))
                {
                    g.SmoothingMode = SmoothingMode.AntiAlias; g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                    g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias; VeNoiDung(g);
                }
                IntPtr man = W.GetDC(IntPtr.Zero), dc = W.CreateCompatibleDC(man), hb = IntPtr.Zero, cu = IntPtr.Zero;
                try
                {
                    hb = bm.GetHbitmap(Color.FromArgb(0)); cu = W.SelectObject(dc, hb);
                    var co = new W.POINT { X = Width, Y = Height }; var goc = new W.POINT();
                    var tron = new W.BLENDFUNCTION { Op = 0, Flags = 0, Alpha = 255, Format = 1 };
                    W.UpdateLayeredWindow(Handle, man, IntPtr.Zero, ref co, dc, ref goc, 0, ref tron, 2);
                }
                finally { if (cu != IntPtr.Zero) W.SelectObject(dc, cu); if (hb != IntPtr.Zero) W.DeleteObject(hb); W.DeleteDC(dc); W.ReleaseDC(IntPtr.Zero, man); }
            }
        }
    }

    // Tạo lối tắt (.lnk) bằng IShellLinkW: chạy được cả khi tên người dùng Windows có dấu (WScript.Shell thì không).
    static class LoiTat
    {
        [ComImport, Guid("00021401-0000-0000-C000-000000000046")] class ShellLink { }
        [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("000214F9-0000-0000-C000-000000000046")]
        interface IShellLinkW
        {
            void GetPath(IntPtr f, int n, IntPtr d, uint c); void GetIDList(out IntPtr p); void SetIDList(IntPtr p);
            void GetDescription(IntPtr s, int n); void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string s);
            void GetWorkingDirectory(IntPtr s, int n); void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string s);
            void GetArguments(IntPtr s, int n); void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string s);
            void GetHotkey(out short k); void SetHotkey(short k); void GetShowCmd(out int c); void SetShowCmd(int c);
            void GetIconLocation(IntPtr s, int n, out int i); void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string s, int i);
            void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string s, uint r); void Resolve(IntPtr h, uint f);
            void SetPath([MarshalAs(UnmanagedType.LPWStr)] string s);
        }
        public static void Tao(string lnk, string exe)
        {
            var l = (IShellLinkW)new ShellLink(); l.SetPath(exe); l.SetWorkingDirectory(Path.GetDirectoryName(exe));
            ((System.Runtime.InteropServices.ComTypes.IPersistFile)l).Save(lnk, true);
        }
        // Bộ cài gọi: --loi-tat <tên thư mục đặc biệt>... Trả về số lối tắt không tạo được.
        public static int TaoNhieu(string[] a, string ten)
        {
            int hong = 0; string thu = Environment.GetEnvironmentVariable("MIC_LOI_TAT");   // MIC_LOI_TAT: thư mục thay thế khi chạy thử
            for (int i = 1; i < a.Length; i++)
                try
                {
                    string d = thu != null ? Path.Combine(thu, a[i]) : Environment.GetFolderPath((Environment.SpecialFolder)Enum.Parse(typeof(Environment.SpecialFolder), a[i]));
                    Directory.CreateDirectory(d); Tao(Path.Combine(d, ten), Application.ExecutablePath);
                }
                catch { hong++; }
            return hong;
        }
    }

    static class Ve
    {
        public static readonly Color Xanh = Color.FromArgb(26, 115, 250), XanhDam = Color.FromArgb(13, 71, 191);
        public static void Mic(Graphics g, RectangleF o, Color mau)
        {
            float w = o.Width; var but = new Pen(mau, w * 0.07f); but.StartCap = but.EndCap = LineCap.Round;
            using (var b = new SolidBrush(mau))
            using (var dau = BoTron(new RectangleF(o.X + w * 0.36f, o.Y + w * 0.14f, w * 0.28f, w * 0.44f), w * 0.14f)) g.FillPath(b, dau);
            g.DrawArc(but, o.X + w * 0.26f, o.Y + w * 0.22f, w * 0.48f, w * 0.48f, 0, 180);
            g.DrawLine(but, o.X + w * 0.5f, o.Y + w * 0.70f, o.X + w * 0.5f, o.Y + w * 0.82f);
            g.DrawLine(but, o.X + w * 0.38f, o.Y + w * 0.84f, o.X + w * 0.62f, o.Y + w * 0.84f);
            but.Dispose();
        }
        public static GraphicsPath BoTron(RectangleF r, float rad)
        {
            var p = new GraphicsPath(); float d = rad * 2;
            p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90); p.CloseFigure(); return p;
        }
        // Ảnh chân dung nhúng trong exe (cai-dat.bat: /res anh-dai-dien.png). Thiếu ảnh thì vẽ micro như cũ.
        static Image anh; static bool daDoc;
        static Image Anh
        {
            get
            {
                if (!daDoc) { daDoc = true; try { using (var st = typeof(Ve).Assembly.GetManifestResourceStream("anh-dai-dien.png")) if (st != null) using (var a = Image.FromStream(st)) anh = new Bitmap(a, 256, 256); } catch { } }
                return anh;
            }
        }
        static void KyHieu(Graphics g, RectangleF o, TT t)
        {
            float w = o.Width;
            if (t == TT.Chep) { for (int i = -1; i <= 1; i++) g.FillEllipse(Brushes.White, o.X + w * (0.5f + 0.22f * i) - w * 0.07f, o.Y + w * 0.43f, w * 0.14f, w * 0.14f); return; }
            using (var but = new Pen(Color.White, w * 0.11f))
            {
                but.StartCap = but.EndCap = LineCap.Round; but.LineJoin = LineJoin.Round;
                if (t == TT.Xong) g.DrawLines(but, new[] { new PointF(o.X + w * 0.29f, o.Y + w * 0.52f), new PointF(o.X + w * 0.44f, o.Y + w * 0.67f), new PointF(o.X + w * 0.72f, o.Y + w * 0.36f) });
                else if (t == TT.Loi) { g.DrawLine(but, o.X + w * 0.5f, o.Y + w * 0.25f, o.X + w * 0.5f, o.Y + w * 0.55f); g.FillEllipse(Brushes.White, o.X + w * 0.43f, o.Y + w * 0.69f, w * 0.14f, w * 0.14f); }
                else Mic(g, o, Color.White);
            }
        }
        public static Color Mau(TT t) { return t == TT.Ghi ? Color.FromArgb(235, 64, 52) : t == TT.Chep ? Color.FromArgb(245, 150, 30) : t == TT.Xong ? Color.FromArgb(46, 170, 90) : t == TT.Loi ? Color.FromArgb(220, 170, 20) : Xanh; }
        // Nút tròn: ảnh chân dung + viền màu trạng thái + huy hiệu micro ở góc dưới trái.
        public static void Nut(Graphics g, RectangleF o, TT t)
        {
            float w = o.Width, v = w * 0.055f; Color mau = Mau(t);
            using (var b = new LinearGradientBrush(o, mau, t == TT.Nghi ? XanhDam : mau, 90f)) g.FillEllipse(b, o);
            if (Anh == null) { KyHieu(g, o, t); return; }
            var trang = RectangleF.Inflate(o, -v, -v); g.FillEllipse(Brushes.White, trang);
            var hinh = RectangleF.Inflate(trang, -w * 0.022f, -w * 0.022f);
            using (var tb = new TextureBrush(Anh, WrapMode.Clamp))   // tô bằng ảnh (không cắt vùng) để mép ảnh mịn
            {
                tb.TranslateTransform(hinh.X, hinh.Y); tb.ScaleTransform(hinh.Width / Anh.Width, hinh.Height / Anh.Height); g.FillEllipse(tb, hinh);
            }
            float h = w * 0.36f; var hieu = new RectangleF(o.X, o.Bottom - h, h, h);
            g.FillEllipse(Brushes.White, hieu); var trong = RectangleF.Inflate(hieu, -w * 0.028f, -w * 0.028f);
            using (var b = new SolidBrush(mau)) g.FillEllipse(b, trong);
            KyHieu(g, trong, t);
        }
        public static Icon TaoIcon(int co)
        {
            var bm = new Bitmap(co, co);
            using (var g = Graphics.FromImage(bm))
            {
                g.SmoothingMode = SmoothingMode.AntiAlias; g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                Nut(g, new RectangleF(0, 0, co, co), TT.Nghi);
            }
            return Icon.FromHandle(bm.GetHicon());
        }
    }

    enum TT { Nghi, Ghi, Chep, Xong, Loi }

    class IconNoi : KhongLayConTro
    {
        public TT TrangThai = TT.Nghi; public string Nhan = ""; public float Nhip;
        public Action Bam; public ContextMenuStrip Menu;
        Point dau; bool keo, nhan;
        const float NUT = 68; readonly float tiLe;   // tiLe: theo độ phóng màn hình (125%, 150%…)
        public IconNoi() { using (var g = Graphics.FromHwnd(IntPtr.Zero)) tiLe = g.DpiX / 96f; Size = new Size((int)(150 * tiLe), (int)(108 * tiLe)); }
        protected override void VeNoiDung(Graphics g)
        {
            g.ScaleTransform(tiLe, tiLe); float rong = Width / tiLe;
            var o = new RectangleF((rong - NUT) / 2f, 8, NUT, NUT);
            if (TrangThai == TT.Ghi) { float d = 2 + 5 * Nhip; using (var b = new SolidBrush(Color.FromArgb(90, Ve.Mau(TT.Ghi)))) g.FillEllipse(b, o.X - d, o.Y - d, o.Width + 2 * d, o.Height + 2 * d); }
            else for (int i = 3; i >= 1; i--) using (var b = new SolidBrush(Color.FromArgb(16, 0, 0, 0))) g.FillEllipse(b, o.X - i, o.Y - i + 2, o.Width + 2 * i, o.Height + 2 * i);   // bóng đổ nhẹ
            Ve.Nut(g, o, TrangThai);
            if (Nhan.Length > 0)
                using (var f = new Font("Segoe UI", 11f, FontStyle.Bold, GraphicsUnit.Pixel))
                {
                    var sz = g.MeasureString(Nhan, f); var k = new RectangleF((rong - sz.Width) / 2 - 5, 86, sz.Width + 10, sz.Height + 2);
                    using (var p = Ve.BoTron(k, 7)) using (var b = new SolidBrush(Color.FromArgb(225, 30, 30, 30))) g.FillPath(b, p);
                    g.DrawString(Nhan, f, Brushes.White, k.X + 5, k.Y + 1);
                }
        }
        protected override void OnMouseDown(MouseEventArgs e) { if (e.Button == MouseButtons.Left) { dau = Cursor.Position; keo = false; nhan = true; } }
        protected override void OnMouseMove(MouseEventArgs e)
        {
            if (!nhan) return; var p = Cursor.Position;
            if (!keo && Math.Abs(p.X - dau.X) + Math.Abs(p.Y - dau.Y) < 4) return;
            keo = true; Location = new Point(Location.X + p.X - dau.X, Location.Y + p.Y - dau.Y); dau = p;
        }
        protected override void OnMouseUp(MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Right) { if (Menu != null) Menu.Show(Cursor.Position); return; }
            nhan = false;
            if (keo) { App.LuuViTri(Location); return; }
            if (Bam != null) Bam();
        }
    }

    class Pill : KhongLayConTro
    {
        public TT TrangThai = TT.Ghi; public string Chu = ""; public float Nhip = 0.5f;
        public Pill() { Size = new Size(220, 34); }
        protected override void VeNoiDung(Graphics g)
        {
            Color mau = TrangThai == TT.Chep ? Color.FromArgb(245, 150, 30) : TrangThai == TT.Xong ? Color.FromArgb(46, 170, 90) : TrangThai == TT.Loi ? Color.FromArgb(220, 60, 50) : Ve.Xanh;
            var k = new RectangleF(1, 1, Width - 2, Height - 2);
            using (var p = Ve.BoTron(k, k.Height / 2)) using (var b = new SolidBrush(mau)) g.FillPath(b, p);
            var tron = new RectangleF(6, (Height - 24) / 2f, 24, 24);
            using (var b = new SolidBrush(Color.FromArgb(TrangThai == TT.Ghi ? (int)(60 + 90 * Nhip) : 60, 255, 255, 255))) g.FillEllipse(b, tron);
            Ve.Mic(g, tron, Color.White);
            using (var f = new Font("Segoe UI", 9f, FontStyle.Bold)) g.DrawString(Chu, f, Brushes.White, 36, (Height - 17) / 2f);
        }
    }

    class CaiDat : Form
    {
        App app; Label[] nhan = new Label[2]; Button nutDN; System.Windows.Forms.Timer hen;
#if OFFLINE
        const string DONG2 = "Chạy ngay trên máy: không cần tài khoản, không cần mạng.";
#else
        const string DONG2 = "Làm 2 bước dưới đây (1 lần):";
#endif
        public CaiDat(App a)
        {
            app = a; Text = "Nguyễn Đức Mic — cài đặt lần đầu"; Size = new Size(560, 294); FormBorderStyle = FormBorderStyle.FixedDialog; MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen; Font = new Font("Segoe UI", 10f); Icon = Ve.TaoIcon(32);
            Controls.Add(new Label { Text = "Nói thành chữ ở bất kỳ ô nhập nào: bấm Shift 2 lần để bắt đầu nói, bấm Shift 1 lần để dừng — chữ tự điền vào chỗ con trỏ.\n" + DONG2, Location = new Point(18, 14), Size = new Size(520, 66) });
            nhan[0] = new Label { Location = new Point(18, 100), Size = new Size(360, 26) }; nutDN = new Button { Text = "Đăng nhập", Location = new Point(390, 96), Size = new Size(140, 32) };
            nutDN.Click += (s, e) => app.DangNhap();
            nhan[1] = new Label { Location = new Point(18, 144), Size = new Size(360, 26) };
            var nutMic = new Button { Text = "Mở Cài đặt", Location = new Point(390, 140), Size = new Size(140, 32) };
            nutMic.Click += (s, e) => { try { Process.Start("ms-settings:privacy-microphone"); } catch { } };
            var xong = new Button { Text = "Xong", Location = new Point(390, 200), Size = new Size(140, 32) }; xong.Click += (s, e) => Close();
            Controls.Add(new Label { Text = "Quà tặng từ Nguyễn Đức · Công Ty Triệu Đô 1 Người", Location = new Point(18, 206), Size = new Size(365, 24), ForeColor = Ve.XanhDam, Font = new Font("Segoe UI", 9f) });
            Controls.AddRange(new Control[] { nhan[0], nutDN, nhan[1], nutMic, xong });
            hen = new System.Windows.Forms.Timer { Interval = 1000 }; hen.Tick += (s, e) => CapNhat(); hen.Start(); CapNhat();
            FormClosed += (s, e) => hen.Stop();
        }
        void CapNhat()
        {
#if OFFLINE
            nutDN.Visible = false; nhan[0].Width = 510;
            nhan[0].Text = MayNghe.LoiNap != null ? "❌ 1. " + MayNghe.LoiNap : MayNghe.SanSang ? "✅ 1. Bộ nghe tiếng Việt đã sẵn sàng" : "⏳ 1. Đang nạp bộ nghe tiếng Việt…";
#else
            nhan[0].Text = (Loi.DaDangNhap ? "✅ " : "⬜ ") + "1. Đăng nhập tài khoản ChatGPT";
            nutDN.Text = Loi.DaDangNhap ? "Đăng nhập lại" : "Đăng nhập";
#endif
            nhan[1].Text = (App.MicDaThu ? "✅ " : "⬜ ") + "2. Cho phép dùng Micro (nếu Windows chặn)";
        }
    }

    class App : ApplicationContext
    {
        IconNoi icon; Pill pill; NotifyIcon khay; ContextMenuStrip menu;
        TT tt = TT.Nghi; IntPtr hook; W.HookProc hookFn; BoShift bo = new BoShift(); Stopwatch dongHo = Stopwatch.StartNew();
        string fileGhi; DateTime batDau; System.Windows.Forms.Timer nhipT, hen; Dictionary<string, object> luotCuoi;
        IntPtr cuaSoDich; string tenAppDich = ""; CaiDat caiDat; Control ui;
        public static bool MicDaThu;
        static string FViTri { get { return Path.Combine(Loi.ThuMuc, "vi-tri.txt"); } }
        public static void LuuViTri(Point p) { try { Directory.CreateDirectory(Loi.ThuMuc); File.WriteAllText(FViTri, p.X + "," + p.Y); } catch { } }
        bool HienIcon { get { object v; return !Loi.CauHinh().TryGetValue("hien_icon", out v) || !(v is bool) || (bool)v; } }

        public App()
        {
            ui = new Control(); ui.CreateControl();
            MicDaThu = File.Exists(Loi.FLuot);
            menu = new ContextMenuStrip(); menu.Opening += (s, e) => { e.Cancel = false; TaoMenu(); };
            icon = new IconNoi { Bam = BatTat, Menu = menu };
            var man = Screen.PrimaryScreen.WorkingArea; var vt = new Point(man.Right - icon.Width - 20, man.Bottom - icon.Height - 100);
            try { var p = File.ReadAllText(FViTri).Split(','); vt = new Point(int.Parse(p[0]), int.Parse(p[1])); } catch { }
            if (!Screen.AllScreens.Any(sc => sc.WorkingArea.Contains(vt))) vt = new Point(man.Right - icon.Width - 20, man.Bottom - icon.Height - 100);
            icon.Location = vt; if (HienIcon) icon.Show();
            pill = new Pill();
            khay = new NotifyIcon { Icon = Ve.TaoIcon(32), Text = "Nguyễn Đức Mic — Shift ×2 để nói", ContextMenuStrip = menu, Visible = true };
            khay.MouseClick += (s, e) => { if (e.Button == MouseButtons.Left) BatTat(); };
            Loi.ThongBaoFn = s => ui.BeginInvoke((Action)(() => khay.ShowBalloonTip(6000, "Nguyễn Đức Mic", s, ToolTipIcon.Warning)));
            hookFn = XuLyPhim; hook = W.SetWindowsHookEx(W.WH_KEYBOARD_LL, hookFn, W.GetModuleHandle(null), 0);
            GhiChanDoan();
#if OFFLINE
            MayNghe.NapTruoc(); if (!MicDaThu) HienCaiDat();
#else
            if (!Loi.DaDangNhap) HienCaiDat();
#endif
        }
        void GhiChanDoan()
        {
            try { Loi.GhiJson(Path.Combine(Loi.ThuMuc, "chan-doan-app.json"), new Dictionary<string, object> { { "t", Loi.Iso() }, { "nghe_phim", hook != IntPtr.Zero }, { "dang_nhap", Loi.DaDangNhap }, { "codex", Loi.TimCodex() ?? "" }, { "may", "windows" } }); } catch { }
        }
        void HienCaiDat() { if (caiDat == null || caiDat.IsDisposed) caiDat = new CaiDat(this); caiDat.Show(); caiDat.Activate(); }

        // ----- phím Shift -----
        IntPtr XuLyPhim(int n, IntPtr w, IntPtr l)
        {
            if (n >= 0)
            {
                var k = (W.KBDLLHOOKSTRUCT)Marshal.PtrToStructure(l, typeof(W.KBDLLHOOKSTRUCT));
                int m = w.ToInt32(); bool xuong = m == W.WM_KEYDOWN || m == W.WM_SYSKEYDOWN, len = m == W.WM_KEYUP || m == W.WM_SYSKEYUP;
                if ((k.flags & W.LLKHF_INJECTED) == 0)
                {
                    uint vk = k.vkCode; double t = dongHo.Elapsed.TotalSeconds;
                    if (vk == 0xA0 || vk == 0xA1 || vk == 0x10)
                    {
                        if (xuong && bo.DangGiu) return W.CallNextHookEx(hook, n, w, l);   // phím giữ lặp lại
                        bool khac = (Control.ModifierKeys & (Keys.Control | Keys.Alt)) != 0;
                        var kq = bo.Shift(xuong, t, khac);
                        if (kq != KqShift.Khong)
                            ui.BeginInvoke((Action)(() => { if (tt == TT.Ghi) DungGhi(); else if (kq == KqShift.Cham2 && tt != TT.Chep) BatGhi(); }));
                    }
                    else if (xuong)
                    {
                        bo.PhimKhac();
                        if (vk == 0x1B && tt == TT.Ghi) { ui.BeginInvoke((Action)HuyGhi); return (IntPtr)1; }   // Esc = huỷ
                    }
                }
            }
            return W.CallNextHookEx(hook, n, w, l);
        }

        // ----- vị trí con trỏ chữ -----
        Point ViTriConTro(out int cao)
        {
            cao = 18;
            try
            {
                uint pid; var gi = new W.GUITHREADINFO(); gi.cbSize = Marshal.SizeOf(gi);
                uint tid = W.GetWindowThreadProcessId(W.GetForegroundWindow(), out pid);
                if (W.GetGUIThreadInfo(tid, ref gi) && gi.hwndCaret != IntPtr.Zero)
                {
                    var p = new W.POINT { X = gi.rcCaret.L, Y = gi.rcCaret.T }; W.ClientToScreen(gi.hwndCaret, ref p);
                    cao = Math.Max(14, gi.rcCaret.B - gi.rcCaret.T); return new Point(p.X, p.Y);
                }
            }
            catch { }
            var c = Cursor.Position; return new Point(c.X + 12, c.Y + 18);
        }
        void HienPill(string chu)
        {
            pill.Chu = chu;
            using (var g = pill.CreateGraphics()) using (var f = new Font("Segoe UI", 9f, FontStyle.Bold)) pill.Width = Math.Min(380, (int)g.MeasureString(chu, f).Width + 50);
            if (!pill.Visible)
            {
                int cao; var c = ViTriConTro(out cao); var man = Screen.FromPoint(c).WorkingArea;
                int y = c.Y - pill.Height - 6; if (y < man.Top) y = c.Y + cao + 6;
                int x = Math.Min(Math.Max(c.X - 4, man.Left + 4), man.Right - pill.Width - 4);
                pill.Location = new Point(x, y); pill.Show();
            }
            pill.Invalidate();
        }

        // ----- ghi âm (MCI có sẵn trong Windows) -----
        static int Mci(string lenh) { return W.mciSendString(lenh, null, 0, IntPtr.Zero); }
        void BatTat() { if (tt == TT.Ghi) DungGhi(); else if (tt == TT.Chep) System.Media.SystemSounds.Beep.Play(); else BatGhi(); }
        void BatGhi()
        {
            if (!Loi.DaDangNhap) { HienCaiDat(); return; }
            cuaSoDich = W.GetForegroundWindow(); uint pid; W.GetWindowThreadProcessId(cuaSoDich, out pid);
            try { tenAppDich = Process.GetProcessById((int)pid).ProcessName; } catch { tenAppDich = ""; }
            fileGhi = Path.Combine(Path.GetTempPath(), "mic-" + Guid.NewGuid().ToString("N") + ".wav");
            Mci("close mic");
            if (Mci("open new type waveaudio alias mic") != 0) { BaoXong("Không mở được micro", true); HienCaiDat(); return; }
            Mci("set mic time format ms");
            Mci("set mic bitspersample 16 channels 1 samplespersec 16000 bytespersec 32000 alignment 2");   // lỗi thì vẫn ghi theo mặc định
            if (Mci("record mic") != 0) { Mci("close mic"); BaoXong("Không ghi được micro", true); HienCaiDat(); return; }
            MicDaThu = true; batDau = DateTime.Now; DatTT(TT.Ghi); icon.Nhan = "0s"; HienPill("Đang nghe… bấm Shift để dừng");
            if (hen != null) hen.Stop();
            nhipT = new System.Windows.Forms.Timer { Interval = 90 };
            nhipT.Tick += (s, e) =>
            {
                int g = (int)(DateTime.Now - batDau).TotalSeconds; float nh = (float)(0.5 + 0.5 * Math.Sin(DateTime.Now.TimeOfDay.TotalMilliseconds / 180));
                icon.Nhip = nh; pill.Nhip = nh; icon.Nhan = g + "s · bấm để dừng"; pill.Chu = string.Format("{0}:{1:00} · Shift để dừng", g / 60, g % 60);
                icon.Invalidate(); pill.Invalidate(); if (g >= 300) DungGhi();   // tối đa 5 phút
            };
            nhipT.Start();
        }
        void HuyGhi()
        {
            if (nhipT != null) nhipT.Stop(); Mci("stop mic"); Mci("close mic");
            try { if (fileGhi != null) File.Delete(fileGhi); } catch { }
            DatTT(TT.Nghi); icon.Nhan = ""; pill.Hide(); icon.Invalidate();
        }
        void DungGhi()
        {
            if (tt != TT.Ghi) return;
            if (nhipT != null) nhipT.Stop(); Mci("stop mic");
            if ((DateTime.Now - batDau).TotalSeconds < 0.6) { HuyGhi(); return; }
            Mci("save mic \"" + fileGhi + "\""); Mci("close mic");
            DatTT(TT.Chep); icon.Nhan = "đang chép…"; HienPill("Đang chép lời…"); icon.Invalidate();
            string f = fileGhi, appTen = tenAppDich; IntPtr dich = cuaSoDich;
            ThreadPool.QueueUserWorkItem(_ =>
            {
                Dictionary<string, object> j;
                try { j = Loi.Chep(f, appTen); } catch (Exception e) { j = new Dictionary<string, object> { { "ok", false }, { "loi", e.Message } }; }
                try { File.Delete(f); } catch { }
                ui.BeginInvoke((Action)(() =>
                {
                    string text = Json.Chuoi(j, "text");
                    if (!(j.ContainsKey("ok") && j["ok"] is bool && (bool)j["ok"]) || string.IsNullOrEmpty(text))
                    { string loi = Json.Chuoi(j, "loi") ?? "Không nghe rõ"; BaoXong(loi.Length > 34 ? "Lỗi chép lời — xem Trạng thái" : loi, true); return; }
                    luotCuoi = j; int thay = j.ContainsKey("thay") && j["thay"] is System.Collections.IList ? ((System.Collections.IList)j["thay"]).Count : 0;
                    Dan(text, dich);
                    BaoXong((Json.So(j, "ms") / 1000).ToString("0.0") + "s" + (thay > 0 ? " · áp " + thay + " từ" : ""), false);
                }));
            });
        }
        void Dan(string text, IntPtr dich)
        {
            string cu = null; try { if (Clipboard.ContainsText()) cu = Clipboard.GetText(); } catch { }
            try { Clipboard.SetText(text); } catch { Thread.Sleep(80); try { Clipboard.SetText(text); } catch { } }
            if (dich != IntPtr.Zero && W.GetForegroundWindow() != dich) W.SetForegroundWindow(dich);
            W.keybd_event(0x11, 0, 0, W.DAU_APP); W.keybd_event(0x56, 0, 0, W.DAU_APP);
            W.keybd_event(0x56, 0, W.KEYUP, W.DAU_APP); W.keybd_event(0x11, 0, W.KEYUP, W.DAU_APP);
            if (cu != null) { var t = new System.Windows.Forms.Timer { Interval = 800 }; t.Tick += (s, e) => { t.Stop(); try { Clipboard.SetText(cu); } catch { } }; t.Start(); }   // trả lại clipboard cũ
        }
        void DatTT(TT t) { tt = t; icon.TrangThai = t; pill.TrangThai = t; icon.Invalidate(); pill.Invalidate(); }
        void BaoXong(string s, bool loi)
        {
            DatTT(loi ? TT.Loi : TT.Xong); icon.Nhan = s;
            if (pill.Visible || loi) HienPill(loi ? s : "✓ " + s);
            if (hen != null) hen.Stop();
            hen = new System.Windows.Forms.Timer { Interval = loi ? 4000 : 1600 };
            hen.Tick += (a, b) => { hen.Stop(); if (tt == TT.Ghi) return; DatTT(TT.Nghi); icon.Nhan = ""; pill.Hide(); icon.Invalidate(); };
            hen.Start();
        }

        // ----- đăng nhập ChatGPT qua Codex -----
        public void DangNhap()
        {
            string bin = Loi.TimCodex();
            if (bin == null)
            {
                MessageBox.Show("Nguyễn Đức Mic đăng nhập ChatGPT qua Codex (client chính thức của OpenAI).\n\nCài 1 lần:\n1. Cài Node.js: https://nodejs.org\n2. Mở Command Prompt, gõ:  npm i -g @openai/codex\n\nCài xong bấm Đăng nhập lại.", "Cần cài Codex", MessageBoxButtons.OK, MessageBoxIcon.Information);
                try { Process.Start("https://nodejs.org"); } catch { }
                return;
            }
            try { var si = Loi.LenhCodex(bin, "login", false); Process.Start(si); }   // mở trình duyệt đăng nhập OpenAI, xong tự ghi phiên
            catch (Exception e) { MessageBox.Show(e.Message, "Không mở được Codex"); }
        }

        // ----- menu -----
        void TaoMenu()
        {
            menu.Items.Clear();
            Func<string, Action, bool, ToolStripMenuItem> muc = (ten, viec, chon) =>
            {
                var i = new ToolStripMenuItem(ten); i.Checked = chon; i.Enabled = viec != null;
                if (viec != null) i.Click += (s, e) => viec(); menu.Items.Add(i); return i;
            };
            if (tt == TT.Ghi) { muc("Huỷ ghi âm (Esc)", HuyGhi, false); menu.Items.Add(new ToolStripSeparator()); }
            string tc = luotCuoi == null ? null : Json.Chuoi(luotCuoi, "text");
            if (tc != null)
            {
                muc("Lượt vừa rồi: " + (tc.Length > 40 ? tc.Substring(0, 40) + "…" : tc), null, false);
                muc("Chép lại lượt vừa rồi", () => { Clipboard.SetText(tc); BaoXong("Đã chép", false); }, false);
            }
            muc("Dạy từ (sai → đúng)…", DayTu, false);
            muc("Sổ bài học…", SoBaiHoc, false);
            muc("Trạng thái vòng học…", TrangThai, false);
            menu.Items.Add(new ToolStripSeparator());
            muc(hook == IntPtr.Zero ? "⚠️ Không nghe được phím Shift" : "Shift ×2 để nói, Shift ×1 để dừng", null, hook != IntPtr.Zero);
            muc("Hiện icon nổi", () => { var c = Loi.CauHinh(); bool h = !HienIcon; c["hien_icon"] = h; Loi.GhiJson(Loi.FCauHinh, c); if (h) icon.Show(); else icon.Hide(); }, HienIcon);
            muc("Mở khi khởi động máy", DoiKhoiDong, File.Exists(LnkKhoiDong));
#if !OFFLINE
            muc(Loi.DaDangNhap ? "Đăng nhập ChatGPT lại…" : "⚠️ Đăng nhập ChatGPT…", DangNhap, false);
#endif
            muc("Hướng dẫn & cài đặt…", HienCaiDat, false);
            menu.Items.Add(new ToolStripSeparator());
            muc("Quà tặng từ Nguyễn Đức · Công Ty Triệu Đô 1 Người", null, false);
            muc("Thoát Nguyễn Đức Mic", () => { khay.Visible = false; if (hook != IntPtr.Zero) W.UnhookWindowsHookEx(hook); ExitThread(); }, false);
        }
        static string LnkKhoiDong { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Startup), TEN_LNK); } }
#if OFFLINE
        public const string TEN_LNK = "Nguyen Duc Mic Offline.lnk";
#else
        public const string TEN_LNK = "Nguyen Duc Mic.lnk";
#endif
        void DoiKhoiDong()
        {
            try
            {
                if (File.Exists(LnkKhoiDong)) { File.Delete(LnkKhoiDong); return; }
                LoiTat.Tao(LnkKhoiDong, Application.ExecutablePath);
            }
            catch (Exception e) { MessageBox.Show(e.Message, "Không đặt được"); }
        }
        void DayTu()
        {
            string tc = luotCuoi == null ? null : Json.Chuoi(luotCuoi, "text");
            string s = Microsoft.VisualBasic.Interaction.InputBox((tc != null ? "Lượt vừa rồi: “" + tc + "”\n\n" : "") + "Viết: chữ máy nghe sai → chữ đúng. Từ lượt sau máy tự sửa.\nVí dụ: Kiều My → Tiểu Mỹ", "Dạy Nguyễn Đức Mic", "");
            if (string.IsNullOrWhiteSpace(s)) return;
            try { bool gop; var b = Loi.Day(s, luotCuoi != null ? "Dạy sau lượt " + Json.Chuoi(luotCuoi, "id") : "Người dùng dạy", out gop); BaoXong((gop ? "Đã cập nhật #" : "Đã học #") + b.Id, false); }
            catch (Exception e) { MessageBox.Show(e.Message, "Chưa lưu được"); }
        }
        void SoBaiHoc()
        {
            var ds = Loi.DocSo();
            string txt = ds.Count == 0 ? "(chưa có bài nào — chọn Dạy từ để thêm)" : string.Join("\n", ds.Select(b => "#" + b.Id + " " + (b.Bat ? "BẬT" : "tắt") + "  " + b.Sai + " → " + b.Dung + "  (áp " + b.Dem + " lần)").ToArray());
            string s = Microsoft.VisualBasic.Interaction.InputBox(txt + "\n\nGõ “tat 3”, “bat 3” hoặc “xoa 3” để đổi bài số 3.", "Sổ bài học", "");
            if (string.IsNullOrWhiteSpace(s)) return;
            var p = s.Trim().Split(' '); int id;
            if (p.Length != 2 || !new[] { "tat", "bat", "xoa" }.Contains(p[0]) || !int.TryParse(p[1], out id)) { MessageBox.Show("Ví dụ: tat 3", "Sai cú pháp"); return; }
            try { Loi.DoiBai(p[0], id); BaoXong("Đã " + p[0] + " #" + id, false); } catch (Exception e) { MessageBox.Show(e.Message, "Lỗi"); }
        }
        void TrangThai()
        {
            var j = Loi.TrangThai(); object v;
            MessageBox.Show("Tổng lượt: " + Json.So(j, "tong_luot") + "\nThời gian trung bình: " + (j.TryGetValue("ms_tb", out v) ? (Convert.ToDouble(v) / 1000).ToString("0.0") + " giây" : "—")
#if OFFLINE
                + "\nBộ nghe trên máy: " + (MayNghe.SanSang ? "sẵn sàng" : MayNghe.LoiNap ?? "đang nạp")
#else
                + "\nĐi đường nhanh ChatGPT: " + (j.TryGetValue("ti_le_nhanh", out v) ? v + "%" : "—") + "\nĐăng nhập ChatGPT: " + (Loi.DaDangNhap ? "có" : "CHƯA")
#endif
                + "\nBài học đang bật: " + j["bai_bat"] + "/" + j["bai_tong"]
                + "\nHọc lần cuối: " + (j.TryGetValue("hoc_cuoi", out v) ? v : "chưa") + "\nNhật ký: " + Loi.FLuot,
                "Nguyễn Đức Mic — vòng phản hồi");
        }

        [STAThread]
        static void Main(string[] args)
        {
            if (args.Length > 1 && args[0] == "--loi-tat") { Environment.Exit(LoiTat.TaoNhieu(args, App.TEN_LNK)); return; }
            if (args.Length > 0 && args[0].StartsWith("--")) { DongLenh(args); return; }
            bool moi; var khoa = new Mutex(true, "NguyenDucMic-1-ban", out moi);   // chỉ chạy 1 bản
#if OFFLINE
            if (!moi) { MessageBox.Show("Nguyễn Đức Mic đang chạy rồi. Tìm nút micro có ảnh ở góc phải màn hình hoặc cạnh đồng hồ.", "Nguyễn Đức Mic"); return; }
#else
            if (!moi) return;
#endif
            try { W.SetProcessDPIAware(); } catch { }
            Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new App()); GC.KeepAlive(khoa);
        }
        static void DongLenh(string[] a)
        {
            W.AttachConsole(-1); Console.OutputEncoding = Encoding.UTF8;
            if (a[0] == "--chep" && a.Length > 1) Console.WriteLine(Json.Ghi(Loi.Chep(a[1], "dòng lệnh"), false));
            else if (a[0] == "--trang-thai") { var j = Loi.TrangThai(); j["dang_nhap"] = Loi.DaDangNhap; j["codex"] = Loi.TimCodex() ?? ""; Console.WriteLine(Json.Ghi(j, false)); }
            else if (a[0] == "--day" && a.Length > 1) { bool g; var b = Loi.Day(a[1], "Người dùng dạy", out g); Console.WriteLine("#" + b.Id + (g ? " (gộp)" : "")); }
            else if (a[0] == "--so") { if (a.Length > 2) Loi.DoiBai(a[1], int.Parse(a[2])); foreach (var b in Loi.DocSo()) Console.WriteLine("#" + b.Id + " " + (b.Bat ? "BẬT" : "tắt") + "  " + b.Sai + " → " + b.Dung); }
            else Console.WriteLine("Dùng: --chep <wav> | --day \"sai → đúng\" | --so [bat|tat|xoa <id>] | --trang-thai");
        }
    }
}
