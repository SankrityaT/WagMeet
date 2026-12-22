#!/usr/bin/env python3
"""Puts photographs of the app into the App Store frames, at exactly the sizes Apple asks for.

usage: tools/frames.py [part of a name]

Reads   AppStore/Screenshots/frames/**.html, and the photographs in AppStore/Screenshots/app
Writes  AppStore/Screenshots/ready/**.png
Needs   Google Chrome, and nothing else. A frame whose photograph is missing is skipped, and said so.
"""
import base64, json, os, re, shutil, struct, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent / "AppStore" / "Screenshots"
# Each folder of frames, its size on the page, and how much bigger the picture is.
SIZES = {"iphone": (440, 956, 3), "pages": (440, 956, 3), "ipad": (1032, 1376, 2), "header": (1920, 823, 2), "search": (1920, 1280, 2),
         "card": (1920, 1080, 2), "details": (1080, 1920, 2)}
CHROMES = ["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "google-chrome", "chromium"]


class Chrome:
    """Talks to Chrome over a pair of pipes, so there is nothing to install."""

    def __init__(self):
        path = os.environ.get("CHROME") or next((c for c in CHROMES if os.path.exists(c) or shutil.which(c)), None)
        if not path: sys.exit("Install Google Chrome first, or set CHROME to a browser made from it.")
        self.home = tempfile.mkdtemp(prefix="wag-frames-")
        commands, self.out = os.pipe()
        self.back, answers = os.pipe()
        flags = ["--headless=new", "--remote-debugging-pipe", f"--user-data-dir={self.home}", "--no-first-run", "--hide-scrollbars",
                 "--allow-file-access-from-files", "--force-color-profile=srgb", "--disable-extensions"]
        if hasattr(os, "geteuid") and os.geteuid() == 0: flags.append("--no-sandbox")
        self.process = subprocess.Popen(["/bin/bash", "-c", f'exec 3<&{commands} 4>&{answers}; exec "$0" "$@"', path, *flags, "about:blank"],
                                        pass_fds=(commands, answers), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.close(commands); os.close(answers)
        self.waiting, self.count = b"", 0
        target = self.ask("Target.createTarget", url="about:blank")["targetId"]
        self.page = self.ask("Target.attachToTarget", targetId=target, flatten=True)["sessionId"]
        self.ask("Page.enable")

    page = None

    def read(self):
        while b"\0" not in self.waiting:
            piece = os.read(self.back, 1 << 20)
            if not piece: sys.exit("Chrome closed before it finished.")
            self.waiting += piece
        message, self.waiting = self.waiting.split(b"\0", 1)
        return json.loads(message)

    def ask(self, method, **params):
        self.count += 1
        message = {"id": self.count, "method": method, "params": params}
        if self.page: message["sessionId"] = self.page
        os.write(self.out, json.dumps(message).encode() + b"\0")
        while True:
            answer = self.read()
            if answer.get("id") == self.count:
                if "error" in answer: sys.exit(f"{method}: {answer['error']['message']}")
                return answer["result"]

    def photograph(self, page, width, height, scale):
        self.ask("Emulation.setDeviceMetricsOverride", width=width, height=height, deviceScaleFactor=scale, mobile=False)
        self.ask("Page.navigate", url=page.as_uri())
        ready = """new Promise(done => document.readyState == 'complete' ? done() : addEventListener('load', done))
            .then(() => Promise.all([document.fonts.ready, ...[...document.images].map(i => i.decode())]))
            .then(() => new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done))))
            .then(() => [...document.fonts].filter(f => f.status == 'error').map(f => f.family + ' ' + f.weight).join(', '))"""
        answer = self.ask("Runtime.evaluate", expression=ready, awaitPromise=True, returnByValue=True)
        if "exceptionDetails" in answer: sys.exit(f"{page.name}: {answer['exceptionDetails'].get('exception', {}).get('description', 'did not load')}")
        if answer["result"].get("value"): sys.exit(f"{page.name}: could not load {answer['result']['value']}")
        return base64.b64decode(self.ask("Page.captureScreenshot", format="png", optimizeForSpeed=False)["data"])

    def close(self):
        os.write(self.out, json.dumps({"id": 0, "method": "Browser.close"}).encode() + b"\0")
        try: self.process.wait(10)
        except subprocess.TimeoutExpired: self.process.kill()
        shutil.rmtree(self.home, ignore_errors=True)


def main():
    wanted, chrome, made, skipped = (sys.argv[1:] or [""])[0], None, 0, []
    for frame in sorted((HERE / "frames").rglob("*.html")):
        name = frame.relative_to(HERE / "frames").with_suffix("")
        if wanted not in str(name): continue
        missing = [p for p in re.findall(r'<img src="([^"]+)"', frame.read_text()) if not (frame.parent / p).exists()]
        if missing:
            skipped.append(f"{name} needs {(frame.parent / missing[0]).resolve().relative_to(HERE)}")
            continue
        width, height, scale = SIZES.get(name.name) or SIZES[name.parts[0]]
        chrome = chrome or Chrome()
        picture = chrome.photograph(frame, width, height, scale)
        size, kind = struct.unpack(">II", picture[16:24]), picture[25]
        if size != (width * scale, height * scale): sys.exit(f"{name} came out {size}, not {(width * scale, height * scale)}")
        if kind != 2: sys.exit(f"{name} has see-through parts, and Apple turns those away")
        out = HERE / "ready" / name.with_suffix(".png")
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(picture)
        made += 1
        print(f"{name}  {size[0]} × {size[1]}  {len(picture) // 1024} KB")
    if chrome: chrome.close()
    for line in skipped: print("Skipped:", line)
    print(f"{made} pictures in {HERE / 'ready'}")
    return 0 if made else 1


if __name__ == "__main__":
    sys.exit(main())
