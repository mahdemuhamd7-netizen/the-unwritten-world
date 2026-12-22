"""Painted bodies for the region guardians (Dec 21, the owner: bosses drawn and shown in a striking
way; earlier flat shapes read as childish). Painted like the props (make_items_v3.Canvas): lit
volume, grain, ink contour. Colours come from RegionBoss.gd so the two never drift.
Per boss, in Assets/Art/Bosses/<id>_<part>.png (canvas 160 units; the game draws 1 unit = 2 px):
  robed   : robe (feet at 80,150), arm (shoulder at 80,80, reaching +x)
  floater : core (centre 80,80), shard (centre 80,80, small)
  machine : frame (feet at 80,150), head (centre 80,80), gear (centre 80,80)
  beast   : shell (base centre 80,110), head (centre 80,80)
  blob    : mass (base centre 80,150)
  hand    : palm (knuckles at 80,80), finger (one bone from 80,80 along +x)
Run: python3 tools/make_bosses.py
"""
import math, os, re, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from make_items_v3 import Canvas, C, INK, noise, ragged

HERE = os.path.dirname(__file__)
OUT = os.path.join(HERE, "..", "Assets", "Art", "Bosses")
SRC = os.path.join(HERE, "..", "Scripts", "Bosses", "RegionBoss.gd")
GOLD = C("d9a640")

_volume = Canvas.volume
def _fit_grain(self, m, *a, grain=None, **k):   # one grain field serves canvases of any size
    if grain is not None and grain.shape != m.shape:
        import cv2
        grain = cv2.resize(grain, m.shape[::-1])
    return _volume(self, m, *a, grain=grain, **k)
Canvas.volume = _fit_grain


def bosses():
    txt = open(SRC, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'"(\w+)": \{"name".*?"body": "(\w+)".*?"c": Color\(([^)]*)\), "e": Color\(([^)]*)\)', txt):
        c = np.array([float(v) for v in m.group(3).split(",")[:3]], np.float32)
        e = np.array([float(v) for v in m.group(4).split(",")[:3]], np.float32)
        out[m.group(1)] = (m.group(2), c, e)
    return out


def tones(c):
    lum = float(c @ np.array([0.3, 0.59, 0.11]))
    dark = np.clip(c * 0.22 + 0.02, 0, 1)
    hi = np.clip(c * 0.5 + 0.55, 0, 1) if lum < 0.7 else np.clip(c * 0.9 + 0.12, 0, 1)
    return np.clip(c, 0, 1), dark, hi


def save(cv, bid, part):
    os.makedirs(OUT, exist_ok=True)
    cv.image().save(os.path.join(OUT, f"{bid}_{part}.png"))


def robe(bid, c, e, seed):
    cv = Canvas(160, 512, 2)
    g = noise(cv.N, seed, ((40, 0.45), (12, 0.35), (4, 0.2)))
    base, dark, hi = tones(c)
    r = np.random.default_rng(seed)
    # the robe: wide, heavy hem torn into strips, narrowing to the shoulders
    hem = [(26 + i * 108 / 9 + r.uniform(-2, 2), 150 + (3 if i % 2 else 0) + r.uniform(-1, 1.5)) for i in range(10)]
    body_pts = [(130, 148), (122, 112), (114, 80), (110, 64), (98, 54), (80, 50), (62, 54), (50, 64), (46, 80), (38, 112), (30, 148)] + hem[::-1][1:-1]
    body = cv.poly(body_pts)
    cv.volume(body, base, dark, hi, rough=0.8, spec=0.15, grain=g, curve=1.6)
    for x0, x1 in ((58, 42), (70, 64), (84, 88), (96, 106), (108, 122)):   # long folds of cloth
        f = cv.blur(cv.stroke([(x0, 66), ((x0 + x1) / 2 + r.uniform(-3, 3), 110), (x1, 148)], 1.6, 3.0), 1.2) * body
        cv.put(f, dark, 0.55)
        cv.put(cv.stroke([(x0 + 2.5, 70), ((x0 + x1) / 2 + 3, 110), (x1 + 3, 146)], 0.7) * body, hi, 0.25)
    # a band of script along the hem, in its burning colour
    for i in range(14):
        x = 36 + i * 6.6
        y = 136 + 3 * math.sin(i * 1.3)
        loop = [(x, y), (x + 1.5, y - 3.2 + r.uniform(-1, 1)), (x + 3.2, y - 1), (x + 2.2, y + 0.8), (x + 5, y + 0.4)]
        cv.put(cv.stroke(loop, 0.45) * body, np.clip(e * 0.8 + 0.1, 0, 1), 0.75)
    cv.put(cv.stroke([(34, 130), (126, 130)], 0.6) * body, GOLD, 0.55)
    cv.contour(body, 0.9)
    # the mantle over the shoulders
    mant = cv.poly([(52, 70), (64, 56), (80, 52), (96, 56), (108, 70), (112, 84), (96, 80), (80, 84), (64, 80), (48, 84)])
    cv.volume(mant, base * 0.8, dark, hi, rough=0.7, spec=0.2, grain=g, curve=1.4)
    cv.put(cv.stroke([(50, 82), (64, 79), (80, 83), (96, 79), (110, 82)], 0.6), GOLD, 0.7)
    cv.contour(mant, 0.7)
    # the hood, deep, peaked, the dark inside it
    hood = cv.poly([(60, 64), (64, 40), (74, 24), (82, 14), (88, 26), (98, 42), (100, 64), (80, 70)])
    cv.volume(hood, base * 0.7, dark, hi, rough=0.7, spec=0.2, grain=g, curve=1.5)
    cv.contour(hood, 0.8)
    void = cv.blur(cv.poly([(68, 62), (70, 44), (80, 34), (92, 44), (94, 62), (81, 66)]), 1.0)
    cv.put(void, C("040308"), 0.95)
    # a pale mask in the dark, cracked, one eye hole (the game lights the eye)
    mask = cv.poly([(76, 34), (86, 33), (92, 42), (92, 56), (86, 64), (78, 64), (73, 56), (72, 42)])
    cv.volume(mask, C("e6dcc4"), C("3c342c"), C("fffaf0"), rough=0.5, spec=0.5, shine=18, grain=g, curve=1.3)
    cv.put(cv.stroke([(80, 34), (78, 42), (82, 49), (79, 57)], 0.45), C("2a2018"), 0.85)
    cv.put(cv.blur(cv.circle((86, 46), 3.4), 0.5), C("050308"), 0.95)
    cv.put(cv.blur(cv.circle((77, 46), 2.6), 0.4), C("050308"), 0.8)
    cv.put(cv.stroke([(75, 58), (88, 58)], 0.5), C("2a2018"), 0.7)
    cv.contour(mask, 0.5)
    save(cv, bid, "robe")
    # the arm: a long sleeve, a thin grey hand holding where the reed will go
    cv = Canvas(160, 512, 2)
    sleeve = cv.poly([(76, 74), (88, 72), (112, 76), (122, 80), (120, 88), (104, 88), (86, 90), (74, 86)])
    cv.volume(sleeve, base * 0.9, dark, hi, rough=0.8, spec=0.15, grain=g, curve=1.4)
    cv.put(cv.stroke([(86, 80), (116, 82)], 0.8) * sleeve, dark, 0.5)
    cv.put(cv.stroke([(112, 77), (112, 88)], 0.7), GOLD, 0.7)
    cv.contour(sleeve, 0.7)
    hand = cv.poly([(118, 78), (128, 76), (134, 80), (132, 86), (122, 88)])
    cv.volume(hand, C("8a8478"), C("1a1614"), C("e0d8c8"), rough=0.5, spec=0.3, curve=1.2)
    cv.contour(hand, 0.5)
    save(cv, bid, "arm")


def floater(bid, c, e, seed):
    cv = Canvas(160, 512, 2)
    g = noise(cv.N, seed, ((30, 0.45), (10, 0.35), (3, 0.2)))
    base, dark, hi = tones(c)
    r = np.random.default_rng(seed)
    # a heart of torn pages and glass: overlapping shards around a hollow
    halo = cv.blur(cv.circle((80, 80), 44), 9)
    cv.add(halo, np.clip(e * 0.35, 0, 1), 0.55)
    n = int(r.integers(7, 12))
    for k in range(n):
        a = k * math.tau / n + r.uniform(-0.15, 0.15)
        L = r.uniform(42, 56)
        w = r.uniform(9, 14)
        tip = (80 + math.cos(a) * L, 80 + math.sin(a) * L)
        side = (math.cos(a + math.pi / 2) * w, math.sin(a + math.pi / 2) * w)
        root = (80 + math.cos(a) * 12, 80 + math.sin(a) * 12)
        pts = ragged([(root[0] + side[0], root[1] + side[1]), tip, (root[0] - side[0], root[1] - side[1])], seed + k, 1.4, 4)
        m = cv.poly(pts, smooth=False)
        cv.volume(m, base * r.uniform(0.85, 1.1), dark, hi, rough=0.6, spec=0.55, shine=20, grain=g, curve=1.2)
        cv.put(cv.stroke([root, ((root[0] + tip[0]) / 2, (root[1] + tip[1]) / 2)], 0.5) * m, dark, 0.6)
        cv.contour(m, 0.6)
    core = cv.circle((80, 80), 17)
    cv.volume(core, dark * 1.5, C("020104"), np.clip(e, 0, 1), rough=0.3, spec=0.8, shine=12, curve=1.0)
    ring = np.clip(cv.circle((80, 80), 22) - cv.circle((80, 80), 19), 0, 1)
    cv.put(ring, GOLD, 0.8)
    for i in range(12):   # script running round the ring
        a = i * math.tau / 12
        p = (80 + math.cos(a) * 26, 80 + math.sin(a) * 26)
        cv.put(cv.stroke([p, (p[0] + math.cos(a + 1.4) * 3, p[1] + math.sin(a + 1.4) * 3)], 0.5), np.clip(e, 0, 1), 0.9)
    cv.contour(core, 0.6)
    save(cv, bid, "core")
    # one page that circles it
    cv = Canvas(160, 256, 2)
    g = noise(cv.N, seed + 7, ((30, 0.45), (10, 0.35), (3, 0.2)))
    page = cv.poly(ragged([(64, 52), (96, 52), (96, 108), (64, 108)], seed, 1.5, 4), smooth=False)
    cv.volume(page, np.clip(c * 0.5 + 0.45, 0, 1), dark, C("ffffff"), rough=0.5, spec=0.3, grain=g, curve=0.8)
    for k in range(6):
        cv.put(cv.stroke([(68, 60 + k * 8), (92 - (k % 3) * 4, 60 + k * 8)], 0.5) * page, C("201820"), 0.7)
    cv.put(cv.stroke([(64, 52), (80, 70)], 0.5) * page, np.clip(e, 0, 1), 0.8)
    cv.contour(page, 0.7)
    save(cv, bid, "shard")


def machine(bid, c, e, seed):
    g = noise(1024, seed, ((30, 0.45), (10, 0.35), (3, 0.2)))
    base, dark, hi = tones(c)
    iron, iron_d, iron_l = C("4a4650"), C("08070a"), C("c8c4d0")
    ec = np.clip(e, 0, 1)
    # the frame: two riveted columns and a crossbeam (feet at 80,150)
    cv = Canvas(160, 512, 2)
    for x in (34, 126):
        m = cv.poly([(x - 5, 150), (x + 5, 150), (x + 4, 8), (x - 4, 8)], smooth=False)
        cv.volume(m, iron, iron_d, iron_l, rough=0.7, spec=0.5, grain=g, curve=1.2)
        for y in range(20, 150, 16):
            cv.volume(cv.circle((x, y), 1.4), iron_l, iron_d, C("ffffff"), spec=0.8)
        cv.contour(m, 0.6)
    beam = cv.poly([(26, 4), (134, 4), (134, 16), (26, 16)], smooth=False)
    cv.volume(beam, base * 0.8, dark, hi, rough=0.7, spec=0.4, grain=g, curve=1.2)
    cv.put(cv.stroke([(30, 10), (130, 10)], 0.6), GOLD, 0.6)
    cv.contour(beam, 0.7)
    screw = cv.poly([(76, 16), (84, 16), (84, 48), (76, 48)], smooth=False)
    cv.volume(screw, iron_l * 0.8, iron_d, C("ffffff"), spec=0.9, shine=30, curve=1.0)
    for y in range(18, 48, 4):
        cv.put(cv.stroke([(76, y), (84, y + 2)], 0.5), iron_d, 0.8)
    cv.contour(screw, 0.5)
    # the body: a heavy cast block with two gear wells and a slot of glowing type
    body = cv.poly([(40, 150), (120, 150), (120, 86), (112, 80), (48, 80), (40, 86)], smooth=False)
    cv.volume(body, base, dark, hi, rough=0.75, spec=0.35, grain=g, curve=1.4)
    for x in (62, 98):
        cv.put(cv.blur(cv.circle((x, 116), 17), 0.6), C("050406"), 0.95)
        cv.add(cv.blur(cv.circle((x, 116), 12), 3), ec * 0.6, 0.6)
    slot = cv.poly([(56, 92), (104, 92), (104, 98), (56, 98)], smooth=False)
    cv.put(slot, C("050406"))
    cv.add(cv.blur(slot, 1.2), ec, 0.8)
    for i in range(9):
        cv.put(cv.stroke([(58 + i * 5.2, 93), (60 + i * 5.2, 97)], 0.5), C("fff0c0"), 0.8)
    cv.put(cv.stroke([(40, 140), (120, 140)], 0.8) * body, dark, 0.6)
    cv.put(cv.stroke([(44, 84), (116, 84)], 0.6), GOLD, 0.6)
    cv.contour(body, 0.9)
    save(cv, bid, "frame")
    # the platen: the head that comes down (centre 80,80)
    cv = Canvas(160, 512, 2)
    head = cv.poly([(56, 98), (104, 98), (98, 64), (62, 64)], smooth=False)
    cv.volume(head, base * 0.9, dark, hi, rough=0.6, spec=0.5, grain=g, curve=1.3)
    plate = cv.poly([(52, 98), (108, 98), (108, 104), (52, 104)], smooth=False)
    cv.volume(plate, iron_l, iron_d, C("ffffff"), spec=0.9, shine=30)
    cv.put(cv.blur(cv.circle((80, 78), 9), 0.5), C("050406"), 0.95)
    cv.add(cv.blur(cv.circle((80, 78), 6), 2), ec, 0.7)
    cv.contour(np.clip(head + plate, 0, 1), 0.7)
    save(cv, bid, "head")
    # a gear (centre 80,80)
    cv = Canvas(160, 256, 2)
    teeth = []
    for k in range(24):
        a = k * math.tau / 24
        rr = 46 if k % 2 == 0 else 38
        teeth.append((80 + math.cos(a) * rr, 80 + math.sin(a) * rr))
    gear = np.clip(cv.poly(teeth, smooth=False) - cv.circle((80, 80), 10), 0, 1)
    cv.volume(gear, GOLD * 0.8, C("1a1004"), C("fff0b0"), rough=0.5, spec=0.8, shine=26, curve=1.0)
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        cv.put(cv.blur(cv.circle((80 + math.cos(a) * 22, 80 + math.sin(a) * 22), 6), 0.4), C("050406"), 0.9)
    cv.contour(gear, 0.8)
    save(cv, bid, "gear")


def beast(bid, c, e, seed):
    g = noise(1024, seed, ((30, 0.45), (10, 0.35), (3, 0.2)))
    base, dark, hi = tones(c)
    ec = np.clip(e, 0, 1)
    r = np.random.default_rng(seed)
    # its back: a carapace of old book spines bound with gilt bands (base centre at 80,110)
    cv = Canvas(160, 512, 2)
    shell = cv.poly([(28, 110)] + [(80 + math.cos(math.pi + k * math.pi / 12) * 52, 110 + math.sin(math.pi + k * math.pi / 12) * 46) for k in range(1, 12)] + [(132, 110), (80, 116)])
    cv.volume(shell, base, dark, hi, rough=0.8, spec=0.3, grain=g, curve=1.5)
    for k in range(1, 9):   # the spines
        x = 28 + k * 104 / 9
        top = 110 - math.sqrt(max(0.0, 1 - ((x - 80) / 52) ** 2)) * 46
        cv.put(cv.stroke([(x, top + 2), (x + r.uniform(-1, 1), 112)], 1.0) * shell, dark, 0.7)
        cv.put(cv.stroke([(x + 1.6, top + 4), (x + 1.6, 110)], 0.5) * shell, hi, 0.25)
        for b in (0.35, 0.7):
            y = top + (110 - top) * b
            cv.put(cv.stroke([(x - 4, y), (x + 4, y)], 0.7) * shell, GOLD, 0.7)
    for k in range(7):   # thread stitched across the joints
        x = 36 + k * 14
        cv.put(cv.stroke([(x, 108), (x + 7, 102), (x + 14, 108)], 0.45) * shell, ec, 0.6)
    cv.contour(shell, 1.0)
    save(cv, bid, "shell")
    cv = Canvas(160, 256, 2)
    head = cv.poly([(50, 80), (64, 56), (92, 54), (112, 72), (108, 98), (80, 106), (56, 98)])
    cv.volume(head, base * 0.85, dark, hi, rough=0.6, spec=0.45, grain=g, curve=1.4)
    for k in range(3):
        cv.put(cv.stroke([(66 + k * 10, 60), (62 + k * 10, 74)], 0.8) * head, dark, 0.6)
    cv.put(cv.blur(cv.circle((96, 76), 9), 0.6), C("050406"), 0.95)
    cv.contour(head, 0.9)
    save(cv, bid, "head")


def blob(bid, c, e, seed):
    g = noise(1024, seed, ((30, 0.45), (10, 0.35), (3, 0.2)))
    base, dark, hi = tones(c)
    ec = np.clip(e, 0, 1)
    r = np.random.default_rng(seed)
    pale = float(c @ np.array([0.3, 0.59, 0.11])) > 0.5
    cv = Canvas(160, 512, 2)
    pts = [(80 + math.cos(math.pi + k * math.pi / 16) * 50, 150 + math.sin(math.pi + k * math.pi / 16) * 62) for k in range(17)]
    pts = ragged(pts, seed, 2.6 if pale else 0.8, 3)
    m = cv.poly(pts + [(130, 152), (30, 152)], smooth=not pale)
    if pale:   # a heap of torn margins: paper layers, a few lines of hand still on them
        cv.volume(m, base, C("4a4640"), C("ffffff"), rough=0.6, spec=0.2, grain=g, curve=1.2)
        for k in range(9):
            y = 100 + k * 6
            x0 = 80 - math.sqrt(max(0.0, 1 - ((y - 150) / 62) ** 2)) * 50 + 4
            cv.put(cv.stroke([(x0, y), (160 - x0, y + r.uniform(-2, 2))], 0.45) * m, C("201c24"), 0.35)
        for k in range(6):
            x = 44 + k * 13
            tear = cv.poly(ragged([(x, 150), (x + 9, 150), (x + 5, 118 + r.uniform(-6, 6))], seed + k, 1.0, 3), smooth=False)
            cv.put(tear * m, C("bab4aa"), 0.7)
    else:   # a pool of ink standing up, wet and gleaming
        cv.volume(m, base * 1.6 + 0.02, C("000000"), C("ffffff"), rough=0.1, spec=1.0, shine=40, curve=1.1)
        for k in range(5):
            x = 52 + k * 14
            cv.put(cv.blur(cv.circle((x, 128 + (k % 2) * 8), 3.5), 0.5), ec, 0.5)
    cv.contour(m, 0.9)
    save(cv, bid, "mass")


def hand(bid, c, e, seed):
    g = noise(1024, seed, ((30, 0.45), (10, 0.35), (3, 0.2)))
    skin, skin_d, skin_l = np.clip(c, 0, 1), C("2a1a10"), C("fff4e0")
    cv = Canvas(160, 512, 2)   # palm and cuff, knuckle line at 80,80 (the game's y = 0)
    cuff = cv.poly([(32, 150), (128, 150), (124, 126), (36, 126)], smooth=False)
    cv.volume(cuff, C("2a2236"), C("050308"), C("9080b0"), rough=0.8, spec=0.3, grain=g, curve=1.5)
    for x in range(40, 124, 8):
        cv.put(cv.stroke([(x, 128), (x + 2, 148)], 0.5) * cuff, C("050308"), 0.6)
    cv.put(cv.stroke([(36, 129), (124, 129)], 1.0), GOLD, 0.8)
    cv.contour(cuff, 0.8)
    palm = cv.poly([(42, 128), (118, 128), (124, 98), (116, 80), (44, 80), (36, 98)])
    cv.volume(palm, skin, skin_d, skin_l, rough=0.55, spec=0.3, grain=g, curve=1.6)
    for k in range(3):   # creases and veins
        cv.put(cv.stroke([(50, 96 + k * 9), (80, 92 + k * 10), (110, 96 + k * 8)], 0.5) * palm, skin_d, 0.4)
    cv.put(cv.blur(cv.stroke([(56, 112), (92, 104)], 2.5), 1.2) * palm, C("0a0810"), 0.6)   # old ink on the heel of the hand
    cv.contour(palm, 0.9)
    save(cv, bid, "palm")
    cv = Canvas(160, 256, 2)   # one finger bone, from 80,80 along +x
    seg = cv.poly([(76, 72), (104, 73), (108, 80), (104, 87), (76, 88), (72, 80)])
    cv.volume(seg, skin, skin_d, skin_l, rough=0.5, spec=0.35, grain=g, curve=1.3)
    for k in range(3):
        cv.put(cv.stroke([(98 + k * 2, 74), (98 + k * 2, 86)], 0.4) * seg, skin_d, 0.45)
    cv.contour(seg, 0.8)
    save(cv, bid, "finger")


def build():
    done = []
    for i, (bid, (body, c, e)) in enumerate(sorted(bosses().items())):
        if body == "robed":
            robe(bid, c, e, 100 + i)
        elif body == "floater":
            floater(bid, c, e, 200 + i)
        elif body == "machine":
            machine(bid, c, e, 300 + i)
        elif body == "beast":
            beast(bid, c, e, 400 + i)
        elif body == "blob":
            blob(bid, c, e, 500 + i)
        elif body == "hand":
            hand(bid, c, e, 600 + i)
        else:
            continue
        done.append(bid)
    print("painted", len(done), done)


if __name__ == "__main__":
    build()
