"""A body of its own for each region guardian (Dec 22, the owner: the bosses looked alike, the
same few templates in other colours). Each guardian is one painted body plus at most two moving
parts, built from its region and its story, with a silhouette that reads apart from the others at
a glance. Painted in the props' style (make_items_v3.Canvas): lit volume, grain, ink contour.
Out: Assets/Art/Bosses/<id>_body.png and <id>_<part>.png, canvas 160 units (the rig in
RegionBoss.RIG says where each is pinned and how it moves). Run: python3 tools/make_boss_bodies.py
"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from make_items_v3 import Canvas, C, INK, noise, ragged

_volume = Canvas.volume
def _fit_grain(self, m, *a, grain=None, **k):   # one grain field serves canvases of any size
    if grain is not None and grain.shape != m.shape:
        import cv2
        grain = cv2.resize(grain, m.shape[::-1])
    return _volume(self, m, *a, grain=grain, **k)
Canvas.volume = _fit_grain

OUT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art", "Bosses")
GOLD, GOLD_D, GOLD_L = C("d9a640"), C("2e1c06"), C("fff0b0")
IRON, IRON_D, IRON_L = C("4a4650"), C("08070a"), C("c8c4d0")
BONE, BONE_D, BONE_L = C("e2d8c0"), C("3a3226"), C("fffaf0")
PAGE, PAGE_D, PAGE_L = C("ece4cc"), C("5a5040"), C("ffffff")


def canvas(px=512):
    cv = Canvas(160, px, 2)
    cv.g = noise(cv.N, 7, ((40, 0.45), (12, 0.35), (4, 0.2)))
    return cv


def solid(cv, pts, base, dark=None, hi=None, smooth=True, line=0.8, rough=0.7, spec=0.3, curve=1.4):
    m = cv.poly(pts, smooth=smooth) if not isinstance(pts, np.ndarray) else pts
    base = C(base) if isinstance(base, str) else base
    dark = base * 0.22 if dark is None else (C(dark) if isinstance(dark, str) else dark)
    hi = np.clip(base * 0.5 + 0.55, 0, 1) if hi is None else (C(hi) if isinstance(hi, str) else hi)
    cv.volume(m, base, dark, hi, rough=rough, spec=spec, grain=cv.g, curve=curve)
    if line:
        cv.contour(m, line)
    return m


def disc(cv, c, r, base, **k):
    return solid(cv, cv.circle(c, r), base, **k)


def glow(cv, c, r, col, k=0.8):
    col = C(col) if isinstance(col, str) else col
    cv.add(cv.blur(cv.circle(c, r), r * 0.6), col, k)
    cv.put(cv.blur(cv.circle(c, r * 0.45), 0.4), np.clip(col * 0.6 + 0.4, 0, 1), 0.95)


def line(cv, pts, w, col, a=1.0, smooth=True):
    col = C(col) if isinstance(col, str) else col
    cv.put(cv.stroke(pts, w, smooth=smooth), col, a)


def save(cv, bid, part):
    os.makedirs(OUT, exist_ok=True)
    cv.image().save(os.path.join(OUT, f"{bid}_{part}.png"))


# ---------------------------------------------------------------- the nineteen
def keeper_of_the_index():   # a walking bookcase: shelves for a body, a reading lamp for a head, ladder legs
    cv = canvas()
    for x in (62, 98):   # ladder legs
        line(cv, [(x, 150), (x + (3 if x > 80 else -3), 96)], 3.4, C("1a120a"))
        line(cv, [(x, 150), (x + (3 if x > 80 else -3), 96)], 2.0, C("6a4a28"))
    for y in range(104, 150, 9):
        line(cv, [(62, y), (98, y)], 1.4, C("4a3018"))
    case = solid(cv, [(50, 98), (110, 98), (112, 24), (48, 24)], "5a3a20", smooth=False, rough=0.85)
    r = np.random.default_rng(3)
    for row, y in enumerate((30, 52, 74)):   # three shelves of books, a gap where one was taken
        x = 54
        while x < 104:
            w = r.uniform(3.2, 6.0)
            if not (row == 1 and 74 < x < 84):
                hgt = r.uniform(14, 19)
                col = [C("6a1a18"), C("1a3a5a"), C("3a5a2a"), C("8a6a2a"), C("4a2a5a")][int(r.integers(0, 5))]
                solid(cv, [(x, y + 20), (x + w, y + 20), (x + w, y + 20 - hgt), (x, y + 20 - hgt)], col, smooth=False, line=0.3, curve=0.8)
                line(cv, [(x + 0.6, y + 20 - hgt * 0.7), (x + w - 0.6, y + 20 - hgt * 0.7)], 0.5, GOLD, 0.8)
            x += w + 0.4
        line(cv, [(50, y + 21), (110, y + 21)], 1.6, C("2a1a0a"))
    cv.contour(case, 0.8)
    line(cv, [(80, 24), (80, 12)], 1.4, IRON)   # the lamp on its arm
    lamp = solid(cv, [(70, 14), (90, 14), (86, 4), (74, 4)], "3a3428", smooth=False)
    glow(cv, (80, 16), 6, "ffd890")
    save(cv, "keeper_of_the_index", "body")
    cv = canvas(256)   # a reaching arm: a reading ladder with a book hooked at its end
    line(cv, [(80, 80), (130, 80)], 2.8, C("1a120a"))
    line(cv, [(80, 80), (130, 80)], 1.6, C("6a4a28"))
    solid(cv, [(126, 70), (142, 70), (142, 92), (126, 92)], "6a1a18", smooth=False, line=0.5)
    line(cv, [(128, 74), (140, 74)], 0.6, GOLD)
    save(cv, "keeper_of_the_index", "arm")


def mother_press():   # the first press: a huge cast frame, a great screw, the platen and rollers
    cv = canvas()
    for x in (22, 138):
        solid(cv, [(x - 8, 152), (x + 8, 152), (x + 6, 14), (x - 6, 14)], IRON, IRON_D, IRON_L, smooth=False)
        for y in range(24, 150, 14):
            disc(cv, (x, y), 1.6, IRON_L, line=0)
    solid(cv, [(10, 4), (150, 4), (150, 20), (10, 20)], "3a3230", smooth=False)
    line(cv, [(16, 12), (144, 12)], 1.0, GOLD, 0.7)
    base = solid(cv, [(16, 152), (144, 152), (140, 112), (20, 112)], "2e2a2e", smooth=False, rough=0.8)
    slot = cv.poly([(34, 120), (126, 120), (126, 128), (34, 128)], smooth=False)
    cv.put(slot, C("050406"))
    cv.add(cv.blur(slot, 1.5), C("ff7030"), 0.9)
    for i in range(14):
        line(cv, [(37 + i * 6.4, 121), (39 + i * 6.4, 127)], 0.6, C("fff0c0"))
    for x in (46, 114):   # the ink rollers
        disc(cv, (x, 140), 7, "1a1a1e")
        line(cv, [(x - 6, 137), (x + 5, 137)], 0.8, IRON_L, 0.6)
    save(cv, "mother_press", "body")
    cv = canvas(512)   # the platen and the screw above it: it comes down as it gathers
    for y in range(4, 60, 5):
        line(cv, [(74, y), (86, y + 2.5)], 1.0, IRON_D)
    solid(cv, [(74, 4), (86, 4), (86, 60), (74, 60)], IRON_L * 0.7, IRON_D, C("ffffff"), smooth=False, line=0.4)
    solid(cv, [(30, 60), (130, 60), (124, 96), (36, 96)], "4a4248", smooth=False)
    solid(cv, [(26, 96), (134, 96), (134, 104), (26, 104)], IRON_L, IRON_D, C("ffffff"), smooth=False, line=0.5, spec=0.9)
    glow(cv, (80, 76), 8, "ff6020")
    save(cv, "mother_press", "platen")


def erasing_gardener():   # hunched under a wide straw hat, a long robe of pressed flowers, eraser-shears
    cv = canvas()
    robe = solid(cv, [(40, 152), (124, 152), (118, 120), (110, 86), (92, 66), (70, 70), (56, 90), (46, 120)], "3a5a34", rough=0.8)
    r = np.random.default_rng(11)
    for _ in range(26):   # flowers pressed into the cloth
        x, y = r.uniform(48, 118), r.uniform(92, 148)
        for k in range(5):
            a = k * math.tau / 5
            cv.put(cv.circle((x + math.cos(a) * 1.6, y + math.sin(a) * 1.6), 1.2) * robe, C("f0a0c0"), 0.85)
        cv.put(cv.circle((x, y), 0.7) * robe, GOLD, 1.0)
    cv.contour(robe, 0.8)
    face = solid(cv, [(76, 64), (96, 62), (100, 74), (90, 82), (78, 78)], BONE, BONE_D, BONE_L)
    cv.put(cv.blur(cv.circle((92, 70), 2.4), 0.3), C("050308"), 0.95)
    hat = solid(cv, [(22, 60), (62, 50), (84, 34), (104, 48), (144, 58), (100, 64), (60, 66)], "c8a050", "3a2808", "fff0b0", rough=0.9)
    for k in range(9):
        line(cv, [(40 + k * 10, 58), (84, 36)], 0.4, C("6a4a18"), 0.6)
    line(cv, [(60, 56), (106, 54)], 1.6, C("8a1a3a"))
    save(cv, "erasing_gardener", "body")
    cv = canvas(256)   # shears with a pink eraser block bound to one blade
    for a in (-0.18, 0.18):
        tip = (80 + math.cos(a) * 66, 80 + math.sin(a) * 66)
        solid(cv, [(80, 78), (tip[0], tip[1] - 2), (tip[0], tip[1] + 2), (80, 82)], IRON_L, IRON_D, C("ffffff"), smooth=False, line=0.4, spec=0.9)
    disc(cv, (80, 80), 4, GOLD, line=0.4)
    solid(cv, [(112, 68), (130, 68), (130, 80), (112, 80)], "f08aa8", smooth=False, line=0.5)
    save(cv, "erasing_gardener", "shears")


def twin_wardens():   # two slim armoured wardens, one stood on the other's head upside down, a chain between
    cv = canvas()
    def warden(flip):
        def P(x, y):
            return (x, 160 - y) if flip else (x, y)
        body = solid(cv, [P(68, 150), P(92, 150), P(96, 112), P(90, 92), P(70, 92), P(64, 112)], "8890b0", "1a1e30", "eef2ff", rough=0.5, spec=0.7)
        helm = solid(cv, [P(70, 92), P(90, 92), P(92, 80), P(84, 70), P(76, 70), P(68, 80)], "a8b0cc", "202434", "ffffff", spec=0.8)
        line(cv, [P(72, 84), P(88, 84)], 1.2, C("0a0c14"))
        line(cv, [P(96, 130), P(110, 96)], 1.6, IRON_L)   # a spear held up
        solid(cv, [P(106, 98), P(114, 94), P(112, 84)], "eef2ff", smooth=False, line=0.4)
        return body
    warden(False)
    warden(True)
    for y in range(76, 86, 2):   # the chain that binds them, head to head
        cv.put(cv.circle((80, y), 1.4) - cv.circle((80, y), 0.7), IRON_L, 0.9)
    glow(cv, (80, 80), 5, "60b0ff")
    save(cv, "twin_wardens", "body")


def seamstress_of_spines():   # a high pincushion body on needle legs, spools for eyes, red thread trailing
    cv = canvas()
    for k, x in enumerate((24, 44, 116, 136)):   # needle legs
        knee = (x + (-10 if x < 80 else 10), 64)
        line(cv, [(80 + (x - 80) * 0.3, 70), knee, (x, 152)], 2.2, IRON_D, smooth=False)
        line(cv, [(80 + (x - 80) * 0.3, 70), knee, (x, 152)], 1.2, IRON_L, smooth=False)
        cv.put(cv.circle(knee, 2.2) - cv.circle(knee, 1.0), IRON_L, 1.0)   # the needle's eye at the knee
    body = solid(cv, [(48, 72), (112, 72), (116, 50), (100, 28), (60, 28), (44, 50)], "8a1a24", rough=0.8)
    r = np.random.default_rng(5)
    for _ in range(18):   # pins stuck in the cushion
        x, y = r.uniform(54, 106), r.uniform(32, 66)
        a = r.uniform(-2.6, -0.5)
        line(cv, [(x, y), (x + math.cos(a) * 9, y + math.sin(a) * 9)], 0.5, IRON_L)
        disc(cv, (x + math.cos(a) * 9, y + math.sin(a) * 9), 1.3, ["e8c040", "f0f0f0", "4080e0"][int(r.integers(0, 3))], line=0)
    for k in range(5):   # stitched seams
        y = 40 + k * 6
        for x in np.arange(52, 108, 5):
            line(cv, [(x, y), (x + 3, y + 1.6)], 0.5, GOLD, 0.9)
    for x in (68, 92):   # two spools for eyes
        solid(cv, [(x - 6, 66), (x + 6, 66), (x + 6, 78), (x - 6, 78)], "e8d8b0", smooth=False, line=0.5)
        solid(cv, [(x - 4, 68), (x + 4, 68), (x + 4, 76), (x - 4, 76)], "c81a24", smooth=False, line=0)
    line(cv, [(92, 78), (100, 96), (94, 120), (104, 146)], 0.7, C("d01a24"))
    save(cv, "seamstress_of_spines", "body")


def burner_of_names():   # a tall candle burning down, its wax a melted crown, the flame its head
    cv = canvas()
    wax = solid(cv, [(56, 152), (104, 152), (102, 72), (96, 64), (90, 70), (84, 60), (76, 70), (68, 62), (62, 72), (58, 80)], "e8d2a8", "4a3010", "fffaf0", rough=0.5, spec=0.5)
    for x, y0, l in ((60, 80, 30), (72, 70, 46), (92, 72, 20), (100, 76, 52)):   # runs of molten wax
        solid(cv, [(x - 3, y0), (x + 3, y0), (x + 3.4, y0 + l), (x, y0 + l + 4), (x - 3.4, y0 + l)], "f4e0b8", "4a3010", "ffffff", line=0.3)
    for i, y in enumerate(range(92, 148, 11)):   # names written down it, scorched
        for x in np.arange(64, 96, 4):
            line(cv, [(x, y), (x + 1.5, y - 2), (x + 3, y + 0.5)], 0.5, C("3a1a08"), 0.7)
    cv.contour(wax, 0.8)
    line(cv, [(80, 66), (80, 52)], 1.2, C("1a0a04"))   # the wick
    save(cv, "burner_of_names", "body")
    cv = canvas(512)   # the flame (it flickers and grows when it gathers)
    flame = cv.poly([(80, 96), (96, 80), (98, 58), (88, 40), (82, 18), (76, 36), (64, 54), (62, 78)])
    cv.add(cv.blur(flame, 6), C("ff6010"), 0.9)
    cv.put(flame, C("ff8a20"), 0.95)
    cv.put(cv.poly([(80, 92), (90, 78), (90, 62), (82, 44), (72, 62), (70, 80)]), C("ffd060"), 0.95)
    cv.put(cv.poly([(80, 88), (85, 78), (84, 66), (80, 58), (75, 68), (75, 80)]), C("fff8d0"), 0.95)
    save(cv, "burner_of_names", "flame")


def prism_scribe():   # a floating triangular prism, light trapped inside, three thin legs of glass
    cv = canvas()
    tri = cv.poly([(80, 18), (130, 112), (30, 112)], smooth=False)
    cv.volume(tri, C("8ad8e0"), C("0a2a34"), C("ffffff"), rough=0.2, spec=1.0, shine=12, grain=cv.g, curve=0.8)
    for k, c in enumerate(("ff5050", "50ff70", "5080ff")):   # the colours it breaks the light into
        a = -0.3 + k * 0.3
        cv.add(cv.stroke([(80, 70), (80 + math.cos(math.pi / 2 + a) * 30, 70 + math.sin(math.pi / 2 + a) * 30)], 2.0) * tri, C(c), 0.6)
    line(cv, [(80, 18), (80, 112)], 0.6, C("ffffff"), 0.5)
    line(cv, [(55, 65), (105, 65)], 0.5, C("ffffff"), 0.4)
    cv.contour(tri, 0.9)
    for x in (44, 80, 116):   # shards trailing under it
        solid(cv, [(x - 4, 116), (x + 4, 116), (x, 140)], "a0e8f0", "0a2a34", "ffffff", smooth=False, line=0.4, spec=0.9)
    glow(cv, (80, 76), 8, "f080ff")
    save(cv, "prism_scribe", "body")


def the_asterisk():   # the footnote's mark grown huge: six arms of a star, a ring of tiny script, a hub
    cv = canvas()
    for k in range(6):
        a = k * math.tau / 6 - math.pi / 2
        tip = (80 + math.cos(a) * 66, 80 + math.sin(a) * 66)
        side = (math.cos(a + 1.57) * 9, math.sin(a + 1.57) * 9)
        root = (80 + math.cos(a) * 14, 80 + math.sin(a) * 14)
        arm = solid(cv, [(root[0] + side[0], root[1] + side[1]), (tip[0] + side[0] * 0.4, tip[1] + side[1] * 0.4), (tip[0], tip[1]), (tip[0] - side[0] * 0.4, tip[1] - side[1] * 0.4), (root[0] - side[0], root[1] - side[1])], "c8b070", "2a2008", "fff4c0")
        for j in range(4):   # a footnote written along each arm
            p = (80 + math.cos(a) * (24 + j * 9), 80 + math.sin(a) * (24 + j * 9))
            cv.put(cv.stroke([p, (p[0] + side[0] * 0.3, p[1] + side[1] * 0.3)], 0.5) * arm, C("2a2008"), 0.8)
    disc(cv, (80, 80), 16, "3a2a10")
    glow(cv, (80, 80), 7, "50ff90")
    save(cv, "the_asterisk", "body")


def keymaster():   # a broad jailer in red lacquer armour, a key-ring for a head, a padlock for a shield
    cv = canvas()
    for x in (62, 98):
        solid(cv, [(x - 8, 152), (x + 8, 152), (x + 7, 110), (x - 7, 110)], "4a1414", smooth=False)
    torso = solid(cv, [(36, 112), (124, 112), (130, 70), (116, 48), (44, 48), (30, 70)], "9a2420", "200404", "ffb090", rough=0.6, spec=0.6)
    for y in (66, 84, 100):
        line(cv, [(38, y), (122, y)], 1.0, GOLD, 0.9)
    r = np.random.default_rng(9)
    for i in range(9):   # keys hanging from its belt
        x = 42 + i * 9.5
        l = r.uniform(10, 18)
        line(cv, [(x, 112), (x, 112 + l)], 0.9, GOLD)
        cv.put(cv.circle((x, 112), 2.0) - cv.circle((x, 112), 1.0), GOLD, 1.0)
        line(cv, [(x, 112 + l), (x + 3, 112 + l)], 0.9, GOLD)
    cv.contour(torso, 0.8)
    ring = np.clip(cv.circle((80, 30), 20) - cv.circle((80, 30), 13), 0, 1)   # the head: a great key-ring
    solid(cv, ring, GOLD, GOLD_D, GOLD_L, spec=0.9)
    save(cv, "keymaster", "body")
    cv = canvas(256)   # the padlock it carries before it
    shackle = np.clip(cv.circle((80, 64), 20) - cv.circle((80, 64), 13), 0, 1) * (1 - cv.poly([(50, 66), (110, 66), (110, 100), (50, 100)], smooth=False))
    solid(cv, shackle, IRON_L, IRON_D, C("ffffff"), spec=0.9)
    solid(cv, [(54, 66), (106, 66), (106, 110), (54, 110)], GOLD, GOLD_D, GOLD_L, smooth=False, spec=0.8)
    cv.put(cv.circle((80, 84), 4) + cv.poly([(78, 84), (82, 84), (83, 98), (77, 98)], smooth=False), C("100804"), 1.0)
    save(cv, "keymaster", "lock")


def storm_copyist():   # a kite of stitched pages, a scribe's hood at its top, long paper tails
    cv = canvas()
    for k, x in enumerate((60, 80, 100)):   # tails of torn pages
        pts = [(x, 110)] + [(x + math.sin(j * 0.9 + k) * 8, 110 + j * 7) for j in range(1, 7)]
        line(cv, pts, 1.4, PAGE_D)
        for j in range(1, 7, 2):
            p = pts[j]
            solid(cv, [(p[0] - 4, p[1] - 3), (p[0] + 4, p[1] - 3), (p[0] + 4, p[1] + 3), (p[0] - 4, p[1] + 3)], PAGE, PAGE_D, PAGE_L, smooth=False, line=0.3)
    kite = solid(cv, [(80, 14), (128, 62), (80, 114), (32, 62)], PAGE, PAGE_D, PAGE_L, smooth=False, rough=0.5, curve=0.8)
    for y in range(26, 106, 7):   # lines of copied text
        half = 48 - abs(y - 62) * 0.95
        line(cv, [(80 - half + 4, y), (80 + half - 4, y)], 0.45, C("303040"), 0.7)
    line(cv, [(80, 14), (80, 114)], 0.9, C("5a4a30"))
    line(cv, [(32, 62), (128, 62)], 0.9, C("5a4a30"))
    cv.contour(kite, 0.8)
    solid(cv, [(70, 40), (90, 40), (92, 26), (80, 14), (68, 26)], "3a4a6a", "0a0e18", "c0d0ff")   # the hood
    save(cv, "storm_copyist", "body")


def leviathan_of_drafts():   # a sea serpent rising: a long arched neck of scaled drafts, a fin, coils below
    cv = canvas()
    for x0, x1 in ((14, 60), (100, 146)):   # coils breaking the surface
        solid(cv, [(x0, 152), (x0 + 4, 132), ((x0 + x1) / 2, 120), (x1 - 4, 132), (x1, 152), ((x0 + x1) / 2, 142)], "26406a", "06101e", "a0c8ff")
    neck_pts = [(60, 152), (56, 110), (66, 70), (88, 44), (114, 40), (126, 56), (116, 62), (100, 58), (84, 80), (80, 112), (88, 152)]
    neck = solid(cv, neck_pts, "26406a", "06101e", "a0c8ff", rough=0.6, spec=0.5)
    r = np.random.default_rng(2)
    for _ in range(40):   # scales written over and over like drafts
        x, y = r.uniform(56, 120), r.uniform(44, 150)
        cv.put(cv.stroke([(x, y), (x + 3, y + 1.5)], 0.45) * neck, C("c0d8ff"), 0.5)
    for k in range(6):   # the fin along its back
        x, y = 58 + k * 7, 120 - k * 14
        solid(cv, [(x, y), (x - 10, y - 6), (x - 2, y - 12)], "e8e8a0", "3a3a10", "ffffff", smooth=False, line=0.3)
    disc(cv, (110, 50), 3, "0a0a10", line=0)
    glow(cv, (110, 50), 3, "f8f880", 0.6)
    save(cv, "leviathan_of_drafts", "body")


def hour_binder():   # a tall clock case on bowed legs, a face for a chest, a pendulum that swings below
    cv = canvas()
    for x in (60, 100):
        line(cv, [(x, 120), (x + (-6 if x < 80 else 6), 152)], 3.0, C("2a1a08"))
    case = solid(cv, [(54, 124), (106, 124), (108, 34), (96, 16), (64, 16), (52, 34)], "8a6a30", "1e1406", "ffe0a0", rough=0.7)
    window = cv.poly([(64, 82), (96, 82), (96, 118), (64, 118)], smooth=False)
    cv.put(window, C("0a0806"), 0.95)
    face = disc(cv, (80, 52), 18, "f8ecc8", dark="5a4a2a", hi="ffffff", line=0.6)
    for i in range(12):
        a = i * math.tau / 12
        line(cv, [(80 + math.cos(a) * 14, 52 + math.sin(a) * 14), (80 + math.cos(a) * 16.5, 52 + math.sin(a) * 16.5)], 0.6, C("2a1a08"))
    line(cv, [(64, 82), (96, 82)], 1.0, GOLD)
    disc(cv, (80, 22), 4, GOLD, line=0.4)
    save(cv, "hour_binder", "body")
    cv = canvas(256)   # the pendulum (swings from 80,40)
    line(cv, [(80, 40), (80, 100)], 0.9, GOLD)
    disc(cv, (80, 106), 9, GOLD, dark=GOLD_D, hi=GOLD_L, spec=0.9)
    save(cv, "hour_binder", "pendulum")
    cv = canvas(256)   # its two hands, together (they turn about 80,80)
    solid(cv, [(79, 82), (81, 82), (81.5, 62), (80, 56), (78.5, 62)], "1a0a04", smooth=False, line=0)
    solid(cv, [(79, 82), (81, 82), (81, 70), (80, 66), (79, 70)], "1a0a04", smooth=False, line=0)
    disc(cv, (80, 80), 1.6, GOLD, line=0)
    save(cv, "hour_binder", "hands")


def torn_margin():   # half a figure, torn down its middle: ragged paper edges, the right side gone
    cv = canvas()
    shape = ragged([(80, 152), (40, 152), (44, 110), (36, 80), (46, 52), (60, 30), (78, 22)], 4, 2.4, 6) + [(82, 40), (76, 60), (84, 80), (78, 100), (86, 124), (80, 152)]
    body = solid(cv, shape, PAGE, PAGE_D, PAGE_L, smooth=False, rough=0.6, curve=0.9)
    for y in range(40, 150, 8):   # lines of writing that stop at the tear
        line(cv, [(48, y), (76, y + 1)], 0.45, C("303040"), 0.7)
    line(cv, [(82, 40), (76, 60), (84, 80), (78, 100), (86, 124), (80, 152)], 1.4, C("ffffff"), 0.9, smooth=False)
    cv.put(cv.blur(cv.circle((60, 44), 4), 0.4), C("050308"), 0.95)
    r = np.random.default_rng(4)
    for _ in range(9):   # scraps of the lost half, floating off
        x, y = r.uniform(92, 140), r.uniform(30, 140)
        s = r.uniform(3, 6)
        solid(cv, ragged([(x - s, y - s), (x + s, y - s * 0.6), (x + s * 0.7, y + s), (x - s * 0.8, y + s * 0.6)], int(x), 0.8, 3), PAGE, PAGE_D, PAGE_L, smooth=False, line=0.3)
    save(cv, "torn_margin", "body")


def writers_hand():   # the hand that wrote the world, gripping its quill, a cuff of dark velvet
    cv = canvas()
    solid(cv, [(30, 152), (126, 152), (120, 124), (36, 124)], "2a2236", "050308", "9080b0", smooth=False)
    line(cv, [(36, 127), (120, 127)], 1.0, GOLD)
    palm = solid(cv, [(40, 126), (118, 126), (124, 96), (112, 72), (60, 70), (36, 92)], "d8bc98", "3a2614", "fff4e0", rough=0.55, curve=1.6)
    for k in range(4):   # fingers curled round the quill
        x = 60 + k * 14
        solid(cv, [(x - 6, 74), (x + 6, 74), (x + 7, 56), (x + 2, 48), (x - 5, 52)], "d8bc98", "3a2614", "fff4e0", line=0.6)
        cv.put(cv.blur(cv.circle((x + 1, 50), 3), 0.4), C("0a0810"), 0.7)   # ink to the first joint
    solid(cv, [(36, 96), (52, 84), (62, 70), (54, 66), (40, 80)], "d8bc98", "3a2614", "fff4e0", line=0.6)   # thumb
    line(cv, [(70, 62), (128, 2)], 1.8, C("1a0a04"))   # the quill
    solid(cv, [(110, 22), (136, 0), (148, 4), (124, 26)], "f0ead8", "4a4234", "ffffff", line=0.5)
    cv.put(cv.blur(cv.stroke([(50, 110), (100, 100)], 3), 1.5) * palm, C("0a0810"), 0.5)
    save(cv, "writers_hand", "body")


def the_concordant():   # a great balance: a beam on a column, two hanging pans, each holding a word
    cv = canvas()
    solid(cv, [(72, 152), (88, 152), (84, 40), (76, 40)], "8a7038", "1e1606", "ffe8a0", smooth=False)
    solid(cv, [(56, 152), (104, 152), (98, 142), (62, 142)], "6a5428", smooth=False)
    disc(cv, (80, 34), 10, "8a7038", dark="1e1606", hi="ffe8a0")
    glow(cv, (80, 34), 5, "ff3030")
    save(cv, "the_concordant", "body")
    cv = canvas(512)   # the beam and its pans (it tilts about 80,80)
    solid(cv, [(10, 78), (150, 78), (150, 84), (10, 84)], GOLD, GOLD_D, GOLD_L, smooth=False, spec=0.8)
    for x in (16, 144):
        for s in (-1, 1):
            line(cv, [(x, 82), (x + s * 12, 118)], 0.5, GOLD)
        solid(cv, [(x - 16, 118), (x + 16, 118), (x + 10, 126), (x - 10, 126)], GOLD, GOLD_D, GOLD_L, smooth=False, spec=0.8)
        solid(cv, [(x - 8, 106), (x + 8, 106), (x + 8, 118), (x - 8, 118)], PAGE, PAGE_D, PAGE_L, smooth=False, line=0.4)
    save(cv, "the_concordant", "beam")


def the_blot():   # a wide mound of spilt ink, many small green eyes, tendrils reaching off it
    cv = canvas()
    pts = [(80 + math.cos(math.pi + k * math.pi / 18) * 66, 152 + math.sin(math.pi + k * math.pi / 18) * (54 + 8 * math.sin(k * 1.3))) for k in range(19)]
    for x, h in ((22, 34), (40, 52), (124, 46), (140, 30)):   # tendrils
        solid(cv, [(x - 5, 152), (x + 5, 152), (x + 3, 152 - h), (x, 152 - h - 6), (x - 3, 152 - h)], "141420", "000000", "a0a0ff", line=0.4, spec=1.0)
    m = cv.poly(pts + [(146, 152), (14, 152)])
    cv.volume(m, C("1a1a28"), C("000000"), C("ffffff"), rough=0.1, spec=1.0, shine=36, grain=cv.g, curve=1.1)
    cv.contour(m, 0.8)
    r = np.random.default_rng(6)
    for _ in range(11):
        x, y = r.uniform(40, 120), r.uniform(110, 146)
        glow(cv, (x, y), r.uniform(1.6, 3.0), "80ff80", 0.6)
    save(cv, "the_blot", "body")


def master_of_the_reed():   # a slender old master, a high topknot, long sleeves, a reed pen taller than him
    cv = canvas()
    robe = solid(cv, [(62, 152), (98, 152), (94, 110), (92, 70), (84, 50), (74, 50), (66, 70), (64, 110)], "1a4a44", "040e0c", "a0f0e0", rough=0.7)
    line(cv, [(80, 54), (80, 150)], 0.6, GOLD, 0.8)
    for side in (-1, 1):   # sleeves hanging long
        solid(cv, [(80 + side * 10, 64), (80 + side * 26, 98), (80 + side * 22, 128), (80 + side * 12, 100)], "1a4a44", "040e0c", "a0f0e0", line=0.6)
    head = disc(cv, (80, 42), 9, BONE, dark=BONE_D, hi=BONE_L)
    solid(cv, [(76, 34), (84, 34), (82, 20), (78, 20)], "101010", smooth=False, line=0.4)
    line(cv, [(72, 52), (68, 66), (72, 74)], 0.7, C("f0f0f0"), 0.9)   # a long white beard
    line(cv, [(88, 52), (92, 66), (88, 74)], 0.7, C("f0f0f0"), 0.9)
    save(cv, "master_of_the_reed", "body")
    cv = canvas(512)   # the reed, held at 80,80 and pointing up
    line(cv, [(80, 150), (80, 6)], 2.4, C("2a1a08"))
    line(cv, [(80, 150), (80, 6)], 1.4, C("b8a060"))
    for y in range(20, 150, 22):
        line(cv, [(77, y), (83, y)], 0.8, C("5a4a20"))
    solid(cv, [(78, 6), (82, 6), (80, -6)], "0a0806", smooth=False, line=0)
    save(cv, "master_of_the_reed", "reed")


def the_narrator():   # a puppeteer's wide cloak, a crossbar above with strings, a mask on a stick
    cv = canvas()
    cloak = solid(cv, [(26, 152), (134, 152), (110, 90), (92, 56), (68, 56), (50, 90)], "7a1a20", "1a0406", "ffb0a0", rough=0.6)
    for x in np.arange(34, 128, 10):
        line(cv, [(80 + (x - 80) * 0.4, 70), (x, 150)], 0.7, C("3a0a0e"), 0.7)
    line(cv, [(30, 146), (130, 146)], 1.6, GOLD)
    solid(cv, [(70, 58), (90, 58), (92, 40), (80, 32), (68, 40)], "2a0a0e", "000000", "ff8080")
    glow(cv, (84, 46), 3, "ffd070", 0.7)
    save(cv, "the_narrator", "body")
    cv = canvas(512)   # the crossbar and its strings (it sways about 80,80), a tiny puppet dangling
    solid(cv, [(30, 76), (130, 76), (130, 82), (30, 82)], "4a2a14", smooth=False)
    for x in (36, 60, 100, 124):
        line(cv, [(x, 82), (x, 150)], 0.3, C("e0d0b0"), 0.8)
    solid(cv, [(56, 120), (64, 120), (66, 140), (54, 140)], PAGE, PAGE_D, PAGE_L, smooth=False, line=0.4)
    disc(cv, (60, 116), 4, BONE, line=0.4)
    solid(cv, [(96, 126), (104, 126), (106, 146), (94, 146)], "2a3a6a", smooth=False, line=0.4)
    disc(cv, (100, 122), 4, BONE, line=0.4)
    save(cv, "the_narrator", "bar")


def the_writer():   # the Writer: a tall gaunt figure in pencil, head bowed over the page, only lines
    cv = canvas()
    gray = C("4a4844")
    for k in range(3):   # pencil lines, gone over again and again
        j = k * 0.8
        line(cv, [(56 + j, 152), (60, 120), (66, 80), (72, 54), (84, 50), (96, 62), (100, 100), (106, 152)], 0.5, gray, 0.8)
        line(cv, [(70 + j, 54), (66, 38), (76, 26), (90, 30), (92, 46), (84, 52)], 0.5, gray, 0.8)
        line(cv, [(94, 70 + j), (118, 92), (126, 110)], 0.5, gray, 0.8)
    cv.put(cv.blur(cv.poly([(58, 152), (104, 152), (98, 64), (72, 56)]), 1.2), C("d8d4cc"), 0.35)
    for y in np.arange(60, 150, 3.2):   # hatching for shade on its far side
        line(cv, [(92, y), (100, y + 4)], 0.3, gray, 0.5)
    line(cv, [(126, 110), (138, 96)], 1.0, C("2a2a2a"))
    glow(cv, (84, 40), 2.6, "ffffff", 0.7)
    save(cv, "the_writer", "body")


ALL = [keeper_of_the_index, mother_press, erasing_gardener, twin_wardens, seamstress_of_spines, burner_of_names,
       prism_scribe, the_asterisk, keymaster, storm_copyist, leviathan_of_drafts, hour_binder, torn_margin,
       writers_hand, the_concordant, the_blot, master_of_the_reed, the_narrator, the_writer]

if __name__ == "__main__":
    only = sys.argv[1:]
    for fn in ALL:
        if not only or fn.__name__ in only:
            fn()
    print("painted", len(ALL) if not only else len(only))
