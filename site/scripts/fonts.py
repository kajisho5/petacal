"""ページで使う文字だけを入れた書体を作り直す。

文章を変えて `npm run build` の点検が「書体に無い文字」と言ったときに使う。
  1. LINE Seed JP（https://github.com/google/fonts/tree/main/ofl/lineseedjp ）の Regular と ExtraBold を 1つのフォルダに置く
  2. pip install fonttools brotli
  3. npm run fonts -- そのフォルダ
書体の使用許諾（SIL Open Font License 1.1）は public/font-license.txt。
"""
import html
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent.parent
source = pathlib.Path(sys.argv[1])
pages = "".join(p.read_text(encoding="utf-8") for p in (root / "dist").rglob("*.html"))
always = "".join(map(chr, range(0x20, 0x7F))) + "、。・「」『』（）！？ー〜−＋±×¥→←○●％：…―"
chars = "".join(sorted(c for c in set(html.unescape(re.sub(r"<style.*?</style>", "", pages, flags=re.S)) + always) if c >= " "))

out = root / "src/assets/fonts"
(out / "chars.txt").write_text(chars, encoding="utf-8")
for name, file in (("LINESeedJP-ExtraBold.ttf", "seed-xb.woff2"), ("LINESeedJP-Regular.ttf", "seed-r.woff2")):
    subprocess.run(
        [sys.executable, "-m", "fontTools.subset", str(source / name), f"--text-file={out / 'chars.txt'}",
         "--flavor=woff2", "--layout-features=*", f"--output-file={out / file}"],
        check=True,
    )
    print(file, (out / file).stat().st_size // 1024, "KB")
print(len(chars), "文字")
