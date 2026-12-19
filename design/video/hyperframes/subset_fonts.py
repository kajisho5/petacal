"""index.html で使う文字だけを Noto Sans CJK JP から抜き出して woff2 にする。

使い方: python subset_fonts.py   （fonttools と brotli が要る）
"""
import re
import string
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTCollection

HERE = Path(__file__).resolve().parent
SRC = Path("/usr/share/fonts/opentype/noto")
FACES = {"pjp-regular": "NotoSansCJK-Regular.ttc", "pjp-bold": "NotoSansCJK-Bold.ttc"}

html = (HERE / "index.html").read_text(encoding="utf-8")
text = re.sub(r"<script.*?</script>|<style.*?</style>", "", html, flags=re.S)
chars = set(text) | set(string.printable) | set("（）・、。「」？！％")
chars = "".join(sorted(c for c in chars if c.isprintable()))

out = HERE / "assets" / "fonts"
out.mkdir(parents=True, exist_ok=True)
for name, file in FACES.items():
    coll = TTCollection(str(SRC / file))
    font = next(f for f in coll.fonts if "JP" in f["name"].getDebugName(1))
    opts = subset.Options()
    opts.flavor = "woff2"
    opts.layout_features = ["palt", "kern", "liga"]
    sub = subset.Subsetter(opts)
    sub.populate(text=chars)
    sub.subset(font)
    font.flavor = "woff2"
    font.save(str(out / f"{name}.woff2"))
    print(name, (out / f"{name}.woff2").stat().st_size, "bytes")
