"""The Drowned Ink Archive's own painted layers (Docs/Reference/world.md, region 2).

A library that sank into still ink: towering bookcases fading into teal depth, shafts of light
falling from a surface far above, chains with warm reading lamps, drifting loose pages, and an ink
lake at the foot of the shelves. Painted at 2x the city layers (3776x2304) so they stay sharp on
high-density phone screens; the game draws them at half scale.
Writes Assets/Art/Environment/DrownedArchive/bg_far.png, bg_mid.png, bg_near.png.
Run: python3 tools/make_art_archive.py
"""
import math
import os
import random
import sys

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from make_art_v2 import C, out

S = 2
W, H = 1888 * S, 1152 * S
DEEP = C("04121a"); TEAL = C("0d3b47"); TEAL_HI = C("2f7f88"); SHAFT = C("b9efe6")
SHELF_FAR = C("0f4552"); SHELF_MID = C("0a2a35"); SHELF_RIM = C("3f9aa0")
SPINES = [C("3d2b4f"), C("2c3f5c"), C("4a3a2a"), C("23434a"), C("553040")]
LAMP = C("ffcf7a"); LAMP_HOT = C("fff2c8"); PAGE = C("d9e6dc"); INK = C("061017")
OUT = "Environment/DrownedArchive"


def to_img(rgb, a=None):
    a = np.ones(rgb.shape[:2], np.float32) if a is None else a
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(a, 0, 1) * 255]).astype(np.uint8), "RGBA")


def lay(rgb, a, m, col, alpha=1.0):
    mm = (m * alpha)[..., None]
    rgb = rgb * (1 - mm) + (col[None, None, :] if np.ndim(col) == 1 else col) * mm
    return rgb, a + m * alpha * (1 - a)


def wrap_rect(mask, x0, y0, x1, y1, val=255):
    for dx in (-W, 0, W):
        cv2.rectangle(mask, (int(x0 + dx), int(y0)), (int(x1 + dx), int(y1)), val, -1)


def bookcase(mask, spines, x, w, top, bottom, r, shelf_h=110 * S):
    """A tall bookcase: frame, shelves, and rows of book spines of varied height and lean."""
    wrap_rect(mask, x, top, x + w, bottom)
    y = top + 30 * S
    while y < bottom - shelf_h * 0.6:
        bx = x + 12 * S
        while bx < x + w - 14 * S:
            bw = r.uniform(10, 26) * S
            bh = shelf_h * r.uniform(0.55, 0.92)
            if r.random() < 0.08:   # a gap where a book was erased
                bx += bw
                continue
            spines.append((bx, y + shelf_h - bh, bw, bh, r.randrange(len(SPINES)), r.uniform(-0.08, 0.08) if r.random() < 0.15 else 0.0))
            bx += bw + r.uniform(0, 3) * S
        y += shelf_h


def far_layer():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    t = (yy / H)[..., None]
    # deep at the top and the very bottom, lighter teal in the middle where the light reaches
    mid = np.exp(-((yy / H - 0.42) ** 2) / 0.08)[..., None]
    rgb = DEEP * (1 - mid) + TEAL * mid
    rgb = rgb * (1 - t * 0.35) + DEEP * (t * 0.35)
    r = random.Random(5)
    # receding bookcases: three rows, each fainter and higher
    for row, (fade, ybase, hmul) in enumerate(((0.25, 0.88, 0.9), (0.45, 0.95, 1.0), (0.7, 1.02, 1.1))):
        m = np.zeros((H, W), np.uint8)
        x = r.uniform(0, 200 * S)
        while x < W:
            w = r.uniform(180, 320) * S * (0.6 + 0.2 * row)
            top = H * (0.18 + 0.12 * (2 - row)) + r.uniform(-80, 80) * S
            wrap_rect(m, x, top, x + w, H * ybase)
            for dx in (-W, 0, W):   # a pointed arch on top, like the city's reading-room roofs
                cv2.fillPoly(m, [np.int32([(x + dx, top + 1), (x + w / 2 + dx, top - w * 0.35), (x + w + dx, top + 1)])], 255, cv2.LINE_AA)
            yl = top + 90 * S
            while yl < H * ybase:
                wrap_rect(m, x + 10 * S, yl, x + w - 10 * S, yl + 4 * S, 140)
                yl += 110 * S
            x += w + r.uniform(40, 140) * S
        mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 6 - row * 2)
        col = SHELF_FAR * (1 - fade) + TEAL * fade
        rgb = rgb * (1 - mf[..., None] * (0.55 + 0.15 * row)) + col[None, None, :] * (mf[..., None] * (0.55 + 0.15 * row))
    # light shafts from the drowned surface far above
    shafts = np.zeros((H, W), np.float32)
    for i in range(7):
        cx = r.uniform(0, W); wdt = r.uniform(60, 160) * S; lean = r.uniform(-0.35, -0.1)
        for dx in (-W, 0, W):
            pts = np.int32([(cx + dx - wdt, 0), (cx + dx + wdt, 0), (cx + dx + wdt * 2.2 + lean * H, H), (cx + dx - wdt * 0.6 + lean * H, H)])
            tmp = np.zeros((H, W), np.uint8)
            cv2.fillPoly(tmp, [pts], 255, cv2.LINE_AA)
            shafts = np.maximum(shafts, tmp.astype(np.float32) / 255 * r.uniform(0.25, 0.5))
    shafts = cv2.GaussianBlur(shafts, (0, 0), 30 * S) * np.clip(1.2 - yy / H, 0, 1)
    rgb = rgb + SHAFT[None, None, :] * shafts[..., None] * 0.35
    # caustic ripples near the top
    small = cv2.resize(np.random.default_rng(2).random((H // 16, W // 16)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)
    caus = np.clip(np.sin(small * 18.0) * 0.5 + 0.5, 0, 1) ** 8 * np.clip(0.3 - yy / H, 0, 1) * 3.0
    caus = cv2.GaussianBlur(caus, (0, 0), 3 * S)
    rgb = rgb + SHAFT[None, None, :] * caus[..., None] * 0.07
    # floating motes
    rgb = np.ascontiguousarray(rgb, dtype=np.float32)
    for _ in range(500):
        x, y = r.uniform(0, W), r.uniform(0, H)
        cv2.circle(rgb, (int(x), int(y)), int(r.uniform(1, 3) * S), tuple(float(v) for v in (SHAFT * r.uniform(0.3, 0.7))), -1, cv2.LINE_8)
    to_img(rgb).save(out(f"{OUT}/bg_far.png"))


def mid_layer():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rgb = np.zeros((H, W, 3), np.float32); a = np.zeros((H, W), np.float32)
    r = random.Random(11)
    m = np.zeros((H, W), np.uint8); spines = []
    x = r.uniform(0, 120) * S
    cases = []
    while x < W - 80 * S:
        w = r.uniform(260, 420) * S
        top = r.uniform(0.18, 0.42) * H
        bookcase(m, spines, x, w, top, H, r)
        cases.append((x, w, top))
        x += w + r.uniform(160, 340) * S
    mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 1.5 * S)
    t = (yy / H)[..., None]
    body = SHELF_MID * (1 - t * 0.6) + (SHELF_MID * 0.4 + TEAL * 0.6) * (t * 0.6)
    rgb, a = lay(rgb, a, mf, body)
    # book spines, muted and darker toward the ink lake
    sp = np.zeros((H, W, 3), np.float32); sm = np.zeros((H, W), np.float32)
    for (bx, by, bw, bh, ci, lean) in spines:
        col = SPINES[ci] * (0.75 + 0.25 * r.random())
        cx, cy = bx + bw / 2, by + bh / 2
        box = cv2.boxPoints(((cx, cy), (bw, bh), math.degrees(lean)))
        for dx in (-W, 0, W):
            cv2.fillPoly(sp, [np.int32(box + (dx, 0))], tuple(float(v) for v in col), cv2.LINE_8)
            cv2.fillPoly(sm, [np.int32(box + (dx, 0))], 1.0, cv2.LINE_8)
            cv2.line(sp, (int(bx + dx + 2 * S), int(by + bh * 0.25)), (int(bx + bw + dx - 2 * S), int(by + bh * 0.25)), tuple(float(v) for v in (col * 1.4)), max(1, S), cv2.LINE_8)
    rgb = rgb * (1 - sm[..., None] * 0.85) + sp * 0.85
    # rim light on the bookcase edges facing the light shafts
    edge = np.clip(mf - np.roll(mf, 6 * S, axis=1), 0, 1)
    rgb, a = lay(rgb, a, edge, SHELF_RIM, 0.6)
    # chains with reading lamps hanging between the cases
    glow = np.zeros((H, W), np.float32); cords = np.zeros((H, W), np.uint8)
    for (x0, w0, t0) in cases:
        lx = x0 + w0 + r.uniform(60, 140) * S; ly = r.uniform(0.25, 0.5) * H
        for dx in (-W, 0, W):
            cv2.line(cords, (int(lx + dx), 0), (int(lx + dx), int(ly)), 255, 2 * S, cv2.LINE_AA)
            cv2.circle(glow, (int(lx + dx), int(ly + 16 * S)), 11 * S, 1.0, -1, cv2.LINE_8)
    rgb, a = lay(rgb, a, cv2.GaussianBlur(cords.astype(np.float32) / 255, (0, 0), S), INK, 0.9)
    halo = cv2.GaussianBlur(glow, (0, 0), 26 * S)
    rgb, a = lay(rgb, a, glow, LAMP)
    rgb = rgb + LAMP[None, None, :] * (halo * 1.3)[..., None]
    a = np.maximum(a, np.clip(halo * 1.1, 0, 0.85))
    # the ink lake at the foot: dark, with a bright still line and broken reflections
    lake_top = int(H * 0.86)
    rgb = np.ascontiguousarray(rgb, dtype=np.float32)
    rgb[lake_top:] = rgb[lake_top:] * 0.25 + INK * 0.75
    a[lake_top:] = 1.0
    rgb[lake_top - S:lake_top + S] = TEAL_HI   # the still surface line
    for _ in range(90):
        x = r.uniform(0, W); y = r.uniform(lake_top + 10 * S, H); L = r.uniform(20, 90) * S
        rgb[int(y):int(y) + S, int(x):int(x + L)] = TEAL_HI * r.uniform(0.3, 0.7)
    to_img(rgb, a).save(out(f"{OUT}/bg_mid.png"))


def near_layer():
    rgb = np.zeros((H, W, 3), np.float32) + INK; a = np.zeros((H, W), np.float32)
    r = random.Random(23)
    m = np.zeros((H, W), np.uint8)
    # a few heavy chains and a broken shelf edge hanging from above, plus drifting pages
    for _ in range(4):
        x = r.uniform(0, W); L = r.uniform(0.15, 0.4) * H
        for k in range(int(L / (26 * S))):
            for dx in (-W, 0, W):
                cv2.ellipse(m, (int(x + dx), int(k * 26 * S)), (int(7 * S), int(14 * S)), 0 if k % 2 else 90, 0, 360, 255, int(3 * S), cv2.LINE_AA)
    a = np.maximum(a, m.astype(np.float32) / 255)
    pages = np.zeros((H, W), np.uint8)
    for _ in range(14):
        cx, cy = r.uniform(0, W), r.uniform(0.1, 0.9) * H
        box = cv2.boxPoints(((cx, cy), (r.uniform(30, 50) * S, r.uniform(40, 64) * S), r.uniform(0, 180)))
        for dx in (-W, 0, W):
            cv2.fillPoly(pages, [np.int32(box + (dx, 0))], 255, cv2.LINE_AA)
    pf = pages.astype(np.float32) / 255
    rgb = np.ascontiguousarray(rgb, dtype=np.float32)
    rgb, a = lay(rgb, a, pf, PAGE * 0.55, 0.7)
    to_img(rgb, a).save(out(f"{OUT}/bg_near.png"))


if __name__ == "__main__":
    far_layer(); mid_layer(); near_layer()
    from make_textures import texture_layer, ROOT
    for layer, s in (("bg_far", 0.6), ("bg_mid", 1.0), ("bg_near", 0.8)):
        texture_layer(f"{ROOT}/DrownedArchive/{layer}.png", s)
    print("archive layers done")
