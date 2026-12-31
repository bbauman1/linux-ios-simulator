# A small web server for main.swift. It prints its port.
import http.server, time


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def log_message(self, *a): pass

    def answer(self, body, status=200, **more):
        self.send_response(status)
        for k, v in more.items(): self.send_header(k, v)
        self.send_header('Content-Length', str(len(body))); self.end_headers(); self.wfile.write(body)

    def do_GET(self):
        path = self.path.split('?')[0]
        if path == '/redirect': self.answer(b'moved', 302, Location='/small')
        elif path == '/same': self.send_response(304); self.end_headers()
        elif path == '/slow':  # in pieces
            self.send_response(200); self.send_header('Content-Length', '400000'); self.end_headers()
            for _ in range(20): self.wfile.write(b's' * 20000); self.wfile.flush(); time.sleep(0.02)
        elif path == '/never': time.sleep(30)
        else: self.answer(b'b' * 200000 if path == '/big' else b'{"a":1}')

    def do_POST(self): self.answer(self.rfile.read(int(self.headers['Content-Length'])))

    def handle(self):
        try: super().handle()
        except OSError: pass


class Server(http.server.ThreadingHTTPServer): request_queue_size = 256; daemon_threads = True


s = Server(('127.0.0.1', 0), Handler); print(s.server_address[1], flush=True); s.serve_forever()
