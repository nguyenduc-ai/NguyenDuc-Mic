// Bộ nghe tiếng Việt chạy ngay trên máy (bản OFFLINE): VietASR Zipformer (Apache 2.0) qua thư viện sherpa-onnx (Apache 2.0).
// Nạp mô hình 1 lần lúc mở app, sau đó mỗi câu chỉ mất vài phần mười giây. Không gửi gì ra mạng. Viết theo C# 5.
#if OFFLINE
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace NguyenDucMic
{
    public static class MayNghe
    {
        const string DLL = "sherpa-onnx-c-api.dll";
        [DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern IntPtr SherpaOnnxCreateOfflineRecognizer(IntPtr cauHinh);
        [DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern IntPtr SherpaOnnxCreateOfflineStream(IntPtr may);
        [DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern void SherpaOnnxDestroyOfflineStream(IntPtr s);
        [DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern void SherpaOnnxAcceptWaveformOffline(IntPtr s, int tanSo, float[] mau, int n);
        [DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern void SherpaOnnxDecodeOfflineStream(IntPtr may, IntPtr s);
        [DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern IntPtr SherpaOnnxGetOfflineStreamResult(IntPtr s);
        [DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern void SherpaOnnxDestroyOfflineRecognizerResult(IntPtr r);

        static readonly object khoa = new object(); static IntPtr may = IntPtr.Zero;
        public static volatile bool SanSang; public static volatile string LoiNap;

        public static void NapTruoc() { var t = new Thread(() => { try { Nap(); } catch { } }); t.IsBackground = true; t.Start(); }
        static void Nap()
        {
            lock (khoa)
            {
                if (may != IntPtr.Zero) return;
                try
                {
                    // Vào thư mục mô hình rồi dùng tên tệp ngắn: chạy được cả khi tên người dùng Windows có dấu.
                    string thuMuc = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "mo-hinh");
                    foreach (var f in new[] { "encoder.onnx", "decoder.onnx", "joiner.onnx", "tokens.txt" })
                        if (!File.Exists(Path.Combine(thuMuc, f))) throw new Exception("Thiếu tệp " + f + ", hãy cài lại");
                    Environment.CurrentDirectory = thuMuc;
                    // SherpaOnnxOfflineRecognizerConfig (sherpa-onnx 2.0.4, x64). Các trường để 0 = mặc định.
                    IntPtr c = Marshal.AllocHGlobal(4096); Marshal.Copy(new byte[4096], 0, c, 4096);
                    Marshal.WriteInt32(c, 0, 16000); Marshal.WriteInt32(c, 4, 80);
                    Marshal.WriteIntPtr(c, 8, Marshal.StringToHGlobalAnsi("encoder.onnx"));
                    Marshal.WriteIntPtr(c, 16, Marshal.StringToHGlobalAnsi("decoder.onnx"));
                    Marshal.WriteIntPtr(c, 24, Marshal.StringToHGlobalAnsi("joiner.onnx"));
                    Marshal.WriteIntPtr(c, 104, Marshal.StringToHGlobalAnsi("tokens.txt"));
                    Marshal.WriteInt32(c, 112, Math.Max(1, Math.Min(4, Environment.ProcessorCount / 2)));
                    Marshal.WriteIntPtr(c, 120, Marshal.StringToHGlobalAnsi("cpu"));
                    may = SherpaOnnxCreateOfflineRecognizer(c); Marshal.FreeHGlobal(c);
                    if (may == IntPtr.Zero) throw new Exception("Không nạp được bộ nghe, hãy cài lại");
                    LoiNap = null; SanSang = true;
                }
                catch (Exception e) { LoiNap = e.Message; throw; }
            }
        }

        public static string Chep(string wav)
        {
            Nap(); int tanSo; float[] m = DocWav(wav, out tanSo); var kq = new List<string>();
            if (ImLang(m, tanSo)) return "";   // không có tiếng: đừng để mô hình đoán bừa
            lock (khoa)
                foreach (var d in CatDoan(m, tanSo))
                {
                    IntPtr s = SherpaOnnxCreateOfflineStream(may);
                    try
                    {
                        SherpaOnnxAcceptWaveformOffline(s, tanSo, d, d.Length); SherpaOnnxDecodeOfflineStream(may, s);
                        IntPtr r = SherpaOnnxGetOfflineStreamResult(s);
                        if (r != IntPtr.Zero) { kq.Add(Utf8(Marshal.ReadIntPtr(r))); SherpaOnnxDestroyOfflineRecognizerResult(r); }
                    }
                    finally { SherpaOnnxDestroyOfflineStream(s); }
                }
            // Mô hình trả CHỮ HOA không dấu câu -> chữ thường, viết hoa chữ đầu.
            string t = Regex.Replace(string.Join(" ", kq.ToArray()).Replace("<unk>", " "), "\\s+", " ").Trim().ToLowerInvariant().Normalize(NormalizationForm.FormC);
            return t.Length == 0 ? "" : char.ToUpperInvariant(t[0]) + t.Substring(1);
        }
        static string Utf8(IntPtr p)
        {
            if (p == IntPtr.Zero) return ""; int n = 0; while (Marshal.ReadByte(p, n) != 0) n++;
            var b = new byte[n]; Marshal.Copy(p, b, 0, n); return Encoding.UTF8.GetString(b);
        }
        static bool ImLang(float[] m, int ts)
        {
            int o = Math.Max(1, ts / 10);
            for (int i = 0; i + o <= m.Length; i += o)
            { double e = 0; for (int k = i; k < i + o; k++) e += m[k] * m[k]; if (Math.Sqrt(e / o) > 0.002) return false; }
            return true;
        }
        // Đoạn dài hơn 28 giây thì cắt ở chỗ im nhất trong khoảng giây 18–28.
        static IEnumerable<float[]> CatDoan(float[] m, int ts)
        {
            int dau = 0, o = Math.Max(1, ts / 5);
            while (m.Length - dau > 28 * ts)
            {
                int cho = dau + 28 * ts; double it = double.MaxValue;
                for (int i = dau + 18 * ts; i + o <= dau + 28 * ts; i += o / 2)
                { double e = 0; for (int k = i; k < i + o; k++) e += m[k] * m[k]; if (e < it) { it = e; cho = i + o / 2; } }
                var d = new float[cho - dau]; Array.Copy(m, dau, d, 0, d.Length); yield return d; dau = cho;
            }
            var c = new float[m.Length - dau]; Array.Copy(m, dau, c, 0, c.Length); yield return c;
        }
        static float[] DocWav(string f, out int ts)
        {
            byte[] b = File.ReadAllBytes(f); int kenh = 1, bit = 16, i = 12, dl = -1, n = 0; ts = 16000;
            while (i + 8 <= b.Length)
            {
                string ten = Encoding.ASCII.GetString(b, i, 4); int co = BitConverter.ToInt32(b, i + 4);
                if (co < 0 || co > b.Length - i - 8) co = b.Length - i - 8;
                if (ten == "fmt ") { kenh = BitConverter.ToInt16(b, i + 10); ts = BitConverter.ToInt32(b, i + 12); bit = BitConverter.ToInt16(b, i + 22); }
                else if (ten == "data") { dl = i + 8; n = co; break; }
                i += 8 + co + (co & 1);
            }
            if (dl < 0 || kenh < 1 || (bit != 8 && bit != 16)) throw new Exception("Tệp ghi âm sai dạng");
            int buoc = kenh * bit / 8, sl = n / buoc; var m = new float[sl];
            for (int k = 0; k < sl; k++)
            {
                float t = 0;
                for (int c = 0; c < kenh; c++) t += bit == 16 ? BitConverter.ToInt16(b, dl + k * buoc + c * 2) / 32768f : (b[dl + k * buoc + c] - 128) / 128f;
                m[k] = t / kenh;
            }
            return m;
        }
    }
}
#endif
