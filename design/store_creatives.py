#!/usr/bin/env python3
"""App Store creative assets (iOS 27 and later): the product page header and the search results image,
in the same three directions as design/store_art.py (A plain / B color / C taped).

Sizes and art safe areas (checked 2026-12-18) from Apple, "Creative assets specifications":
https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications/
  header          3840 x 1646 PNG, safe area 1646 x 661 at (1097, 493)
  search results  3840 x 2560 (max), safe area 2168 x 1030 at (836, 765)
No alpha channel. Guidance (asset-best-practices): a short phrase is fine; no prices, URLs or other stores.
Everything that must be read sits inside the safe area; outside it is background only.
Run: python3 design/store_creatives.py  (design/store-art/<dir>-header.png, -search.png and a check sheet)
     python3 design/store_creatives.py --en  (store/creative/en-US/, needs store/screenshots/en/)
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import store_art as A

OUT = A.OUT
SPECS = {
    "header": ((3840, 1646), (1097, 493, 1646, 661)),
    "search": ((3840, 2560), (836, 765, 2168, 1030)),
}
TEXT = {"ja": ("予定も記録も、ペタッと。", "予定も記録も、", "ペタッと。"),
        "en": ("Plans and spending, one calendar.", "Plans, spending,", "one calendar.")}
LANG = "ja"
SHOTS = ["store-440x956-1-month.png", "store-440x956-2-records.png", "store-440x956-3-stats.png"]


def background(direction, size):
    w, h = size
    if direction in ("A-plain", "B-color"):
        base, line, num = (((246, 243, 236), (232, 227, 216), (214, 208, 196)) if direction == "A-plain"
                           else (A.BLUE, (52, 138, 246), (78, 154, 248)))
        img = Image.new("RGB", size, base)
        d = ImageDraw.Draw(img)
        cw = w / 7                      # a month page: seven columns across the whole picture
        rows = max(5, round(h / cw * 1.4))
        rh = h / rows
        f = A.font(A.BOLD, round(rh * 0.22))
        for c in range(1, 7):
            d.line((c * cw, 0, c * cw, h), fill=line, width=4)
        for r in range(1, rows):
            d.line((0, r * rh, w, r * rh), fill=line, width=4)
        for r in range(rows):
            for c in range(7):
                n = r * 7 + c - 2
                if 1 <= n <= 31:
                    d.text((c * cw + 28, r * rh + 18), str(n), font=f, fill=num)
        return img
    img = Image.new("RGB", size, (250, 250, 248))
    d = ImageDraw.Draw(img)
    for x in range(0, w, 160):
        d.line((x, 0, x, h), fill=(226, 230, 238), width=3)
    for y in range(0, h, 160):
        d.line((0, y, w, y), fill=(226, 230, 238), width=3)
    return img


def phone(name, height, radius):
    src = A.SRC if LANG == "ja" else A.ROOT / "store" / "screenshots" / LANG / A.SRC.name
    shot = A.Image.open(src / (name if LANG == "ja" else f"{LANG}-{name}")).convert("RGB")
    shot = shot.resize((round(shot.width * height / shot.height), height), Image.LANCZOS)
    return A.rounded(shot, radius)


def inside(box, safe, what):
    sx, sy, sw, sh = safe
    assert box[0] >= sx and box[1] >= sy and box[2] <= sx + sw and box[3] <= sy + sh, \
        f"{what} is outside the safe area: {box} vs {safe}"


def place(img, direction, card, x, y, tilt=0, safe=None):
    sh = A.shadow(card.size, 40, 24, 70 if direction == "B-color" else 45)
    if tilt:
        card = card.rotate(tilt, expand=True, resample=Image.BICUBIC)
        sh = sh.rotate(tilt, expand=True, resample=Image.BICUBIC)
    img.paste(sh, (x - 40, y - 20), sh)
    img.paste(card, (x, y), card)
    box = [x, y, x + card.width, y + card.height]
    if direction == "C-taped":
        tape = Image.new("RGBA", (150, 50), A.TAPE + (225,)).rotate(-10 if tilt >= 0 else 10, expand=True,
                                                                    resample=Image.BICUBIC)
        img.paste(tape, (x + card.width // 2 - 80, y - 30), tape)
        box[1] = y - 30
    elif direction == "B-color" and tilt:
        tape = Image.new("RGBA", (150, 50), A.ORANGE + (235,)).rotate(-8, expand=True, resample=Image.BICUBIC)
        img.paste(tape, (x + card.width - 130, y - 28), tape)
        box[1], box[2] = y - 28, max(box[2], x + card.width - 130 + tape.width)
    if safe:
        inside(box, safe, "screen")
    return card.width


def headline(d, direction, text, x, y, size, anchor="la"):
    f = A.font(A.BOLD, size)
    fill = "white" if direction == "B-color" else (20, 20, 22)
    if direction == "C-taped":
        w = d.textlength(text, font=f)
        left = x if anchor[0] == "l" else x - w / 2
        d.rectangle((left, y + size * 0.86, left + w, y + size * 1.24), fill=A.TAPE)
    d.text((x, y), text, font=f, fill=fill, anchor=anchor)
    return d.textlength(text, font=f)


def header(direction):
    (w, h), (sx, sy, sw, shh) = SPECS["header"]
    img = background(direction, (w, h))
    d = ImageDraw.Draw(img)
    # inside the safe area: the line on the left, two screens on the right
    tw = headline(d, direction, TEXT[LANG][1], sx + 10, sy + 170, 104)
    headline(d, direction, TEXT[LANG][2], sx + 10, sy + 320, 104)
    assert sx + 10 + tw <= sx + sw - 560, "header text runs into the screens"
    for i, (name, tilt) in enumerate(((SHOTS[0], -4), (SHOTS[2], 4))):
        card = phone(name, 540, 40)
        place(img, direction, card, sx + sw - 540 + i * 210, sy + 50 + i * 10, tilt, SPECS["header"][1])
    if direction == "A-plain":
        d.rectangle((sx + 14, sy + 110, sx + 134, sy + 122), fill=A.BLUE)
    return img


def search(direction):
    (w, h), (sx, sy, sw, shh) = SPECS["search"]
    img = background(direction, (w, h))
    d = ImageDraw.Draw(img)
    headline(d, direction, TEXT[LANG][0], sx + sw / 2, sy + 10, 96, anchor="ma")
    for i, name in enumerate(SHOTS):
        card = phone(name, 790, 50)
        x = round(sx + sw / 2 - card.width * 1.5 - 60 + i * (card.width + 60))
        place(img, direction, card, x, sy + 200, (-3, 0, 3)[i] if direction == "C-taped" else 0,
              SPECS["search"][1])
    return img


def check_sheet(images):
    """The safe area drawn on a copy, to check that nothing important is cut."""
    tiles = []
    for (kind, direction), img in images.items():
        (w, h), (sx, sy, sw, shh) = SPECS[kind]
        c = img.copy()
        ImageDraw.Draw(c).rectangle((sx, sy, sx + sw, sy + shh), outline=(255, 0, 80), width=10)
        tiles.append(c.resize((960, round(h * 960 / w)), Image.LANCZOS))
    cols = 2
    rows = [tiles[i:i + cols] for i in range(0, len(tiles), cols)]
    height = sum(max(t.height for t in r) + 30 for r in rows) + 30
    sheet = Image.new("RGB", (cols * 990 + 30, height), (142, 142, 147))
    y = 30
    for r in rows:
        for i, t in enumerate(r):
            sheet.paste(t, (30 + i * 990, y))
        y += max(t.height for t in r) + 30
    return sheet


def main():
    images = {}
    for direction in ("A-plain", "B-color", "C-taped"):
        for kind, fn in (("header", header), ("search", search)):
            img = fn(direction)
            assert img.size == SPECS[kind][0] and img.mode == "RGB"
            img.save(OUT / f"{direction}-{kind}.png")
            images[(kind, direction)] = img
    check_sheet(images).save(Path(__file__).resolve().parent / "overview" / "store-creatives-check.png")
    print("wrote", OUT)


def english():
    """The chosen direction (B color) in English, straight into store/creative/en-US/."""
    global LANG
    LANG = "en"
    out = A.ROOT / "store" / "creative" / "en-US"
    out.mkdir(parents=True, exist_ok=True)
    header("B-color").save(out / "header.png")
    search("B-color").save(out / "search.png")
    print("wrote", out)


if __name__ == "__main__":
    english() if "--en" in sys.argv else main()
