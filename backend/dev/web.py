"""Development stand-in for the reverse proxy: the Meet web build on
http://localhost:8095, with /api/* passed to the backend on port 8090.

    python3 dev/web.py ../apps/meet/build/web
"""

import http.client
import http.server
import os
import sys

ROOT = os.path.abspath(sys.argv[1])


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args):
        super().__init__(*args, directory=ROOT)

    def end_headers(self):
        self.send_header("Referrer-Policy", "no-referrer")
        super().end_headers()

    def do_GET(self):
        # /j/<code> is a page of the app, not a file.
        if not os.path.isfile(self.translate_path(self.path)):
            self.path = "/index.html"
        super().do_GET()

    def do_POST(self):
        if not self.path.startswith("/api/"):
            return self.send_error(404)
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        headers = {"X-Forwarded-For": self.client_address[0]}
        if "Authorization" in self.headers:
            headers["Authorization"] = self.headers["Authorization"]
        backend = http.client.HTTPConnection("127.0.0.1", 8090, timeout=30)
        backend.request(self.command, self.path, body, headers)
        answer = backend.getresponse()
        data = answer.read()
        self.send_response(answer.status)
        for name in ("Content-Type", "Retry-After", "Cache-Control"):
            if answer.getheader(name):
                self.send_header(name, answer.getheader(name))
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    do_DELETE = do_POST

    def log_message(self, *args):
        pass  # Paths contain meeting codes.


http.server.ThreadingHTTPServer(("127.0.0.1", 8095), Handler).serve_forever()
