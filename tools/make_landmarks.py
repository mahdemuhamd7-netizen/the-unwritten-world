"""The great buildings of the Writer's kingdom, one for each region, standing far off behind the
play (Dec 21, the owner: the regions should read as a kingdom with castles, cities, towers and
palaces, each with its story). Each is a distant painted silhouette: lit stone faces, cold rim,
lamp-lit windows, fog at its feet. Recipes compose towers, domes, walls, spires and bridges.
Out: Assets/Art/Landmarks/<region>.png (1024 x 1024, transparent). Run: python3 tools/make_landmarks.py
"""
import math, os, sys, zlib
import numpy as np
import cv2
sys.path.insert(0, os.path.dirname(__file__))
from make_items_v3 import Canvas, C, INK, noise

OUT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art", "Landmarks")
LAMP = C("ffcf7a")

# region: (stone, shadow, rim, fog, recipe)
# recipe items: ("tower", x, w, top, roof) roof in cone/dome/flat/spire/onion/broken;
# ("wall", x0, x1, top); ("bridge", x0, x1, top); ("chimney", x, w, top); ("dome", x, r, base);
# ("needle", x, top); ("sail", x, top); ("clock", x, y, r); ("tree", x, top); ("quill", x, top)
LANDMARKS = {
    "city": ("4a4070", "141028", "9a90e0", "2a2450", [("wall", 18, 142, 120), ("tower", 30, 14, 70, "cone"), ("tower", 62, 22, 30, "cone"), ("tower", 88, 16, 52, "cone"), ("tower", 118, 14, 76, "cone"), ("tower", 76, 8, 18, "spire")]),
    "archive": ("2a5058", "081418", "70c0c8", "143036", [("wall", 24, 136, 112), ("dome", 80, 34, 90), ("tower", 80, 8, 40, "spire"), ("tower", 36, 14, 80, "dome"), ("tower", 124, 14, 84, "dome")]),
    "press": ("4a4038", "140e0a", "d08a50", "2a2018", [("wall", 14, 146, 104), ("chimney", 34, 8, 30), ("chimney", 52, 10, 18), ("chimney", 104, 9, 24), ("tower", 80, 30, 62, "flat"), ("clock", 80, 76, 9)]),
    "garden": ("3a5a3a", "0c160c", "b0e0a0", "1e321e", [("dome", 80, 42, 128), ("dome", 44, 20, 130), ("dome", 116, 20, 130), ("tower", 80, 6, 72, "spire"), ("tree", 20, 70), ("tree", 140, 64)]),
    "tower": ("8088a8", "202434", "e0e8ff", "4a5270", [("tower", 80, 30, 6, "cone"), ("tower", 56, 12, 40, "cone"), ("tower", 104, 12, 46, "cone"), ("wall", 40, 120, 120)]),
    "bindery": ("6a2a2c", "1a0808", "f09080", "3a1416", [("wall", 20, 140, 110), ("tower", 50, 16, 46, "spire"), ("tower", 110, 16, 40, "spire"), ("needle", 80, 8), ("needle", 32, 60), ("needle", 128, 56)]),
    "ash": ("5a3a2a", "160a06", "ff9a50", "3a1c0e", [("wall", 16, 144, 100), ("tower", 42, 18, 48, "broken"), ("tower", 80, 26, 26, "broken"), ("tower", 120, 18, 54, "broken"), ("chimney", 64, 6, 40), ("chimney", 98, 6, 36)]),
    "glass": ("5a8a98", "10222a", "e0ffff", "2a4a54", [("tower", 80, 24, 20, "spire"), ("tower", 50, 14, 56, "spire"), ("tower", 110, 14, 50, "spire"), ("tower", 30, 10, 80, "spire"), ("tower", 132, 10, 84, "spire"), ("wall", 26, 134, 118)]),
    "footnote": ("4a4038", "100c0a", "c8b090", "241e18", [("wall", 10, 150, 96), ("bridge", 20, 140, 100), ("tower", 80, 20, 60, "flat"), ("tower", 40, 10, 76, "flat"), ("tower", 120, 10, 74, "flat")]),
    "seal": ("6a2420", "180605", "ffc060", "3a1210", [("wall", 20, 140, 84), ("tower", 34, 18, 60, "flat"), ("tower", 126, 18, 60, "flat"), ("tower", 80, 34, 40, "dome"), ("clock", 80, 96, 10)]),
    "wind": ("a0a098", "2a2a28", "ffffff", "60605a", [("tower", 80, 18, 24, "cone"), ("sail", 80, 40), ("tower", 40, 10, 76, "cone"), ("tower", 122, 10, 70, "cone"), ("wall", 30, 130, 118)]),
    "sea": ("305070", "0a141e", "a0d0ff", "1a3048", [("tower", 92, 14, 22, "dome"), ("wall", 40, 140, 126), ("bridge", 10, 90, 120), ("tower", 40, 8, 90, "cone")]),
    "clock": ("8a6a30", "1e1406", "ffe0a0", "3e2e14", [("tower", 80, 26, 22, "cone"), ("clock", 80, 50, 11), ("wall", 26, 134, 108), ("tower", 40, 14, 66, "dome"), ("tower", 120, 14, 66, "dome")]),
    "edge": ("c8c4b8", "504c44", "ffffff", "908c84", [("wall", 30, 120, 112), ("tower", 54, 16, 50, "broken"), ("tower", 96, 20, 36, "broken"), ("bridge", 100, 156, 106)]),
    "desk": ("5a3a24", "140a04", "ffc890", "2e1e10", [("wall", 10, 150, 122), ("tower", 64, 34, 70, "flat"), ("quill", 104, 4)]),
    "concordance": ("8a7038", "1e1606", "ffe8a0", "3e3216", [("wall", 16, 144, 104), ("dome", 80, 40, 80), ("tower", 80, 8, 24, "spire"), ("tower", 30, 14, 64, "onion"), ("tower", 130, 14, 64, "onion")]),
    "gutter": ("202030", "05050a", "8090ff", "101018", [("bridge", 6, 154, 92), ("tower", 30, 14, 56, "cone"), ("tower", 130, 14, 50, "cone"), ("tower", 80, 18, 40, "cone")]),
    "calligraphy": ("2a5a50", "081610", "a0ffe0", "163028", [("tree", 40, 30), ("tree", 120, 36), ("bridge", 30, 130, 84), ("tower", 80, 12, 44, "onion")]),
    "theatre": ("6a1e24", "180406", "ffd080", "34100e", [("wall", 20, 140, 96), ("dome", 80, 44, 96), ("tower", 34, 14, 56, "onion"), ("tower", 126, 14, 56, "onion"), ("tower", 80, 6, 34, "spire")]),
    "draft": ("d8d4cc", "8a867e", "ffffff", "c0bcb4", [("wall", 18, 142, 110), ("tower", 46, 16, 50, "cone"), ("tower", 80, 24, 24, "cone"), ("tower", 114, 16, 46, "cone")]),
}
GROUND = 152


def shape(cv, item):
    k = item[0]
    if k == "tower":
        _, x, w, top, roof = item
        m = cv.poly([(x - w / 2, GROUND), (x + w / 2, GROUND), (x + w / 2, top + w * 0.2), (x - w / 2, top + w * 0.2)], smooth=False)
        rt = top + w * 0.2
        if roof == "cone":
            m = np.maximum(m, cv.poly([(x - w / 2 - 2, rt), (x + w / 2 + 2, rt), (x, rt - w * 1.3)], smooth=False))
        elif roof == "spire":
            m = np.maximum(m, cv.poly([(x - w / 2, rt), (x + w / 2, rt), (x + w * 0.1, rt - w * 2.4), (x - w * 0.1, rt - w * 2.4)], smooth=False))
        elif roof == "dome":
            m = np.maximum(m, cv.circle((x, rt), w / 2))
        elif roof == "onion":
            m = np.maximum(m, cv.poly([(x - w / 2, rt), (x - w * 0.62, rt - w * 0.4), (x, rt - w * 1.2), (x + w * 0.62, rt - w * 0.4), (x + w / 2, rt)]))
        elif roof == "flat":
            for i in range(int(w // 4) + 1):   # crenels
                cx = x - w / 2 + i * 4
                m = np.maximum(m, cv.poly([(cx, rt), (cx + 2.2, rt), (cx + 2.2, rt - 3), (cx, rt - 3)], smooth=False))
        elif roof == "broken":
            m = np.maximum(m, cv.poly([(x - w / 2, rt), (x - w * 0.2, rt - w * 0.5), (x, rt - w * 0.1), (x + w * 0.3, rt - w * 0.7), (x + w / 2, rt)], smooth=False))
        return m, [(x - w / 2 + 2, x + w / 2 - 2, rt + 4, GROUND - 10)]
    if k == "wall":
        _, x0, x1, top = item
        m = cv.poly([(x0, GROUND), (x1, GROUND), (x1, top), (x0, top)], smooth=False)
        for cx in np.arange(x0, x1, 5):
            m = np.maximum(m, cv.poly([(cx, top), (cx + 2.6, top), (cx + 2.6, top - 2.6), (cx, top - 2.6)], smooth=False))
        return m, [(x0 + 3, x1 - 3, top + 6, GROUND - 8)]
    if k == "dome":
        _, x, r, base = item
        m = np.maximum(cv.circle((x, base), r), cv.poly([(x - r, GROUND), (x + r, GROUND), (x + r, base), (x - r, base)], smooth=False))
        return m, [(x - r + 4, x + r - 4, base + 4, GROUND - 8)]
    if k == "bridge":
        _, x0, x1, top = item
        m = cv.poly([(x0, top), (x1, top), (x1, top + 7), (x0, top + 7)], smooth=False)
        n = max(2, int((x1 - x0) / 22))
        for i in range(n + 1):
            px = x0 + (x1 - x0) * i / n
            m = np.maximum(m, cv.poly([(px - 3, top), (px + 3, top), (px + 4, GROUND), (px - 4, GROUND)], smooth=False))
        arch = np.zeros_like(m)
        for i in range(n):
            ax = x0 + (x1 - x0) * (i + 0.5) / n
            arch = np.maximum(arch, cv.circle((ax, GROUND + 4), (x1 - x0) / n * 0.42))
        return np.clip(m - arch * (1 - cv.poly([(x0, top), (x1, top), (x1, top + 7), (x0, top + 7)], smooth=False)), 0, 1), []
    if k == "chimney":
        _, x, w, top = item
        return cv.poly([(x - w / 2, GROUND), (x + w / 2, GROUND), (x + w * 0.4, top), (x - w * 0.4, top)], smooth=False), []
    if k == "needle":
        _, x, top = item
        m = cv.poly([(x - 2.5, GROUND - 40), (x + 2.5, GROUND - 40), (x, top)], smooth=False)
        return np.clip(m - cv.circle((x, top + 10), 1.2), 0, 1), []
    if k == "sail":
        _, x, top = item
        m = np.zeros((cv.N, cv.N), np.float32)
        for a in range(4):
            ang = a * math.pi / 2 + 0.4
            tip = (x + math.cos(ang) * 30, top + math.sin(ang) * 30)
            side = (math.cos(ang + 1.57) * 5, math.sin(ang + 1.57) * 5)
            m = np.maximum(m, cv.poly([(x, top), (tip[0] + side[0], tip[1] + side[1]), (tip[0], tip[1])], smooth=False))
        return m, []
    if k == "tree":
        _, x, top = item
        m = cv.stroke([(x, GROUND), (x - 4, (GROUND + top) / 2), (x + 2, top + 14)], 6, 3)
        for i in range(7):
            a = -math.pi / 2 + (i - 3) * 0.45
            m = np.maximum(m, cv.circle((x + math.cos(a) * 18, top + 14 + math.sin(a) * 14), 11))
        return m, []
    if k == "quill":
        _, x, top = item
        m = cv.poly([(x - 2, GROUND - 30), (x + 2, GROUND - 30), (x + 22, top + 20), (x + 30, top), (x + 10, top + 30)], smooth=True)
        well = cv.poly([(x - 16, GROUND), (x + 16, GROUND), (x + 13, GROUND - 26), (x + 6, GROUND - 32), (x - 6, GROUND - 32), (x - 13, GROUND - 26)])
        return np.maximum(m, well), [(x - 10, x + 10, GROUND - 24, GROUND - 6)]
    if k == "clock":
        return np.zeros((cv.N, cv.N), np.float32), []
    raise ValueError(k)


def paint(region, spec):
    stone, shadow, rim, fog, recipe = spec
    stone, shadow, rim, fog = C(stone), C(shadow), C(rim), C(fog)
    cv = Canvas(160, 1024, 1)
    g = noise(cv.N, zlib.crc32(region.encode()) % 997, ((60, 0.5), (20, 0.3), (6, 0.2)))
    r = np.random.default_rng(zlib.crc32(region.encode()) % 9973)
    rooms = []
    for item in recipe:
        if item[0] == "clock":
            continue
        m, win = shape(cv, item)
        cv.volume(m, stone, (stone * 0.45 + shadow * 0.55), rim * 0.5 + stone * 0.5, rough=0.8, spec=0.12, shine=8, grain=g, curve=1.2)
        cv.contour(m, 0.35, col=shadow * 0.6, alpha=0.8)
        rooms += win
    for (x0, x1, y0, y1) in rooms:   # windows: a few lit, most dark
        if x1 - x0 < 3 or y1 - y0 < 4:
            continue
        for _ in range(int((x1 - x0) * (y1 - y0) / 260) + 1):
            wx, wy = r.uniform(x0, x1), r.uniform(y0, y1)
            wm = cv.poly([(wx, wy), (wx + 1.3, wy), (wx + 1.3, wy + 2.6), (wx, wy + 2.6)], smooth=False)
            if r.random() < 0.6:
                cv.put(wm, LAMP, 0.95)
                cv.add(cv.blur(wm, 1.6), LAMP * 0.6, 0.5)
            else:
                cv.put(wm, shadow * 0.5, 0.8)
    for item in recipe:
        if item[0] == "clock":
            _, x, y, rr = item
            face = cv.circle((x, y), rr)
            cv.put(face, C("f8e8c0"), 0.9)
            cv.add(cv.blur(face, 3), LAMP * 0.6, 0.6)
            cv.put(cv.stroke([(x, y), (x, y - rr * 0.8)], 0.6), shadow, 0.9)
            cv.put(cv.stroke([(x, y), (x + rr * 0.55, y + rr * 0.2)], 0.6), shadow, 0.9)
            cv.contour(face, 0.4, col=shadow)
    # distance: the whole of it pulled toward the fog, more at its feet, a cold haze over it
    yy = np.linspace(0, 1, cv.N, dtype=np.float32)[:, None]
    haze = np.clip((yy - 0.55) / 0.45, 0, 1) ** 1.4 * 0.65 + 0.3
    cv.rgb = cv.rgb * (1 - haze[..., None]) + fog[None, None, :] * haze[..., None]
    cv.a = cv.a * np.clip(1.0 - np.clip((yy - 0.9) / 0.1, 0, 1), 0, 1)
    if region == "tower":   # the Inverted Tower stands on the sky: hung from above
        cv.rgb = cv.rgb[::-1].copy()
        cv.a = cv.a[::-1].copy()
    if region == "draft":   # only pencil yet: the edges of it, no stone
        edge = cv2.Canny((cv.a > 0.5).astype(np.uint8) * 255, 50, 150).astype(np.float32) / 255
        edge = cv2.dilate(edge, np.ones((3, 3), np.uint8))
        cv.a = np.clip(edge * 0.9 + cv.a * 0.12, 0, 1)
        cv.rgb[:] = C("6a665e")
    os.makedirs(OUT, exist_ok=True)
    cv.image().save(os.path.join(OUT, region + ".png"))


def chronicle_stone():
    """The stone that tells a landmark's story: a weathered slab, lines of script cut in it, a gold
    leaf pressed into the top line, moss at its foot."""
    cv = Canvas(160, 256, 2)
    g = noise(cv.N, 77, ((30, 0.5), (10, 0.3), (3, 0.2)))
    stone, sd, sl = C("6a6470"), C("141218"), C("d8d0e0")
    cv.put(cv.blur(cv.poly([(42, 150), (118, 150), (112, 156), (48, 156)], smooth=False), 3), INK, 0.5)
    slab = cv.poly([(50, 152), (110, 152), (112, 60), (100, 40), (80, 34), (60, 40), (48, 60)])
    cv.volume(slab, stone, sd, sl, rough=0.85, spec=0.2, grain=g, curve=1.5)
    for k in range(7):   # lines of cut script
        y = 62 + k * 11
        x0, x1 = 58 + (k % 2) * 3, 102 - (k % 3) * 4
        for x in np.arange(x0, x1, 4.5):
            cv.put(cv.stroke([(x, y), (x + 1.6, y - 2.4), (x + 3.0, y + 0.6)], 0.55) * slab, sd, 0.85)
            cv.put(cv.stroke([(x + 0.5, y + 0.8), (x + 2.0, y - 1.4)], 0.3) * slab, sl, 0.25)
    leaf = cv.poly([(72, 48), (88, 48), (88, 54), (72, 54)], smooth=False)
    cv.volume(leaf, C("d9a640"), C("3a2408"), C("fff0b0"), spec=0.9, shine=24)
    cv.put(cv.blur(cv.poly([(50, 152), (110, 152), (106, 140), (54, 140)]), 1.5) * slab, C("2e4a2a"), 0.7)
    cv.contour(slab, 0.8)
    os.makedirs(OUT, exist_ok=True)
    cv.image().save(os.path.join(OUT, "chronicle_stone.png"))


if __name__ == "__main__":
    chronicle_stone()
    for reg, sp in LANDMARKS.items():
        paint(reg, sp)
    print("painted", len(LANDMARKS))
