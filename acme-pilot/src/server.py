"""Tiny sample service so the pipeline has something real to build and deploy."""
import json
import os
from http.server import BaseHTTPRequestHandler, HTTPServer

VERSION = os.environ.get("APP_VERSION", "dev")
# Set BROKEN=true in values to rehearse an automatic rollback (see env-acme/RUNBOOK.md).
BROKEN = os.environ.get("BROKEN", "false").lower() == "true"


def round_invoice(amount_cents: int, rate: float) -> int:
    """Apply a rate and round half up to whole cents."""
    return int(amount_cents * rate + 0.5)


class Handler(BaseHTTPRequestHandler):
    def _send(self, code, body):
        data = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/healthz":
            if BROKEN:
                return self._send(500, {"ok": False})
            return self._send(200, {"ok": True})
        if self.path == "/":
            return self._send(200, {"service": "acme-pilot", "version": VERSION})
        return self._send(404, {"error": "not found"})

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8080"))
    HTTPServer(("0.0.0.0", port), Handler).serve_forever()
