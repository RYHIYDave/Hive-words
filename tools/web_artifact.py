#!/usr/bin/env python3
"""Repackage a Godot web export for hosts that won't serve .pck files.

Some static hosts (including the claude.ai artifact host used to share
prototype builds) only serve known file types. This copies build/web to
build/artifact, stores the game pack as base64 text (index.pck.txt), and
patches index.html to decode it and hand it to the engine as a buffer.

Usage: python3 tools/web_artifact.py [build/web] [build/artifact]
"""
import base64
import shutil
import sys
from pathlib import Path

src = Path(sys.argv[1] if len(sys.argv) > 1 else "build/web")
dst = Path(sys.argv[2] if len(sys.argv) > 2 else "build/artifact")

if dst.exists():
    shutil.rmtree(dst)
dst.mkdir(parents=True)
for f in src.iterdir():
    if f.suffix == ".pck":
        (dst / (f.name + ".txt")).write_text(base64.b64encode(f.read_bytes()).decode())
    elif f.is_file() and f.suffix != ".import":
        shutil.copy2(f, dst / f.name)

html = (dst / "index.html").read_text()
old = "\t\tengine.startGame({"
assert old in html, "unexpected index.html layout: startGame call not found"
new = """\t\t// Pack is shipped as base64 text; decode it and preload it as a buffer.
\t\tconst startFromText = (override) => fetch('index.pck.txt')
\t\t\t.then((r) => { if (!r.ok) throw new Error('index.pck.txt: HTTP ' + r.status); return r.text(); })
\t\t\t.then((b64) => {
\t\t\t\tlet bin = atob(b64.trim());
\t\t\t\tb64 = null;
\t\t\t\tconst buf = new Uint8Array(bin.length);
\t\t\t\tfor (let i = 0; i < bin.length; i++) buf[i] = bin.charCodeAt(i);
\t\t\t\tbin = null;   // iPhones are tight on memory: drop the text copies now
\t\t\t\tengine.config.update(override);
\t\t\t\tengine.config.args = ['--main-pack', 'index.pck'].concat(engine.config.args);
\t\t\t\treturn Promise.all([engine.init('index'), engine.preloadFile(buf.buffer, 'index.pck')]);
\t\t\t})
\t\t\t.then(() => engine.start());
\t\tstartFromText({"""
html = html.replace(old, new, 1)
(dst / "index.html").write_text(html)
print(f"wrote {dst}")
