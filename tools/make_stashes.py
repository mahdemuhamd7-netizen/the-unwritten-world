"""Breakable stashes that hold the currency, golden pages (Dec 21, the owner: money comes from old
jars, old pen cases and writing desks that you break, never from random drops), each whole and
broken, and the golden page itself. Painted like the props (make_items_v3.Canvas).
  Stash/jar.png, jar_broken.png        an old glazed ink jar, stopped with wax
  Stash/pencase.png, pencase_broken.png a worn wooden pen case with a brass clasp
  Stash/bureau.png, bureau_broken.png  a writing bureau with locked drawers
  Items/golden_page_0..5.png           a small gilt leaf turning in the air
Run: python3 tools/make_stashes.py
"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from make_items_v3 import Canvas, C, INK, noise, ragged

ART = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art")
GOLD, GOLD_D, GOLD_L = C("d9a640"), C("3a2408"), C("fff0b0")


def save(cv, folder, name):
    os.makedirs(os.path.join(ART, folder), exist_ok=True)
    cv.image().save(os.path.join(ART, folder, name + ".png"))


def shadow(cv, x0, x1, y=158):
    cv.put(cv.blur(cv.poly([(x0, y - 3), (x1, y - 3), (x1 - 6, y + 2), (x0 + 6, y + 2)], smooth=False), 3), INK, 0.6)


def shards(cv, g, col, dark, light, pts, seed):
    r = np.random.default_rng(seed)
    for (x, y, s) in pts:
        m = cv.poly(ragged([(x - s, y), (x + s, y), (x + s * 0.6, y - s * 1.1), (x - s * 0.5, y - s * 0.8)], int(r.integers(1, 99)), s * 0.25, 3), smooth=False)
        cv.volume(m, col, dark, light, rough=0.7, spec=0.3, grain=g)
        cv.contour(m, 0.4)


def pages_spill(cv, spots):
    for (x, y, a) in spots:
        ca, sa = math.cos(a), math.sin(a)
        q = [(x + (-5 * ca + 3 * sa), y + (-5 * sa - 3 * ca)), (x + (5 * ca + 3 * sa), y + (5 * sa - 3 * ca)),
             (x + (5 * ca - 3 * sa), y + (5 * sa + 3 * ca)), (x + (-5 * ca - 3 * sa), y + (-5 * sa + 3 * ca))]
        leaf = cv.poly(q, smooth=False)
        cv.volume(leaf, GOLD, GOLD_D, GOLD_L, spec=0.8, shine=24)
        cv.contour(leaf, 0.3)


def jar(broken=False):
    cv = Canvas(); g = noise(cv.N, 11, ((20, 0.5), (6, 0.3), (2, 0.2)))
    clay, clay_d, clay_l = C("3a4a5a"), C("06080c"), C("b0c8e0")
    if not broken:
        shadow(cv, 52, 108)
        body = cv.poly([(66, 158), (94, 158), (106, 140), (108, 116), (98, 100), (92, 92), (68, 92), (62, 100), (52, 116), (54, 140)])
        cv.volume(body, clay, clay_d, clay_l, spec=0.7, shine=28, rough=0.4, grain=g)
        neck = cv.poly([(68, 92), (92, 92), (90, 82), (70, 82)], smooth=False)
        cv.volume(neck, clay * 0.9, clay_d, clay_l, spec=0.6, shine=28)
        wax = cv.poly([(68, 84), (92, 84), (90, 74), (80, 70), (70, 74)])
        cv.volume(wax, C("8a1c18"), C("200404"), C("ff9080"), spec=0.5, shine=20, rough=0.5)
        cv.put(cv.stroke([(60, 122), (100, 122)], 1.2) * body, GOLD, 0.7)   # a gilt band
        cv.put(cv.stroke([(84, 104), (80, 130), (86, 150)], 0.7) * body, C("02040a"), 0.9)   # an old crack
        cv.add(cv.blur(cv.circle((76, 112), 6), 3) * body, C("ffffff"), 0.25)
        cv.contour(np.clip(body + neck + wax, 0, 1), 0.6)
    else:
        shadow(cv, 40, 124)
        base = cv.poly(ragged([(60, 158), (100, 158), (104, 140), (94, 132), (84, 142), (74, 130), (58, 140)], 5, 1.5, 4), smooth=False)
        cv.volume(base, clay, clay_d, clay_l, spec=0.6, shine=28, grain=g)
        cv.contour(base, 0.5)
        shards(cv, g, clay, clay_d, clay_l, [(38, 157, 7), (116, 156, 8), (128, 158, 5), (48, 158, 4), (110, 150, 4)], 3)
        cv.put(cv.blur(cv.poly([(64, 158), (96, 158), (104, 162), (56, 162)], smooth=False), 2), C("05040c"), 0.8)   # spilt ink
    return cv


def pencase(broken=False):
    cv = Canvas(); g = noise(cv.N, 12, ((24, 0.5), (6, 0.3), (2, 0.2)))
    wood, wood_d, wood_l = C("5a3420"), C("120804"), C("e0a878")
    if not broken:
        shadow(cv, 30, 130)
        box = cv.poly([(32, 158), (128, 158), (128, 132), (32, 132)], smooth=False)
        cv.volume(box, wood, wood_d, wood_l, rough=0.8, spec=0.25, grain=g, curve=2.0)
        lid = cv.poly([(30, 134), (130, 134), (126, 118), (34, 118)], smooth=False)
        cv.volume(lid, wood * 1.15, wood_d, wood_l, rough=0.7, spec=0.3, grain=g, curve=2.0)
        for x in (44, 116):   # brass corners
            cv.volume(cv.poly([(x - 6, 120), (x + 6, 120), (x + 6, 128), (x - 6, 128)], smooth=False), GOLD, GOLD_D, GOLD_L, spec=0.8, shine=26)
        clasp = cv.poly([(74, 126), (86, 126), (86, 140), (74, 140)], smooth=False)
        cv.volume(clasp, GOLD, GOLD_D, GOLD_L, spec=0.9, shine=30)
        cv.put(cv.circle((80, 134), 1.6), C("1a1004"))
        cv.put(cv.stroke([(40, 126), (68, 124)], 0.5) * lid, C("2a1408"), 0.8)   # carved line
        cv.contour(np.clip(box + lid + clasp, 0, 1), 0.6)
    else:
        shadow(cv, 24, 138)
        box = cv.poly([(34, 158), (126, 158), (126, 140), (34, 140)], smooth=False)
        cv.volume(box, wood, wood_d, wood_l, rough=0.8, spec=0.25, grain=g, curve=2.0)
        lid = cv.poly([(96, 140), (138, 126), (142, 132), (100, 146)], smooth=False)   # the lid knocked aside
        cv.volume(lid, wood * 1.15, wood_d, wood_l, rough=0.7, spec=0.3, grain=g, curve=2.0)
        for x0, y0, x1, y1, c in ((44, 138, 92, 132, GOLD), (50, 140, 96, 136, C("d8c49a")), (40, 136, 70, 128, C("3a2a4a"))):
            pen = cv.stroke([(x0, y0), (x1, y1)], 2.4)
            cv.volume(pen, c, c * 0.2, c * 1.6, spec=0.5)
        cv.contour(np.clip(box + lid, 0, 1), 0.6)
        shards(cv, g, wood, wood_d, wood_l, [(26, 157, 5), (134, 157, 4)], 5)
    return cv


def bureau(broken=False):
    cv = Canvas(); g = noise(cv.N, 13, ((24, 0.5), (6, 0.3), (2, 0.2)))
    wood, wood_d, wood_l = C("4a2a18"), C("0c0604"), C("d09868")
    shadow(cv, 24, 136)
    body = cv.poly([(30, 158), (130, 158), (130, 70), (30, 70)], smooth=False)
    cv.volume(body, wood, wood_d, wood_l, rough=0.8, spec=0.25, grain=g, curve=2.0)
    top = cv.poly([(24, 72), (136, 72), (132, 62), (28, 62)], smooth=False)
    cv.volume(top, wood * 1.2, wood_d, wood_l, rough=0.7, spec=0.3, grain=g, curve=2.0)
    for k, y in enumerate((78, 104, 130)):
        if broken and k == 1:   # the forced drawer hangs open, splintered
            hole = cv.poly([(38, y), (122, y), (122, y + 22), (38, y + 22)], smooth=False)
            cv.put(hole, C("07040a"))
            drawer = cv.poly([(34, y + 10), (126, y + 10), (130, y + 30), (30, y + 30)], smooth=False)
            cv.volume(drawer, wood * 1.1, wood_d, wood_l, rough=0.8, spec=0.2, grain=g)
            cv.put(cv.stroke([(44, y + 4), (54, y + 14), (48, y + 20)], 0.8), wood_l, 0.8)
            continue
        drw = cv.poly([(38, y), (122, y), (122, y + 22), (38, y + 22)], smooth=False)
        cv.volume(drw, wood * 1.1, wood_d, wood_l, rough=0.8, spec=0.25, grain=g, curve=2.0)
        cv.volume(cv.circle((80, y + 11), 3.2), GOLD, GOLD_D, GOLD_L, spec=0.9, shine=30)
        cv.put(cv.poly([(78.6, y + 13), (81.4, y + 13), (81, y + 17), (79, y + 17)], smooth=False), C("1a1004"))
        cv.contour(drw, 0.4)
    cv.contour(np.clip(body + top, 0, 1), 0.7)
    if broken:
        pages_spill(cv, [(60, 150, 0.4), (92, 156, -0.3), (110, 152, 1.1), (76, 157, 2.0)])
    return cv


def golden_page(i):
    cv = Canvas(); g = noise(cv.N, 20 + i, ((10, 0.5), (3, 0.5)))
    a = i / 6.0 * math.tau
    w = 26 * abs(math.cos(a)) + 4   # it turns over as it floats
    cx, cy = 80, 80
    q = [(cx - w, cy - 30), (cx + w, cy - 34), (cx + w * 1.05, cy + 30), (cx - w * 0.95, cy + 34)]
    leaf = cv.poly(ragged(q, 3, 0.8, 7), smooth=False)
    face = GOLD if math.cos(a) > 0 else C("b88a30")
    cv.volume(leaf, face, GOLD_D, GOLD_L, spec=0.9, shine=22, grain=g)
    for j in range(4):   # lines of script on the gilt
        y = cy - 18 + j * 11
        cv.put(cv.stroke([(cx - w * 0.7, y), (cx + w * 0.7, y - 1)], 0.6) * leaf, C("5a3a08"), 0.6)
    cv.add(cv.blur(leaf, 12), C("ffd060"), 0.35)
    cv.contour(leaf, 0.5)
    return cv


if __name__ == "__main__":
    for name, fn in (("jar", jar), ("pencase", pencase), ("bureau", bureau)):
        save(fn(False), "Stash", name)
        save(fn(True), "Stash", name + "_broken")
    for i in range(6):
        save(golden_page(i), "Items", "golden_page_%d" % i)
