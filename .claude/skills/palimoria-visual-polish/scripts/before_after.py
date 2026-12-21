#!/usr/bin/env python3
"""Side-by-side Before/After sheets for PALIMORIA polish reviews.

Pairs PNG/JPG files with the same name in two folders and writes, for each pair,
<out>/<name>.jpg (before on the left, after on the right, labelled), plus <out>/index.jpg
stacking every pair at reduced width. With --half it also writes <name>_half.jpg at 50%,
the phone-size read test.

Usage: python3 before_after.py <before_dir> <after_dir> <out_dir> [--half] [--width 1600]
"""
import argparse
import os
import sys

from PIL import Image, ImageDraw, ImageFont

EXTS = (".png", ".jpg", ".jpeg", ".webp")
BG = (16, 18, 34)
INK = (236, 222, 190)
GOLD = (224, 176, 74)


def font(size):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
              "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def fit(img, width):
    if img.width == width:
        return img
    h = round(img.height * width / img.width)
    return img.resize((width, h), Image.LANCZOS)


def pair_sheet(before, after, name, half_w):
    a = fit(before.convert("RGB"), half_w)
    b = fit(after.convert("RGB"), half_w)
    h = max(a.height, b.height)
    bar = 56
    gap = 12
    sheet = Image.new("RGB", (half_w * 2 + gap * 3, h + bar + gap * 2), BG)
    d = ImageDraw.Draw(sheet)
    f = font(28)
    d.text((gap, gap), "Before", fill=INK, font=f)
    d.text((half_w + gap * 2, gap), "After", fill=GOLD, font=f)
    d.text((half_w * 2 + gap * 2 - d.textlength(name, font=font(20)), gap + 6), name,
           fill=(150, 150, 170), font=font(20))
    sheet.paste(a, (gap, bar))
    sheet.paste(b, (half_w + gap * 2, bar))
    return sheet


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("before")
    ap.add_argument("after")
    ap.add_argument("out")
    ap.add_argument("--half", action="store_true", help="also write the 50%% read test")
    ap.add_argument("--width", type=int, default=1600, help="width of each side in px")
    args = ap.parse_args()

    def names(d):
        return {os.path.splitext(f)[0]: os.path.join(d, f)
                for f in sorted(os.listdir(d)) if f.lower().endswith(EXTS)}

    bn, an = names(args.before), names(args.after)
    common = sorted(set(bn) & set(an))
    for missing, where in ((set(bn) - set(an), "after"), (set(an) - set(bn), "before")):
        for m in sorted(missing):
            print(f"skip {m}: no {where} image")
    if not common:
        sys.exit("no matching file names in the two folders")

    os.makedirs(args.out, exist_ok=True)
    sheets = []
    for n in common:
        with Image.open(bn[n]) as b, Image.open(an[n]) as a:
            if b.size != a.size:
                print(f"note {n}: sizes differ {b.size} vs {a.size}; capture both the same way")
            s = pair_sheet(b, a, n, args.width)
        s.save(os.path.join(args.out, f"{n}.jpg"), quality=88)
        if args.half:
            s.resize((s.width // 2, s.height // 2), Image.LANCZOS).save(
                os.path.join(args.out, f"{n}_half.jpg"), quality=88)
        sheets.append(s)
        print("wrote", os.path.join(args.out, f"{n}.jpg"))

    w = 1600
    small = [fit(s, w) for s in sheets]
    idx = Image.new("RGB", (w, sum(s.height for s in small)), BG)
    y = 0
    for s in small:
        idx.paste(s, (0, y))
        y += s.height
    idx.save(os.path.join(args.out, "index.jpg"), quality=85)
    print("wrote", os.path.join(args.out, "index.jpg"), f"({len(sheets)} pairs)")


if __name__ == "__main__":
    main()
