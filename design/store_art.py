#!/usr/bin/env python3
"""App Store screenshots with a headline: three directions to choose from (proposal).

Takes the plain screenshots in store/screenshots/iphone-dynamic-island-large/ (1320x2868) and draws a
headline and a background around them, in the accepted size, so they can be uploaded as they are.
  A: plain   — off-white, headline at the top left, the screen with a thin outline
  B: color   — the app icon's blue as the whole background, the screen rising from the bottom
  C: taped   — a grid like a calendar page, the screen tilted and held by two strips of tape
Run: python3 design/store_art.py  (writes design/store-art/<direction>-<n>.png and an overview)
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "store" / "screenshots" / "iphone-dynamic-island-large"
OUT = Path(__file__).resolve().parent / "store-art"
W, H = 1320, 2868
BOLD = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
REG = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
BLUE, BLUE_DARK, ORANGE, TAPE = (24, 119, 242), (12, 74, 170), (255, 122, 61), (255, 214, 102)

# (screenshot, headline lines, sub line) — fictional app content only
SHOTS = [
    ("store-440x956-1-month.png", ["予定も記録も、", "カレンダーにペタッと。"], "予定とお金の出入りを、同じ月の画面に。"),
    ("store-440x956-2-records.png", ["写真も金額も、", "日ごとに残せる。"], "レシートの写真から金額を読み取ります。"),
    ("store-440x956-3-stats.png", ["今月の収支が、", "ひと目でわかる。"], "日ごと・種目ごとのグラフつき。"),
]


def font(path, size):
    return ImageFont.truetype(path, size, index=0)   # index 0 = Japanese in the Noto CJK collections


def fit(d, line, f, margin=104):
    """A headline must stay inside the picture with the same margin on both sides."""
    w = d.textlength(line, font=f)
    assert w <= W - 2 * margin, f"headline too wide ({w:.0f}px): {line}"


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.width - 1, img.height - 1), radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def shadow(size, radius, blur, alpha):
    s = Image.new("RGBA", (size[0] + blur * 4, size[1] + blur * 4), (0, 0, 0, 0))
    ImageDraw.Draw(s).rounded_rectangle((blur * 2, blur * 2, blur * 2 + size[0], blur * 2 + size[1]), radius,
                                        fill=(0, 0, 0, alpha))
    return s.filter(ImageFilter.GaussianBlur(blur))


def screen(name, width):
    shot = Image.open(SRC / name).convert("RGB")
    return shot.resize((width, round(shot.height * width / shot.width)), Image.LANCZOS)


def plain(name, lines, sub):
    img = Image.new("RGB", (W, H), (246, 243, 236))
    d = ImageDraw.Draw(img)
    d.rectangle((110, 236, 230, 248), fill=BLUE)
    y = 300
    for line in lines:
        fit(d, line, font(BOLD, 100))
        d.text((104, y), line, font=font(BOLD, 100), fill=(20, 20, 22))
        y += 140
    d.text((110, y + 20), sub, font=font(REG, 50), fill=(90, 88, 84))
    s = rounded(screen(name, 1000), 72)
    top = 900
    img.paste(shadow(s.size, 72, 30, 40), (160 - 60, top - 50), shadow(s.size, 72, 30, 40))
    img.paste(s, (160, top), s)
    d.rounded_rectangle((160, top, 160 + s.width, top + s.height), 72, outline=(208, 204, 196), width=3)
    return img


def color(name, lines, sub):
    img = Image.new("RGB", (W, H), BLUE)
    d = ImageDraw.Draw(img)
    y = 230
    for line in lines:
        fit(d, line, font(BOLD, 100))
        d.text((W / 2, y), line, font=font(BOLD, 100), fill="white", anchor="ma")
        y += 146
    d.text((W / 2, y + 26), sub, font=font(REG, 50), fill=(220, 234, 255), anchor="ma")
    s = rounded(screen(name, 1080), 80)
    top = 860
    img.paste(shadow(s.size, 80, 40, 90), (120 - 80, top - 60), shadow(s.size, 80, 40, 90))
    img.paste(s, (120, top), s)
    # one strip of orange "tape" over the top edge of the screen, like the note in the icon
    tape = Image.new("RGBA", (300, 96), ORANGE + (235,)).rotate(-8, expand=True, resample=Image.BICUBIC)
    img.paste(tape, (W - 420, top - 70), tape)
    return img


def taped(name, lines, sub):
    img = Image.new("RGB", (W, H), (250, 250, 248))
    d = ImageDraw.Draw(img)
    for x in range(0, W, 110):
        d.line((x, 0, x, H), fill=(226, 230, 238), width=2)
    for y in range(0, H, 110):
        d.line((0, y, W, y), fill=(226, 230, 238), width=2)
    y = 250
    f = font(BOLD, 100)
    for i, line in enumerate(lines):
        fit(d, line, f)
        if i == len(lines) - 1:   # a marker stroke under the last line
            w = d.textlength(line, font=f)
            d.rectangle((104, y + 96, 104 + w, y + 138), fill=TAPE)
        d.text((104, y), line, font=f, fill=(20, 20, 22))
        y += 146
    d.text((110, y + 30), sub, font=font(REG, 50), fill=(80, 84, 92))
    s = rounded(screen(name, 980), 64)
    sh = shadow(s.size, 64, 28, 60)
    tilt = -3
    s = s.rotate(tilt, expand=True, resample=Image.BICUBIC)
    sh = sh.rotate(tilt, expand=True, resample=Image.BICUBIC)
    top = 930
    img.paste(sh, (130, top - 20), sh)
    img.paste(s, (170, top), s)
    for x, ang in ((230, 14), (W - 470, -12)):
        tape = Image.new("RGBA", (260, 84), TAPE + (225,)).rotate(ang, expand=True, resample=Image.BICUBIC)
        img.paste(tape, (x, top - 40), tape)
    return img


def main():
    OUT.mkdir(exist_ok=True)
    rows = []
    for key, fn in (("A-plain", plain), ("B-color", color), ("C-taped", taped)):
        row = []
        for n, (name, lines, sub) in enumerate(SHOTS, 1):
            img = fn(name, lines, sub)
            assert img.size == (W, H)
            img.save(OUT / f"{key}-{n}.png")
            row.append(img.resize((330, 717), Image.LANCZOS))
        rows.append(row)
    sheet = Image.new("RGB", (3 * 330 + 4 * 30, 3 * 717 + 4 * 30), (142, 142, 147))
    for r, row in enumerate(rows):
        for c, im in enumerate(row):
            sheet.paste(im, (30 + c * 360, 30 + r * 747))
    sheet.save(Path(__file__).resolve().parent / "overview" / "store-art-directions.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
