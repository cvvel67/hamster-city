"""Browser version: packs the game, splits it into parts and puts the start page next to it.

usage: python tools/python/make_web.py <godot.exe> [folder with the official web template]
in:  web/ (start page), build/web_engine/ (godot.js, godot.wasm ... from web_nothreads_release.zip)
out: build/web/ ready to be served or published
"""
import gzip
import hashlib
import json
import os
import shutil
import subprocess
import sys

import numpy as np

OUT = "build/web"
KEEP = {"godot.audio.worklet.js", "godot.audio.position.worklet.js"}
BLOCK = 32                      # the pack lines its files up on 32 bytes
LEAST, MOST = 1024 * 1024, 6 * 1024 * 1024


def cuts(data):
    """Places to cut the pack that depend only on the bytes around them. A changed file moves everything
    behind it, but the cuts move along, so a new version shares most parts with the one before."""
    n = len(data) // BLOCK
    w = np.frombuffer(data[:n * BLOCK], dtype="<u8").reshape(n, BLOCK // 8)
    with np.errstate(over="ignore"):
        h = (w * np.array([0x9E3779B97F4A7C15, 0xC2B2AE3D27D4EB4F, 0x165667B19E3779F9, 0x27D4EB2F165667C5], dtype=np.uint64)).sum(1)
        h = (h ^ (h >> np.uint64(29))) * np.uint64(0xBF58476D1CE4E5B9)
    good = (np.flatnonzero((h >> np.uint64(64 - 16)) == 0) * BLOCK).tolist()
    out, at = [], 0
    for g in good + [len(data)]:
        while g - at > MOST:
            at += MOST
            out.append(at)
        if g - at >= LEAST or g == len(data):
            out.append(g)
            at = g
    return out


def split(name, data, packed, ends):
    parts, at = [], 0
    for e in ends:
        bit = data[at:e]
        key = hashlib.sha256(bit).hexdigest()[:16]
        url = "%s-%s.bin" % (name.split(".")[0], key)
        with open(os.path.join(OUT, url), "wb") as f:
            f.write(bit)
        parts.append({"url": url, "size": len(bit), "key": key})
        at = e
    assert at == len(data)
    return {"name": name, "gzip": packed, "parts": parts}


def changes():
    """Compares with web/published.json, the list of what the live artifact holds, and prints the difference."""
    now = {}
    for f in sorted(os.listdir(OUT)):
        now[f] = hashlib.sha256(open(os.path.join(OUT, f), "rb").read()).hexdigest()[:16]
    with open("build/web_now.json", "w", encoding="utf8", newline="\n") as f:
        json.dump(now, f, indent=1)
    if not os.path.exists("web/published.json"):
        return
    was = json.load(open("web/published.json", encoding="utf8"))["files"]
    new = [f for f in now if was.get(f) != now[f]]
    print("send:  ", " ".join(new) or "nothing", "(%.1f MB)" % (sum(os.path.getsize(os.path.join(OUT, f)) for f in new) / 1e6))
    print("remove:", " ".join(f for f in was if f not in now) or "nothing")


def main():
    godot = sys.argv[1]
    engine = sys.argv[2] if len(sys.argv) > 2 else "build/web_engine"
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(OUT)
    pck = os.path.abspath("build/town.pck")
    subprocess.run([godot, "--headless", "--path", ".", "--export-pack", "Web", pck], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    data = open(pck, "rb").read()
    files = [split("town.pck", data, False, cuts(data))]
    os.remove(pck)
    if os.path.exists(os.path.join(engine, "godot.wasm")):
        wasm = open(os.path.join(engine, "godot.wasm"), "rb").read()
        wasm = gzip.compress(wasm, 9, mtime=0)
        files.insert(0, split("engine.wasm", wasm, True, [len(wasm)]))
        shutil.copy(os.path.join(engine, "godot.js"), os.path.join(OUT, "engine.js"))
        for f in KEEP:
            if os.path.exists(os.path.join(engine, f)):
                shutil.copy(os.path.join(engine, f), os.path.join(OUT, f.replace("godot.", "engine.")))
    else:
        print("NO ENGINE in", engine, "- only the pack and the page were made")
    with open(os.path.join(OUT, "files.js"), "w", encoding="utf8", newline="\n") as f:
        f.write("// made by tools/python/make_web.py\nconst FILES = %s;\n" % json.dumps(files, indent=1))
    page = open("web/index.html", encoding="utf8").read()
    page = page.replace('<script src="files.js"></script>', '<script src="files.js"></script>\n<script src="engine.js"></script>')
    open(os.path.join(OUT, "index.html"), "w", encoding="utf8", newline="\n").write(page)
    for f in ("poster-wide.webp", "poster-tall.webp"):
        shutil.copy("web/" + f, OUT)
    subprocess.run([godot, "--headless", "--path", ".", "-s", "tools/godot/licenses.gd", "--", os.path.abspath(os.path.join(OUT, "licenses.txt"))], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    shutil.copy("assets/fonts/Pestka-Medium.ttf", os.path.join(OUT, "pestka-medium.ttf"))
    shutil.copy("assets/fonts/Pestka-Bold.ttf", os.path.join(OUT, "pestka-bold.ttf"))
    total = 0
    for f in sorted(os.listdir(OUT)):
        n = os.path.getsize(os.path.join(OUT, f))
        total += n
        print("%10d  %s" % (n, f))
    print("%10d  together" % total)
    changes()


main()
