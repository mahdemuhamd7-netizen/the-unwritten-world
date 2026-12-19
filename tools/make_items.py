"""Item, ability-seal and lectern art (see Docs/ArtDirection/ITEMS_DESIGN.md).
Each item: 8 idle frames, 160x160, drawn at 4x supersampling, shown in game at half size.
Lectern (save point): 6 frames, 192x256. Same cel style as the characters: flat colour, one hard
shadow, rim light, dark outline. Run: python3 tools/make_items.py
"""
import math, os, sys, glob
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import make_art_v2 as v2
from make_art_v2 import Paint, C, OUTL, GOLD, RED, CLOAK_RIM, rot

TAU = math.tau
FOLDER = "Items"

def clear(name):
    for f in glob.glob(v2.out(f"{FOLDER}/{name}_*.png")):
        os.remove(f)

def ring_mask(p, c, r_out, r_in):
    return np.clip(p.circle_mask(c, r_out) - p.circle_mask(c, r_in), 0, 1)

def arrow(p, a, b, w, head):
    m = p.stroke_mask([a, b], w, w, smooth=False)
    d = (b[0] - a[0], b[1] - a[1]); L = math.hypot(*d); u = (d[0] / L, d[1] / L); nx, ny = -u[1], u[0]
    tip = [(b[0] + u[0] * head, b[1] + u[1] * head), (b[0] + nx * head * 0.8, b[1] + ny * head * 0.8), (b[0] - nx * head * 0.8, b[1] - ny * head * 0.8)]
    return np.clip(m + p.mask(tip, smooth=False), 0, 1)

def seal(kind, i):
    p = Paint(160, 160, 4); c = (80, 80); ph = i / 8 * TAU
    col = {"continuity": (C("4f7cff"), C("1c2f80"), C("c8d6ff")),
           "inversion": (C("e0443a"), C("6e1010"), C("ffd0c8")),
           "recurrence": (C("f0b640"), C("7a5010"), C("fff0c0"))}[kind]
    if kind == "inversion":
        body = p.mask([(80, 18), (142, 80), (80, 142), (18, 80)], smooth=False)
    else:
        body = p.circle_mask(c, 58)
    p.outline(body, 2.6, OUTL); p.shaded(body, col[0], col[1], 50, col[2], 2.4, 10)
    inner = C("f6efdc")
    if kind == "continuity":
        p.put(p.stroke_mask([(52, 62), (108, 62)], 7, 7, False), inner)
        p.put(p.stroke_mask([(52, 98), (108, 98)], 7, 7, False), inner)
        k = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(ph))      # the bridging arc redraws itself
        pts = [(108 + math.sin(t * math.pi) * 22, 62 + 36 * t) for t in np.linspace(0, k, 10)]
        p.put(p.stroke_mask(pts, 6, 4), inner)
    elif kind == "inversion":
        off = 8 * math.sin(ph)                             # the two arrows trade places
        p.put(arrow(p, (60 + off, 66), (100 + off, 66), 6, 10), inner)
        p.put(arrow(p, (100 - off, 96), (60 - off, 96), 6, 10), inner)
    else:
        p.put(ring_mask(p, c, 36, 28), inner)
        a = ph                                              # arrow runs round the ring
        tip = (80 + math.cos(a) * 32, 80 + math.sin(a) * 32)
        tail = (80 + math.cos(a - 0.9) * 32, 80 + math.sin(a - 0.9) * 32)
        p.put(arrow(p, tail, tip, 6, 11), C("fff7e0"))
    shine = 0.5 + 0.5 * math.sin(ph)
    p.put(p.stroke_mask([(44, 52), (54, 40), (68, 34)], 5, 2), C("ffffff"), 0.35 + 0.35 * shine)
    return p

def heart_shard(i):
    p = Paint(160, 160, 4); ph = i / 8 * TAU
    a = 0.18 * math.sin(ph); pv = (80, 30)                  # swings from its thread
    R = lambda q: rot(q, pv, a)
    shape = [R(q) for q in [(80, 50), (104, 38), (126, 48), (130, 76), (112, 104), (82, 128), (78, 110), (86, 96), (74, 84), (84, 70), (76, 60)]]
    m = p.mask(shape)
    thread = p.stroke_mask([pv, R((80, 50))], 3, 2, smooth=False)
    p.put(thread, RED)
    p.outline(m, 2.4, OUTL); p.shaded(m, C("f6ecd4"), C("b49c70"), 50, CLOAK_RIM, 2.2, 10)
    for k in range(3):   # stitched red seam on the torn edge
        q0 = R((84 + k * 2, 70 + k * 16)); q1 = R((94 + k * 2, 74 + k * 16))
        p.put(p.stroke_mask([q0, q1], 3, 3, False) * m, RED)
    p.put(p.circle_mask(pv, 5), C("d9ac52")); p.outline(p.circle_mask(pv, 5), 1.2, OUTL)
    return p

def ink_vessel(i):
    p = Paint(160, 160, 4); ph = i / 8 * TAU
    glass = p.mask([(68, 30), (92, 30), (92, 52), (122, 86), (118, 124), (80, 136), (42, 124), (38, 86), (68, 52)])
    p.outline(glass, 2.6, OUTL)
    p.put(glass, C("1b3a52"), 0.85)
    lvl = 84 + 4 * math.sin(ph)
    wave = [(38, lvl + 6 * math.sin(ph + 0)), (60, lvl + 6 * math.sin(ph + 1.2)), (80, lvl + 6 * math.sin(ph + 2.4)), (100, lvl + 6 * math.sin(ph + 3.6)), (122, lvl + 6 * math.sin(ph + 4.8)), (124, 140), (36, 140)]
    ink = p.mask(wave) * glass
    p.put(ink, C("37d6d0")); p.glow(ink, C("5ff2e8"), 8, 0.35)
    by = 124 - (i / 8) * 40                                  # a bubble rising through the ink
    b = p.circle_mask((72 + 6 * math.sin(ph), by), 5) * glass
    p.put(b, C("c8fff8"), 0.9)
    cork = p.mask([(64, 18), (96, 18), (94, 34), (66, 34)], smooth=False)
    p.outline(cork, 2, OUTL); p.shaded(cork, C("b07c4a"), C("5a3a1c"), 50)
    p.put(p.stroke_mask([(52, 70), (46, 96), (52, 118)], 5, 2), C("e8fffc"), 0.55)
    return p

def quill(i):
    p = Paint(160, 160, 4); ph = i / 8 * TAU
    sx = 0.35 + 0.65 * abs(math.cos(ph))                     # turning on its long axis
    cx = 80
    X = lambda x: cx + (x - cx) * sx
    vane = p.mask([(X(80), 18), (X(102), 40), (X(98), 92), (X(84), 118), (X(76), 118), (X(62), 92), (X(58), 40)])
    p.outline(vane, 2.4, OUTL); p.shaded(vane, C("f4ecd8"), C("a8946c"), 50, CLOAK_RIM, 2, 10)
    for k in range(5):
        y = 40 + k * 14
        p.put(p.stroke_mask([(X(80), y), (X(96), y - 8)], 1.6, 0.8) * vane, C("9a8460"), 0.8)
        p.put(p.stroke_mask([(X(80), y), (X(64), y - 8)], 1.6, 0.8) * vane, C("9a8460"), 0.8)
    shaft = p.stroke_mask([(X(80), 24), (X(80), 140)], 3.4, 2.2, smooth=False)
    p.put(shaft, C("d8c89c"))
    nib = p.mask([(X(74), 120), (X(86), 120), (X(80), 148)], smooth=False)
    p.outline(nib, 1.6, OUTL); p.shaded(nib, C("ffe08a"), C("a07428"), 40)
    tw = 0.5 + 0.5 * math.cos(ph * 2)
    star = p.circle_mask((X(80), 146), 3 + 4 * tw); p.glow(star, C("fff2b0"), 5, 0.6 * tw)
    return p

def original_line(i):
    p = Paint(160, 160, 4); ph = i / 8 * TAU
    k = 0.75 + 0.25 * math.cos(ph)                           # the page flutters
    sh = 10 * math.sin(ph)
    pg = p.mask([(46 + sh * 0.3, 34), (114 + sh, 40 - sh * 0.4), (112 - sh * 0.4, 124), (48, 120 + sh * 0.3)])
    p.outline(pg, 2.2, OUTL); p.shaded(pg, C("fbf3dc"), C("c4ab7c"), 50, CLOAK_RIM, 2, 8)
    for r in range(5):
        y = 54 + r * 13
        xs = [56 + j * 10 for j in range(int(4 + r % 3))]
        p.put(p.stroke_mask([(x, y + 2 * math.sin(x * 0.2 + r)) for x in xs], 2.2, 1.4) * pg, GOLD, k)
    return p

def lectern(i):
    p = Paint(192, 256, 4); ph = i / 6 * TAU
    wood_l, wood_d = C("8a5a34"), C("3a2210")
    post = p.mask([(86, 120), (106, 120), (110, 230), (82, 230)], smooth=False)
    foot = p.mask([(50, 226), (142, 226), (150, 248), (42, 248)], smooth=False)
    top = p.mask([(30, 112), (162, 92), (166, 112), (34, 132)], smooth=False)
    for m in (post, foot, top):
        p.outline(m, 2.4, OUTL)
    p.shaded(post, wood_l, wood_d, 50, C("d8a070"), 1.6, 8); p.shaded(foot, wood_l, wood_d, 50, C("d8a070"), 1.6, 8)
    p.shaded(top, C("a06c40"), wood_d, 50, C("e8b480"), 1.6, 6)
    # open book; one page lifts and settles over the cycle
    lift = max(0.0, math.sin(ph)) * 18
    left = p.mask([(40, 106), (96, 92), (98, 102), (44, 118)])
    right = p.mask([(98, 92), (156, 82 - lift * 0.3), (154, 96 - lift * 0.2), (100, 104)])
    for m in (left, right):
        p.outline(m, 2, OUTL); p.shaded(m, C("fbf3dc"), C("c4ab7c"), 50)
    if lift > 2:
        flying = p.mask([(98, 92), (130, 80 - lift), (150, 70 - lift * 0.6), (100, 98)])
        p.outline(flying, 1.6, OUTL); p.put(flying, C("fff8e6"))
    for r in range(3):
        p.put(p.stroke_mask([(50, 106 - r * 4 + 6), (90, 96 - r * 4 + 6)], 1.4, 1.0) * left, C("6a5a50"), 0.7)
    # candle with a flickering flame and a warm glow
    candle = p.mask([(140, 56), (152, 56), (152, 92), (140, 92)], smooth=False)
    p.outline(candle, 1.8, OUTL); p.shaded(candle, C("f4ecd8"), C("b8a888"), 50)
    fl = 1.0 + 0.18 * math.sin(ph * 3) + 0.1 * math.sin(ph * 7)
    flame = p.mask([(146, 56), (139, 46), (146, 56 - 22 * fl), (153, 46)])
    p.glow(flame, C("ffcf7a"), 18, 0.55)
    p.put(flame, C("ffb040")); p.put(p.mask([(146, 54), (143, 48), (146, 56 - 12 * fl), (149, 48)]), C("fff2c8"))
    return p

def build():
    sets = {"seal_continuity": lambda i: seal("continuity", i), "seal_inversion": lambda i: seal("inversion", i),
            "seal_recurrence": lambda i: seal("recurrence", i), "heart_shard": heart_shard, "ink_vessel": ink_vessel,
            "quill_margin": quill, "original_line": original_line}
    for name, fn in sets.items():
        clear(name)
        for i in range(8):
            fn(i).save(f"{FOLDER}/{name}_{i}.png")
    clear("lectern")
    for i in range(6):
        lectern(i).save(f"{FOLDER}/lectern_{i}.png")

if __name__ == "__main__":
    v2.OUT_K = 1.5   # same density as the characters (ArtLibrary.K)
    build()
    print("items done")
