"""IP echo over HTTP and HTTPS. Returns the address the request came from."""
import json, ssl, sys, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class Echo(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_GET(self):
        ip = self.client_address[0]
        body = json.dumps({"ip": ip}) if "format=json" in self.path else ip
        data = body.encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json" if "format=json" in self.path else "text/plain")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(data)

    do_HEAD = do_GET

    def do_POST(self):
        self.rfile.read(int(self.headers.get("Content-Length", 0)))
        self.do_GET()

    def log_message(self, fmt, *args):
        sys.stdout.write("%s %s %s\n" % (self.client_address[0], self.headers.get("Host"), fmt % args))
        sys.stdout.flush()


tls = ThreadingHTTPServer(("0.0.0.0", 443), Echo)
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain("/certs/server.crt", "/certs/server.key")
tls.socket = ctx.wrap_socket(tls.socket, server_side=True)
threading.Thread(target=tls.serve_forever, daemon=True).start()
ThreadingHTTPServer(("0.0.0.0", 80), Echo).serve_forever()
