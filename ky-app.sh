#!/bin/bash
# Ký app bằng 1 chứng chỉ CỐ ĐỊNH của riêng máy này, để macOS nhận ra bản mới vẫn là app cũ -> giữ quyền Micro/Trợ năng qua các lần nâng cấp.
# (Ký tạm "-" thì danh tính app = mã băm của bản build: build lại là mất quyền.)
# Dùng: bash ky-app.sh <đường dẫn .app>
# Chứng chỉ tự tạo ở lần đầu, nằm trong keychain riêng; mật khẩu keychain đó cất trong keychain đăng nhập. KHÔNG được máy tin cậy cho việc gì khác.
# Đừng xoá keychain này: mất nó thì lần cài sau phải cấp quyền lại 1 lần.
set -euo pipefail
APP="$1"; TEN="Nguyen Duc Mic (ky tai may)"; MUC="com.nguyenduc.mic.ky"
KC="${MIC_KY_KEYCHAIN:-$HOME/Library/Keychains/nguyenduc-mic-ky.keychain-db}"
if [ ! -f "$KC" ]; then
  # Máy đã có chứng chỉ Apple Development thì danh tính vốn đã cố định, dùng luôn.
  ID=$(security find-identity -v -p codesigning 2>/dev/null | awk '/Apple Development/ {print $2; exit}' || true)
  if [ -n "$ID" ]; then codesign --force --sign "$ID" "$APP"; codesign --verify "$APP"; exit 0; fi
  echo "→ Tạo chứng chỉ ký riêng cho máy này (chỉ 1 lần)…"
  T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; chmod 700 "$T"
  MK=$(/usr/bin/openssl rand -hex 24)
  cat > "$T/c.cnf" <<C
[req]
distinguished_name=d
x509_extensions=x
prompt=no
[d]
CN=$TEN
[x]
basicConstraints=critical,CA:false
keyUsage=critical,digitalSignature
extendedKeyUsage=critical,codeSigning
C
  /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -config "$T/c.cnf" -keyout "$T/k.pem" -out "$T/c.pem" 2>/dev/null
  /usr/bin/openssl pkcs12 -export -inkey "$T/k.pem" -in "$T/c.pem" -name "$TEN" -out "$T/c.p12" -passout "pass:$MK"
  trap 'rm -rf "$T"; security delete-keychain "$KC" 2>/dev/null || true' EXIT   # hỏng giữa chừng thì không để lại keychain dở dang
  security create-keychain -p "$MK" "$KC"
  security import "$T/c.p12" -k "$KC" -P "$MK" -T /usr/bin/codesign >/dev/null
  security set-key-partition-list -S apple-tool:,apple: -s -k "$MK" "$KC" >/dev/null 2>&1
  security add-generic-password -U -a "$KC" -s "$MUC" -w "$MK"
  rm -rf "$T"; trap - EXIT
fi
MK=$(security find-generic-password -a "$KC" -s "$MUC" -w 2>/dev/null) || {
  echo "Không đọc được mật khẩu của chứng chỉ ký (app đang cài vẫn nguyên)."
  echo "• Đang chạy qua SSH: chạy lại trong Terminal của máy, hoặc mở khoá: security unlock-keychain"
  echo "• Mất hẳn mật khẩu: đổi tên $KC rồi chạy lại, sau đó cấp quyền lại 1 lần."; exit 1; }
security unlock-keychain -p "$MK" "$KC"
ID=$(security find-identity -p codesigning "$KC" | awk '/\) [0-9A-F]+ "/ {print $2; exit}')
[ -n "$ID" ] || { echo "Không thấy chứng chỉ ký trong $KC"; exit 1; }
# codesign chỉ tìm trong danh sách keychain của người dùng: thêm vào lúc ký, xong trả lại đúng danh sách cũ.
CU=(); while IFS= read -r d; do CU+=("$d"); done < <(security list-keychains -d user | sed -E 's/^ *"(.*)"$/\1/' | grep -vxF "$KC")
tra() { security list-keychains -d user -s ${CU[@]+"${CU[@]}"}; security lock-keychain "$KC"; }
trap tra EXIT
security list-keychains -d user -s ${CU[@]+"${CU[@]}"} "$KC"
codesign --force --sign "$ID" "$APP"
codesign --verify "$APP"
