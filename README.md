# 🎤 Nguyễn Đức Mic

**Phần mềm nói là ra chữ tiếng Việt**, món quà của Nguyễn Đức · *Công Ty Triệu Đô 1 Người*.

## ⬇️ [Bấm vào đây để tải về cho Windows](https://github.com/nguyenduc-ai/NguyenDuc-Mic/archive/refs/heads/main.zip)

![Nút micro Nguyễn Đức](docs/nut-mic.png)

- ✅ Không cần tài khoản
- ✅ Cài xong không cần mạng
- ✅ Giọng nói được xử lý ngay trên máy, không gửi đi đâu
- ✅ Dùng được ở mọi ô gõ chữ: Zalo, Facebook, Word, trình duyệt…

## Cài đặt (1 lần)

Cần: Windows 10 hoặc 11 bản 64-bit, có micro, ổ C trống khoảng 300 MB, RAM nên từ 4 GB.

1. [Tải về](https://github.com/nguyenduc-ai/NguyenDuc-Mic/archive/refs/heads/main.zip), bấm chuột phải vào file, chọn **Extract All** (Giải nén tất cả).
2. Mở thư mục vừa giải nén, bấm đúp **`CAI-DAT.bat`**.
3. Hiện chữ **CAI XONG** là dùng được.

Nếu Windows hiện bảng cảnh báo: bấm **Thông tin thêm** (More info), rồi **Vẫn chạy** (Run anyway). Windows hỏi vì phần mềm chưa có chữ ký số.

## Cách dùng

| Việc | Cách làm |
|---|---|
| Bắt đầu nói | Bấm vào ô muốn gõ, rồi bấm **Shift 2 lần** thật nhanh |
| Dừng, chữ tự hiện ra | Bấm **Shift 1 lần** |
| Huỷ | Bấm **Esc** |
| Dạy máy một từ hay nghe sai | Chuột phải nút micro › **Dạy từ** › gõ `chữ sai -> chữ đúng` |
| Tắt tự mở cùng Windows (mặc định bật) | Chuột phải nút micro › bỏ tích **Mở khi khởi động máy** |

Mỗi lần nói tối đa 5 phút.

## Cần biết

- Chữ ra chưa có dấu chấm, dấu phẩy. Tên riêng chưa viết hoa. Số được viết bằng chữ.
- Tiếng Anh xen trong câu có thể nghe sai.
- Không thu được tiếng: Cài đặt Windows › Quyền riêng tư › Micro › cho phép ứng dụng máy tính dùng micro.

## Máy Mac

Bản Mac là bản riêng, cần tài khoản Claude hoặc ChatGPT và cần mạng. Xem [hướng dẫn cho Mac](docs/MAC.md).

## Cho người làm kỹ thuật

- `win/`: bản Windows (C# 5, .NET Framework 4), được `CAI-DAT.bat` biên dịch bằng `csc.exe` có sẵn trong Windows với `/define:OFFLINE`. `MayNghe.cs` là bộ nghe trên máy, `Loi.cs` là lõi, `App.cs` là giao diện.
- `win/mo-hinh/`: mô hình tiếng Việt VietASR Zipformer. `win/thu-vien/`: sherpa-onnx, ONNX Runtime và Visual C++ Runtime.
- `anh-dai-dien.png`: ảnh trên nút micro. `app/`: bản macOS (Swift).
- Phần mềm dùng các thành phần mã nguồn mở, xem [GIAY-PHEP.txt](GIAY-PHEP.txt).
