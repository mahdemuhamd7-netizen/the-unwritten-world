"""Painted parts for the bosses of regions 21-32 (Dec 22, the owner: the bosses look alike, make each a
different being; drawing and movement matter most). Each boss is a handful of separate pieces that
BossRig.gd joins and moves, so no two share a skeleton. Units are game pixels, 1 to 1.
Writes Assets/Art/GrandBosses/<region>_<part>.png and Scripts/Bosses/BossParts.gd (where each piece
turns: its pivot inside the trimmed picture). Run: python3 tools/make_grand_bosses.py [region ...]
"""
import math, os, re, sys
from multiprocessing import Pool
import numpy as np
import cv2
sys.path.insert(0, os.path.dirname(__file__))
from make_items_v3 import Canvas, C, INK, LIGHT, noise, ragged
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "Assets", "Art", "GrandBosses")
GD = os.path.join(HERE, "..", "Scripts", "Bosses", "BossParts.gd")
GOLD, RED, PAPER = C("c9983f"), C("a3262b"), C("dccfae")
SHADOW = C("0b0913")


class Part(Canvas):
    def __init__(self, w, h, seed):
        super().__init__(max(w, h), max(w, h), 2)
        self.w, self.h, self.seed = w, h, seed
        self.r = np.random.default_rng(seed)
        self.g = noise(self.N, seed, ((90, .3), (34, .3), (12, .25), (4, .15)))
        self.relief = noise(self.N, seed + 1, ((120, .6), (46, .3), (16, .1)))   # softer than the grain: worn, not lumpy

    def solid(self, pts, base, smooth=False, spec=.35, rough=.7, line=4.5, rim=None, round_=1.0, brush=26, bump=5.0, m=None):
        """A painted solid: a rounded, slightly rough body lit from the upper left, brush marks along
        its form, shadow pooling underneath, a cool light from behind on its right, an ink contour."""
        if m is None:
            m = self.poly(pts, smooth)
        mb = (m > .5).astype(np.uint8)
        d = cv2.distanceTransform(mb, cv2.DIST_L2, 5)
        dm = max(float(d.max()), 2.0)
        h = np.zeros_like(m)
        for s, k in ((.7, .55), (.28, .3), (.08, .15)):
            h += cv2.GaussianBlur(m, (0, 0), max(1.0, dm * s)) * k
        h = h * dm * 1.7 * round_ + self.relief * bump * 1.5 * self.f
        gy, gx = np.gradient(h)
        n = np.sqrt(gx * gx + gy * gy + 1)
        lam = np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) / n, 0, 1)
        ys = np.where(mb.any(1))[0]
        k = np.clip((np.arange(self.N) - ys[0]) / max(ys[-1] - ys[0], 1), 0, 1)[:, None]
        lam = np.clip(lam * (1.18 - .55 * k ** 1.6) + (self.g - .5) * rough * .42, 0, 1)
        lam = lam * .75 + np.floor(lam * 5) / 5 * .25      # painters lay tones side by side
        base = np.asarray(base, np.float32)
        dark = base * .16 + SHADOW * .8
        warm = np.clip(base * 1.12 + .05, 0, 1)
        t = lam[..., None]
        col = np.where(t < .5, dark + (base * .72 - dark) * (t * 2), base * .72 + (warm - base * .72) * (t * 2 - 1))
        H = LIGHT + np.array([0, 0, 1.]); H /= np.linalg.norm(H)
        sp = np.clip((-gx * H[0] - gy * H[1] + H[2]) / n, 0, 1) ** 26 * spec
        col = col + sp[..., None] * np.clip(base * .4 + .6, 0, 1)
        self.put(m, np.clip(col, 0, 1))
        xs = np.where(mb.any(0))[0]
        x0, x1, y0, y1 = xs[0] / self.f, xs[-1] / self.f, ys[0] / self.f, ys[-1] / self.f
        for _ in range(brush):                              # brush marks
            x, y = self.r.uniform(x0, x1), self.r.uniform(y0, y1)
            L = self.r.uniform(.08, .3) * (y1 - y0)
            s = self.stroke([(x, y), (x + self.r.uniform(-6, 6), y + L * .5), (x + self.r.uniform(-10, 10), y + L)], self.r.uniform(1.5, 5), 1)
            self.put(self.blur(s, .7) * m, dark if self.r.random() < .6 else warm, self.r.uniform(.1, .3))
        q = int(3.4 * self.f)
        edge = np.clip(m - np.roll(m, (-q // 3, -q), (0, 1)), 0, 1)
        self.put(self.blur(edge, .7) * m, C("6f86b8") if rim is None else rim, .55)
        lit = np.clip(m - np.roll(m, (q // 2, q // 2), (0, 1)), 0, 1)
        self.put(self.blur(lit, .8) * m, np.clip(warm + .22, 0, 1), .5)
        if line:
            self.contour(m, line)
        return m

    def add(self, m, col, k=1.0):   # on empty air a light keeps its own colour, or its halo turns black
        self.rgb = np.where(self.a[..., None] < .02, np.asarray(col, np.float32), self.rgb)
        super().add(m, col, k)

    def ln(self, pts, w, col, k=1.0, m=None, smooth=True, w1=None):
        s = self.stroke(pts, w, w1, smooth)
        self.put(s if m is None else s * m, col, k)

    def crack(self, x, y, L, ang, m, w=4, col=INK, glow=None):
        p = [(x, y)]
        for _ in range(5):
            ang += self.r.uniform(-.7, .7)
            p.append((p[-1][0] + math.cos(ang) * L / 5, p[-1][1] + math.sin(ang) * L / 5))
        if glow is not None:
            self.add(self.blur(self.stroke(p, w * 2.5, 1, False), 5) * m, glow, .8)
        self.ln(p, w, col, .95, m, False, 1)
        if glow is not None:
            self.ln(p, w * .45, np.clip(glow + .3, 0, 1), 1, m, False, .6)

    def glow(self, x, y, r, col, core=True):
        self.add(self.blur(self.circle((x, y), r * 1.2), r * .8), col, .8)
        if core:
            self.put(self.circle((x, y), r), col)
            self.put(self.blur(self.circle((x - r * .15, y - r * .15), r * .45), r * .12), np.clip(col + .55, 0, 1))

    def writing(self, x0, y0, x1, rows, gap, m, col=INK, k=.6):
        for i in range(rows):
            x, y = x0, y0 + i * gap
            while x < x1 - self.r.uniform(0, 30):
                w = self.r.uniform(8, 26)
                self.ln([(x, y), (x + w * .3, y - self.r.uniform(1, 8)), (x + w * .6, y + 3), (x + w, y)], 2.4, col, k, m)
                x += w + self.r.uniform(4, 9)


def band(pts, w0, w1=None):
    """A strip around a path, as an outline."""
    w1 = w0 if w1 is None else w1
    a, b = [], []
    for i, p in enumerate(pts):
        q0, q1 = np.array(pts[max(i - 1, 0)], float), np.array(pts[min(i + 1, len(pts) - 1)], float)
        d = q1 - q0; n = np.array([-d[1], d[0]]) / (np.linalg.norm(d) + 1e-6)
        w = w0 + (w1 - w0) * i / (len(pts) - 1)
        a.append(tuple(np.array(p) + n * w / 2)); b.append(tuple(np.array(p) - n * w / 2))
    return a + b[::-1]


PARTS = []   # (region, name, w, h, pivot, painter)
def part(region, name, w, h, px, py):
    def deco(f):
        PARTS.append((region, name, w, h, (px, py), f)); return f
    return deco


# 21 ---- The Quarry Lord: a walking cliff of worn eraser that goes on its knuckles, no neck, no eyes
ROSE, BLUE = C("b3707c"), C("4a5f94")
@part("quarry", "torso", 620, 420, 300, 250)
def f(c):
    m = c.solid(ragged([(70, 300), (50, 210), (110, 120), (210, 50), (330, 30), (440, 70), (530, 150), (570, 240), (540, 320), (430, 350), (300, 330), (180, 370)], 3, 7, 5), ROSE, bump=22, brush=60)
    for y, k in ((130, .5), (190, .55), (262, .5), (308, .4)):        # strata of the cliff
        c.ln([(40, y + 50), (160, y + 14), (300, y), (440, y + 16), (590, y + 60)], 7, SHADOW, k, m)
    s = c.poly([(48, 245), (170, 200), (300, 188), (440, 202), (575, 262), (560, 300), (430, 252), (300, 236), (170, 250), (60, 300)]) * m
    c.put(s, BLUE, .75)
    c.put(c.blur(c.poly(ragged([(200, 195), (270, 188), (260, 240), (210, 246)], 9, 8)), 2) * m, ROSE * .8, .8)   # the band rubbed away
    for i in range(16):                                    # rubble grown on its back
        x = 130 + i * 25; y = 118 - 72 * math.sin((x - 90) / 470 * math.pi) + 30
        q = c.r.uniform(16, 36)
        c.solid(ragged([(x - q, y + q * .6), (x - q * .7, y - q * .7), (x + q * .5, y - q), (x + q, y + q * .3)], i, 4, 2), ROSE * c.r.uniform(.5, .95), line=3.5, brush=3)
    for a in ((180, 270, 90, 1.2), (390, 110, 110, 1.9), (470, 230, 80, 1.3), (280, 90, 70, .6)):
        c.crack(*a, m, 6)
@part("quarry", "head", 230, 190, 70, 90)
def f(c):
    m = c.solid(ragged([(30, 60), (90, 24), (170, 36), (208, 80), (200, 134), (140, 164), (60, 150), (24, 110)], 5, 5, 4), ROSE * .92, bump=16)
    c.put(c.blur(c.poly([(100, 84), (208, 92), (206, 116), (104, 108)]), 2) * m, INK, .95)   # a slot instead of eyes
    for x in (132, 172):
        c.glow(x, 100, 6, C("5a86ff"))
    c.ln([(80, 74), (130, 68), (210, 88)], 12, ROSE * .5, .9, m)
    j = c.solid([(92, 128), (150, 136), (206, 122), (196, 168), (130, 176), (86, 156)], ROSE * .7, line=4, brush=6)
    for x in range(108, 196, 16):
        c.ln([(x, 130), (x + 4, 146)], 4, INK, .8, j)
@part("quarry", "arm", 260, 130, 40, 65)
def f(c):
    m = c.solid(ragged([(10, 20), (90, 8), (180, 28), (250, 40), (250, 92), (170, 104), (80, 122), (12, 108)], 8, 4, 4), ROSE * .85, bump=16)
    c.crack(70, 30, 90, .6, m, 5); c.crack(170, 40, 60, 1.5, m, 4)
    c.put(c.poly([(196, 0), (222, 0), (214, 130), (188, 130)], False) * m, BLUE, .7)
@part("quarry", "fist", 230, 210, 105, 40)
def f(c):
    m = c.solid(ragged([(30, 34), (110, 16), (190, 34), (212, 110), (204, 186), (30, 190), (14, 112)], 4, 5, 4), ROSE * .95, bump=18)
    for x in (62, 106, 152):
        c.ln([(x, 110), (x - 3, 150), (x + 2, 192)], 9, SHADOW, .85, m)
    c.put(c.blur(c.poly([(20, 166), (210, 164), (206, 192), (26, 194)]), 5) * m, C("3a3a44"), .7)    # dirtied by what it rubbed out
    c.crack(120, 30, 70, 1.4, m, 5)
@part("quarry", "leg", 170, 190, 85, 24)
def f(c):
    c.solid(ragged([(34, 12), (130, 10), (146, 90), (156, 176), (18, 178), (28, 90)], 6, 4, 4), ROSE * .6, bump=14)

# 22 ---- The Straight Marshal: a stilt-walker of rulers, taller than the arches, thin as a stroke
WOOD, STEEL = C("a57a3c"), C("7f8896")
def ruler(c, x0, y0, x1, y1, base, step=12):
    m = c.solid([(x0, y0), (x1, y0 + 3), (x1, y1 - 3), (x0, y1)], base, line=4, bump=7, brush=14)
    for i, x in enumerate(range(int(x0) + 8, int(x1) - 4, step)):
        c.ln([(x, y0), (x, y0 + (y1 - y0) * (.55 if i % 5 == 0 else .28))], 2.4, INK, .85, m, False)
    return m
@part("steppe", "thigh", 270, 60, 14, 30)
def f(c): ruler(c, 6, 14, 262, 46, WOOD)
@part("steppe", "shin", 290, 60, 14, 30)
def f(c):
    m = ruler(c, 6, 17, 230, 43, WOOD * .85)
    c.solid([(222, 12), (246, 16), (286, 30), (246, 44), (222, 48)], STEEL, line=4, spec=.8)
    c.put(c.circle((14, 30), 5), GOLD)
@part("steppe", "torso", 200, 300, 96, 270)
def f(c):
    m = c.solid([(60, 20), (146, 30), (132, 130), (112, 276), (82, 276), (62, 130)], WOOD * .7, bump=8)
    c.solid([(20, 50), (108, 8), (182, 60), (104, 96)], STEEL * .9, line=5, spec=.8)       # set-square pauldrons
    c.solid([(66, 92), (138, 92), (102, 220)], STEEL * .55, line=4, spec=.7)
    c.put(c.circle((102, 126), 13), GOLD); c.put(c.circle((102, 126), 6), INK)
    for i in range(8):
        c.ln([(70 + i * 2, 104 + i * 20), (86 + i * 1.5, 104 + i * 20)], 3, GOLD, .7, m)
@part("steppe", "head", 190, 170, 72, 140)
def f(c):
    c.solid([(52, 60), (108, 56), (114, 140), (60, 146)], STEEL * .7, line=4, spec=.6)
    m = c.solid([(18, 74), (76, 8), (178, 88), (110, 92), (106, 74), (60, 78)], STEEL, line=5, spec=.8)   # a set square for a helmet, its corner the beak
    c.ln([(54, 62), (80, 34), (118, 64), (54, 62)], 5, INK, .85, m, False)
    c.put(c.poly([(66, 94), (116, 90), (116, 100), (66, 104)], False), INK)
    c.add(c.blur(c.poly([(80, 95), (114, 92), (114, 98), (80, 101)], False), 2), C("ff4030"), 1)
@part("steppe", "lance", 560, 90, 120, 45)
def f(c):
    ruler(c, 10, 30, 470, 60, C("cdb27a"), 15)
    c.solid([(462, 12), (552, 45), (462, 78), (484, 45)], STEEL, line=5, spec=1)
    c.solid([(96, 18), (112, 18), (112, 72), (96, 72)], GOLD, line=4)
@part("steppe", "arm", 170, 50, 12, 25)
def f(c): ruler(c, 5, 12, 164, 38, WOOD * .75)

# 23 ---- The Iron Jaw: a crocodile of black steel, all mouth, belly on the ground
IRON = C("4b535e")
@part("stapler", "upper", 480, 170, 40, 120)
def f(c):
    m = c.solid([(14, 96), (50, 44), (140, 22), (300, 40), (420, 72), (470, 110), (460, 136), (300, 122), (120, 132), (24, 144)], IRON, spec=.9, bump=6)
    c.solid([(150, 36), (290, 52), (286, 72), (150, 58)], RED * .8, line=3, spec=.6)
    c.solid([(428, 104), (470, 112), (474, 150), (440, 142)], STEEL * 1.1, line=4, spec=1)     # the hammer that drives
    for x in range(140, 430, 30):
        c.solid([(x, 122), (x + 20, 122), (x + 8, 152)], C("c8ccd4"), line=2.5, spec=.9, brush=1)
    for x, y in ((60, 78), (110, 60), (330, 74), (400, 92)):
        c.put(c.circle((x, y), 6), INK); c.put(c.circle((x - 1, y - 1), 4), STEEL)
    c.solid([(76, 50), (104, 18), (138, 30), (128, 56)], IRON * .8, line=4)       # the brow, one live rivet under it
    c.glow(114, 50, 8, C("ff3a24"))
    c.crack(210, 90, 90, .1, m, 4)
@part("stapler", "lower", 480, 110, 40, 40)
def f(c):
    c.solid([(16, 24), (140, 40), (320, 34), (466, 22), (470, 48), (400, 74), (200, 96), (50, 88)], IRON * .75, spec=.7, bump=6)
    for x in range(120, 440, 27):
        c.solid([(x, 38), (x + 18, 38), (x + 11, 8)], C("c8ccd4"), line=2.5, spec=.9, brush=1)
    c.solid([(410, 28), (468, 22), (466, 38), (412, 42)], STEEL, line=3, spec=1)
@part("stapler", "plate", 170, 160, 85, 90)
def f(c):
    m = c.solid([(18, 132), (12, 74), (60, 26), (92, 4), (112, 30), (156, 76), (152, 134), (84, 146)], IRON * .9, spec=.8, bump=8)
    c.ln([(30, 104), (84, 90), (142, 104)], 6, INK, .8, m)
    c.put(c.circle((40, 116), 5), STEEL); c.put(c.circle((132, 116), 5), STEEL)
@part("stapler", "leg", 130, 120, 40, 24)
def f(c):
    c.solid([(20, 10), (70, 14), (84, 60), (120, 88), (124, 108), (50, 110), (40, 70)], IRON * .6, spec=.6)
    for x in (70, 90, 110):
        c.solid([(x, 96), (x + 14, 98), (x + 12, 116)], C("c8ccd4"), line=2.5, brush=1)

# 24 ---- The Grinder: a wheel; no legs, no face, a furnace of blades around a stub of burning lead
BRASS = C("9a6a30")
@part("sharpener", "drum", 380, 380, 190, 190)
def f(c):
    m = c.solid([(190 + 168 * math.cos(a), 190 + 168 * math.sin(a)) for a in np.linspace(0, math.tau, 60, endpoint=False)], BRASS, bump=10, spec=.7, brush=60)
    for i in range(12):
        a = i * math.tau / 12
        P = lambda r, o: (190 + r * math.cos(a + o), 190 + r * math.sin(a + o))
        c.solid([P(150, -.1), P(188, .02), P(178, .16), P(150, .14)], STEEL, line=3.5, spec=1, brush=2)
        c.ln([P(112, 0), P(152, .06)], 7, INK, .7, m)
        c.put(c.circle(P(132, .26), 6), INK); c.put(c.circle(P(132, .25), 4), GOLD)
    for q in range(5):
        c.crack(190 + 120 * math.cos(q * 1.3), 190 + 120 * math.sin(q * 1.3), 60, q * 2., m, 4)
    c.put(c.blur(c.circle((190, 190), 106), 3), INK)
@part("sharpener", "iris", 240, 240, 120, 120)
def f(c):
    for i in range(9):
        a = i * math.tau / 9
        P = lambda r, o: (120 + r * math.cos(a + o), 120 + r * math.sin(a + o))
        c.solid([P(110, -.3), P(110, .36), P(38, .95)], STEEL * (1.05 if i % 2 else .8), line=3.5, spec=1, brush=4)
@part("sharpener", "core", 130, 130, 65, 65)
def f(c):
    c.glow(65, 65, 30, C("ff6a1e"))
    c.solid([(65 + 24 * math.cos(a), 65 + 24 * math.sin(a)) for a in np.linspace(0, math.tau, 7)[:-1]], C("2a2228"), line=3)
    c.glow(65, 65, 9, C("ffb050"))
@part("sharpener", "fork", 200, 330, 60, 60)
def f(c):   # the yoke that drags behind and steers it
    m = c.solid([(36, 40), (70, 26), (96, 60), (150, 190), (190, 300), (150, 318), (100, 220), (40, 90)], IRON * 1.1, spec=.7)
    c.put(c.circle((64, 62), 20), GOLD); c.contour(c.circle((64, 62), 20), 3); c.put(c.circle((64, 62), 8), INK)
    c.crack(110, 120, 90, 1.2, m, 4)
@part("sharpener", "curl", 170, 110, 26, 60)
def f(c):
    p = [(26 + i * 9, 60 + 26 * math.sin(i * .75)) for i in range(14)]
    c.solid(band(p, 34, 8), C("c99a5e"), True, line=3.5, bump=3)
    c.ln(p, 3, RED, .8)

# 25 ---- The Thousand Folds: a paper crane with wings from wall to wall and legs of folded thread
def fold(c, pts, base, creases=()):
    m = c.solid(pts, base, spec=.1, bump=3, brush=14, line=4, round_=.35)
    for a, b, k in creases:       # one side of a crease lies in the light, the other in shade
        n = np.array([-(b[1] - a[1]), b[0] - a[0]], float); n /= np.linalg.norm(n) + 1e-6
        o = c.poly([a, b, tuple(np.array(b) + n * 400), tuple(np.array(a) + n * 400)], False)
        c.put(o * m, SHADOW, k)
        c.ln([a, b], 2.5, np.clip(np.asarray(base) + .3, 0, 1), .8, m, False)
    return m
FOLD = C("d6c7a2")
@part("folded", "wing", 520, 330, 40, 262)
def f(c):
    m = fold(c, [(14, 268), (60, 168), (190, 40), (330, 8), (290, 100), (508, 96), (352, 196), (420, 236), (190, 292)], FOLD, (((40, 262), (330, 8), .30), ((40, 262), (508, 96), .22), ((40, 262), (420, 236), .2)))
    c.writing(120, 150, 380, 5, 26, m, C("5a4632"), .4)
    c.ln([(30, 262), (190, 290), (418, 236)], 6, RED, .7, m)
@part("folded", "body", 330, 210, 150, 110)
def f(c):
    m = fold(c, [(10, 90), (120, 34), (240, 60), (322, 118), (190, 196), (80, 160)], FOLD * .92, (((10, 90), (322, 118), .4), ((120, 34), (190, 196), .15)))
    c.writing(90, 76, 230, 2, 22, m, C("5a4632"), .4)
@part("folded", "neck", 150, 64, 14, 32)
def f(c): fold(c, [(6, 14), (70, 4), (144, 22), (144, 42), (70, 58), (6, 52)], FOLD * .97, (((6, 32), (144, 32), .4),))
@part("folded", "head", 260, 130, 40, 64)
def f(c):
    fold(c, [(16, 60), (74, 18), (132, 34), (252, 78), (128, 88), (60, 100)], FOLD * 1.08, (((16, 60), (252, 78), .42),))
    fold(c, [(66, 24), (8, 2), (44, 48)], RED, ())
    c.ln([(92, 50), (116, 44), (128, 56)], 6, INK, 1); c.glow(112, 52, 3.5, C("ff5030"))
@part("folded", "tail", 230, 110, 210, 60)
def f(c): fold(c, [(222, 40), (150, 14), (6, 20), (110, 58), (30, 96), (170, 92), (222, 80)], FOLD * .85, (((222, 60), (6, 20), .3),))
@part("folded", "leg", 170, 30, 8, 15)
def f(c): c.solid([(4, 6), (166, 12), (166, 19), (4, 25)], RED * .7, line=3, brush=3)
@part("folded", "foot", 100, 50, 20, 10)
def f(c): c.solid([(14, 4), (30, 6), (94, 40), (52, 34), (40, 46), (24, 28), (4, 40)], RED * .7, line=3, brush=2)

# 26 ---- The Pinned Atlas: a flayed map strung from the ceiling, a mask pinned where the capital was
MAP = C("b99a62")
def mapsheet(c, pts, base, seed):
    m = c.solid(ragged(pts, seed, 6, 7), base, spec=.05, bump=6, round_=.3, line=4)
    for i in range(4):                       # coast lines, sea hatching, roads
        y = c.r.uniform(.15, .85) * c.h
        p = [(x, y + c.r.uniform(-26, 26)) for x in range(0, c.w + 40, 40)]
        c.ln(p, 3.4, C("3a2a1a"), .65, m)
        for k in (7, 13):
            c.ln([(a, b + k) for a, b in p], 1.6, C("2f5560"), .55, m)
    for _ in range(12):
        x, y = c.r.uniform(0, c.w), c.r.uniform(0, c.h)
        c.ln([(x - 9, y + 8), (x, y - 8), (x + 9, y + 8)], 2.6, C("3a2a1a"), .7, m, False)
    c.ln([(c.w * c.r.random(), 0), (c.w * .5, c.h * .5), (c.w * c.r.random(), c.h)], 3, RED, .8, m)
    return m
@part("pinboard", "sheet", 400, 420, 200, 40)
def f(c):
    m = mapsheet(c, [(40, 26), (200, 50), (362, 22), (386, 170), (330, 290), (356, 400), (250, 340), (196, 410), (140, 330), (50, 392), (70, 270), (14, 150)], MAP, 3)
    c.put(c.blur(c.circle((200, 180), 90), 30) * m, SHADOW, .5)
@part("pinboard", "flap", 330, 200, 20, 60)
def f(c): mapsheet(c, [(10, 20), (150, 40), (320, 10), (296, 90), (318, 170), (210, 130), (120, 190), (30, 120)], C("8fa38c"), 5)
@part("pinboard", "strip", 90, 300, 45, 12)
def f(c): mapsheet(c, [(12, 6), (78, 8), (70, 130), (84, 220), (46, 292), (24, 200), (30, 110)], MAP * .85, 8)
@part("pinboard", "mask", 190, 250, 95, 120)
def f(c):
    m = c.solid([(28, 50), (94, 10), (162, 48), (172, 128), (130, 208), (96, 242), (62, 206), (20, 130)], C("d8cbb0"), True, spec=.3, bump=8)
    for x, y in ((62, 108), (130, 108)):
        c.put(c.blur(c.poly([(x - 24, y - 6), (x, y - 16), (x + 24, y - 4), (x + 8, y + 16), (x - 14, y + 14)]), 1.5), INK)
    c.ln([(70, 186), (96, 180), (124, 188)], 4, INK, .9, m)
    for x in range(74, 124, 9): c.ln([(x, 178), (x, 194)], 2.4, INK, .8, m, False)
    c.crack(110, 14, 120, 1.7, m, 4)
    c.ln([(26, 60), (90, 70), (168, 54)], 3, RED, .8, m)
@part("pinboard", "pin", 60, 120, 30, 112)
def f(c):
    c.solid([(27, 50), (33, 50), (31, 114), (29, 114)], STEEL, line=2.5, spec=1, brush=1)
    c.solid([(10, 14), (50, 14), (42, 28), (42, 44), (54, 56), (6, 56), (18, 44), (18, 28)], RED * 1.1, line=3.5, spec=.9, brush=3)
@part("pinboard", "claw", 200, 90, 14, 45)
def f(c):
    c.solid([(6, 30), (80, 16), (128, 30), (128, 60), (80, 72), (6, 58)], C("6d4a2a"), line=4)
    for y in (24, 45, 66): c.solid([(120, y - 5), (194, y + (y - 45) * .5), (120, y + 5)], STEEL, line=3, spec=1, brush=1)

# 27 ---- The Dead Letter: a serpent of letters nobody opened, threaded on their own string
def envelope(c, x0, y0, x1, y1, base, seal=0):
    m = c.solid(ragged([(x0, y0), (x1, y0 + 4), (x1 - 3, y1), (x0 + 4, y1 - 3)], c.seed, 2.5, 5), base, spec=.1, bump=6, round_=.35, line=4)
    mx = (x0 + x1) / 2
    f_ = c.poly([(x0, y0), (x1, y0 + 4), (mx, y0 + (y1 - y0) * .62)], False) * m
    c.put(c.blur(np.roll(f_, int(6 * c.f), 0), 3) * m, SHADOW, .5)
    c.put(f_, np.asarray(base) * .92, .9)
    c.ln([(x0, y0), (mx, y0 + (y1 - y0) * .62), (x1, y0 + 4)], 3.5, INK, .8, m, False)
    for i in range(int((x1 - x0) / 22)):
        c.put(c.poly([(x0 + i * 22, y1 - 11), (x0 + 11 + i * 22, y1 - 11), (x0 + 5 + i * 22, y1), (x0 - 6 + i * 22, y1)], False) * m, RED if i % 2 else BLUE, .7)
    if seal:
        c.solid([(mx + seal * (1 + .1 * math.sin(a * 5)) * math.cos(a), y0 + (y1 - y0) * .6 + seal * (1 + .1 * math.sin(a * 5)) * math.sin(a)) for a in np.linspace(0, math.tau, 30)[:-1]], RED, line=3, spec=.7, brush=2)
    return m
@part("postal", "seg", 180, 130, 90, 65)
def f(c): envelope(c, 12, 12, 168, 116, C("a9b08e"), 15)
@part("postal", "seg2", 180, 130, 90, 65)
def f(c): m = envelope(c, 12, 14, 168, 114, C("c9b98d")); c.writing(28, 74, 110, 2, 14, m)
@part("postal", "head", 300, 220, 60, 120)
def f(c):    # the torn flap is the upper jaw
    c.solid(ragged([(30, 128), (150, 140), (280, 128), (250, 190), (120, 206), (36, 180)], 4, 4, 5), C("b9ad86"), spec=.1, round_=.4)
    m = c.solid(ragged([(14, 92), (70, 26), (170, 16), (292, 96), (276, 134), (150, 122), (30, 138)], 2, 3, 5), C("cbbd93"), spec=.1, round_=.5)
    for i in range(9): c.solid([(124 + i * 17, 124), (138 + i * 17, 126), (134 + i * 17, 150)], PAPER, line=2.5, brush=0)
    for i in range(6): c.put(c.poly([(60 + i * 30, 34 - i * 2), (76 + i * 30, 32 - i * 2), (68 + i * 30, 50), (52 + i * 30, 52)], False) * m, RED if i % 2 else BLUE, .7)
    c.solid([(150 + 25 * math.cos(a), 76 + 23 * math.sin(a)) for a in np.linspace(0, math.tau, 20)[:-1]], RED, line=4, spec=.8)
    c.crack(134, 66, 40, .5, m, 6, INK, C("ffc040"))
@part("postal", "fin", 200, 200, 14, 150)
def f(c):    # a fan of stamps
    for i, col in ((2, C("3d6b50")), (1, C("c29a40")), (0, C("8c3a3a"))):
        a = -.25 - i * .38; u = np.array([math.cos(a), math.sin(a)]); n = np.array([-u[1], u[0]]); o = np.array([14, 150])
        q = [tuple(o + u * x + n * y) for x, y in ((10, -16), (146, -28), (146, 28), (10, 16))]
        m = c.solid(q, col, line=3.5, spec=.1, round_=.4, brush=6)
        c.ln([tuple(o + u * x + n * y) for x, y in ((40, -14), (132, -18), (132, 18), (40, 14), (40, -14))], 2.4, PAPER, .8, m, False)
@part("postal", "tail", 210, 90, 190, 45)
def f(c):
    p = [(196, 45), (140, 30), (80, 52), (12, 30)]
    c.solid(band(p, 26, 5), C("6b4526"), True, line=3.5)

# 28 ---- The White Silence: a buried colossus; only the face and one hand ever broke the ice
ICE = C("a9bcd2")
@part("glacier", "face", 560, 520, 280, 500)
def f(c):
    m = c.solid(ragged([(40, 510), (20, 390), (70, 250), (110, 140), (210, 60), (330, 50), (440, 120), (500, 250), (540, 400), (520, 510)], 7, 7, 6), ICE, bump=20, spec=.7, brush=70)
    for q in ([(110, 140), (210, 60), (230, 210), (130, 270)], [(330, 50), (440, 120), (420, 240), (330, 200)], [(420, 240), (500, 250), (540, 400), (440, 420)], [(20, 390), (70, 250), (130, 270), (120, 440)]):
        c.put(c.poly(q, False) * m, C("e8f2fc") if c.r.random() < .5 else C("4e6688"), .3)
        c.ln(q + [q[0]], 3, C("eef6ff"), .55, m, False)
    c.put(c.blur(c.poly([(150, 262), (260, 236), (400, 256), (420, 300), (300, 280), (170, 306)]), 5) * m, C("33486a"), .75)      # the brow's shadow
    c.solid([(256, 262), (300, 258), (322, 372), (282, 392), (238, 374)], ICE * 1.05, line=0, spec=.8, bump=10)
    for x, s in ((196, 1), (366, -1)):                        # eyes closed for a thousand winters
        c.put(c.blur(c.poly([(x - 48, 316), (x, 300), (x + 48, 318), (x, 344)]), 3) * m, C("1c2c48"), .9)
        c.ln([(x - 48, 320), (x, 340), (x + 48, 320)], 6, C("e8f2fc"), .9, m)
    c.put(c.blur(c.poly([(200, 440), (284, 424), (370, 440), (330, 462), (240, 462)]), 2) * m, C("142038"), .95)
    for i in range(9):                                       # the mouth sewn shut by ice
        x = 208 + i * 19; c.ln([(x, 424), (x + 3, 470)], 5, C("dcebfa"), .9, m, False, 2)
    for a in ((300, 70, 170, 1.7), (130, 240, 120, 1.2), (440, 300, 130, 1.9), (90, 400, 80, .8)):
        c.crack(*a, m, 6, C("20345a"))
@part("glacier", "lid", 120, 60, 60, 30)
def f(c): c.glow(60, 30, 13, C("3f8cff"))
@part("glacier", "crown", 140, 300, 70, 284)
def f(c):
    m = c.solid([(26, 294), (14, 180), (58, 8), (92, 120), (122, 200), (116, 294)], C("c4d6ea"), spec=1, bump=12, round_=.8)
    c.put(c.poly([(58, 8), (92, 120), (80, 294), (54, 294)], False) * m, C("4e6688"), .4)
    c.ln([(58, 8), (54, 294)], 3, C("f4faff"), .8, m, False)
@part("glacier", "drift", 760, 130, 380, 70)
def f(c):
    for y, k, sd in ((30, .55, 1), (52, .8, 2)):
        r = np.random.default_rng(sd)
        top = [(x, y + r.uniform(-16, 22) + abs(x - 380) * .07) for x in range(16, 760, 52)]
        c.solid([(6, 124)] + top + [(754, 124)], C("dbe6f2") * k, True, spec=.5, bump=8, line=4)
@part("glacier", "hand", 300, 330, 150, 300)
def f(c):
    for i, (x, L, a) in enumerate(((70, 150, -.35), (118, 200, -.1), (168, 206, .08), (214, 170, .28))):
        p = [(x, 190), (x + a * L * .5, 190 - L * .5), (x + a * L * 1.2 + 8, 190 - L * .9)]
        c.solid(band(p, 44, 14), ICE * (.9 + .05 * i), spec=.8, bump=9, line=4)
    c.solid(ragged([(48, 170), (150, 150), (244, 176), (232, 270), (200, 322), (96, 322), (60, 260)], 5, 5, 4), ICE, spec=.7, bump=14)
    c.solid(band([(62, 260), (22, 214), (16, 160)], 42, 14), ICE * .85, spec=.8, line=4)

# 29 ---- The Last Highlight: a lantern-bellied harvester, tiny body, legs like the ribs of a tent
NIGHT = C("23233a")
@part("highlighter", "body", 260, 220, 120, 100)
def f(c):
    m = c.solid([(30, 100), (60, 40), (140, 18), (214, 50), (244, 104), (190, 166), (120, 204), (56, 170)], NIGHT, True, spec=.8, bump=10, rim=C("9adf3a"))
    for i, col in enumerate((C("d8ff3a"), C("ff4fc4"), C("3affc0"), C("ff8a2a"))):
        y = 62 + i * 32
        p = [(46 + abs(i - 1.5) * 10, y + 8), (130, y - 6), (222 - abs(i - 1.2) * 14, y + 6)]
        c.add(c.blur(c.stroke(p, 18), 8) * m, col, .55); c.ln(p, 11, col, .85, m); c.ln(p, 3, C("ffffff"), .6, m)
@part("highlighter", "head", 170, 130, 40, 70)
def f(c):
    c.solid([(14, 66), (50, 22), (110, 20), (156, 60), (132, 96), (70, 108), (24, 96)], NIGHT * .85, True, spec=.9, rim=C("9adf3a"))
    for x, y, r in ((92, 48, 8), (116, 58, 6), (76, 60, 5), (104, 72, 4), (128, 72, 3.5)): c.glow(x, y, r, C("e4ff3a"))
    for s in (0, 14): c.solid([(118 + s, 84), (134 + s, 80), (128 + s, 124)], NIGHT * 1.6, line=3, brush=0)
@part("highlighter", "femur", 330, 46, 14, 23)
def f(c):
    m = c.solid([(4, 8), (160, 14), (326, 17), (326, 29), (160, 33), (4, 38)], NIGHT, spec=.7, line=3.5, rim=C("9adf3a"))
    for x in (90, 180, 270): c.ln([(x, 0), (x, 46)], 6, C("d8ff3a"), .6, m, False)
@part("highlighter", "tibia", 400, 40, 12, 20)
def f(c): c.solid([(4, 8), (200, 13), (396, 19), (396, 22), (200, 28), (4, 32)], NIGHT * .8, spec=.7, line=3, rim=C("9adf3a"))
@part("highlighter", "pen", 280, 90, 40, 45)
def f(c):
    m = c.solid([(8, 24), (180, 18), (206, 30), (206, 60), (180, 72), (8, 66)], NIGHT * 1.2, spec=.8, line=4)
    c.put(c.poly([(40, 0), (120, 0), (120, 90), (40, 90)], False) * m, C("cfe83a"), .8)
    c.solid([(204, 30), (248, 34), (272, 58), (204, 60)], C("e4ff3a"), line=3.5, spec=.2)

# 30 ---- The Circle's End: a pair of compasses as tall as a gate; the hero runs between its legs
SILVER = C("8088b4")
@part("observatory", "needle", 620, 70, 24, 35)
def f(c):
    m = c.solid([(6, 14), (120, 6), (360, 20), (520, 28), (614, 35), (520, 42), (360, 50), (120, 64), (6, 56)], SILVER, spec=1, bump=5, line=4.5)
    c.solid([(120, 24), (340, 30), (340, 40), (120, 46)], SILVER * .4, line=2.5, spec=.2)
    for x in (70, 400): c.solid([(x, 8), (x + 16, 10), (x + 16, 60), (x, 62)], GOLD, line=3, spec=.9, brush=1)
@part("observatory", "pencil", 620, 80, 24, 40)
def f(c):
    m = c.solid([(6, 18), (120, 8), (380, 20), (380, 60), (120, 72), (6, 62)], SILVER * .9, spec=1, bump=5, line=4.5)
    c.solid([(372, 14), (520, 20), (520, 60), (372, 66)], C("8a5a2c"), line=4)
    c.solid([(518, 20), (590, 38), (590, 43), (518, 60)], C("cda56a"), line=3.5)
    c.solid([(576, 34), (614, 40), (576, 47)], INK * 2, line=2)
    c.solid([(364, 8), (386, 8), (386, 72), (364, 72)], GOLD, line=3.5, spec=.9, brush=1)
@part("observatory", "head", 260, 290, 130, 180)
def f(c):
    c.solid([(112, 8), (148, 8), (156, 96), (104, 96)], GOLD, line=4.5, spec=.9)
    for y in range(18, 90, 10): c.ln([(106, y), (154, y + 2)], 3, INK, .6, None, False)
    P = [(130 + 92 * math.cos(a), 180 + 92 * math.sin(a)) for a in np.linspace(0, math.tau, 40)[:-1]]
    c.solid(P, SILVER * .7, spec=.9, bump=6)
    c.contour(c.circle((130, 180), 66), 5, GOLD)
    c.put(c.circle((130, 180), 66), C("05060f"))
    for _ in range(34): c.put(c.circle((130 + c.r.uniform(-44, 44), 180 + c.r.uniform(-44, 44)), c.r.uniform(.8, 2.4)), C("dfe6ff"), c.r.uniform(.4, 1))
    for i in range(24):
        a = i * math.tau / 24; c.ln([(130 + 74 * math.cos(a), 180 + 74 * math.sin(a)), (130 + (88 if i % 6 == 0 else 81) * math.cos(a), 180 + (88 if i % 6 == 0 else 81) * math.sin(a))], 3, GOLD, .9, None, False)
@part("observatory", "sun", 120, 120, 60, 60)
def f(c): c.glow(60, 60, 20, C("ffcf50"))
@part("observatory", "ring", 460, 460, 230, 230)
def f(c):
    m = np.clip(c.circle((230, 230), 218) - c.circle((230, 230), 200), 0, 1)
    c.solid(None, GOLD, m=m, line=3.5, spec=.8, brush=0, bump=4)
    for i in range(36):
        a = i * math.tau / 36; c.ln([(230 + 201 * math.cos(a), 230 + 201 * math.sin(a)), (230 + 210 * math.cos(a), 230 + 210 * math.sin(a))], 2.4, INK, .8, m, False)
@part("observatory", "planet", 70, 70, 35, 35)
def f(c): c.solid([(35 + 22 * math.cos(a), 35 + 22 * math.sin(a)) for a in np.linspace(0, math.tau, 24)[:-1]], C("7a8ad0"), line=4, spec=.8, bump=6)

# 31 ---- The Severer: a mantis whose forelimbs are the two halves of one pair of shears
@part("scissors", "blade", 420, 120, 60, 60)
def f(c):
    m = c.solid([(40, 40), (120, 22), (260, 26), (412, 74), (260, 82), (120, 88), (40, 82)], C("9aa4b4"), spec=1.2, bump=5, line=5)
    c.put(c.poly([(60, 70), (260, 66), (412, 74), (260, 84), (60, 90)], False) * m, C("eef4ff"), .6)
    c.crack(190, 24, 50, 1.4, m, 4)
    c.put(c.blur(c.poly(ragged([(290, 50), (400, 72), (300, 84)], 4, 8)), 3) * m, RED * .7, .7)
    c.solid([(60 + 24 * math.cos(a), 60 + 24 * math.sin(a)) for a in np.linspace(0, math.tau, 20)[:-1]], GOLD, line=4, spec=.9)
    c.ln([(48, 52), (72, 68)], 5, INK, .9, None, False)
@part("scissors", "ring", 260, 170, 26, 85)
def f(c):    # the handle is the upper arm
    c.solid([(10, 66), (120, 60), (120, 110), (10, 104)], RED * .8, line=5, spec=.7)
    e = np.zeros((c.N, c.N), np.uint8); cv2.ellipse(e, (int(176 * c.f), int(85 * c.f)), (int(76 * c.f), int(66 * c.f)), 0, 0, 360, 255, -1, cv2.LINE_AA)
    i = np.zeros_like(e); cv2.ellipse(i, (int(180 * c.f), int(85 * c.f)), (int(46 * c.f), int(36 * c.f)), 0, 0, 360, 255, -1, cv2.LINE_AA)
    c.solid(None, RED, m=np.clip(e / 255. - i / 255., 0, 1).astype(np.float32), spec=.9, line=5)
@part("scissors", "thorax", 170, 310, 90, 260)
def f(c):
    m = c.solid([(70, 286), (50, 200), (60, 100), (96, 14), (130, 60), (128, 160), (118, 286)], C("3a3f4c"), True, spec=.8, bump=8)
    for y in (90, 140, 190, 236): c.ln([(46, y + 14), (90, y), (136, y + 10)], 6, INK, .8, m)
    c.solid([(74, 60), (100, 30), (124, 66), (100, 108)], RED * .8, line=3.5, spec=.8)
@part("scissors", "abdomen", 330, 170, 296, 60)
def f(c):
    for i in range(5):
        x = 40 + i * 54; h = 34 + 18 * math.sin((i + 1) / 6 * math.pi) * 1.6
        c.solid([(x - 40, 104 - i * 7), (x + 10, 104 - h - i * 8), (x + 52, 76 - i * 4), (x + 40, 112 - i * 4), (x, 104 + h * .5 - i * 6)], C("3a3f4c") * (.8 + .07 * i), line=4.5, spec=.8)
    c.solid([(22, 92), (2, 140), (34, 112)], C("c8ccd4"), line=3.5)
@part("scissors", "head", 170, 140, 60, 100)
def f(c):
    c.solid([(20, 40), (86, 22), (160, 60), (120, 96), (84, 128), (50, 92)], C("4a4f5e"), spec=.9, line=4.5)
    c.put(c.blur(c.poly([(76, 46), (132, 58), (104, 78), (78, 70)]), 1), INK); c.ln([(84, 56), (122, 64)], 4, C("ff3040"), 1)
    for k in (0, 18): c.ln([(50 + k, 34), (30 + k * 2, 8), (4 + k * 3, 4)], 4, INK)
@part("scissors", "leg", 210, 30, 8, 15)
def f(c): c.solid([(4, 4), (110, 9), (206, 14), (206, 17), (110, 22), (4, 26)], C("3a3f4c"), line=3.5, spec=.7)

# 32 ---- The Iron Typist: a throne-organ; the type-hammers are its peacock's tail
BLACK = C("34343e")
@part("typewriter", "chassis", 660, 340, 330, 330)
def f(c):
    m = c.solid([(24, 330), (10, 250), (70, 200), (110, 70), (190, 30), (470, 30), (550, 70), (590, 200), (650, 250), (636, 330)], BLACK, spec=.9, bump=7, brush=60, line=6)
    c.put(c.blur(c.poly([(170, 52), (490, 52), (520, 160), (140, 160)]), 4) * m, INK, .9)          # the basket, dark
    c.ln([(120, 176), (330, 164), (540, 176)], 7, GOLD, .9, m)
    for r in range(3):
        w = 210 + r * 40
        c.solid([(330 - w, 206 + r * 38), (330 + w, 206 + r * 38), (330 + w + 14, 230 + r * 38), (330 - w - 14, 230 + r * 38)], BLACK * 1.35, line=3.5, spec=.6, brush=6)
    for x in (52, 608): c.solid([(x - 26, 250), (x + 26, 250), (x + 30, 326), (x - 30, 326)], GOLD * .7, line=4, spec=.8)
    c.writing(250, 110, 410, 1, 20, m, GOLD, .9)
@part("typewriter", "key", 46, 46, 23, 23)
def f(c):
    c.solid([(23 + 17 * math.cos(a), 23 + 17 * math.sin(a)) for a in np.linspace(0, math.tau, 20)[:-1]], PAPER, line=3.5, spec=.5, brush=0)
    c.ln([(15, 24), (22, 16), (26, 26), (32, 20)], 3, INK)
@part("typewriter", "hammer", 400, 70, 14, 35)
def f(c):
    c.solid([(4, 26), (330, 30), (330, 40), (4, 44)], C("8a8478"), line=3.5, spec=.8, brush=4)
    c.solid([(322, 10), (388, 6), (394, 64), (322, 60)], C("b0aa9c"), line=4.5, spec=.8, brush=4)
    c.ln([(342, 44), (354, 20), (364, 44), (378, 26)], 6, INK)
@part("typewriter", "carriage", 640, 130, 320, 70)
def f(c):
    c.solid([(50, 38), (590, 38), (590, 100), (50, 100)], C("26262e"), spec=1, line=5, bump=4)
    for s in (0, 1):
        x = 28 if s == 0 else 612; c.solid([(x - 24, 22), (x + 24, 22), (x + 24, 116), (x - 24, 116)], RED * .8, line=5, spec=.8)
    c.solid([(90, 98), (550, 98), (550, 114), (90, 114)], GOLD, line=3.5, spec=.9)
@part("typewriter", "paper", 360, 280, 180, 264)
def f(c):
    m = c.solid(ragged([(20, 270), (28, 40), (110, 14), (200, 34), (330, 10), (342, 270)], 5, 6, 7), PAPER, spec=.05, round_=.3, bump=5)
    c.writing(56, 74, 300, 6, 30, m)
    c.put(c.blur(c.circle((250, 200), 26), 5) * m, RED * .5, .6)
@part("typewriter", "eye", 130, 130, 65, 65)
def f(c):    # the ribbon spools
    P = lambda r, n: [(65 + r * math.cos(a), 65 + r * math.sin(a)) for a in np.linspace(0, math.tau, n + 1)[:-1]]
    c.solid(P(54, 30), BLACK * 1.4, spec=.8, line=5)
    c.solid(P(40, 30), RED * .6, line=3, brush=0)
    for i in range(6):
        a = i * math.tau / 6; c.ln([(65, 65), (65 + 38 * math.cos(a), 65 + 38 * math.sin(a))], 5, INK, .9, None, False)
    c.glow(65, 65, 10, C("ff3a28"))


def paint(i):
    region, name, w, h, piv, fn = PARTS[i]
    c = Part(w, h, 100 + i)
    fn(c)
    img = c.image().crop((0, 0, w, h))
    x0, y0, x1, y1 = img.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()
    x0, y0, x1, y1 = max(x0 - 2, 0), max(y0 - 2, 0), min(x1 + 2, w), min(y1 + 2, h)
    img.crop((x0, y0, x1, y1)).save(os.path.join(OUT, f"{region}_{name}.png"), optimize=True)
    return f"{region}_{name}", (piv[0] - x0, piv[1] - y0)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]
    with Pool(4) as p:
        got = dict(p.map(paint, [i for i, q in enumerate(PARTS) if not only or q[0] in only], 1))
    if only:
        old = re.findall(r'"(\w+)": Vector2\(([-\d]+), ([-\d]+)\)', open(GD).read())
        got = {**{a: (int(x), int(y)) for a, x, y in old}, **got}
    with open(GD, "w") as f:
        f.write("class_name BossParts\nextends RefCounted\n## GENERATED by tools/make_grand_bosses.py: where each painted piece turns, inside its picture.\n\nconst PIVOT := {\n")
        f.writelines(f'\t"{k}": Vector2({v[0]}, {v[1]}),\n' for k, v in sorted(got.items()))
        f.write("}\n")
    print("painted", len(got), "pieces")
