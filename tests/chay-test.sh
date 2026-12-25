#!/bin/bash
# Test lõi Nguyễn Đức Mic: máy chủ giả (python) + whisper giả + Codex giả; không gọi mạng thật, không gửi thông báo thật.
set -euo pipefail
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'kill $PID 2>/dev/null; rm -rf "$T"' EXIT
echo '{"tokens":{"access_token":"tk","account_id":"acc"}}' > "$T/auth.json"
printf '#!/bin/sh\necho " kiều my ơi, whisper đây"\n' > "$T/whisper"; chmod +x "$T/whisper"
printf '#!/bin/sh\nexit 1\n' > "$T/codex"; chmod +x "$T/codex"
cat > "$T/srv.py" <<'PY'
import http.server, json, sys, base64, hashlib, struct
def doc_khung(f):   # đọc 1 khung WebSocket từ client (có mặt nạ)
    h = f.read(2)
    if len(h) < 2: return None, None
    op, n = h[0] & 15, h[1] & 127
    if n == 126: n = struct.unpack('>H', f.read(2))[0]
    elif n == 127: n = struct.unpack('>Q', f.read(8))[0]
    m = f.read(4) if h[1] & 128 else b'\0\0\0\0'
    d = bytearray(f.read(n))
    for i in range(len(d)): d[i] ^= m[i % 4]
    return op, bytes(d)
def gui_khung(w, s, op=1):
    b = s.encode() if isinstance(s, str) else s
    w.write(bytes([128 | op]) + (bytes([len(b)]) if len(b) < 126 else bytes([126]) + struct.pack('>H', len(b))) + b); w.flush()
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def do_GET(s):   # giả cổng chép lời Claude (WebSocket)
        q = s.path.split('?', 1)[-1]
        ok = s.path.startswith('/ws-ok') and s.headers.get('Authorization') == 'Bearer ctk' and 'language=vi' in q and 'sample_rate=16000' in q
        if not ok:
            s.send_response(401); s.send_header('Content-Length', '0'); s.end_headers(); return
        k = base64.b64encode(hashlib.sha1((s.headers['Sec-WebSocket-Key'] + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11').encode()).digest()).decode()
        s.send_response(101); s.send_header('Upgrade', 'websocket'); s.send_header('Connection', 'Upgrade'); s.send_header('Sec-WebSocket-Accept', k); s.end_headers(); s.wfile.flush()
        am = 0
        while True:
            op, d = doc_khung(s.rfile)
            if op is None or op == 8: return
            if op == 2: am += len(d)
            if op == 1 and b'CloseStream' in d:
                if am >= 32000:   # có đủ âm thanh mới trả chữ; 2 câu, chữ tạm cộng dồn như cổng thật
                    for t in ['kiều', 'kiều my ơi,']: gui_khung(s.wfile, json.dumps({'type': 'TranscriptText', 'data': t}))
                    gui_khung(s.wfile, '{"type": "TranscriptEndpoint"}')
                    for t in ['gọi', 'gọi shin su.']: gui_khung(s.wfile, json.dumps({'type': 'TranscriptText', 'data': t}))
                gui_khung(s.wfile, '{"type": "TranscriptStreamEnd", "outcome": "ok"}')
                gui_khung(s.wfile, b'\x03\xe8', 8); return
class H2(H):
    def do_POST(s):
        s.rfile.read(int(s.headers.get('Content-Length', 0)))
        ok = s.path == '/ok' and s.headers.get('Authorization') == 'Bearer tk' and s.headers.get('ChatGPT-Account-Id') == 'acc' and 'multipart/form-data' in s.headers.get('Content-Type', '')
        b = json.dumps({'text': 'Kiều My ơi, gọi shin su.'}).encode() if ok else b'{}'
        s.send_response(200 if ok else 401); s.send_header('Content-Length', str(len(b))); s.end_headers(); s.wfile.write(b)
    def log_message(s, *a): pass
H = H2
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), H); print(srv.server_port, flush=True); srv.serve_forever()
PY
python3 "$T/srv.py" > "$T/port" & PID=$!
for i in $(seq 50); do [ -s "$T/port" ] && break; sleep 0.1; done
P=$(cat "$T/port")
swiftc app/Loi.swift app/Phim.swift app/ChonPhim.swift tests/cua-so/main.swift -o "$T/cua-so" 2>&1 | grep -v warning || true
"$T/cua-so"
swiftc -O app/Loi.swift app/Phim.swift tests/swift/main.swift -o "$T/test" 2>&1 | grep -v warning || true
MIC_BO_MAY=chatgpt MIC_CLAUDE_TOKEN="" MIC_CLAUDE_URL="ws://127.0.0.1:$P/ws-ok" MIC_URL_WS_LOI="ws://127.0.0.1:$P/ws-loi" \
MIC_DU_LIEU="$T" MIC_CODEX_AUTH="$T/auth.json" MIC_CODEX_BIN="$T/codex" MIC_WHISPER_BIN="$T/whisper" \
MIC_TRANSCRIBE_URL="http://127.0.0.1:$P/ok" MIC_URL_LOI="http://127.0.0.1:$P/loi" "$T/test"
