"""Exercise the Linux bridge over verified loopback TLS. No real keys or external calls."""
import ctypes as C
import json
import shutil
import sys
import os
import secrets
import ssl
import subprocess
import tempfile
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

keys = [secrets.token_hex(32) for _ in range(3)]
seen = []
sample = 'data: {"text":"café 日本語"}\r\n\r\n'.encode()


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def adapter(self):
        fields = [self.headers.get(x) for x in ("Authorization", "x-api-key", "x-goog-api-key")]
        p = next(i for i, field in enumerate(fields) if field)
        assert fields[p] == ("Bearer " if p == 0 else "") + "fixture-only"
        model = ("gpt-test", "claude-test", "gemini-test")[p]
        if self.command == "GET":
            assert self.path == ("/v1/models", "/v1/models?limit=1000", "/v1beta/models?pageSize=1000")[p]
            page = {"data": [{"id": model}]} if p != 2 else {"models": [
                {"name": "models/" + model, "supportedGenerationMethods": ["generateContent"]}]}
            payload = json.dumps(page).encode()
            self.send_response(200)
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
            return
        assert self.path == ("/v1/responses", "/v1/messages",
                             "/v1beta/models/gemini-test:streamGenerateContent?alt=sse")[p]
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        assert "Hello" in json.dumps(body) and "fixture-only" not in json.dumps(body)
        if p < 2:
            assert body["model"] == model and body["stream"]
        if p == 0:
            assert body["store"] is False
        def chunk(value):
            return ({"type": "response.output_text.delta", "delta": value},
                    {"type": "content_block_delta", "delta": {"type": "text_delta", "text": value}},
                    {"candidates": [{"content": {"parts": [{"text": value}]}}]})[p]
        end = ({"type": "response.completed"}, {"type": "message_stop"},
               {"candidates": [{"finishReason": "STOP"}]})[p]
        frames = [("data: " + json.dumps(item, ensure_ascii=False) + "\n\n").encode()
                  for item in [chunk("Árbol"), chunk(" 日本語"), end]]
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Content-Length", str(sum(map(len, frames))))
        self.end_headers()
        try:
            self.wfile.write(frames[0])
            self.wfile.flush()
            time.sleep(.35)
            self.wfile.write(b"".join(frames[1:]))
        except OSError:
            pass

    def do_GET(self):
        if self.path.startswith("/v1"):
            return self.adapter()
        p, case = self.path.strip("/").split("/")
        index = int(p)
        fields = [self.headers.get(x) for x in ("Authorization", "x-api-key", "x-goog-api-key")]
        expected = [None] * 3
        expected[index] = ("Bearer " if not index else "") + keys[index]
        assert fields == expected
        if index == 1:
            assert self.headers["anthropic-version"] == "2023-06-01"
        assert not any(k in self.path for k in keys)
        body = self.rfile.read(int(self.headers.get("Content-Length", "0")))
        assert not any(k.encode() in body for k in keys)
        seen.append((self.command, case))
        code = int(case) if case.isdecimal() else 200
        self.send_response(code)
        if code == 302:
            self.send_header("Location", "/0/unexpected")
        if case == "broken":
            self.send_header("Content-Length", "9000")
        else:
            size = 2200000 if case == "huge" else len(sample) if code == 200 else len(keys[index])
            self.send_header("Content-Length", str(size))
        self.end_headers()
        try:
            if case == "stall":
                time.sleep(2)
            if case == "huge":
                self.wfile.write(b"x" * 2200000)
            elif code == 200:
                self.wfile.write(sample[:15])
                self.wfile.flush()
                time.sleep(.003)
                self.wfile.write(sample[15:])
            else:
                self.wfile.write(keys[index].encode())
        except OSError:
            pass

    do_POST = do_GET


def call(p, op, case="200", body=b"", cancel=False):
    h = lib.bc_start(p, op, f"/{p}/{case}".encode(), body, 1)
    assert h
    out = C.create_string_buffer(7)
    data = bytearray()
    start = time.monotonic()
    while True:
        elapsed = time.monotonic() - start
        assert elapsed < 4
        n = lib.bc_read(h, out, len(out), int(cancel and elapsed > .05))
        if n < 0:
            assert not any(k.encode() in data for k in keys)
            return n, data
        if n:
            data.extend(out.raw[:n])
        else:
            time.sleep(.001)


with tempfile.TemporaryDirectory() as tmp, ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
    d = Path(tmp)
    cert = d / "cert.pem"
    subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "1",
                    "-keyout", d/"key", "-out", cert, "-subj", "/CN=localhost",
                    "-addext", "subjectAltName=IP:127.0.0.1"], check=True, stderr=subprocess.DEVNULL)
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(cert, d/"key")
    server.socket = ctx.wrap_socket(server.socket, server_side=True)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    original = Path("scripts/cloud.c").read_text()
    # Edit only a temporary test translation unit. Production has no URL or CA override.
    source = original.replace('"https://%s%s",hosts[j->p],j->path',
                              f'"https://127.0.0.1:{server.server_port}%s",j->path')
    assert source != original
    source = source.replace("SET(URL,url);", f'SET(URL,url); if(!strstr(url,"untrusted")) {{ SET(CAINFO,"{cert}"); }}')
    (d/"test.c").write_text(source)
    subprocess.run([os.getenv("BLOOD_CC", "cc"), "-O2", "-shared", "-fPIC", "-DBC_NO_VAULT",
                    d/"test.c", "-lcurl", "-pthread", "-o", d/"test.so"], check=True)
    lib = C.CDLL(str(d/"test.so"))
    lib.bc_start.restype = C.c_uint64
    lib.bc_start.argtypes = [C.c_uint32, C.c_uint32, C.c_char_p, C.c_char_p, C.c_uint32]
    lib.bc_read.argtypes = [C.c_uint64, C.c_void_p, C.c_uint32, C.c_int32]
    for p in range(3):
        assert call(p, 0)[0] == -4
        assert call(p, 2, body=b"not\r\nvalid")[0] == -6
        assert call(p, 2, body=keys[p].encode())[0] == -8
        assert call(p, 0, "untrusted")[0] == -1
        assert call(p, 0) == (-11, sample)
        assert call(p, 1, body=b"{}") == (-11, sample)
        for status in [302, 400, 401, 403, 404, 429, 503]:
            assert call(p, 0, str(status)) == (-status, b"")
    assert not any(case == "unexpected" for _, case in seen)
    assert call(0, 0, "broken")[0] == -1
    assert call(1, 0, "stall")[0] == -2
    assert call(2, 0, "stall", cancel=True)[0] == -5
    assert call(0, 0, "huge")[0] == -3
    start = time.monotonic()
    for i in range(100):
        assert call(i % 3, 0) == (-11, sample)
    print(f"100 simulated TLS requests in {time.monotonic()-start:.2f}s")
    for p in range(3):
        assert call(p, 4)[0] == -10
        assert call(p, 0)[0] == -4
    if "--blood" in sys.argv:
        for folder in ["src", "assets"]:
            shutil.copytree(folder, d/folder)
        shutil.copy("package.blood", d)
        shutil.copy("package.lock", d)
        (d/"scripts").mkdir()
        (d/"scripts/cloud.c").write_text("#define BC_NO_VAULT\n" + source)
        entry = d/"src/ai/harness.blood"
        line = "code = run(args[0], jobs, done, cancel)"
        assert line in entry.read_text()
        entry.write_text(entry.read_text().replace(line, "code = cloud_fixture(jobs, done, cancel)") +
                         "\n" + Path("scripts/cloud-fixture.blood").read_text())
        subprocess.run(["blood", "build", "bloodcast.ai.harness.main", "-o", "fixture"], cwd=d, check=True)
        subprocess.run(["./fixture", "cloud"], cwd=d, check=True, timeout=35)
        print("All three simulated providers passed through the compiled Blood worker")
    server.shutdown()
