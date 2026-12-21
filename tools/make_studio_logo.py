"""Team Grefy studio mark for the boot splash (Dec 21, the owner's request: no engine logo at start,
the team's own mark, then the PALIMORIA logo in the menu).

The mark: a drop of ink whose tail curls into a G, cut through by a quill nib, inside a thin
broken gold ring, over the words TEAM GREFY in spaced serif capitals. Ink, ivory and the menu's gold,
in the game's own palette. Drawn at 4x and reduced for clean edges.
Writes Assets/Art/UI/team_grefy_splash.png (1280x720, the boot splash) and a square preview.
Run: python3 tools/make_studio_logo.py
"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
BG = (11, 13, 25)
INK = (24, 26, 54)
GOLD = (217, 180, 90)
GOLD_D = (140, 108, 48)
IVORY = (239, 227, 196)
S = 4


def font(size):
    for f in ("/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf",
              "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def mark(size):
    """The emblem alone on a transparent square of [size] px (drawn at S times that)."""
    N = size * S
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = N / 2
    # broken gold ring: three arcs with gaps, a hand-cut feel
    R = N * 0.46
    w = int(N * 0.012)
    for a0, a1 in ((-80, 95), (110, 215), (232, 262)):
        d.arc([c - R, c - R, c + R, c + R], a0, a1, fill=GOLD, width=w)
    R2 = N * 0.425
    d.arc([c - R2, c - R2, c + R2, c + R2], 0, 360, fill=GOLD_D + (140,), width=max(2, w // 3))
    # a splash of ink behind the letter: an uneven blot with a few satellite drops
    rng = np.random.default_rng(11)
    blot = []
    for i in range(160):
        t = i / 160 * math.pi * 2
        r = N * 0.27 * (1.0 + 0.06 * math.sin(t * 5 + 1.3) + 0.04 * math.sin(t * 11 + 0.4))
        blot.append((c + math.cos(t) * r, c + math.sin(t) * r * 0.96))
    d.polygon(blot, fill=(36, 42, 96))
    for k in range(6):
        t = rng.uniform(0, math.pi * 2); r = N * rng.uniform(0.3, 0.36); rr = N * rng.uniform(0.008, 0.02)
        x, y = c + math.cos(t) * r, c + math.sin(t) * r
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(36, 42, 96))
    # the letter G, ivory, in a heavy serif
    f = font(int(N * 0.42))
    bb = d.textbbox((0, 0), "G", font=f)
    gx = c - (bb[0] + bb[2]) / 2
    gy = c - (bb[1] + bb[3]) / 2
    d.text((gx + N * 0.01, gy + N * 0.012), "G", font=f, fill=(8, 9, 20))   # a hard shadow
    d.text((gx, gy), "G", font=f, fill=IVORY)
    # the quill nib, gold, laid across the letter's spur and pointing down to the right
    ang = math.radians(35)
    tip = (c + N * 0.25, c + N * 0.27)
    L = N * 0.3
    base = (tip[0] - math.cos(ang) * L, tip[1] - math.sin(ang) * L)
    nx, ny = -math.sin(ang), math.cos(ang)
    half = N * 0.05
    nib = [tip, (base[0] + nx * half, base[1] + ny * half), (base[0] - nx * half * 0.9, base[1] - ny * half * 0.9)]
    d.polygon([(x + N * 0.008, y + N * 0.01) for x, y in nib], fill=(8, 9, 20))
    d.polygon(nib, fill=GOLD)
    mid = (tip[0] * 0.5 + base[0] * 0.5, tip[1] * 0.5 + base[1] * 0.5)
    d.line([tip, mid], fill=(60, 44, 20), width=int(N * 0.007))
    hr = N * 0.012
    d.ellipse([mid[0] - hr, mid[1] - hr, mid[0] + hr, mid[1] + hr], fill=(60, 44, 20))
    # one drop of ink falling from the nib
    x, y, r = tip[0] + N * 0.01, tip[1] + N * 0.05, N * 0.017
    d.ellipse([x - r, y - r, x + r, y + r], fill=GOLD)
    im = im.resize((size, size), Image.LANCZOS)
    return im


def splash(W=1280, H=720):
    im = Image.new("RGBA", (W, H), BG + (255,))
    # a faint glow behind the mark, with a touch of noise so the gradient never bands
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    g = np.exp(-(((xx - W / 2) / (W * 0.28)) ** 2 + ((yy - H * 0.42) / (H * 0.36)) ** 2))
    noise = np.random.default_rng(7).normal(0, 1.2, (H, W))
    base = np.array(BG, np.float32)[None, None, :] + g[..., None] * np.array([22, 20, 30], np.float32)[None, None, :] + noise[..., None]
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).convert("RGBA")
    m = mark(380)
    im.alpha_composite(m, (W // 2 - 190, int(H * 0.42) - 190))
    d = ImageDraw.Draw(im)
    text = "T E A M    G R E F Y"
    f = font(46)
    tw = d.textlength(text, font=f)
    ty = int(H * 0.42) + 205
    d.text(((W - tw) / 2, ty), text, font=f, fill=IVORY)
    # a gold rule under the name, broken in the middle by a small diamond
    y = ty + 66
    d.line([(W / 2 - 170, y), (W / 2 - 14, y)], fill=GOLD, width=2)
    d.line([(W / 2 + 14, y), (W / 2 + 170, y)], fill=GOLD, width=2)
    d.polygon([(W / 2, y - 7), (W / 2 + 7, y), (W / 2, y + 7), (W / 2 - 7, y)], fill=GOLD)
    return im


if __name__ == "__main__":
    out = os.path.join(ROOT, "Assets", "Art", "UI", "team_grefy_splash.png")
    splash().save(out)
    mark(512).save(os.path.join(ROOT, "Assets", "Art", "UI", "team_grefy_mark.png"))
    print("wrote", out)
