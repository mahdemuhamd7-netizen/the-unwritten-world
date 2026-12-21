"""Region wall materials and a texture pass for the painted layers.

The owner found the art flat ("one colour, no realism in the texture"). Two fixes:
1. Each region gets its own tileable wall material (512x512, seamless): cut stone, mossy rock,
   marble, brick, charred brick, sandstone, riveted metal, brass plates, wood planks, leather,
   glass blocks, paper. Built from multi-octave noise, mortar joints, cracks, chips, moss, grain,
   ambient occlusion in the joints and a light from the top-left.
2. texture_layer(): adds painterly material to a painted background layer: value noise inside
   the shapes, brush streaks, darker edges (occlusion) with a lit top rim, and paper grain.
Writes Assets/Art/Environment/<Folder>/wall_tile.png and re-textures the bg_*.png layers.
Run: python3 tools/make_textures.py [walls] [layers]
"""
import os
import sys
import zlib

import cv2
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art", "Environment")
N = 512


def C(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def tnoise(rng, cells, size=N):
    """Seamless value noise: a random grid tiled 3x3, smoothly upscaled, centre cut out."""
    g = rng.random((cells, cells)).astype(np.float32)
    big = np.tile(g, (3, 3))
    up = cv2.resize(big, (size * 3, size * 3), interpolation=cv2.INTER_CUBIC)
    return up[size:2 * size, size:2 * size]


def fbm(rng, base=4, octaves=5, size=N):
    out = np.zeros((size, size), np.float32); amp = 1.0; tot = 0.0
    for o in range(octaves):
        out += tnoise(rng, base * 2 ** o, size) * amp; tot += amp; amp *= 0.5
    out /= tot
    return (out - out.min()) / (out.max() - out.min() + 1e-6)


def blur_wrap(x, s):
    big = np.tile(x, (3, 3)) if x.ndim == 2 else np.tile(x, (3, 3, 1))
    big = cv2.GaussianBlur(big, (0, 0), s)
    return big[N:2 * N, N:2 * N]


def blocks(rng, rows, cols_choices, mortar, stagger=True):
    """Block layout: returns (id map, joint mask) for staggered courses that tile."""
    ids = np.zeros((N, N), np.int32); joint = np.zeros((N, N), np.float32)
    h = N // rows; k = 0
    for r in range(rows):
        cols = cols_choices
        w = N // cols
        off = (w // 2 if (stagger and r % 2) else 0)
        for c in range(cols):
            x0 = (c * w + off) % N
            xs = (np.arange(w) + x0) % N
            ids[r * h:(r + 1) * h][:, xs] = k; k += 1
            joint[r * h:(r + 1) * h][:, xs[:mortar]] = 1
        joint[r * h:r * h + mortar, :] = 1
    return ids, joint


def lit(height, strength=1.0):
    """Light from the top-left on a height map: returns a shading factor around 1."""
    gy, gx = np.gradient(blur_wrap(height, 1.5))
    return 1.0 + (-gx - gy) * 6.0 * strength


def cracks(rng, n, length=60):
    m = np.zeros((N, N), np.uint8)
    for _ in range(n):
        x, y = rng.uniform(0, N), rng.uniform(0, N); a = rng.uniform(0, np.pi * 2)
        pts = []
        for i in range(int(rng.uniform(0.4, 1.0) * length / 6)):
            a += rng.normal(0, 0.5); x += np.cos(a) * 6; y += np.sin(a) * 6
            pts.append((x % N, y % N))
        for p, q in zip(pts, pts[1:]):
            if abs(p[0] - q[0]) < 20 and abs(p[1] - q[1]) < 20:
                cv2.line(m, (int(p[0]), int(p[1])), (int(q[0]), int(q[1])), 255, 1, cv2.LINE_AA)
    return m.astype(np.float32) / 255


def stone(seed, base, var, mortar_col, rows=4, cols=3, moss=None, crack_n=14, chips=True, polish=0.0):
    rng = np.random.default_rng(seed)
    ids, joint = blocks(rng, rows, cols, 5)
    per = rng.random(ids.max() + 1).astype(np.float32)
    tone = per[ids]
    f = fbm(rng, 4, 6); f2 = fbm(rng, 16, 4)
    height = (1 - blur_wrap(joint, 3)) * 0.8 + f * 0.25 + f2 * 0.1
    col = C(base)[None, None, :] * (0.78 + 0.3 * tone[..., None] + 0.25 * (f[..., None] - 0.5))
    col = col * (1 - var) + C(base)[None, None, :] * var * (0.6 + 0.8 * f2[..., None])
    if polish:   # marble veins
        v = np.abs(np.sin((fbm(rng, 3, 5) * 10.0 + np.linspace(0, 6, N)[None, :])))
        col = col + (1 - v[..., None] ** 0.15) * polish
    col = col * lit(height)[..., None]
    if chips:
        ch = (fbm(rng, 32, 2) > 0.82).astype(np.float32) * (1 - joint)
        col = col * (1 - blur_wrap(ch, 0.8)[..., None] * 0.25)
    cr = cracks(rng, crack_n)
    col = col * (1 - cr[..., None] * 0.55)
    ao = blur_wrap(joint, 4)
    col = col * (1 - ao[..., None] * 0.45)
    jm = joint[..., None]
    col = col * (1 - jm) + C(mortar_col)[None, None, :] * (0.7 + 0.5 * f2[..., None]) * jm
    if moss:
        mm = np.clip((fbm(rng, 6, 5) - 0.5) * 3.0, 0, 1) * np.clip(ao * 2 + 0.3, 0, 1)
        speck = fbm(rng, 64, 2)
        col = col * (1 - mm[..., None]) + C(moss)[None, None, :] * (0.7 + 0.6 * speck[..., None]) * mm[..., None]
    return col


def planks(seed, base, dark, width=4, painted=None):
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    w = N // width
    pid = (xx // w).astype(np.int32)
    per = rng.random(width + 1).astype(np.float32)
    n = fbm(rng, 4, 5)
    grain = np.sin((xx % w) / w * np.pi * 2 * 6 + n * 18.0 + per[pid] * 10) * 0.5 + 0.5
    col = C(base)[None, None, :] * (0.75 + 0.35 * per[pid][..., None]) * (0.8 + 0.3 * grain[..., None])
    col = col * (1 - 0.35 * (grain[..., None] ** 8))
    seams = ((xx % w) < 3).astype(np.float32)
    ends = np.zeros_like(seams)
    for p in range(width):   # board ends at different heights
        y0 = int(rng.uniform(0, N))
        ends[max(0, y0 - 2):y0 + 2, p * w:(p + 1) * w] = 1
    joints = np.clip(seams + ends, 0, 1)
    col = col * (1 - blur_wrap(joints, 2.5)[..., None] * 0.5)
    col = col * (1 - joints[..., None]) + C(dark)[None, None, :] * joints[..., None]
    for _ in range(10):   # nail heads
        x, y = int(rng.uniform(0, N)), int(rng.uniform(0, N))
        cv2.circle(col, (x, y), 4, tuple(float(v) for v in C(dark) * 0.6), -1, cv2.LINE_AA)
        cv2.circle(col, (x - 1, y - 1), 1, (0.8, 0.75, 0.7), -1, cv2.LINE_AA)
    if painted is not None:   # flaking paint over the wood
        # paint worn off along the edges of each board and in small flakes, not in big blotches
        flakes = np.clip((fbm(rng, 48, 3) - 0.62) * 6.0, 0, 1)
        wear = np.clip(1.0 - np.abs((xx % w) / w - 0.5) * 2.2, 0, 1)
        pm = np.clip(wear * 1.6, 0, 1) * (1 - flakes)
        col = col * (1 - pm[..., None]) + C(painted)[None, None, :] * (0.8 + 0.3 * n[..., None]) * pm[..., None]
    return col


def plates(seed, base, rivet, rows=2, cols=2, scratches=200, sheen=0.25):
    rng = np.random.default_rng(seed)
    ids, joint = blocks(rng, rows, cols, 4, stagger=False)
    per = rng.random(ids.max() + 1).astype(np.float32)
    f = fbm(rng, 6, 5)
    col = C(base)[None, None, :] * (0.8 + 0.25 * per[ids][..., None] + 0.2 * (f[..., None] - 0.5))
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    col = col + sheen * np.exp(-(((xx + yy) % N - N * 0.6) ** 2) / (N * 6.0))[..., None]   # a soft diagonal shine
    sc = np.zeros((N, N), np.uint8)
    for _ in range(scratches):
        x, y = rng.uniform(0, N), rng.uniform(0, N); a = rng.uniform(-0.4, 0.4); L = rng.uniform(8, 40)
        cv2.line(sc, (int(x), int(y)), (int(x + np.cos(a) * L), int(y + np.sin(a) * L)), 255, 1, cv2.LINE_AA)
    col = col + sc[..., None].astype(np.float32) / 255 * 0.12
    rust = np.clip((fbm(rng, 10, 5) - 0.6) * 3, 0, 1)
    col = col * (1 - rust[..., None] * 0.5) + C("6a3a1e")[None, None, :] * rust[..., None] * 0.5
    col = col * (1 - blur_wrap(joint, 3)[..., None] * 0.5)
    col = col * (1 - joint[..., None] * 0.6)
    h = N // rows; w = N // cols
    for r in range(rows):
        for c in range(cols):
            for (dx, dy) in ((14, 14), (w - 14, 14), (14, h - 14), (w - 14, h - 14), (w // 2, 14), (w // 2, h - 14)):
                x, y = c * w + dx, r * h + dy
                cv2.circle(col, (x + 1, y + 2), 7, (0.05, 0.04, 0.04), -1, cv2.LINE_AA)
                cv2.circle(col, (x, y), 6, tuple(float(v) for v in C(rivet)), -1, cv2.LINE_AA)
                cv2.circle(col, (x - 2, y - 2), 2, (1.0, 0.95, 0.85), -1, cv2.LINE_AA)
    return col


def leather(seed, base, stitch):
    rng = np.random.default_rng(seed)
    f = fbm(rng, 24, 4); g = fbm(rng, 4, 5)
    pores = (fbm(rng, 96, 2) > 0.7).astype(np.float32)
    col = C(base)[None, None, :] * (0.75 + 0.4 * g[..., None]) * (0.9 + 0.2 * f[..., None])
    col = col * (1 - pores[..., None] * 0.15) * lit(f * 0.4 + g * 0.3)[..., None]
    for y in (N // 4, 3 * N // 4):   # stitched seams
        col[y - 3:y + 3] *= 0.6
        for x in range(0, N, 16):
            cv2.line(col, (x, y - 6), (x + 9, y + 6), tuple(float(v) for v in C(stitch)), 2, cv2.LINE_AA)
    return col


def glass(seed, base, edge):
    rng = np.random.default_rng(seed)
    ids, joint = blocks(rng, 3, 3, 5, stagger=False)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    f = fbm(rng, 3, 4)
    col = C(base)[None, None, :] * (0.7 + 0.5 * f[..., None])
    h = N // 3
    local = (yy % h) / h
    col = col + (np.clip(1 - np.abs((xx % h) / h - local) * 6, 0, 1) * 0.35)[..., None]   # diagonal glint in each block
    col = col + (local < 0.08)[..., None] * 0.15
    bub = np.zeros((N, N), np.uint8)
    for _ in range(40):
        cv2.circle(bub, (int(rng.uniform(0, N)), int(rng.uniform(0, N))), int(rng.uniform(1, 4)), 255, 1, cv2.LINE_AA)
    col = col + bub[..., None].astype(np.float32) / 255 * 0.3
    col = col * (1 - joint[..., None]) + C(edge)[None, None, :] * joint[..., None]
    return col


def paper(seed, base, ink=None):
    rng = np.random.default_rng(seed)
    f = fbm(rng, 6, 6)
    fib = np.zeros((N, N), np.uint8)
    for _ in range(500):
        x, y = rng.uniform(0, N), rng.uniform(0, N); a = rng.uniform(0, np.pi)
        cv2.line(fib, (int(x), int(y)), (int(x + np.cos(a) * 12), int(y + np.sin(a) * 12)), 255, 1, cv2.LINE_AA)
    col = C(base)[None, None, :] * (0.88 + 0.14 * f[..., None]) - fib[..., None].astype(np.float32) / 255 * 0.06
    if ink is not None:   # pencil hatching in the First Draft
        hat = np.zeros((N, N), np.uint8)
        for k in range(-N, N, 9):
            if rng.random() < 0.6:
                cv2.line(hat, (k, N), (k + N, 0), 255, 1, cv2.LINE_AA)
        mask = np.clip((fbm(rng, 4, 4) - 0.45) * 3, 0, 1)
        col = col - (hat[..., None].astype(np.float32) / 255) * mask[..., None] * 0.35 * (1 - C(ink))[None, None, :]
    # layered torn-sheet outlines so it reads as stacked paper
    for _ in range(8):
        y = int(rng.uniform(0, N)); pts = [(x, int(y + 6 * np.sin(x / 20 + rng.uniform(0, 6)))) for x in range(0, N + 16, 16)]
        cv2.polylines(col, [np.int32(pts)], False, tuple(float(v) for v in C(base) * 0.75), 1, cv2.LINE_AA)
    return col


def painted_rock(seed, base, deep, hi, cells=26, moss=None, motif=None):
    """Hand-painted rock mass (Dec 21, art pass): big rounded boulders of uneven size with a soft
    ink contour that thins and breaks like a brush line, one hard shadow on the lower right, a thin
    lit rim on the upper left, low-contrast mottling, a few hairline cracks and pebbles. The value
    range is kept narrow so the gameplay edge (lit lip) stays the clearest thing in the scene, and
    the depth map in TerrainArt sinks it into ink away from the air."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    # domain warp so cell borders wander like a hand-drawn line
    wx = (fbm(rng, 3, 4) - 0.5) * 46.0
    wy = (fbm(rng, 3, 4) - 0.5) * 46.0
    px, py = (xx + wx) % N, (yy + wy) % N
    pts = rng.random((cells, 2)).astype(np.float32) * N
    # flatten the cells a little (wider than tall), like stacked strata
    d1 = np.full((N, N), 1e9, np.float32); d2 = np.full((N, N), 1e9, np.float32)
    idx = np.zeros((N, N), np.int32)
    for i, (cx, cy) in enumerate(pts):
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d = np.hypot((px - cx - ox) * 0.78, (py - cy - oy) * 1.15)
                closer = d < d1
                d2 = np.where(closer, d1, np.minimum(d2, d))
                idx = np.where(closer, i, idx)
                d1 = np.where(closer, d, d1)
    gap = d2 - d1                                   # 0 on a border, grows toward the middle
    tone = rng.random(cells).astype(np.float32)[idx]
    body = np.clip(gap / 34.0, 0, 1) ** 0.6           # rounded boulder height
    f = fbm(rng, 4, 5); f2 = fbm(rng, 24, 3)
    B, D, H = C(base), C(deep), C(hi)
    col = B[None, None, :] * (0.86 + 0.16 * tone[..., None] + 0.12 * (f[..., None] - 0.5) + 0.05 * (f2[..., None] - 0.5))
    # form shading: one hard shadow tone on the lower right of each boulder, a rim on the upper left
    gy, gx = np.gradient(blur_wrap(body, 2.0))
    light = (-gx - gy)
    shadow = np.clip(-light * 9.0, 0, 1)
    shadow = (shadow > 0.35).astype(np.float32) * 0.85 + shadow * 0.15   # mostly one flat shadow shape
    col = col * (1 - shadow[..., None] * 0.30) + D[None, None, :] * shadow[..., None] * 0.30
    rim = np.clip(light * 14.0, 0, 1) * (body < 0.55)
    col = col + (H - B)[None, None, :] * rim[..., None] * 0.22
    # brush contour: thickness and opacity vary along the line, with breaks
    press = np.clip(fbm(rng, 10, 3) * 1.6 - 0.25, 0, 1)
    line = np.clip(1.0 - gap / (2.2 + 3.2 * press), 0, 1) * (0.35 + 0.65 * press)
    col = col * (1 - line[..., None] * 0.78) + D[None, None, :] * line[..., None] * 0.78 * 0.6
    # occlusion in the joints
    ao = np.clip(1.0 - gap / 14.0, 0, 1)
    col = col * (1 - blur_wrap(ao, 3.0)[..., None] * 0.18)
    # hairline cracks and pebbles, sparse
    cr = cracks(rng, 7, 50)
    col = col * (1 - cr[..., None] * 0.35)
    peb = np.zeros((N, N), np.uint8)
    for _ in range(28):
        x, y = rng.uniform(0, N), rng.uniform(0, N)
        cv2.ellipse(peb, (int(x), int(y)), (int(rng.uniform(2, 5)), int(rng.uniform(1, 3))), rng.uniform(0, 180), 0, 360, 255, -1, cv2.LINE_AA)
    pm = peb.astype(np.float32) / 255
    col = col * (1 - pm[..., None] * 0.25) + H[None, None, :] * np.roll(pm, -1, 0)[..., None] * 0.06
    if moss:   # moss gathers in the joints and on the upper faces
        mm = np.clip((fbm(rng, 5, 5) - 0.55) * 3.5, 0, 1) * np.clip(ao * 1.6 + np.clip(light * 8, 0, 1) * 0.6, 0, 1)
        col = col * (1 - mm[..., None] * 0.7) + C(moss)[None, None, :] * (0.75 + 0.4 * f2[..., None]) * mm[..., None] * 0.7
    if motif == "pages":   # the archive's drowned pages: faint ruled lines pressed into the stone
        ruled = ((yy % 22) < 1.2).astype(np.float32) * np.clip((fbm(rng, 3, 3) - 0.5) * 4, 0, 1)
        col = col * (1 - blur_wrap(ruled, 0.6)[..., None] * 0.16)
    if motif == "veins":   # polished veins for marble-like regions
        v = np.abs(np.sin(fbm(rng, 3, 5) * 9.0 + xx / N * 5.0))
        col = col + (H - col) * (1 - v[..., None] ** 0.12) * 0.25
    return col


WALLS = {
    "BloomingGarden":   lambda: painted_rock(41, "7a8a6a", "26301e", "c8d8a8", moss="4f7a3a"),
    "InvertedTower":    lambda: painted_rock(42, "b8bccc", "5a6078", "f0f4ff", cells=18, motif="veins"),
    "Bindery":          lambda: leather(43, "7a1e22", "e8c8a0"),
    "AshIndex":         lambda: painted_rock(44, "4a3a34", "140c0a", "a0806a", cells=34),
    "GlassInkwells":    lambda: glass(45, "3a8a9a", "0e2a34"),
    "FootnoteCaverns":  lambda: painted_rock(46, "a08050", "3a2a14", "e8c890", cells=30),
    "SealVaults":       lambda: painted_rock(47, "7a2a24", "2a0c0a", "d88a6a", cells=30),
    "WindScriptorium":  lambda: painted_rock(48, "cfc8b8", "7a7466", "ffffff", cells=22),
    "PalimpsestSea":    lambda: painted_rock(49, "4a6a8a", "14243a", "a8c8e8", moss="2a5a5a"),
    "ClockworkCalendar": lambda: plates(50, "9a7a3a", "e0c070", sheen=0.3),
    "EdgeOfPage":       lambda: paper(51, "b8b2a6"),   # darker than the white sky so floors read
    "WritersDesk":      lambda: planks(52, "6a4428", "2a1a10"),
    "LostConcordance":  lambda: painted_rock(53, "a08848", "3a2e12", "f0d898", cells=20, motif="veins"),
    "GutterOfInk":      lambda: painted_rock(54, "2e3040", "08080e", "6a7090", cells=32, moss="1a3a2a"),
    "GardenCalligraphy": lambda: painted_rock(55, "3a7a6a", "10302a", "9ae0c8", cells=20, motif="veins"),
    "TheatreStories":   lambda: planks(56, "5a3a24", "1a0e08", width=6, painted="8a1e22"),
    "FirstDraft":       lambda: paper(57, "a8a49c", ink="3a3a3e"),
    "LeadPress":        lambda: plates(58, "5a5458", "b07a4a", rows=2, cols=3, sheen=0.15),
    "DrownedArchive":   lambda: painted_rock(59, "3a5a64", "0c1e24", "8ac0c4", moss="1e4a4a", motif="pages"),
    "CityOfMargins":    lambda: painted_rock(60, "4a3c6e", "140e26", "a896dc"),
    "EraserQuarries": lambda: painted_rock(61, "c88a98", "4a2430", "ffd0dc", cells=30),
    "RulerSteppe": lambda: planks(62, "a8844a", "3a2a14"),
    "StaplerFortress": lambda: plates(63, "4a5058", "a8b0c0", sheen=0.25),
    "SharpenerMills": lambda: planks(64, "8a5a2a", "2a1608"),
    "FoldedLands": lambda: paper(65, "c8b89a"),
    "PinboardAtlas": lambda: painted_rock(66, "a07848", "3a2410", "e8c898", cells=40),
    "PostalTubes": lambda: plates(67, "3a6a4a", "a0d8b0", sheen=0.2),
    "WhiteoutGlacier": lambda: painted_rock(68, "d8e0ea", "7a8a9e", "ffffff", cells=20),
    "HighlighterCaves": lambda: painted_rock(69, "1e1e2a", "06060a", "5aff9a", cells=30),
    "CompassObservatory": lambda: painted_rock(70, "2a2e4a", "0a0c1a", "8a90c8", cells=22, motif="veins"),
    "ScissorsCanyon": lambda: paper(71, "a88878", ink="3a1010"),
    "TypewriterHighlands": lambda: plates(72, "2a2a2e", "8a8478", sheen=0.3),
}


def save_wall(folder):
    col = np.clip(WALLS[folder](), 0, 1)
    os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
    # painted rock is kept at 512 px (about five tiles of 96 px), so its boulders read as big masses
    # and the repeat is long; the older block materials are saved at 384 px = 4 tiles
    if WALLS[folder].__code__.co_names[0] != "painted_rock":
        col = cv2.resize(col, (384, 384), interpolation=cv2.INTER_AREA)
    Image.fromarray((col * 255).astype(np.uint8), "RGB").convert("RGBA").save(os.path.join(ROOT, folder, "wall_tile.png"))


def texture_layer(path, strength=1.0):
    """Material inside painted shapes: value noise, brush streaks, edge occlusion, lit top rim, grain."""
    im = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32) / 255
    h, w = im.shape[:2]
    rgb, a = im[..., :3], im[..., 3]
    rng = np.random.default_rng(zlib.crc32(path.encode()))

    def noise(cells_x, cells_y):
        g = rng.random((cells_y, cells_x)).astype(np.float32)
        return cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)

    val = noise(24, 15) * 0.5 + noise(96, 58) * 0.3 + noise(384, 230) * 0.2
    streak = cv2.GaussianBlur(noise(800, 120), (0, 0), sigmaX=1.0, sigmaY=6.0)   # vertical brush marks
    a8 = (a > 0.5).astype(np.uint8)
    dist = cv2.distanceTransform(a8, cv2.DIST_L2, 5)
    occl = np.clip(1.0 - dist / (18.0 * w / 1888), 0, 1)          # darker near shape edges
    top = np.clip(a - np.roll(a, 6, axis=0), 0, 1)                  # top edges catch the light
    top = cv2.GaussianBlur(top, (0, 0), 2)
    shade = 1.0 + strength * (0.22 * (val - 0.5) + 0.12 * (streak - 0.5) - 0.18 * occl * (a > 0.5))
    rgb = rgb * shade[..., None] + top[..., None] * 0.12 * strength
    grain = rng.normal(0, 0.012 * strength, (h, w)).astype(np.float32)
    rgb = rgb + grain[..., None]
    out = np.dstack([np.clip(rgb, 0, 1), a])
    Image.fromarray((out * 255).astype(np.uint8), "RGBA").save(path)


if __name__ == "__main__":
    # "layers" textures the painted layers in place: run it once, right after painting them
    # (the painters below already do), never twice on the same files.
    args = sys.argv[1:] or ["walls"]
    if "walls" in args:
        for f in WALLS:
            save_wall(f); print("wall", f)
    if "layers" in args:
        for f in WALLS:
            for layer, s in (("bg_far", 0.6), ("bg_mid", 1.0), ("bg_near", 0.8)):
                p = os.path.join(ROOT, f, layer + ".png")
                if os.path.exists(p):
                    texture_layer(p, s)
            print("layers", f)
