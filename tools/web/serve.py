"""Serves an HTML5 export like a real host.

    python tools/web/serve.py <folder> <port>

Python's own http.server on Windows sends .js as text/plain (module scripts fail) and queues only 5 connections
(the runner's burst of requests gets refused: "ExtensionError"). This one: correct MIME types, a 128-deep queue,
no caching (every rebuild is fetched again).
"""
import functools
import http.server
import sys

H = http.server.SimpleHTTPRequestHandler
H.extensions_map.update({".js": "text/javascript", ".mjs": "text/javascript", ".wasm": "application/wasm",
                         ".json": "application/json", ".ogg": "audio/ogg", ".mp3": "audio/mpeg"})


class NoCache(H):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


http.server.ThreadingHTTPServer.request_queue_size = 128
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[2])), functools.partial(NoCache, directory=sys.argv[1])).serve_forever()
