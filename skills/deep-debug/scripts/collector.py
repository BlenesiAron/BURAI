#!/usr/bin/env python3
"""
Deep-debug HTTP log collector (Python implementation).

Usage:
    python3 collector.py <port> <log_path> <session_id>

Listens on 127.0.0.1:<port> for POST requests with JSON bodies.
Appends each request body as a line to <log_path> (JSONL format).

Minimal, stdlib-only, no dependencies.
"""
import sys
import json
import os
import signal
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer

MAX_BODY_BYTES = 1_048_576
MAX_LOG_FILE_BYTES = 104_857_600

_shutdown_event = threading.Event()


class LogHandler(BaseHTTPRequestHandler):
    log_path = None
    session_id = None

    def do_POST(self):
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length > MAX_BODY_BYTES:
                self.send_response(413)
                self.send_header("Content-Type", "text/plain")
                self.end_headers()
                self.wfile.write(b"Request body too large.")
                return
            raw = self.rfile.read(length) if length > 0 else b""

            try:
                obj = json.loads(raw.decode("utf-8"))
                if obj.get("sessionId") != LogHandler.session_id:
                    obj["_warning"] = "sessionId mismatch"
                line = json.dumps(obj, ensure_ascii=False)
            except Exception as e:
                line = json.dumps({
                    "_error": f"invalid JSON: {e}",
                    "_raw": raw.decode("utf-8", errors="replace")[:2000],
                })

            try:
                if os.path.getsize(LogHandler.log_path) > MAX_LOG_FILE_BYTES:
                    self.send_response(507)
                    self.send_header("Content-Type", "text/plain")
                    self.end_headers()
                    self.wfile.write(b"Log file size limit exceeded.")
                    return
            except OSError:
                pass

            with open(LogHandler.log_path, "a", encoding="utf-8") as f:
                f.write(line + "\n")

            self.send_response(204)
            self.end_headers()
        except Exception:
            self.send_response(500)
            self.send_header("Content-Type", "text/plain")
            self.end_headers()
            self.wfile.write(b"Internal collector error.")

    def do_GET(self):
        if self.path in ("/", "/health"):
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(json.dumps({
                "status": "ok",
                "sessionId": LogHandler.session_id,
            }).encode("utf-8"))
        else:
            self.send_response(404)
            self.end_headers()

    def log_message(self, format, *args):
        return


def main():
    if len(sys.argv) != 4:
        print("usage: collector.py <port> <log_path> <session_id>",
              file=sys.stderr)
        sys.exit(2)

    port = int(sys.argv[1])
    log_path = os.path.abspath(sys.argv[2])
    session_id = sys.argv[3]

    os.makedirs(os.path.dirname(log_path), exist_ok=True)
    if not os.path.exists(log_path):
        open(log_path, "a").close()

    LogHandler.log_path = log_path
    LogHandler.session_id = session_id

    server = HTTPServer(("127.0.0.1", port), LogHandler)

    def _signal_handler(_signo=None, _frame=None):
        _shutdown_event.set()

    signal.signal(signal.SIGTERM, _signal_handler)
    signal.signal(signal.SIGINT, _signal_handler)

    print(f"READY port={port} pid={os.getpid()} log={log_path}", flush=True)

    server_thread = threading.Thread(target=server.serve_forever, daemon=True)
    server_thread.start()
    _shutdown_event.wait()
    shutdown_thread = threading.Thread(target=server.shutdown, daemon=True)
    shutdown_thread.start()
    shutdown_thread.join(timeout=1.0)
    sys.exit(0)


if __name__ == "__main__":
    main()
