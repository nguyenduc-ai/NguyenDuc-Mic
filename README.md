# 🎤 Nguyễn Đức Mic

**Phần mềm nói thành chữ tiếng Việt** — món quà của Nguyễn Đức · *Công Ty Triệu Đô 1 Người*.

## ⬇️ [Bấm vào đây để tải về](https://github.com/nguyenduc-ai/NguyenDuc-Mic/archive/refs/heads/main.zip)

Tải xong giải nén, rồi làm theo phần cài đặt cho **Windows** hoặc **macOS** bên dưới.

![Nút micro Nguyễn Đức](docs/nut-mic.png)

---

Nói thành chữ ở **bất kỳ ô nhập nào** trên **macOS và Windows** (Zalo, Chrome, Word, Messenger, ô chat AI…).
Bấm **Shift 2 lần** → ô micro hiện ngay cạnh con trỏ → nói → bấm **Shift 1 lần** → khoảng 1 giây sau chữ tự điền vào đúng chỗ con trỏ.
(Shift không gõ ra ký tự nào nên không làm bẩn ô chat. Trên Mac [đổi được sang phím khác](#đổi-phím-để-nói-macos).)

Chép lời bằng **micro Claude** (cùng cổng nút micro `/voice` của Claude Code dùng) hoặc **micro ChatGPT** (cùng cổng nút micro của ChatGPT/Codex) — **bấm icon micro để chọn**. Bộ máy đã chọn hỏng thì app tự dùng bộ máy kia, rồi whisper tại máy, nên không mất lượt nói.

| | Micro Claude | Micro ChatGPT |
|---|---|---|
| Cách gửi | Mở kết nối ngay lúc bắt đầu nói, dừng là gửi | Nói xong mới gửi cả đoạn |
| Chữ ra sau khi dừng (đo 22/12/2026) | ~0,55 giây | ~0,9 giây |
| Sai từ (16 câu tiếng Việt, `tests/thu-that.sh`) | 2,0% | 5,4% |
| Cần | Token OAuth Claude (gói Pro/Max) | Đăng nhập ChatGPT qua Codex |

## Cài trên macOS (1 lần)

Cần: macOS 13 trở lên · ít nhất 1 trong 2:
- **Claude**: tài khoản Claude Pro/Max + [Claude Code](https://claude.com/claude-code) để tạo token (`claude setup-token`), hoặc
- **ChatGPT**: **app ChatGPT cho Mac** (bản mới, có Codex) *hoặc* Codex CLI (`npm i -g @openai/codex`) + tài khoản ChatGPT.

```bash
git clone https://github.com/nguyenduc-ai/NguyenDuc-Mic.git
cd NguyenDuc-Mic
bash cai-dat.sh
```

Script tự build app, cài vào `~/Applications/Nguyen Duc Mic.app` và bật **luôn chạy**: một LaunchAgent (`~/Library/LaunchAgents/com.nguyenduc.mic.plist`, KeepAlive) mở app khi đăng nhập và tự mở lại sau vài giây nếu app bị tắt/văng. Muốn tắt hẳn: `launchctl bootout gui/$(id -u)/com.nguyenduc.mic`. Nếu máy chưa có công cụ build của Apple, nó mở hộp cài **Command Line Tools** — cài xong chạy lại `bash cai-dat.sh`.

**Nâng cấp không mất quyền:** `ky-app.sh` ký app bằng một chứng chỉ cố định của riêng máy bạn (tự tạo ở lần cài đầu, nằm trong `~/Library/Keychains/nguyenduc-mic-ky.keychain-db`), nên chạy lại `bash cai-dat.sh` thì quyền Micro và Trợ năng vẫn giữ. Đừng xoá keychain này.

Lần mở đầu tiên app hiện cửa sổ 3 bước:

1. **Tài khoản AI** — dùng Claude: chạy `claude setup-token` trong Terminal, rồi bấm icon › *Thêm token Claude…* và dán token (app tự bỏ xuống dòng, dấu cách thừa và thử kết nối, chạy được mới lưu). Dùng ChatGPT: bấm *Đăng nhập ChatGPT*, trình duyệt mở trang đăng nhập OpenAI, đăng nhập xong là liên kết xong.
2. **Cho phép Micro.**
3. **Cho phép Trợ năng** (Cài đặt hệ thống › Quyền riêng tư & Bảo mật › Trợ năng › bật *Nguyễn Đức Mic*) — để app nghe phím bấm và tự dán chữ.
   Nếu đã có *Nguyễn Đức Mic* trong danh sách mà bấm phím vẫn không chạy: chọn nó, bấm **−** để xoá, rồi bật lại từ cửa sổ cài đặt của app.

## Cài trên Windows 10/11 (1 lần)

Cần: tài khoản ChatGPT · **Codex CLI** (cài [Node.js](https://nodejs.org) rồi mở Command Prompt gõ `npm i -g @openai/codex`). Không cần Visual Studio — app được biên dịch bằng `csc.exe` có sẵn trong Windows.

1. [Tải về](https://github.com/nguyenduc-ai/NguyenDuc-Mic/archive/refs/heads/main.zip) rồi giải nén.
2. Mở thư mục `win`, bấm đúp **`cai-dat.bat`**. App được cài vào `%LOCALAPPDATA%\NguyenDucMic`, có lối tắt trong Start Menu, và tự mở lên.
3. Lần đầu: bấm **Đăng nhập** → cửa sổ Codex mở trình duyệt trang đăng nhập OpenAI → đăng nhập xong là dùng được.
4. Nếu Windows chặn micro: Cài đặt › Quyền riêng tư › Micro › bật *Cho phép ứng dụng máy tính truy cập micro*.

Icon micro xanh nằm góc phải màn hình và ở khay hệ thống (cạnh đồng hồ). Chuột phải để mở menu.

## Cách dùng

| Việc | Cách |
|---|---|
| Bắt đầu nói | Bấm **Shift 2 lần** nhanh (trong 0,4 giây) · (Mac: thêm `⌃⌥Space`, hoặc menu › *Bắt đầu nói*) |
| Dừng & điền chữ | Bấm **Shift 1 lần** · hoặc bấm icon |
| Chọn micro Claude / ChatGPT | **Bấm icon micro** (Mac) › *Bộ máy chép lời* · biểu tượng 🎤 trên thanh menu cũng mở menu này |
| Đổi phím để nói | **Bấm icon micro** (Mac) › *Phím để nói* |
| Huỷ | `Esc` |
| Tạm tắt | Menu › *Tạm tắt 1 giờ* (mở app lại để bật ngay) |
| Menu (Windows) | Chuột phải icon micro · icon ở khay hệ thống |

- Icon micro nổi kéo đi đâu cũng được; tắt được ở menu *Hiện icon nổi*.
- Chữ được dán bằng ⌘V rồi trả lại clipboard cũ của bạn.
- Nhãn sau mỗi lượt cho biết bộ máy nào đã chép (vd `0,6s · Claude`). Bộ máy đã chọn bị hỏng thì ô cạnh con trỏ hiện màu cam kèm lý do (vd `Claude lỗi: token sai/hết hạn → ChatGPT`); rê chuột lên icon để xem câu lỗi đầy đủ.
- Mặc định **bỏ dấu chấm ở cuối** chữ dán vào (giữ `?`, `!` và dấu chấm giữa các câu). Tắt/bật ở menu › *Bỏ dấu chấm cuối câu* (`cau-hinh.json` `bo_cham_cuoi`).

Gõ chữ hoa bằng Shift (Shift + chữ), giữ Shift lâu, Shift + bấm chuột, hay tổ hợp ⌘/Ctrl + Shift đều **không** bật micro.

### Đổi phím để nói (macOS)

Bấm icon micro › **Phím để nói** › **Bấm phím bạn thích…** rồi bấm thẳng phím đó trên bàn phím, hoặc chọn nhanh Shift, Option (Alt), F8, F9.

| Loại phím | Cách dùng |
|---|---|
| Phím bổ trợ đứng riêng: Shift, Option (Alt), Control (Ctrl), Command (phím Windows), Fn | Bấm **2 lần** để nói, **1 lần** để dừng. Trái hay phải đều được |
| Phím thường: F1–F20, chữ, số, Space, âm lượng, phát nhạc… | Bấm **1 lần** để nói, bấm lần nữa để dừng |
| Tổ hợp, vd `Ctrl + Option + M`, `Option + Space` | Bấm **1 lần** để nói, bấm lần nữa để dừng |

- **Phím nào cũng chọn được**, kể cả phím chữ, phím âm lượng, độ sáng, phát nhạc. Phím có hệ quả thì cửa sổ hiện cảnh báo vàng để bạn tự quyết, vd chọn `A` thì không gõ được chữ A nữa. Chỉ 3 phím không dùng được: `Esc` (huỷ lượt nói), `Caps Lock` và `⌃⌥Space` (app đã dùng sẵn).
- Bàn phím Apple: đã chọn F8 hoặc F9 thì bấm thẳng phím đó là được, không cần giữ `fn`. Phím `Fn`/🌐 dùng được nhưng macOS vẫn đổi bộ gõ hay mở emoji theo.
- *Tắt phím, chỉ bấm icon* để tạm thôi dùng phím; chọn lại một phím bất kỳ là bật lại.

## Tự học từ của bạn (vòng phản hồi)

- Mỗi lượt được ghi vào nhật ký: thời gian, app đích, chữ gốc, chữ đã sửa, mất bao lâu.
- Máy nghe sai tên riêng? Menu › **Dạy từ** › gõ `chữ sai → chữ đúng` (vd `Kiều My → Tiểu Mỹ`). Từ lượt sau máy tự sửa. Bài trùng được gộp, tối đa 300 bài đang bật, luôn giữ bản sao `.bak` trước khi ghi.
- Menu › **Sổ bài học** để xem / tắt / bật / xoá; **Trạng thái vòng học** để so từng bộ máy bằng số thật (số lượt, thời gian trung bình, số lần hỏng), lần học cuối.
- Micro Claude hoặc ChatGPT hỏng 2 lượt liền → hiện thông báo macOS (≤1 lần / 6 giờ), nói rõ micro nào và cách sửa.
- Phím để nói cũng được đo: mỗi lần bấm phím ghi lại là nói thật hay **bật nhầm** (huỷ trong 2 giây đầu, hoặc không có tiếng nói). Phím nào nhầm 6 trong 20 lần gần nhất thì app nhắc đổi phím (≤1 lần / 7 ngày cho mỗi phím; tắt bằng `"nhac_phim": false` trong `cau-hinh.json`). Xem số ở **Trạng thái vòng học**.

Dữ liệu nằm ở `~/Library/Application Support/NguyenDucMic/` (Mac) hoặc `%APPDATA%\NguyenDucMic\` (Windows):
`luot.jsonl` (nhật ký: `may_chon`, `duong` = claude / nhanh (ChatGPT) / whisper, `phim` đã bật lượt nói, `loi_claude`, `loi_nhanh`) · `so-bai-hoc.json` (sổ) · `phim.json` (số lần bấm và bật nhầm của từng phím) · `chan-doan-app.json` (app đã có quyền gì, đang nghe phím nào, nhận phím lần cuối lúc nào) · `claude-token` (token Claude, quyền 600) · `cau-hinh.json` (`bo_may`: claude|chatgpt; `phim`: phím để nói, sửa tệp là app nhận trong 2 giây; tuỳ chọn `claude_env_file`: tệp .env có dòng `CLAUDE_CODE_OAUTH_TOKEN=`; `lenh_bao`: lệnh shell nhận nội dung báo ở $1 để gửi cảnh báo đi nơi khác).

## Cách hoạt động & lưu ý

- **Micro Claude**: ghi âm WAV 16 kHz; kết nối WebSocket tới cổng chép lời của Claude Code (`wss://api.anthropic.com/api/ws/speech_to_text/voice_stream`, ngôn ngữ `vi`) được mở ngay lúc bắt đầu nói và giữ bằng KeepAlive; dừng nói thì gửi âm thanh + `CloseStream`, nhận chữ (ghép các câu). Token Claude lấy theo thứ tự: biến `CLAUDE_CODE_OAUTH_TOKEN` › tệp `claude-token` › `claude_env_file`.
- **Micro ChatGPT**: ghi âm WAV 16 kHz → gửi lên cổng chép lời của ChatGPT bằng phiên đăng nhập Codex trên máy (`~/.codex/auth.json`, Windows: `%USERPROFILE%\.codex\auth.json`). Phiên hết hạn thì app nhờ Codex làm mới tự động.
- Đăng nhập/làm mới phiên đều đi qua **Codex — client chính thức của OpenAI**; app không thấy mật khẩu của bạn.
- Cả 2 cổng chép lời đều là cổng nội bộ (nút micro của Claude Code / ChatGPT), **không phải API công khai** — Anthropic/OpenAI có thể đổi bất cứ lúc nào. Khi một cổng hỏng app dùng cổng kia, rồi **whisper chạy tại máy** nếu có (`brew install whisper-cpp` + model `~/.cache/whisper/ggml-large-v3-turbo-q5_0.bin`).
- Âm thanh được gửi lên Claude / ChatGPT giống như khi bạn bấm micro trong Claude Code / ChatGPT.

## Dòng lệnh (macOS)

```bash
B="$HOME/Applications/Nguyen Duc Mic.app/Contents/MacOS/NguyenDucMic"
"$B" --trang-thai            # đăng nhập, tốc độ, số bài
"$B" --chep file.wav         # chép 1 file bằng bộ máy đang chọn
"$B" --chep file.wav claude  # chép bằng bộ máy chỉ định (claude | chatgpt)
"$B" --may chatgpt           # đổi bộ máy mặc định
"$B" --day "Kiều My → Tiểu Mỹ"
"$B" --so                    # liệt kê sổ · --so tat 3 · --so bat 3 · --so xoa 3
bash tests/chay-test.sh      # test cửa sổ chọn phím + lõi (máy chủ giả Claude WebSocket + ChatGPT, không gọi mạng thật, không gửi phím)
bash tests/thu-that.sh       # thử THẬT 16 lượt tiếng Việt cho cả 2 micro: tỉ lệ sai từ + thời gian
```

## Cấu trúc mã

- `app/` — bản macOS (Swift): `Loi.swift` lõi (chép lời, sổ, nhật ký), `Phim.swift` phím để nói (luật nhận/từ chối, bộ nhận phím, số đo), `ChonPhim.swift` cửa sổ chọn phím, `main.swift` giao diện, `icon.swift` vẽ icon.
- `anh-dai-dien.png` — ảnh chân dung trên nút micro (vuông 512×512). Muốn đổi ảnh: thay tệp này rồi chạy lại bộ cài.
- `win/` — bản Windows (C# 5, .NET Framework 4): `Loi.cs` lõi tương ứng, `App.cs` giao diện, `cai-dat.bat`. Bản này chưa có phần chọn bộ máy và đổi phím.
- `tests/` — test macOS: `swift/` lõi + phím, `cua-so/` cửa sổ chọn phím (không hiện lên màn hình).
