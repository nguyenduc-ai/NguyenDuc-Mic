#!/bin/bash
# Cài Nguyễn Đức Mic: build từ mã nguồn rồi chép vào ~/Applications và mở lên.
# Cần: macOS 13+, Xcode Command Line Tools (lệnh swiftc). Chạy: bash cai-dat.sh
set -euo pipefail
cd "$(dirname "$0")"
if ! command -v swiftc >/dev/null; then
  echo "Thiếu công cụ build của Apple. Đang mở hộp cài Command Line Tools — cài xong chạy lại: bash cai-dat.sh"
  xcode-select --install || true; exit 1
fi
APP="$HOME/Applications/Nguyen Duc Mic.app"; B=build/app.app
rm -rf build && mkdir -p "$B/Contents/MacOS" "$B/Contents/Resources" build/icon.iconset
echo "→ Build app…"
# Phải ghi rõ -target: để trống thì swiftc có bản tự đòi macOS mới hơn máy (28 trên máy 27) -> Finder chặn không cho mở app (lỗi -10825).
swiftc -O -target "$(uname -m)-apple-macosx13.0" -o "$B/Contents/MacOS/NguyenDucMic" app/Loi.swift app/Phim.swift app/ChonPhim.swift app/main.swift
swiftc -o build/mkicon app/icon.swift && build/mkicon build/icon-1024.png anh-dai-dien.png
cp anh-dai-dien.png "$B/Contents/Resources/anh-dai-dien.png"
for z in 16 32 128 256 512; do
  sips -z $z $z build/icon-1024.png --out build/icon.iconset/icon_${z}x${z}.png >/dev/null
  sips -z $((z*2)) $((z*2)) build/icon-1024.png --out build/icon.iconset/icon_${z}x${z}@2x.png >/dev/null
done
iconutil -c icns build/icon.iconset -o "$B/Contents/Resources/AppIcon.icns"
cat > "$B/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.nguyenduc.mic</string>
<key>CFBundleName</key><string>Nguyễn Đức Mic</string>
<key>CFBundleDisplayName</key><string>Nguyễn Đức Mic</string>
<key>CFBundleExecutable</key><string>NguyenDucMic</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.7</string>
<key>CFBundleVersion</key><string>11</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSMicrophoneUsageDescription</key><string>Ghi giọng nói của bạn để chép thành chữ và điền vào chỗ con trỏ.</string>
</dict></plist>
PL
# Ký bằng chứng chỉ cố định (ky-app.sh) để giữ quyền Micro/Trợ năng qua các lần nâng cấp.
bash ky-app.sh "$B"
danh_tinh() { codesign -d -r- "$1" 2>&1 | sed -n 's/^#* *designated => //p'; }
CU=""; [ -d "$APP" ] && CU=$(danh_tinh "$APP")
NHAN=com.nguyenduc.mic; PL="$HOME/Library/LaunchAgents/$NHAN.plist"; DL="$HOME/Library/Application Support/NguyenDucMic"
launchctl bootout "gui/$(id -u)/$NHAN" 2>/dev/null || true   # dừng bản đang giữ app chạy, để chép đè an toàn
osascript -e 'quit app id "com.nguyenduc.mic"' 2>/dev/null || true
sleep 1
mkdir -p "$HOME/Applications" && rm -rf "$APP" && cp -R "$B" "$APP"
echo "✅ Đã cài: $APP"
if [ -n "$CU" ] && [ "$CU" != "$(danh_tinh "$APP")" ]; then
  # Đổi chữ ký: dòng quyền cũ vẫn hiện "bật" mà không còn tác dụng, phải xoá thì macOS mới cho cấp lại.
  for q in Accessibility Microphone; do tccutil reset $q com.nguyenduc.mic >/dev/null 2>&1 || true; done
  echo "⚠️  Chữ ký app vừa đổi: cấp lại quyền Micro và Trợ năng 1 lần (các lần nâng cấp sau không phải cấp nữa)."
elif [ -n "$CU" ]; then echo "✅ Chữ ký giữ nguyên: không phải cấp lại quyền"
else echo "→ Cài lần đầu: cấp quyền Micro và Trợ năng theo cửa sổ hướng dẫn"; fi
# Luôn chạy: launchd mở app khi đăng nhập và tự mở lại nếu app bị tắt/văng (KeepAlive). "Tạm tắt" trong menu chỉ ẩn có hẹn giờ.
osascript -e 'tell application "System Events" to delete (every login item whose name is "Nguyen Duc Mic")' >/dev/null 2>&1 || true   # bỏ cách cũ (Login Items), tránh mở 2 lần
mkdir -p "$HOME/Library/LaunchAgents" "$DL"
cat > "$PL" <<PL2
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$NHAN</string>
<key>ProgramArguments</key><array><string>$APP/Contents/MacOS/NguyenDucMic</string></array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><true/>
<key>ThrottleInterval</key><integer>10</integer>
<key>LimitLoadToSessionType</key><string>Aqua</string>
<key>ProcessType</key><string>Interactive</string>
<key>StandardOutPath</key><string>$DL/app.log</string>
<key>StandardErrorPath</key><string>$DL/app.log</string>
</dict></plist>
PL2
if [ "${KHONG_MO:-}" = 1 ]; then echo "→ Chưa bật tự chạy (KHONG_MO=1). Bật: launchctl bootstrap gui/$(id -u) \"$PL\""
else launchctl bootstrap "gui/$(id -u)" "$PL" && echo "✅ Đã bật tự chạy lại khi bị tắt ($PL)"; fi
