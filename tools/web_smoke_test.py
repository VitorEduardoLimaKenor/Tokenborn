"""Smoke test of the web build in a real (headless) Chrome: opens the page, waits for
the game to start, prints the browser console and saves a screenshot. Can also click.

Usage:
  python3 tools/web_smoke_test.py URL OUT.png [--wait 40] [--click X,Y --after 3] ...

Needs google-chrome. Uses only the standard library (a tiny DevTools/WebSocket client).
"""
import argparse
import base64
import json
import os
import random
import socket
import struct
import subprocess
import tempfile
import time
import urllib.request


class WS:
    def __init__(self, url):
        host_port, path = url[len("ws://"):].split("/", 1)
        host, port = host_port.split(":")
        self.sock = socket.create_connection((host, int(port)))
        key = base64.b64encode(os.urandom(16)).decode()
        self.sock.sendall((f"GET /{path} HTTP/1.1\r\nHost: {host_port}\r\nUpgrade: websocket\r\n"
                           f"Connection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n").encode())
        resp = b""
        while b"\r\n\r\n" not in resp:
            resp += self.sock.recv(1)
        self.next_id = 0

    def send(self, method, params=None):
        self.next_id += 1
        data = json.dumps({"id": self.next_id, "method": method, "params": params or {}}).encode()
        header = bytearray([0x81])
        n = len(data)
        if n < 126:
            header.append(0x80 | n)
        elif n < 65536:
            header += bytes([0x80 | 126]) + struct.pack(">H", n)
        else:
            header += bytes([0x80 | 127]) + struct.pack(">Q", n)
        mask = os.urandom(4)
        header += mask
        self.sock.sendall(bytes(header) + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))
        return self.next_id

    def _recv_exact(self, n):
        buf = b""
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                raise ConnectionError("closed")
            buf += chunk
        return buf

    def recv(self, timeout=None):
        self.sock.settimeout(timeout)
        try:
            b1, b2 = self._recv_exact(2)
        except socket.timeout:
            return None
        n = b2 & 0x7F
        if n == 126:
            n = struct.unpack(">H", self._recv_exact(2))[0]
        elif n == 127:
            n = struct.unpack(">Q", self._recv_exact(8))[0]
        data = self._recv_exact(n)
        return json.loads(data) if (b1 & 0x0F) == 1 else None

    def call(self, method, params=None, timeout=30):
        i = self.send(method, params)
        end = time.time() + timeout
        while time.time() < end:
            msg = self.recv(timeout=end - time.time())
            if msg is None:
                continue
            log_console(msg)
            if msg.get("id") == i:
                return msg.get("result", {})
        raise TimeoutError(method)


def log_console(msg):
    if msg.get("method") == "Runtime.consoleAPICalled":
        args = " ".join(str(a.get("value", a.get("description", ""))) for a in msg["params"]["args"])
        print("[console]", args[:300])
    elif msg.get("method") == "Runtime.exceptionThrown":
        print("[exception]", msg["params"]["exceptionDetails"].get("text"))


def pump(ws, seconds):
    end = time.time() + seconds
    while time.time() < end:
        msg = ws.recv(timeout=max(0.05, end - time.time()))
        if msg:
            log_console(msg)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("url")
    ap.add_argument("out")
    ap.add_argument("--wait", type=float, default=40)
    ap.add_argument("--click", action="append", default=[])
    ap.add_argument("--after", type=float, default=3)
    args = ap.parse_args()

    port = random.randint(9300, 9900)
    profile = tempfile.mkdtemp()
    chrome = subprocess.Popen(["google-chrome", "--headless=new", "--no-sandbox", f"--remote-debugging-port={port}",
                               f"--user-data-dir={profile}", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
                               "--ignore-gpu-blocklist", "--window-size=1280,720", "about:blank"],
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        for _ in range(50):
            try:
                targets = json.load(urllib.request.urlopen(f"http://127.0.0.1:{port}/json"))
                break
            except OSError:
                time.sleep(0.2)
        page = next(t for t in targets if t["type"] == "page")
        ws = WS(page["webSocketDebuggerUrl"])
        ws.call("Runtime.enable")
        ws.call("Page.enable")
        ws.call("Emulation.setDeviceMetricsOverride", {"width": 1280, "height": 720, "deviceScaleFactor": 1, "mobile": False})
        ws.call("Page.navigate", {"url": args.url})
        pump(ws, args.wait)
        for i, xy in enumerate(args.click):
            x, y = (float(v) for v in xy.split(","))
            for kind in ("mousePressed", "mouseReleased"):
                ws.call("Input.dispatchMouseEvent", {"type": kind, "x": x, "y": y, "button": "left", "clickCount": 1})
            pump(ws, args.after)
            shot = ws.call("Page.captureScreenshot", {"format": "png"})
            with open(args.out.replace(".png", f"_{i + 1}.png"), "wb") as f:
                f.write(base64.b64decode(shot["data"]))
        shot = ws.call("Page.captureScreenshot", {"format": "png"})
        with open(args.out, "wb") as f:
            f.write(base64.b64decode(shot["data"]))
        print("ok", args.out)
    finally:
        chrome.terminate()


if __name__ == "__main__":
    main()
