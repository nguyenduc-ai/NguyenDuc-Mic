#!/bin/bash
# Thử THẬT chất lượng 2 micro (Claude, ChatGPT) — gọi cổng thật, cần token Claude + đăng nhập ChatGPT.
# Giọng đọc máy (say -v Linh, tiếng Việt) đọc từng câu mẫu ở 2 tốc độ -> chép bằng từng bộ máy -> tính tỉ lệ sai từ (WER) + thời gian.
# Claude đo như app thật: mở kết nối lúc bắt đầu nói (MIC_MO_SAN), ms = thời gian từ lúc dừng nói tới khi có chữ.
# Câu có số ghi 2 cách "chữ|số" (mười lăm = 15): lấy cách khớp hơn, không trừ điểm chỉ vì cách viết số.
# Dữ liệu ghi vào thư mục tạm (không lẫn vào nhật ký thật). Chạy: bash tests/thu-that.sh [số câu]
set -euo pipefail
cd "$(dirname "$0")/.."
B="${MIC_BIN:-$HOME/Applications/Nguyen Duc Mic.app/Contents/MacOS/NguyenDucMic}"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
GOC="$HOME/Library/Application Support/NguyenDucMic/cau-hinh.json"
[ -f "$GOC" ] && python3 -c "import json,sys; d=json.load(open(sys.argv[1])); d.pop('lenh_bao',None); json.dump(d,open(sys.argv[2],'w'))" "$GOC" "$T/cau-hinh.json"
# Token lưu qua menu nằm ở thư mục dữ liệu thật: đưa qua biến môi trường, không chép ra thư mục tạm.
TK="$(dirname "$GOC")/claude-token"
if [ -z "${CLAUDE_CODE_OAUTH_TOKEN:-}" ] && [ -s "$TK" ]; then export CLAUDE_CODE_OAUTH_TOKEN="$(cat "$TK")"; fi
cat > "$T/cau.txt" <<'C'
Chiều nay nhớ gửi báo giá hàng Tết cho khách Kim Mỹ nhé.
Anh ơi đơn hàng của chị Lan ở Long Xuyên giao chưa vậy?
Hôm nay nhân viên Thảo chỉ nghỉ trưa mười lăm phút thôi.|Hôm nay nhân viên Thảo chỉ nghỉ trưa 15 phút thôi.
Kho còn ba trăm hai mươi thùng nước giặt, tuần sau nhập thêm.|Kho còn 320 thùng nước giặt, tuần sau nhập thêm.
Em kiểm tra giúp anh công nợ của khách sỉ tháng mười hai.|Em kiểm tra giúp anh công nợ của khách sỉ tháng 12.
Gửi cho khách link Zalo với số tài khoản Vietcombank của công ty.
Cuộc họp bắt đầu lúc chín giờ sáng thứ Hai, mọi người nhớ đến đúng giờ.|Cuộc họp bắt đầu lúc 9 giờ sáng thứ Hai, mọi người nhớ đến đúng giờ.
Tiểu Mỹ ơi, tổng hợp doanh thu hôm nay rồi báo anh nhé. Cảm ơn em.
C
SO=${1:-8}
head -n "$SO" "$T/cau.txt" > "$T/chon.txt"
i=0
while IFS= read -r dong; do
  cau="${dong%%|*}"
  for toc in 175 230; do
    i=$((i+1)); say -v Linh -r $toc -o "$T/$i.aiff" "$cau"; afconvert -f WAVE -d LEI16@16000 -c 1 "$T/$i.aiff" "$T/$i.wav"
    printf '%s\t%s\t%s\n' "$i" "$toc" "$dong" >> "$T/ds.tsv"
  done
done < "$T/chon.txt"
for may in claude chatgpt; do
  while IFS=$'\t' read -r i toc cau; do
    if [ $may = claude ]; then MIC_MO_SAN=1 MIC_DU_LIEU="$T" "$B" --chep "$T/$i.wav" claude; else MIC_DU_LIEU="$T" "$B" --chep "$T/$i.wav" chatgpt; fi > "$T/kq-$may-$i.json" || true
  done < "$T/ds.tsv"
done
python3 - "$T" <<'PY'
import json, sys, re, unicodedata
T = sys.argv[1]
def tu(s): return re.sub(r"[^\w\s]", " ", unicodedata.normalize("NFC", s.lower())).split()
def wer(a, b):
    a, b = tu(a), tu(b); d = list(range(len(b) + 1))
    for i in range(1, len(a) + 1):
        p, d[0] = d[0], i
        for j in range(1, len(b) + 1): p, d[j] = d[j], min(d[j] + 1, d[j-1] + 1, p + (a[i-1] != b[j-1]))
    return d[len(b)] / max(1, len(a))
ds = [l.rstrip("\n").split("\t") for l in open(f"{T}/ds.tsv")]
tong = {}
for may in ["claude", "chatgpt"]:
    print(f"\n=== {may.upper()} ===")
    w = []; ms = []; hong = 0; dung = 0
    for i, toc, cau in ds:
        try: k = json.load(open(f"{T}/kq-{may}-{i}.json"))
        except Exception: k = {}
        cau0 = cau.split("|")[0]
        if not k.get("ok") or k.get("duong") != ("claude" if may == "claude" else "nhanh"):
            hong += 1; print(f"  ✗ [{toc}] {cau0}\n      -> {k.get('duong')} {k.get('loi') or k.get('loi_claude') or k.get('loi_nhanh') or k.get('text')}"); continue
        e = min(wer(c, k["text"]) for c in cau.split("|")); cau = cau.split("|")[0]; w.append(e); ms.append(k["ms"]); dung += e == 0
        print(f"  {'✓' if e == 0 else '~'} [{toc}] {k['ms']:>5} ms  sai {e*100:4.0f}%  {k['text']}")
    tong[may] = dict(cau=len(ds), hong=hong, dung_het=dung, wer=round(100 * sum(w) / max(1, len(w)), 1), ms_tb=round(sum(ms) / max(1, len(ms))), ms_max=max(ms or [0]))
print("\nTỔNG:", json.dumps(tong, ensure_ascii=False))
c = tong["claude"]
ok = c["hong"] == 0 and c["wer"] <= 10
print("KẾT LUẬN micro Claude:", "ĐẠT" if ok else "CHƯA ĐẠT", f"(cần 0 lượt hỏng và sai từ ≤10%)")
sys.exit(0 if ok else 1)
PY
