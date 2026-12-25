// Nguyễn Đức Mic cho Windows — LÕI (không giao diện). Viết theo C# 5 để biên dịch bằng csc.exe có sẵn trong Windows 10/11.
// Chép lời qua cổng ChatGPT (phiên Codex %USERPROFILE%\.codex\auth.json), sổ bài học "sai → đúng", nhật ký, đếm lỗi liền.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace NguyenDucMic
{
    // ---------- JSON tối giản (Dictionary<string,object> / List<object> / string / double / bool / null) ----------
    public static class Json
    {
        public static object Parse(string s) { int i = 0; object v = Doc(s, ref i); return v; }
        static void Trang(string s, ref int i) { while (i < s.Length && char.IsWhiteSpace(s[i])) i++; }
        static object Doc(string s, ref int i)
        {
            Trang(s, ref i);
            if (i >= s.Length) throw new FormatException("JSON hết giữa chừng");
            char c = s[i];
            if (c == '{')
            {
                var d = new Dictionary<string, object>(); i++; Trang(s, ref i);
                if (s[i] == '}') { i++; return d; }
                while (true)
                {
                    Trang(s, ref i); string k = (string)Doc(s, ref i); Trang(s, ref i); i++; // ':'
                    d[k] = Doc(s, ref i); Trang(s, ref i);
                    if (s[i] == ',') { i++; continue; }
                    i++; return d;
                }
            }
            if (c == '[')
            {
                var l = new List<object>(); i++; Trang(s, ref i);
                if (s[i] == ']') { i++; return l; }
                while (true) { l.Add(Doc(s, ref i)); Trang(s, ref i); if (s[i] == ',') { i++; continue; } i++; return l; }
            }
            if (c == '"')
            {
                var sb = new StringBuilder(); i++;
                while (s[i] != '"')
                {
                    if (s[i] == '\\')
                    {
                        i++; char e = s[i];
                        if (e == 'n') sb.Append('\n'); else if (e == 't') sb.Append('\t'); else if (e == 'r') sb.Append('\r');
                        else if (e == 'b') sb.Append('\b'); else if (e == 'f') sb.Append('\f');
                        else if (e == 'u') { sb.Append((char)Convert.ToInt32(s.Substring(i + 1, 4), 16)); i += 4; }
                        else sb.Append(e);
                        i++;
                    }
                    else sb.Append(s[i++]);
                }
                i++; return sb.ToString();
            }
            if (s.Substring(i).StartsWith("true")) { i += 4; return true; }
            if (s.Substring(i).StartsWith("false")) { i += 5; return false; }
            if (s.Substring(i).StartsWith("null")) { i += 4; return null; }
            int j = i; while (j < s.Length && "+-0123456789.eE".IndexOf(s[j]) >= 0) j++;
            double so = double.Parse(s.Substring(i, j - i), CultureInfo.InvariantCulture); i = j; return so;
        }
        public static string Ghi(object o, bool dep)
        {
            var sb = new StringBuilder(); Viet(sb, o, dep ? 0 : -1); return sb.ToString();
        }
        static void Viet(StringBuilder sb, object o, int muc)
        {
            string xuong = muc >= 0 ? "\n" + new string(' ', muc + 1) : "", dong = muc >= 0 ? "\n" + new string(' ', muc) : "";
            int con = muc >= 0 ? muc + 1 : -1;
            if (o == null) sb.Append("null");
            else if (o is bool) sb.Append((bool)o ? "true" : "false");
            else if (o is string) VietChuoi(sb, (string)o);
            else if (o is int || o is long || o is double || o is float)
                sb.Append(Convert.ToDouble(o).ToString("R", CultureInfo.InvariantCulture));
            else if (o is Dictionary<string, object>)
            {
                var d = (Dictionary<string, object>)o; sb.Append('{'); bool dau = true;
                foreach (var kv in d.OrderBy(k => k.Key, StringComparer.Ordinal))
                { if (!dau) sb.Append(','); dau = false; sb.Append(xuong); VietChuoi(sb, kv.Key); sb.Append(muc >= 0 ? ": " : ":"); Viet(sb, kv.Value, con); }
                if (d.Count > 0) sb.Append(dong); sb.Append('}');
            }
            else if (o is System.Collections.IEnumerable)
            {
                sb.Append('['); bool dau = true;
                foreach (var x in (System.Collections.IEnumerable)o) { if (!dau) sb.Append(','); dau = false; sb.Append(xuong); Viet(sb, x, con); }
                if (!dau) sb.Append(dong); sb.Append(']');
            }
            else VietChuoi(sb, o.ToString());
        }
        static void VietChuoi(StringBuilder sb, string s)
        {
            sb.Append('"');
            foreach (char c in s)
            {
                if (c == '"') sb.Append("\\\""); else if (c == '\\') sb.Append("\\\\"); else if (c == '\n') sb.Append("\\n");
                else if (c == '\r') sb.Append("\\r"); else if (c == '\t') sb.Append("\\t");
                else if (c < 0x20) sb.Append("\\u" + ((int)c).ToString("x4")); else sb.Append(c);
            }
            sb.Append('"');
        }
        public static Dictionary<string, object> Dict(object o) { return o as Dictionary<string, object> ?? new Dictionary<string, object>(); }
        public static string Chuoi(Dictionary<string, object> d, string k) { object v; return d.TryGetValue(k, out v) && v is string ? (string)v : null; }
        public static double So(Dictionary<string, object> d, string k) { object v; return d.TryGetValue(k, out v) && v is double ? (double)v : 0; }
    }

    // ---------- Shift ×2 / ×1 (giống bản macOS) ----------
    public enum KqShift { Khong, Cham1, Cham2 }
    public class BoShift
    {
        double? nhanLuc; bool lanLan; double chamCuoi = -100;
        public KqShift Shift(bool xuong, double t, bool phimBoTroKhac)
        {
            if (xuong) { nhanLuc = t; lanLan = phimBoTroKhac; return KqShift.Khong; }
            if (!nhanLuc.HasValue) return KqShift.Khong;
            double n = nhanLuc.Value; nhanLuc = null;
            if (lanLan || phimBoTroKhac || t - n > 0.35) { chamCuoi = -100; return KqShift.Khong; }
            if (t - chamCuoi <= 0.4) { chamCuoi = -100; return KqShift.Cham2; }
            chamCuoi = t; return KqShift.Cham1;
        }
        public bool DangGiu { get { return nhanLuc.HasValue; } }
        public void PhimKhac() { if (nhanLuc.HasValue) lanLan = true; chamCuoi = -100; }
    }

    public class Bai { public int Id; public string Sai, Dung, Nguon, Ngay; public bool Bat; public int Dem; }

    public static class Loi
    {
        public static Action<string> BaoFn = BaoMacDinh;
        static string Env(string k) { return Environment.GetEnvironmentVariable(k); }
        public static string ThuMuc { get { return Env("MIC_DU_LIEU") ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), TenThuMuc); } }
#if OFFLINE
        const string TenThuMuc = "NguyenDucMicOffline";
#else
        const string TenThuMuc = "NguyenDucMic";
#endif
        public static string FSo { get { return Path.Combine(ThuMuc, "so-bai-hoc.json"); } }
        public static string FLuot { get { return Path.Combine(ThuMuc, "luot.jsonl"); } }
        public static string FTT { get { return Path.Combine(ThuMuc, "trang-thai.json"); } }
        public static string FCauHinh { get { return Path.Combine(ThuMuc, "cau-hinh.json"); } }
        public static string CodexHome { get { return Env("CODEX_HOME") ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".codex"); } }
        public static string FAuth { get { return Env("MIC_CODEX_AUTH") ?? Path.Combine(CodexHome, "auth.json"); } }
        public static string UrlNhanh { get { return Env("MIC_TRANSCRIBE_URL") ?? "https://chatgpt.com/backend-api/transcribe"; } }
        public const int TranBai = 300;

        public static string Iso() { return DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", CultureInfo.InvariantCulture); }
        public static Dictionary<string, object> DocJson(string f) { try { return Json.Dict(Json.Parse(File.ReadAllText(f, Encoding.UTF8))); } catch { return null; } }
        public static void GhiJson(string f, object o)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(f));
            string tam = f + ".tmp"; File.WriteAllText(tam, Json.Ghi(o, true), new UTF8Encoding(false));
            if (File.Exists(f)) File.Delete(f); File.Move(tam, f);
        }
        public static Dictionary<string, object> CauHinh() { return DocJson(FCauHinh) ?? new Dictionary<string, object>(); }

        // ---------- sổ bài học ----------
        public static List<Bai> DocSo()
        {
            var ds = new List<Bai>(); var j = DocJson(FSo); object l;
            if (j != null && j.TryGetValue("bai", out l) && l is List<object>)
                foreach (var o in (List<object>)l)
                {
                    var d = Json.Dict(o); object bat;
                    ds.Add(new Bai { Id = (int)Json.So(d, "id"), Sai = Json.Chuoi(d, "sai") ?? "", Dung = Json.Chuoi(d, "dung") ?? "", Nguon = Json.Chuoi(d, "nguon") ?? "",
                        Ngay = Json.Chuoi(d, "ngay") ?? "", Bat = !d.TryGetValue("bat", out bat) || !(bat is bool) || (bool)bat, Dem = (int)Json.So(d, "dem") });
                }
            return ds;
        }
        public static void GhiSo(List<Bai> ds, bool saoLuu)
        {
            if (saoLuu && File.Exists(FSo)) File.Copy(FSo, FSo + ".bak", true);   // giữ bản sao trước khi ghi
            var l = ds.Select(b => (object)new Dictionary<string, object> { { "id", b.Id }, { "sai", b.Sai }, { "dung", b.Dung }, { "nguon", b.Nguon }, { "ngay", b.Ngay }, { "bat", b.Bat }, { "dem", b.Dem } }).ToList();
            GhiJson(FSo, new Dictionary<string, object> { { "bai", l } });
        }
        static readonly Regex ReBai = new Regex("^[\"“']?(.+?)[\"”']?\\s*(?:→|->|=>|\\bthành\\b)\\s*[\"“']?(.+?)[\"”']?\\s*\\.?$", RegexOptions.IgnoreCase);
        public static string[] TachBai(string cau)
        {
            var m = ReBai.Match((cau ?? "").Trim());
            if (!m.Success) return null;
            string sai = m.Groups[1].Value.Trim(), dung = m.Groups[2].Value.Trim();
            if (sai.Length == 0 || dung.Length == 0 || sai.Length > 60 || dung.Length > 60 || sai == dung) return null;
            return new[] { sai, dung };
        }
        public static Bai Day(string cau, string nguon, out bool gop)
        {
            var t = TachBai(cau);
            if (t == null) throw new Exception("Viết theo mẫu: chữ sai → chữ đúng (vd: Kiều My → Tiểu Mỹ)");
            var ds = DocSo();
            var cu = ds.FirstOrDefault(b => string.Equals(b.Sai, t[0], StringComparison.CurrentCultureIgnoreCase));   // gộp trùng theo chữ sai
            if (cu != null) { cu.Dung = t[1]; cu.Bat = true; cu.Ngay = Iso(); cu.Nguon = nguon; GhiSo(ds, true); gop = true; return cu; }
            if (ds.Count(b => b.Bat) >= TranBai) throw new Exception("Sổ đã có " + TranBai + " bài đang bật, tắt bớt bài cũ trước");
            var moi = new Bai { Id = (ds.Count == 0 ? 0 : ds.Max(b => b.Id)) + 1, Sai = t[0], Dung = t[1], Nguon = nguon, Ngay = Iso(), Bat = true, Dem = 0 };
            ds.Add(moi); GhiSo(ds, true); gop = false; return moi;
        }
        public static void DoiBai(string lenh, int id)
        {
            var ds = DocSo(); var b = ds.FirstOrDefault(x => x.Id == id);
            if (b == null) throw new Exception("Không có bài #" + id);
            if (lenh == "xoa") ds.Remove(b); else b.Bat = lenh == "bat";
            GhiSo(ds, true);
        }
        // Áp MỌI bài đang bật (không cắt), bài có chữ sai dài trước.
        public static string ApBai(string text, List<Bai> ds, List<int> thay)
        {
            foreach (var b in ds.Where(x => x.Bat).OrderByDescending(x => x.Sai.Length))
            {
                var re = new Regex("(?<![\\p{L}\\p{N}])" + Regex.Escape(b.Sai) + "(?![\\p{L}\\p{N}])", RegexOptions.IgnoreCase);
                string moi = re.Replace(text, b.Dung.Replace("$", "$$"));
                if (moi != text) { thay.Add(b.Id); text = moi; }
            }
            return text;
        }

        // ---------- phiên ChatGPT (Codex) ----------
        public static string[] Token()
        {
            var j = DocJson(FAuth); if (j == null) return null;
            object tk; if (!j.TryGetValue("tokens", out tk)) return null;
            var d = Json.Dict(tk); string a = Json.Chuoi(d, "access_token");
            return string.IsNullOrEmpty(a) ? null : new[] { a, Json.Chuoi(d, "account_id") };
        }
#if OFFLINE
        public static bool DaDangNhap { get { return true; } }   // bản offline không cần tài khoản
#else
        public static bool DaDangNhap { get { return Token() != null; } }
#endif
        public static string TimCodex()
        {
            var ds = new List<string>();
            if (Env("MIC_CODEX_BIN") != null) ds.Add(Env("MIC_CODEX_BIN"));
            string app = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), loc = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            ds.Add(Path.Combine(app, "npm\\codex.cmd"));
            ds.Add(Path.Combine(loc, "Microsoft\\WinGet\\Links\\codex.exe"));
            foreach (var p in (Env("PATH") ?? "").Split(Path.PathSeparator))
                foreach (var ten in new[] { "codex.cmd", "codex.exe", "codex" }) { try { ds.Add(Path.Combine(p.Trim(), ten)); } catch { } }
            try   // Codex đi kèm app của OpenAI: %LOCALAPPDATA%/OpenAI/Codex/bin/<mã bản>/codex.exe, lấy bản mới nhất
            {
                string goc = Path.Combine(loc, "OpenAI\\Codex\\bin");
                if (Directory.Exists(goc)) ds.AddRange(new DirectoryInfo(goc).GetDirectories().Select(d => Path.Combine(d.FullName, "codex.exe")).Where(File.Exists).OrderByDescending(f => File.GetLastWriteTimeUtc(f)));
            }
            catch { }
            return ds.FirstOrDefault(p => { try { return File.Exists(p); } catch { return false; } });
        }
        public static ProcessStartInfo LenhCodex(string bin, string thamSo, bool an)
        {
            bool cmd = bin.EndsWith(".cmd", StringComparison.OrdinalIgnoreCase) || bin.EndsWith(".bat", StringComparison.OrdinalIgnoreCase);
            var p = new ProcessStartInfo(cmd ? "cmd.exe" : bin, cmd ? "/c \"\"" + bin + "\" " + thamSo + "\"" : thamSo);
            p.UseShellExecute = false; p.CreateNoWindow = an;
            return p;
        }
        /// Làm mới phiên qua `codex app-server` (account/read refreshToken) — client chính thức của OpenAI.
        public static bool LamMoiPhien(int hanMs)
        {
            string bin = TimCodex(); if (bin == null) return false;
            try
            {
                var si = LenhCodex(bin, "app-server --listen stdio://", true);
                si.RedirectStandardInput = true; si.RedirectStandardOutput = true; si.RedirectStandardError = true;
                si.StandardOutputEncoding = Encoding.UTF8;
                using (var p = Process.Start(si))
                {
                    p.ErrorDataReceived += (s, e) => { }; p.BeginErrorReadLine();
                    bool ok = false;
                    var luong = new Thread(() =>
                    {
                        try
                        {
                            p.StandardInput.WriteLine("{\"id\":1,\"method\":\"initialize\",\"params\":{\"clientInfo\":{\"name\":\"nguyenduc_mic\",\"version\":\"2.0\"},\"capabilities\":{\"experimentalApi\":true}}}");
                            p.StandardInput.Flush();
                            string dong;
                            while ((dong = p.StandardOutput.ReadLine()) != null)
                            {
                                var e = Json.Dict(Json.Parse(dong)); double id = Json.So(e, "id");
                                if (id == 1)
                                {
                                    p.StandardInput.WriteLine("{\"method\":\"initialized\"}");
                                    p.StandardInput.WriteLine("{\"id\":2,\"method\":\"account/read\",\"params\":{\"refreshToken\":true}}"); p.StandardInput.Flush();
                                }
                                else if (id == 2) { ok = !e.ContainsKey("error"); break; }
                            }
                        }
                        catch { }
                    });
                    luong.IsBackground = true; luong.Start(); luong.Join(hanMs);
                    try { if (!p.HasExited) p.Kill(); } catch { }
                    return ok;
                }
            }
            catch { return false; }
        }

        // ---------- chép lời ----------
        public static string ChepNhanh(string wav, bool thuLai)
        {
            var tk = Token(); if (tk == null) throw new WebException("Chưa đăng nhập ChatGPT");
            ServicePointManager.SecurityProtocol |= (SecurityProtocolType)3072;   // TLS 1.2
            string ranh = "NguyenDucMic-" + Guid.NewGuid().ToString("N");
            var rq = (HttpWebRequest)WebRequest.Create(UrlNhanh);
            rq.Method = "POST"; rq.Timeout = 20000; rq.ContentType = "multipart/form-data; boundary=" + ranh;
            rq.Headers["Authorization"] = "Bearer " + tk[0]; rq.Headers["originator"] = "codex_cli_rs";
            if (tk[1] != null) rq.Headers["ChatGPT-Account-Id"] = tk[1];
            byte[] dau = Encoding.UTF8.GetBytes("--" + ranh + "\r\nContent-Disposition: form-data; name=\"file\"; filename=\"audio.wav\"\r\nContent-Type: audio/wav\r\n\r\n");
            byte[] cuoi = Encoding.UTF8.GetBytes("\r\n--" + ranh + "--\r\n"), am = File.ReadAllBytes(wav);
            rq.ContentLength = dau.Length + am.Length + cuoi.Length;
            using (var s = rq.GetRequestStream()) { s.Write(dau, 0, dau.Length); s.Write(am, 0, am.Length); s.Write(cuoi, 0, cuoi.Length); }
            try
            {
                using (var r = (HttpWebResponse)rq.GetResponse())
                using (var doc = new StreamReader(r.GetResponseStream(), Encoding.UTF8))
                {
                    string t = Json.Chuoi(Json.Dict(Json.Parse(doc.ReadToEnd())), "text");
                    if (t == null) throw new WebException("Cổng chép lời ChatGPT trả sai dạng");
                    return t.Trim();
                }
            }
            catch (WebException e)
            {
                var r = e.Response as HttpWebResponse; int ma = r == null ? 0 : (int)r.StatusCode;
                if (ma == 401 && thuLai && LamMoiPhien(20000)) return ChepNhanh(wav, false);   // phiên hết hạn -> làm mới 1 lần
                throw new WebException(ma > 0 ? "Cổng chép lời ChatGPT trả HTTP " + ma : e.Message);
            }
        }
        public static string ChepWhisper(string wav)
        {
            string bin = Env("MIC_WHISPER_BIN");
            if (bin == null) foreach (var p in (Env("PATH") ?? "").Split(Path.PathSeparator)) { try { var f = Path.Combine(p.Trim(), "whisper-cli.exe"); if (File.Exists(f)) { bin = f; break; } } catch { } }
            string mo = Env("MIC_WHISPER_MODEL") ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".cache\\whisper\\ggml-large-v3-turbo-q5_0.bin");
            if (bin == null || !File.Exists(bin) || (Env("MIC_WHISPER_BIN") == null && !File.Exists(mo))) throw new Exception("Máy không có whisper dự phòng");
            var si = new ProcessStartInfo(bin, "-m \"" + mo + "\" -l vi -nt -np -f \"" + wav + "\"");
            si.UseShellExecute = false; si.CreateNoWindow = true; si.RedirectStandardOutput = true; si.StandardOutputEncoding = Encoding.UTF8;
            using (var p = Process.Start(si))
            {
                string o = p.StandardOutput.ReadToEnd(); p.WaitForExit(120000);
                if (p.ExitCode != 0) throw new Exception("whisper lỗi " + p.ExitCode);
                return Regex.Replace(o, "\\s+", " ").Trim();
            }
        }

        // ---------- đếm lỗi liền + báo ----------
        static void BaoMacDinh(string s)
        {
            string lenh = Json.Chuoi(CauHinh(), "lenh_bao");   // lệnh tuỳ chọn, nhận nội dung báo ở %1
            if (!string.IsNullOrEmpty(lenh)) { try { var si = new ProcessStartInfo("cmd.exe", "/c " + lenh + " \"" + s.Replace("\"", "'") + "\""); si.CreateNoWindow = true; si.UseShellExecute = false; Process.Start(si); } catch { } }
            if (ThongBaoFn != null) ThongBaoFn(s);
        }
        public static Action<string> ThongBaoFn;
        public static bool DemLoi(string khoa, string loi)
        {
            var tt = DocJson(FTT) ?? new Dictionary<string, object>();
            object o; var d = tt.TryGetValue(khoa, out o) ? Json.Dict(o) : new Dictionary<string, object>();
            if (loi == null) { if (Json.So(d, "lien") != 0) { d["lien"] = 0; tt[khoa] = d; GhiJson(FTT, tt); } return false; }
            double lien = Json.So(d, "lien") + 1, bayGio = (DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalSeconds;
            d["lien"] = lien; d["loi_cuoi"] = loi.Length > 200 ? loi.Substring(0, 200) : loi;
            bool bao = false;
            if (lien >= 2 && bayGio - Json.So(d, "bao_luc") > 6 * 3600) { d["bao_luc"] = bayGio; bao = true; }
            tt[khoa] = d; GhiJson(FTT, tt);
            if (bao) BaoFn("🎤 Nguyễn Đức Mic: " + (khoa == "nhanh"
                ? "cổng chép lời ChatGPT hỏng 2 lượt liền (" + loi + "). Đang dùng dự phòng. Nếu do đăng nhập: chuột phải icon › Đăng nhập ChatGPT."
                : "chép lời hỏng 2 lượt liền (" + loi + "). Nhật ký: " + FLuot));
            return bao;
        }

        // ---------- 1 lượt ----------
        public static Dictionary<string, object> Chep(string wav, string app)
        {
            Directory.CreateDirectory(ThuMuc);
            var t0 = DateTime.UtcNow; long kich = new FileInfo(wav).Length;
            var l = new Dictionary<string, object> { { "id", Guid.NewGuid().ToString() }, { "t", Iso() }, { "app", app ?? "" }, { "kb", kich / 1024 }, { "giay", Math.Max(0, kich - 44) / 32000 }, { "may", "windows" } };
#if OFFLINE
            string goc, duong = "may";
            try { goc = MayNghe.Chep(wav); }
            catch (Exception e)
            {
                l["ok"] = false; l["ms"] = (int)(DateTime.UtcNow - t0).TotalMilliseconds; l["loi"] = e.Message;
                GhiLuot(l); DemLoi("chep", e.Message); return l;
            }
#else
            string goc, duong = "nhanh";
            try { goc = ChepNhanh(wav, true); DemLoi("nhanh", null); }
            catch (Exception e)
            {
                l["loi_nhanh"] = e.Message; DemLoi("nhanh", e.Message);
                try { goc = ChepWhisper(wav); duong = "whisper"; }
                catch (Exception e2)
                {
                    l["ok"] = false; l["ms"] = (int)(DateTime.UtcNow - t0).TotalMilliseconds; l["loi"] = e.Message + " · " + e2.Message;
                    GhiLuot(l); DemLoi("chep", (string)l["loi"]); return l;
                }
            }
#endif
            var ds = DocSo(); var thay = new List<int>();
            string text = ApBai(goc, ds, thay);
            if (thay.Count > 0) { foreach (var b in ds) if (thay.Contains(b.Id)) b.Dem++; GhiSo(ds, false); }
            l["ok"] = text.Length > 0; l["duong"] = duong; l["ms"] = (int)(DateTime.UtcNow - t0).TotalMilliseconds;
            l["goc"] = goc; l["text"] = text; l["thay"] = thay.Cast<object>().ToList(); l["bai_bat"] = ds.Count(b => b.Bat);
            if (text.Length == 0) l["loi"] = "Không nghe rõ";
            GhiLuot(l); DemLoi("chep", null); return l;
        }
        public static void GhiLuot(Dictionary<string, object> l) { Directory.CreateDirectory(ThuMuc); File.AppendAllText(FLuot, Json.Ghi(l, false) + "\n", new UTF8Encoding(false)); }
        public static List<Dictionary<string, object>> LuotGanDay(int n)
        {
            if (!File.Exists(FLuot)) return new List<Dictionary<string, object>>();
            return File.ReadAllLines(FLuot, Encoding.UTF8).Where(x => x.Trim().Length > 0).Reverse().Take(n).Reverse()
                .Select(x => { try { return Json.Dict(Json.Parse(x)); } catch { return null; } }).Where(x => x != null).ToList();
        }
        public static Dictionary<string, object> TrangThai()
        {
            var ls = LuotGanDay(200); var tot = ls.Where(x => x.ContainsKey("ok") && x["ok"] is bool && (bool)x["ok"]).ToList();
            var ds = DocSo();
            var r = new Dictionary<string, object> { { "tong_luot", File.Exists(FLuot) ? File.ReadAllLines(FLuot).Count(x => x.Trim().Length > 0) : 0 }, { "bai_bat", ds.Count(b => b.Bat) }, { "bai_tong", ds.Count } };
            if (ds.Count > 0) r["hoc_cuoi"] = ds.Max(b => b.Ngay);
            if (tot.Count > 0) { r["ms_tb"] = (int)tot.Average(x => Json.So(x, "ms")); r["ti_le_nhanh"] = 100 * tot.Count(x => Json.Chuoi(x, "duong") == "nhanh") / tot.Count; }
            return r;
        }
    }
}
