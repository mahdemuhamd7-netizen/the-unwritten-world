"""Painted parallax layers for regions 4–20 (Docs/Reference/world.md), each in its own palette.

Every region gets three layers like the Archive and the Press: a far layer (sky gradient, three
rows of receding silhouettes in the region's motif, a glow band, drifting motes), a mid layer
(the region's structures with a rim light toward its light source, hanging lights) and a near
layer (sparse dark framing shapes and the region's particles). Painted at 2x (3776x2304).
Run: python3 tools/make_art_regions.py [folder ...]
"""
import math
import zlib
import random
import sys

import cv2
import numpy as np

sys.path.insert(0, __import__("os").path.dirname(__file__))
from make_art_v2 import C, out
from make_art_archive import to_img, lay, wrap_rect, W, H, S
from make_art_press import gear

# folder: sky top, sky bottom, far silhouette, mid body, rim, light, accent, far motif, mid motif, particles
REGIONS = {
    "BloomingGarden":   ("0d2018", "4f7a52", "1f3d2a", "1c3322", "b9e7a0", "f4ffd0", "e88fb0", "trees", "vines", "petals"),
    "InvertedTower":    ("8fa3c4", "1b2236", "8590ad", "3a4258", "eef3ff", "ffffff", "7fb6ff", "spires_down", "pillars", "motes"),
    "Bindery":          ("1a0608", "4a1216", "3a0e12", "2b0a0d", "ff7a6a", "ffd0a0", "c81e2a", "spines", "threads", "threads"),
    "AshIndex":         ("120a08", "3b1a10", "2a1612", "1d1310", "ff8a3a", "ffcf7a", "ff5a1a", "ruins", "burnt_shelves", "embers"),
    "GlassInkwells":    ("06141c", "1f5a6a", "2a6a7a", "123844", "c8fbff", "ffffff", "ff7ae0", "crystals", "inkwells", "glints"),
    "FootnoteCaverns":  ("120d06", "3b2c14", "2c2212", "2a1f10", "e8c070", "ffe2a0", "6ee08a", "stalactites", "tunnels", "dust"),
    "SealVaults":       ("140506", "3a1010", "2e0c0e", "2a0a0c", "ffb070", "ffd890", "d6a63a", "vault_arches", "vault_doors", "motes"),
    "WindScriptorium":  ("6aa6d6", "e8f2ff", "a8c6e6", "6a7d96", "ffffff", "ffffff", "f2b04a", "clouds", "towers_open", "pages"),
    "PalimpsestSea":    ("041020", "15406a", "1a3a5c", "0e2640", "9fd6ff", "e0f4ff", "f2e27a", "waves", "masts", "bubbles"),
    "ClockworkCalendar": ("140e04", "4a3410", "3a2a10", "2a1e0a", "ffd070", "fff0b0", "3ad6d6", "gears", "clock", "motes"),
    "EdgeOfPage":       ("f2f2ee", "c8c8c4", "d8d8d4", "a8a8a6", "ffffff", "ffffff", "202024", "torn", "fragments", "pages"),
    "WritersDesk":      ("0a0606", "3a2414", "2a1a10", "22140c", "ffc070", "fff0c0", "2a2a6a", "candles", "desk", "embers"),
    "LostConcordance":  ("140f04", "5a4a1a", "4a3a14", "2e240a", "ffe08a", "fff6c0", "d84a3a", "columns", "bookcases", "dust"),
    "GutterOfInk":      ("020204", "101422", "0c1018", "06080e", "6a7aaa", "b0c0ff", "7aff9a", "drains", "pipes", "rain"),
    "GardenCalligraphy": ("061612", "1e4a3e", "154034", "0e2a22", "9affd6", "e8fff4", "ffc84a", "letter_trees", "strokes", "petals"),
    "TheatreStories":   ("100406", "3a0e14", "2a0a10", "1a0608", "ffd08a", "fff0c0", "c8202a", "stage", "curtains", "motes"),
    "FirstDraft":       ("fafaf6", "e2e2dc", "c4c4c0", "8a8a88", "ffffff", "ffffff", "3a3a3e", "sketch", "sketch_frames", "pages"),
    "EraserQuarries": ("1a0e14", "5a2a3a", "3a1c2a", "2a141e", "ffb0c0", "ffe0e8", "6a8aff", "ruins", "tunnels", "dust"),
    "RulerSteppe": ("1a1a10", "6a5a30", "3a3218", "2a2410", "f0d890", "fff0b0", "3a6aff", "columns", "pillars", "dust"),
    "StaplerFortress": ("0a0c12", "2a3040", "1e2230", "161a24", "c0c8d8", "f0f4ff", "d02a2a", "vault_arches", "vault_doors", "motes"),
    "SharpenerMills": ("140a04", "4a2a10", "32200c", "241608", "e8a860", "ffe0a0", "3aa0ff", "gears", "masts", "petals"),
    "FoldedLands": ("0e1a2a", "3a5a7a", "2a3e56", "1c2c40", "fff0d8", "ffffff", "e8b030", "crystals", "fragments", "pages"),
    "PinboardAtlas": ("120a06", "3a2410", "2c1c0c", "201408", "e8b878", "ffe8b0", "e02020", "columns", "threads", "dust"),
    "PostalTubes": ("06140c", "1e4a30", "163a24", "0e2a18", "a0e8b0", "f0fff0", "e8c030", "drains", "pipes", "pages"),
    "WhiteoutGlacier": ("c8d4e0", "f4f8ff", "8a98aa", "6a7a8e", "ffffff", "ffffff", "3a7aff", "crystals", "fragments", "motes"),
    "HighlighterCaves": ("020206", "0a0a18", "0e0e1c", "08080e", "7aff6a", "e0ff40", "ff3ad0", "stalactites", "tunnels", "glints"),
    "CompassObservatory": ("02040e", "101a3a", "141c38", "0c1228", "ffd870", "fff4c0", "7ab0ff", "spires", "clock", "motes"),
    "ScissorsCanyon": ("1a0606", "5a1a14", "3e120e", "2c0c0a", "ffb090", "fff0e0", "e02a2a", "torn", "fragments", "pages"),
    "TypewriterHighlands": ("0a0a0a", "2a2622", "1e1c1a", "141210", "d8c8a0", "fff4d8", "c02020", "spires", "masts", "dust"),
}


def silhouettes(mask, motif, r, top_frac, base_frac, scale):
    """Draw one row of far silhouettes of the given motif into mask."""
    x = r.uniform(0, 120) * S
    while x < W:
        w = r.uniform(120, 260) * S * scale
        top = H * top_frac + r.uniform(-90, 90) * S
        base = H * base_frac
        if motif in ("trees", "letter_trees"):
            wrap_rect(mask, x + w * 0.45, top + w * 0.4, x + w * 0.55, base)
            for k in range(5):
                cx = x + w * r.uniform(0.15, 0.85); cy = top + w * r.uniform(0.1, 0.45)
                for dx in (-W, 0, W):
                    cv2.circle(mask, (int(cx + dx), int(cy)), int(w * r.uniform(0.2, 0.34)), 255, -1, cv2.LINE_AA)
            if motif == "letter_trees":   # trunks bend like a reed-pen stroke
                for dx in (-W, 0, W):
                    cv2.ellipse(mask, (int(x + w / 2 + dx), int(base - w * 0.2)), (int(w * 0.5), int(w * 0.2)), 0, 180, 360, 255, int(10 * S), cv2.LINE_AA)
        elif motif in ("spires", "spires_down", "columns", "drains", "towers_open"):
            wrap_rect(mask, x, top, x + w * 0.5, base)
            for dx in (-W, 0, W):
                tip = top - w * (0.8 if motif == "spires_down" else 0.4)
                if motif != "columns":
                    cv2.fillPoly(mask, [np.int32([(x + dx, top + 1), (x + w * 0.25 + dx, tip), (x + w * 0.5 + dx, top + 1)])], 255, cv2.LINE_AA)
                else:
                    wrap_rect(mask, x - 14 * S, top - 20 * S, x + w * 0.5 + 14 * S, top)
        elif motif in ("ruins", "vault_arches", "stage"):
            wrap_rect(mask, x, top, x + w, base)
            for dx in (-W, 0, W):
                cv2.ellipse(mask, (int(x + w / 2 + dx), int(top + w * 0.5)), (int(w * 0.32), int(w * 0.42)), 0, 180, 360, 0, -1, cv2.LINE_AA)
            if motif == "ruins":   # broken tops
                for k in range(3):
                    wrap_rect(mask, x + w * r.uniform(0, 0.8), top - r.uniform(20, 80) * S, x + w * r.uniform(0.2, 1.0), top, 0)
        elif motif in ("crystals", "torn", "sketch"):
            for dx in (-W, 0, W):
                pts = [(x + dx, base), (x + w * r.uniform(0.2, 0.4) + dx, top), (x + w * r.uniform(0.5, 0.7) + dx, top + w * 0.3), (x + w + dx, base)]
                cv2.fillPoly(mask, [np.int32(pts)], 255, cv2.LINE_AA)
        elif motif == "stalactites":
            for dx in (-W, 0, W):
                cv2.fillPoly(mask, [np.int32([(x + dx, 0), (x + w + dx, 0), (x + w * 0.5 + dx, top - H * 0.1)])], 255, cv2.LINE_AA)
                cv2.fillPoly(mask, [np.int32([(x + w * 0.2 + dx, base), (x + w * 0.8 + dx, base), (x + w * 0.5 + dx, top + H * 0.25)])], 255, cv2.LINE_AA)
        elif motif == "clouds":
            for k in range(4):
                cx = x + w * r.uniform(0, 1); cy = top + r.uniform(0, 60) * S
                for dx in (-W, 0, W):
                    cv2.ellipse(mask, (int(cx + dx), int(cy)), (int(w * 0.4), int(w * 0.16)), 0, 0, 360, 255, -1, cv2.LINE_AA)
        elif motif == "waves":
            for k in range(int(w / (20 * S))):
                xx = x + k * 20 * S
                yy = top + math.sin(xx / (80 * S)) * 30 * S
                wrap_rect(mask, xx, yy, xx + 20 * S, base)
        elif motif in ("gears",):
            gear(mask, x + w / 2, top + w * 0.4, w * 0.45, r.choice([10, 12, 16]), rot=r.uniform(0, 1))
        elif motif == "candles":
            wrap_rect(mask, x + w * 0.35, top, x + w * 0.65, base)
            for dx in (-W, 0, W):
                cv2.ellipse(mask, (int(x + w / 2 + dx), int(top - 26 * S)), (int(10 * S), int(26 * S)), 0, 0, 360, 255, -1, cv2.LINE_AA)
        elif motif == "spines":
            for k in range(6):
                bw = w * 0.15
                wrap_rect(mask, x + k * bw * 1.05, top + r.uniform(0, 80) * S, x + k * bw * 1.05 + bw, base)
        else:
            wrap_rect(mask, x, top, x + w, base)
        x += w + r.uniform(60, 220) * S * scale


def far_layer(folder, p):
    top, bot, far, mid, rim, light, acc, fmotif, mmotif, parts = p
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    t = (yy / H)[..., None]
    # three-colour sky: top, a band tinted by the accent, bottom (one hue alone reads flat)
    band = C(bot) * 0.55 + C(acc) * 0.45
    k1 = np.clip(t / 0.55, 0, 1); k2 = np.clip((t - 0.55) / 0.45, 0, 1)
    rgb = (C(top) * (1 - k1) + band * k1) * (1 - k2) + C(bot) * k2
    r = random.Random(zlib.crc32(folder.encode()) & 0xffff)
    # big soft pools of coloured light: the region's light and its accent, warm against cool
    pools = np.zeros((H, W, 3), np.float32)
    for i in range(5):
        cx, cy = r.uniform(0, W), r.uniform(0.2, 0.8) * H
        rad = r.uniform(300, 600) * S
        g = np.zeros((H // 8, W // 8), np.float32)
        for dx in (-W, 0, W):
            cv2.circle(g, (int((cx + dx) / 8), int(cy / 8)), int(rad / 8), 1.0, -1, cv2.LINE_AA)
        g = cv2.resize(cv2.GaussianBlur(g, (0, 0), rad / 16), (W, H), interpolation=cv2.INTER_LINEAR)
        pools += g[..., None] * (C(light) if i % 2 == 0 else C(acc))[None, None, :] * 0.22
    rgb = rgb + pools
    for row, (fade, tf, bf, sc) in enumerate(((0.65, 0.35, 0.95, 0.7), (0.4, 0.28, 1.0, 0.9), (0.15, 0.22, 1.05, 1.1))):
        m = np.zeros((H, W), np.uint8)
        silhouettes(m, fmotif, r, tf, bf, sc)
        if fmotif == "spires_down":
            m = cv2.flip(m, 0)   # the Inverted Tower: towers hang from the sky
        mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), (6 - row * 2) * S)
        # nearer rows keep the region's own colour; farther rows lean into the accent haze
        col = C(far) * (1 - fade) + (C(top) * 0.3 + band * 0.7) * fade
        rgb = rgb * (1 - mf[..., None] * 0.8) + col[None, None, :] * (mf[..., None] * 0.8)
    glow_y = 0.15 if fmotif == "spires_down" else 0.85
    glow = np.exp(-((yy / H - glow_y) ** 2) / 0.03)
    rgb = rgb + C(light)[None, None, :] * glow[..., None] * 0.12
    rgb = np.ascontiguousarray(rgb, dtype=np.float32)
    for _ in range(380):
        x, y = r.uniform(0, W), r.uniform(0, H)
        cv2.circle(rgb, (int(x), int(y)), int(r.uniform(1, 2.5) * S), tuple(float(v) for v in (C(light) * r.uniform(0.3, 0.7) + C(acc) * 0.1)), -1, cv2.LINE_8)
    to_img(rgb).save(out(f"Environment/{folder}/bg_far.png"))


def structures(mask, accent_mask, motif, r):
    """Mid-layer structures, spaced so the gameplay layer stays clear in front of them."""
    x = r.uniform(40, 160) * S
    while x < W - 200 * S:
        w = r.uniform(260, 460) * S
        top = H * r.uniform(0.2, 0.45)
        if motif in ("bookcases", "burnt_shelves"):
            wrap_rect(mask, x, top, x + w, H)
            yl = top + 90 * S
            while yl < H:
                wrap_rect(accent_mask, x + 12 * S, yl, x + w - 12 * S, yl + 8 * S)
                yl += 110 * S
            if motif == "burnt_shelves":
                for k in range(4):
                    cx = x + r.uniform(0, w); cy = top + r.uniform(0, 120) * S
                    for dx in (-W, 0, W):
                        cv2.circle(mask, (int(cx + dx), int(cy)), int(r.uniform(30, 70) * S), 0, -1, cv2.LINE_AA)
        elif motif in ("vines", "strokes"):
            for k in range(3):
                x0 = x + r.uniform(0, w)
                pts = [(x0 + math.sin(j * 0.5 + k) * 60 * S, j * 60 * S) for j in range(int(H / (60 * S)) + 2)]
                for dx in (-W, 0, W):
                    cv2.polylines(mask, [np.int32([(a + dx, b) for a, b in pts])], False, 255, int((14 if motif == "vines" else 22) * S), cv2.LINE_AA)
                for j in range(0, len(pts), 2):
                    for dx in (-W, 0, W):
                        cv2.ellipse(accent_mask, (int(pts[j][0] + dx + 20 * S), int(pts[j][1])), (int(22 * S), int(10 * S)), 30, 0, 360, 255, -1, cv2.LINE_AA)
        elif motif in ("pillars", "towers_open", "masts"):
            wrap_rect(mask, x + w * 0.4, 0 if motif == "pillars" else top, x + w * 0.6, H)
            if motif == "masts":
                for dx in (-W, 0, W):
                    cv2.fillPoly(accent_mask, [np.int32([(x + w * 0.62 + dx, top + 40 * S), (x + w * 1.1 + dx, top + 260 * S), (x + w * 0.62 + dx, top + 300 * S)])], 255, cv2.LINE_AA)
            else:
                for yl in range(int(top), H, int(160 * S)):
                    wrap_rect(accent_mask, x + w * 0.36, yl, x + w * 0.64, yl + 16 * S)
        elif motif == "threads":
            for k in range(6):
                x0 = x + r.uniform(0, w)
                for dx in (-W, 0, W):
                    cv2.line(accent_mask, (int(x0 + dx), 0), (int(x0 + dx + r.uniform(-200, 200) * S), H), 255, int(3 * S), cv2.LINE_AA)
            wrap_rect(mask, x + w * 0.3, top, x + w * 0.7, H)   # a giant book spine
            for yl in range(int(top + 60 * S), H, int(140 * S)):
                wrap_rect(accent_mask, x + w * 0.3, yl, x + w * 0.7, yl + 10 * S)
        elif motif in ("inkwells", "candles_mid"):
            cx = x + w / 2
            for dx in (-W, 0, W):
                cv2.ellipse(mask, (int(cx + dx), int(H * 0.82)), (int(w * 0.35), int(w * 0.3)), 0, 0, 360, 255, -1, cv2.LINE_AA)
                cv2.rectangle(mask, (int(cx - w * 0.12 + dx), int(H * 0.82 - w * 0.45)), (int(cx + w * 0.12 + dx), int(H * 0.82)), 255, -1)
                cv2.ellipse(accent_mask, (int(cx - w * 0.12 + dx), int(H * 0.8)), (int(w * 0.08), int(w * 0.18)), 0, 0, 360, 255, -1, cv2.LINE_AA)
        elif motif == "tunnels":
            wrap_rect(mask, x, 0, x + w, H)
            for dx in (-W, 0, W):
                cv2.ellipse(mask, (int(x + w / 2 + dx), int(top + 200 * S)), (int(w * 0.3), int(160 * S)), 0, 0, 360, 0, -1, cv2.LINE_AA)
                cv2.ellipse(accent_mask, (int(x + w / 2 + dx), int(top + 200 * S)), (int(w * 0.3), int(160 * S)), 0, 0, 360, 255, int(6 * S), cv2.LINE_AA)
        elif motif == "vault_doors":
            wrap_rect(mask, x, top, x + w, H)
            for dx in (-W, 0, W):
                cv2.circle(accent_mask, (int(x + w / 2 + dx), int(top + w * 0.5)), int(w * 0.35), 255, int(10 * S), cv2.LINE_AA)
                cv2.circle(accent_mask, (int(x + w / 2 + dx), int(top + w * 0.5)), int(w * 0.08), 255, -1, cv2.LINE_AA)
        elif motif == "clock":
            cx, cy, rr = x + w / 2, top + w * 0.4, w * 0.45
            for dx in (-W, 0, W):
                cv2.circle(mask, (int(cx + dx), int(cy)), int(rr), 255, -1, cv2.LINE_AA)
                for k in range(12):
                    a = k * math.pi / 6
                    cv2.line(accent_mask, (int(cx + dx + math.cos(a) * rr * 0.8), int(cy + math.sin(a) * rr * 0.8)), (int(cx + dx + math.cos(a) * rr * 0.95), int(cy + math.sin(a) * rr * 0.95)), 255, int(6 * S), cv2.LINE_AA)
                cv2.line(accent_mask, (int(cx + dx), int(cy)), (int(cx + dx + rr * 0.6), int(cy - rr * 0.3)), 255, int(8 * S), cv2.LINE_AA)
            wrap_rect(mask, cx - 20 * S, cy, cx + 20 * S, H)
        elif motif in ("fragments", "sketch_frames"):
            for k in range(3):
                cx, cy = x + r.uniform(0, w), H * r.uniform(0.3, 0.8)
                box = cv2.boxPoints(((cx, cy), (r.uniform(120, 260) * S, r.uniform(80, 200) * S), r.uniform(-20, 20)))
                for dx in (-W, 0, W):
                    if motif == "fragments":
                        cv2.fillPoly(mask, [np.int32(box + (dx, 0))], 255, cv2.LINE_AA)
                    else:
                        cv2.polylines(accent_mask, [np.int32(box + (dx, 0))], True, 255, int(3 * S), cv2.LINE_AA)
        elif motif == "desk":
            wrap_rect(mask, x, H * 0.7, x + w, H)
            for dx in (-W, 0, W):   # a quill standing in an inkpot
                cv2.ellipse(mask, (int(x + w * 0.3 + dx), int(H * 0.68)), (int(60 * S), int(70 * S)), 0, 0, 360, 255, -1, cv2.LINE_AA)
                cv2.line(accent_mask, (int(x + w * 0.3 + dx), int(H * 0.6)), (int(x + w * 0.55 + dx), int(top)), 255, int(10 * S), cv2.LINE_AA)
        elif motif == "pipes":
            wrap_rect(mask, x, top, x + 60 * S, H)
            wrap_rect(mask, x, top, x + w, top + 60 * S)
            wrap_rect(accent_mask, x + w - 30 * S, top + 60 * S, x + w - 18 * S, H)   # a thin stream of ink
        elif motif == "curtains":
            for k in range(int(w / (40 * S))):
                xx = x + k * 40 * S
                wrap_rect(mask if k % 2 == 0 else accent_mask, xx, 0, xx + 40 * S, H * (0.55 + 0.1 * math.sin(k)))
        else:
            wrap_rect(mask, x, top, x + w, H)
        x += w + r.uniform(260, 480) * S


def mid_layer(folder, p):
    top, bot, far, mid, rim, light, acc, fmotif, mmotif, parts = p
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rgb = np.zeros((H, W, 3), np.float32); a = np.zeros((H, W), np.float32)
    r = random.Random((zlib.crc32(folder.encode()) * 7) & 0xffff)
    m = np.zeros((H, W), np.uint8); am = np.zeros((H, W), np.uint8)
    structures(m, am, mmotif, r)
    mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 1.3 * S)
    t = (yy / H)[..., None]
    # bodies shade from the region colour at the top to a warmer/cooler second tone at the foot,
    # with a sideways wash of the accent so neighbouring structures do not read as one flat colour
    side = (0.5 + 0.5 * np.sin(xx / W * math.pi * 4 + 1.3))[..., None]
    body = C(mid) * (1 - t * 0.6) + (C(far) * 0.5 + C(acc) * 0.5) * (t * 0.6)
    body = body * (1 - side * 0.25) + (C(mid) * 0.6 + C(light) * 0.4) * (side * 0.25)
    rgb, a = lay(rgb, a, mf, body)
    # lit openings (windows, slots, cells) scattered over the structures
    win = np.zeros((H, W), np.float32)
    for _ in range(140):
        wx, wy = r.uniform(0, W), r.uniform(0.25, 0.85) * H
        if m[int(wy), int(wx) % W] > 0:
            cv2.rectangle(win, (int(wx), int(wy)), (int(wx + 10 * S), int(wy + 16 * S)), 1.0, -1)
    win *= (m.astype(np.float32) / 255)
    rgb, a = lay(rgb, a, win, C(light) * 0.6 + C(acc) * 0.4, 0.85)
    rgb = rgb + C(light)[None, None, :] * cv2.GaussianBlur(win, (0, 0), 10 * S)[..., None] * 0.5
    af = cv2.GaussianBlur(am.astype(np.float32) / 255, (0, 0), 1.0 * S)
    rgb, a = lay(rgb, a, af, C(acc) * 0.85 + C(light) * 0.15)
    allm = np.maximum(mf, af)
    rim_m = np.clip(allm - np.roll(allm, 6 * S, axis=1), 0, 1)
    rgb, a = lay(rgb, a, rim_m, C(rim), 0.55)
    # hanging lights in the region's light colour
    glow = np.zeros((H, W), np.float32); cords = np.zeros((H, W), np.uint8)
    for _ in range(5):
        lx = r.uniform(0, W); ly = r.uniform(0.2, 0.45) * H
        for dx in (-W, 0, W):
            cv2.line(cords, (int(lx + dx), 0), (int(lx + dx), int(ly)), 255, 2 * S, cv2.LINE_AA)
            cv2.circle(glow, (int(lx + dx), int(ly + 12 * S)), 10 * S, 1.0, -1, cv2.LINE_8)
    rgb, a = lay(rgb, a, cv2.GaussianBlur(cords.astype(np.float32) / 255, (0, 0), S), C(mid) * 0.5, 0.8)
    halo = cv2.GaussianBlur(glow, (0, 0), 24 * S)
    rgb, a = lay(rgb, a, glow, C(light))
    rgb = rgb + C(light)[None, None, :] * (halo * 1.1)[..., None]
    a = np.maximum(a, np.clip(halo, 0, 0.8))
    # low mist at the foot, in the sky colour
    mist = np.clip((yy / H - 0.78) / 0.22, 0, 1) * 0.55
    rgb = rgb * (1 - mist[..., None]) + C(bot)[None, None, :] * mist[..., None]
    a = np.maximum(a, mist)
    to_img(rgb, a).save(out(f"Environment/{folder}/bg_mid.png"))


def near_layer(folder, p):
    top, bot, far, mid, rim, light, acc, fmotif, mmotif, parts = p
    dark = C(mid) * 0.3 + C(acc) * 0.12
    rgb = np.zeros((H, W, 3), np.float32) + dark; a = np.zeros((H, W), np.float32)
    r = random.Random((zlib.crc32(folder.encode()) * 13) & 0xffff)
    m = np.zeros((H, W), np.uint8)
    bright = float(np.mean(C(top))) > 0.55   # pale regions get no dark framing shapes
    for _ in range(0 if bright else 3):   # framing shapes hanging from above
        x = r.uniform(0, W); L = r.uniform(0.08, 0.25) * H; w = r.uniform(20, 60) * S
        for dx in (-W, 0, W):
            cv2.fillPoly(m, [np.int32([(x + dx - w, 0), (x + dx + w, 0), (x + dx, L)])], 255, cv2.LINE_AA)
    a = np.maximum(a, cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 3 * S) * 0.9)
    pm = np.zeros((H, W), np.float32)
    count = {"rain": 260, "threads": 20, "pages": 14, "petals": 70, "embers": 90, "bubbles": 60}.get(parts, 50)
    for _ in range(count):
        x, y = r.uniform(0, W), r.uniform(0, H)
        for dx in (-W, 0, W):
            if parts == "rain":
                cv2.line(pm, (int(x + dx), int(y)), (int(x + dx - 6 * S), int(y + 40 * S)), 1.0, max(1, S), cv2.LINE_8)
            elif parts == "threads":
                cv2.line(pm, (int(x + dx), 0), (int(x + dx + r.uniform(-80, 80) * S), int(y)), 1.0, max(1, S), cv2.LINE_AA)
            elif parts == "pages":
                box = cv2.boxPoints(((x + dx, y), (36 * S, 48 * S), r.uniform(0, 180)))
                cv2.fillPoly(pm, [np.int32(box)], 0.7, cv2.LINE_AA)
            elif parts == "petals":
                cv2.ellipse(pm, (int(x + dx), int(y)), (int(8 * S), int(4 * S)), r.uniform(0, 180), 0, 360, 1.0, -1, cv2.LINE_AA)
            elif parts == "bubbles":
                cv2.circle(pm, (int(x + dx), int(y)), int(r.uniform(4, 12) * S), 1.0, max(1, S), cv2.LINE_AA)
            else:
                cv2.circle(pm, (int(x + dx), int(y)), int(r.uniform(1.5, 3.5) * S), 1.0, -1, cv2.LINE_8)
    col = C(acc) if parts in ("petals", "embers", "threads") else C(light)
    rgb = np.ascontiguousarray(rgb, dtype=np.float32)
    rgb, a = lay(rgb, a, pm, col, 0.8)
    to_img(rgb, a).save(out(f"Environment/{folder}/bg_near.png"))


if __name__ == "__main__":
    names = sys.argv[1:] or list(REGIONS)
    for n in names:
        far_layer(n, REGIONS[n]); mid_layer(n, REGIONS[n]); near_layer(n, REGIONS[n])
        from make_textures import texture_layer, ROOT
        for layer, s in (("bg_far", 0.6), ("bg_mid", 1.0), ("bg_near", 0.8)):
            texture_layer(f"{ROOT}/{n}/{layer}.png", s)
        print("painted", n)
