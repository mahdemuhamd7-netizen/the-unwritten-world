"""Props that make a room a place (Dec 21, the owner: the places read empty and flat): the things a
kingdom of writers leaves on its floors. Painted like the items (make_items_v3.Canvas): lit
volumes, grain, one small light where it makes sense. Each prop stands on the bottom centre of a
160x160-unit frame saved at 240 px (ArtLibrary.K = 1.5), so code can sit it on a floor.
  Props/books.png       a slumped stack of old bound books, one fallen open
  Props/candles.png     a wrought-iron candelabrum, three candles, wax run down it
  Props/stump.png       the broken stump of a fluted column
  Props/scrolls.png     a pile of rolled scrolls, a few tied with red cord
  Props/bust.png        a cracked stone bust of a scribe, its face worn smooth
  Props/desk.png        a slanted writing desk, an inkpot and a quill on it
Run: python3 tools/make_props.py
"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from make_items_v3 import Canvas, C, INK, noise, ragged

ROOT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art", "Props")
LAMP = C("ffb85a")


def save(cv, name):
    os.makedirs(ROOT, exist_ok=True)
    cv.image().save(os.path.join(ROOT, name + ".png"))


def ground_shadow(cv, x0, x1, y=158):
    cv.put(cv.blur(cv.poly([(x0, y - 3), (x1, y - 3), (x1 - 6, y + 2), (x0 + 6, y + 2)], smooth=False), 3), INK, 0.6)


def books():
    cv = Canvas(); g = noise(cv.N, 1, ((24, 0.5), (6, 0.3), (2, 0.2)))
    ground_shadow(cv, 30, 134)
    cols = [C("5a2a22"), C("2a3a4a"), C("4a3a22"), C("3a2232"), C("2c3a2a")]
    y = 158
    r = np.random.default_rng(3)
    for k in range(5):
        h = r.uniform(11, 16); w = r.uniform(70, 92); x = 80 + r.uniform(-10, 10) - w / 2
        tilt = r.uniform(-2.5, 2.5)
        cover = cv.poly([(x, y - h + tilt), (x + w, y - h - tilt), (x + w, y - tilt * 0.3), (x, y)], smooth=False)
        cv.volume(cover, cols[k] * 1.5, cols[k] * 0.3, C("d0b090"), rough=0.8, spec=0.15, grain=g, curve=2.0)
        pages = cv.poly([(x + w - 3, y - h + 3 - tilt), (x + w + 1, y - h + 3 - tilt), (x + w + 1, y - 3), (x + w - 3, y - 3)], smooth=False)
        cv.put(pages, C("b8a27a"))
        for j in range(3):
            cv.put(cv.stroke([(x + w - 2, y - h + 5 + j * 3), (x + w + 1, y - h + 5 + j * 3)], 0.3), C("6a5a40"), 0.6)
        cv.put(cv.stroke([(x + 8, y - h * 0.5), (x + 8 + w * 0.2, y - h * 0.5)], 0.8), C("c8a050"), 0.8)   # gilt title band
        cv.contour(cover, 0.5)
        y -= h
    # one book fallen open against the stack
    left = cv.poly([(16, 158), (52, 150), (56, 156), (20, 160)], smooth=False)
    right = cv.poly([(56, 156), (60, 150), (96, 156), (94, 160)], smooth=False)
    for m in (left, right):
        cv.volume(m, C("d8c49a"), C("5a4a30"), C("fff4d8"), rough=0.6, spec=0.1, grain=g, curve=2.0)
        cv.contour(m, 0.4)
    for j in range(4):
        cv.put(cv.stroke([(24 + j * 2, 156 - j * 1.6), (48 + j * 1.5, 151 - j * 0.6)], 0.3), C("3a2a1a"), 0.7)
    return cv


def candles(i=0):
    cv = Canvas(); g = noise(cv.N, 2, ((24, 0.5), (6, 0.3), (2, 0.2)))
    ground_shadow(cv, 50, 110)
    iron, iron_d = C("3a3640"), C("08070a")
    base = cv.poly([(62, 158), (98, 158), (90, 150), (70, 150)], smooth=False)
    cv.volume(base, iron, iron_d, C("a0a0b0"), spec=0.5, shine=30)
    stem = cv.stroke([(80, 150), (80, 70)], 3.2, 2.2)
    cv.volume(stem, iron, iron_d, C("a0a0b0"), spec=0.6, shine=30)
    for k in range(3):   # the knops on the stem
        cv.volume(cv.circle((80, 130 - k * 22), 3.4), iron, iron_d, C("c0c0d0"), spec=0.7, shine=30)
    arms = cv.stroke([(48, 60), (52, 72), (66, 78), (80, 80), (94, 78), (108, 72), (112, 60)], 2.4)
    cv.volume(arms, iron, iron_d, C("a0a0b0"), spec=0.5, shine=30)
    cv.contour(np.clip(base + stem + arms, 0, 1), 0.5)
    for x, h in ((48, 26), (80, 34), (112, 22)):
        cup = cv.poly([(x - 7, 60), (x + 7, 60), (x + 5, 66), (x - 5, 66)], smooth=False)
        cv.volume(cup, iron, iron_d, C("a0a0b0"), spec=0.5)
        wax = cv.poly([(x - 4.5, 60 - h), (x + 4.5, 60 - h), (x + 4.5, 60), (x - 4.5, 60)], smooth=False)
        cv.volume(wax, C("e8dcc0"), C("8a7a5a"), C("fff8e8"), rough=0.5, spec=0.2, curve=2.0)
        drip = cv.stroke([(x + 3.5, 60 - h + 4), (x + 4.5, 60 - h + 14), (x + 5, 68)], 1.4, 0.8)
        cv.put(drip, C("d8cba8"))
        cv.contour(np.clip(cup + wax, 0, 1), 0.4)
        fl = 1 + 0.15 * math.sin(i * 1.7 + x)
        tip = 60 - h
        flame = cv.poly([(x, tip - 12 * fl), (x + 2.6, tip - 3), (x, tip + 0.5), (x - 2.6, tip - 3)])
        cv.add(cv.blur(flame, 10), LAMP, 0.45)
        cv.add(cv.blur(flame, 1.2), C("ffb040"), 1.0)
        cv.add(cv.blur(cv.poly([(x, tip - 7 * fl), (x + 1.2, tip - 2), (x - 1.2, tip - 2)]), 0.5), C("fff4d0"), 1.0)
    return cv


def stump():
    cv = Canvas(); g = noise(cv.N, 3, ((30, 0.5), (8, 0.3), (2, 0.2)))
    ground_shadow(cv, 36, 128)
    plinth = cv.poly([(40, 158), (122, 158), (118, 144), (44, 144)], smooth=False)
    cv.volume(plinth, C("6a6474"), C("141218"), C("d8d4e0"), rough=0.9, spec=0.1, grain=g, curve=2.0)
    top = ragged([(52, 144), (110, 144), (108, 92), (96, 80), (84, 90), (72, 70), (60, 86), (54, 98)], 7, 2.0, 3)
    shaft = cv.poly(top, smooth=False)
    cv.volume(shaft, C("767080"), C("161420"), C("e0dcea"), rough=0.9, spec=0.1, grain=g, curve=1.2)
    for x in (62, 72, 82, 92, 102):   # flutes
        cv.put(cv.stroke([(x, 143), (x - 1, 96)], 1.4) * shaft, C("2a2632"), 0.6)
        cv.put(cv.stroke([(x - 2.2, 143), (x - 3.2, 96)], 0.6) * shaft, C("a8a2b4"), 0.4)
    cv.put(cv.stroke([(70, 120), (78, 108), (74, 98)], 0.8) * shaft, C("0a080e"), 0.9)   # a crack
    cv.contour(np.clip(plinth + shaft, 0, 1), 0.7)
    for p, rr in (((130, 154), 6), ((30, 155), 4), ((120, 156), 3)):   # rubble
        m = cv.poly(ragged([(p[0] - rr, p[1] + rr * 0.5), (p[0] + rr, p[1] + rr * 0.5), (p[0] + rr * 0.6, p[1] - rr), (p[0] - rr * 0.7, p[1] - rr * 0.6)], rr, 1.0, 2), smooth=False)
        cv.volume(m, C("6a6474"), C("141218"), C("d8d4e0"), rough=0.9, spec=0.1, grain=g)
        cv.contour(m, 0.4)
    return cv


def scrolls():
    cv = Canvas(); g = noise(cv.N, 4, ((24, 0.5), (6, 0.3), (2, 0.2)))
    ground_shadow(cv, 22, 140)
    r = np.random.default_rng(9)
    rolls = [(34, 150, 126, 150), (40, 141, 118, 139), (50, 132, 106, 131), (30, 156, 60, 128), (110, 156, 136, 132), (62, 122, 96, 124)]
    for k, (x0, y0, x1, y1) in enumerate(rolls):
        rad = r.uniform(5.5, 7.5)
        roll = cv.stroke([(x0, y0), (x1, y1)], rad * 2, rad * 2)
        cv.volume(roll, C("c2aa80"), C("3a2c1a"), C("fff2d4"), rough=0.7, spec=0.15, grain=g)
        for (x, y) in ((x0, y0), (x1, y1)):
            cv.put(cv.circle((x, y), rad * 0.9), C("8a7450")); cv.put(cv.circle((x, y), rad * 0.4), C("3a2c1a"))
        if k % 2 == 0:
            mx, my = (x0 + x1) / 2, (y0 + y1) / 2
            cv.put(cv.stroke([(mx, my - rad), (mx + 1, my + rad)], 1.6), C("8a1c18"))
        cv.contour(roll, 0.4)
    return cv


def bust():
    cv = Canvas(); g = noise(cv.N, 5, ((30, 0.5), (8, 0.3), (2, 0.2)))
    ground_shadow(cv, 46, 116)
    stone, stone_d = C("8a8494"), C("181622")
    ped = cv.poly([(54, 158), (106, 158), (100, 138), (60, 138)], smooth=False)
    cv.volume(ped, stone, stone_d, C("e8e4f0"), rough=0.9, spec=0.1, grain=g, curve=2.0)
    shoulders = cv.poly([(50, 138), (110, 138), (104, 116), (90, 108), (70, 108), (56, 116)])
    cv.volume(shoulders, stone, stone_d, C("e8e4f0"), rough=0.9, spec=0.1, grain=g, curve=1.2)
    head = cv.poly([(70, 108), (90, 108), (94, 92), (92, 74), (80, 66), (68, 72), (66, 90)])
    cv.volume(head, stone, stone_d, C("f0ecf8"), rough=0.8, spec=0.15, grain=g, curve=0.9)
    hood = cv.poly([(64, 96), (66, 72), (80, 62), (96, 70), (98, 98), (92, 88), (90, 74), (80, 68), (70, 76), (68, 92)])
    cv.volume(hood, stone * 0.85, stone_d, C("d0ccd8"), rough=0.9, spec=0.1, grain=g)
    for a, b in (((74, 84), (77, 84)), ((83, 84), (86, 84))):   # eyes worn almost smooth
        cv.put(cv.stroke([a, b], 1.2), C("2a2632"), 0.7)
    cv.put(cv.stroke([(88, 70), (84, 82), (88, 96), (84, 112)], 0.7), C("0a080e"), 0.9)   # the crack through the face
    cv.put(cv.blur(cv.circle((60, 124), 10), 4) * shoulders, C("3a4a2a"), 0.35)   # moss
    cv.contour(np.clip(ped + shoulders + head + hood, 0, 1), 0.6)
    return cv


def desk():
    cv = Canvas(); g = noise(cv.N, 6, ((24, 0.5), (6, 0.3), (2, 0.2)))
    ground_shadow(cv, 30, 132)
    wood, wood_d = C("5a3a22"), C("120a06")
    for x in (40, 120):
        leg = cv.stroke([(x, 158), (x + (4 if x < 80 else -4), 104)], 5, 4)
        cv.volume(leg, wood, wood_d, C("d0a070"), rough=0.8, spec=0.2, grain=g)
        cv.contour(leg, 0.5)
    rail = cv.stroke([(40, 140), (120, 140)], 3)
    cv.volume(rail, wood, wood_d, C("d0a070"), rough=0.8, spec=0.2, grain=g)
    top = cv.poly([(28, 104), (132, 92), (134, 100), (30, 112)], smooth=False)
    cv.volume(top, wood * 1.2, wood_d, C("e0b080"), rough=0.7, spec=0.3, grain=g, curve=2.0)
    cv.contour(np.clip(top + rail, 0, 1), 0.6)
    paper = cv.poly(ragged([(46, 100), (90, 95), (92, 103), (48, 108)], 2, 0.8, 3), smooth=False)
    cv.volume(paper, C("d8c49a"), C("6a5a40"), C("fff4d8"), rough=0.6, spec=0.1, grain=g, curve=2.0)
    for j in range(3):
        cv.put(cv.stroke([(52, 101 + j * 2 - j * 0.3), (84, 97 + j * 2 - j * 0.3)], 0.3) * paper, C("2a1a10"), 0.7)
    pot = cv.poly([(104, 94), (116, 92), (118, 82), (114, 78), (106, 79), (102, 84)])
    cv.volume(pot, C("2a2a3a"), C("040408"), C("c0c8ff"), spec=0.9, shine=40)
    cv.contour(pot, 0.5)
    quill = cv.stroke([(110, 80), (118, 58), (128, 40)], 1.0, 0.4)
    vane = cv.poly([(116, 62), (122, 44), (130, 36), (126, 50), (120, 62)])
    cv.volume(vane, C("8a7a6a"), C("1a1410"), C("e0d8c8"), rough=0.9, spec=0.1, grain=g)
    cv.put(quill, C("d8c8a0"))
    cv.contour(vane, 0.4)
    return cv


if __name__ == "__main__":
    for name, fn in (("books", books), ("candles", candles), ("stump", stump), ("scrolls", scrolls), ("bust", bust), ("desk", desk)):
        save(fn(), name)
