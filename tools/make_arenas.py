"""The halls where the bosses of regions 21-32 are fought (Dec 22, the owner: the arena must fit the
fight). One painted frame per boss, made of the same matter he is made of: heavy and dark at the sides
and the ceiling, open in the middle so that he and his blows stay the clearest thing on screen.
Drawn at half size (it stands far behind the play), plus the ledges and the pieces that hang or turn
(Scripts/World/Arena.gd moves them). Writes Assets/Art/Arenas/. Run: python3 tools/make_arenas.py [region ...]
"""
import math, os, sys
from multiprocessing import Pool
import numpy as np
import cv2
sys.path.insert(0, os.path.dirname(__file__))
from make_items_v3 import Canvas, C, INK, noise, ragged
from make_grand_bosses import (Part, band, envelope, fold, mapsheet, ROSE, BLUE, WOOD, STEEL, IRON, BRASS, FOLD, MAP, ICE, NIGHT,
                               SILVER, BLACK, GOLD, RED, PAPER, SHADOW)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Assets", "Art", "Arenas")
W = {"quarry": 22, "steppe": 23, "stapler": 21, "sharpener": 21, "folded": 23, "pinboard": 22, "postal": 23, "glacier": 22,
     "highlighter": 23, "observatory": 23, "scissors": 20, "typewriter": 22}     # tiles; the same as in make_rooms.py
F = 968                      # where the floor is


class Hall(Part):
    def __init__(self, region):
        self.w, self.h = W[region] * 96, 12 * 96
        n = self.w
        Canvas.__init__(self, n, n // 2, 2)
        self.seed = sum(map(ord, region))
        self.r = np.random.default_rng(self.seed)
        self.g = noise(self.N, self.seed, ((160, .3), (60, .3), (20, .25), (6, .15)))
        self.relief = noise(self.N, self.seed + 1, ((200, .6), (80, .3), (24, .1)))

    # The canvas is large and most strokes are small: work only on the window a shape lies in.
    def _window(self, m):
        x, y, w, h = cv2.boundingRect((m > .002).astype(np.uint8))
        return slice(y, y + h), slice(x, x + w)

    def put(self, m, col, alpha=1.0):
        q = self._window(m)
        a = np.clip(m[q] * alpha, 0, 1)
        col = np.asarray(col, np.float32)
        self.rgb[q] = self.rgb[q] * (1 - a[..., None]) + (col if col.ndim == 1 else col[q]) * a[..., None]
        self.a[q] += a * (1 - self.a[q])

    def solid(self, pts, base, smooth=False, m=None, **k):
        if m is None:
            m = self.poly(pts, smooth)
        q = self._window(m)
        pad = 70
        n = max(q[0].stop - q[0].start, q[1].stop - q[1].start) + pad * 2
        if n >= self.N:
            return super().solid(None, base, m=m, **k)
        y, x = min(max(q[0].start - pad, 0), self.N - n), min(max(q[1].start - pad, 0), self.N - n)
        q = (slice(y, y + n), slice(x, x + n))
        s = Part.__new__(Part)
        s.N, s.f, s.r, s.g, s.relief, s.rgb, s.a = n, self.f, self.r, self.g[q], self.relief[q], self.rgb[q].copy(), self.a[q].copy()
        s.solid(None, base, m=m[q], **k)
        self.rgb[q], self.a[q] = s.rgb, s.a
        return m

    def both(self, f):
        """The same thing on either side: f(x) gets a function that mirrors for the right wall."""
        for m in (False, True):
            f((lambda x: self.w - x) if m else (lambda x: x), 1 if not m else -1)

    def box(self, x0, y0, x1, y1, col, **k):
        a, b = min(x0, x1), max(x0, x1)
        return self.solid(ragged([(a, y0), (b, y0 + 3), (b - 2, y1), (a + 2, y1)], int(a + y0), 4, 5), col, **{"line": 5, "brush": 5, "bump": 9, "round_": .6, **k})

    def finish(self, fog, sink=.42):
        """Sunk towards the air of the region, so the play in front of it reads first."""
        self.rgb = self.rgb * (1 - sink) + np.asarray(fog, np.float32) * sink
        img = self.image().crop((0, 0, self.w // 2, self.h // 2))
        return img


H = {}
def hall(fog, sink=.42):
    def deco(f):
        H[f.__name__] = (f, fog, sink); return f
    return deco


@hall(C("4a2c44"))
def quarry(c):      # a pit cut in steps; what was rubbed away left the wall bare
    def side(X, s):
        for col, top in ((0, 250), (1, 430), (2, 640), (3, 800)):
            y = F
            while y > top:
                hh = c.r.uniform(95, 150)
                c.box(X(col * 118 - 10), max(y - hh, top - 20), X(col * 118 + 116), y, ROSE * c.r.uniform(.5, .85), bump=18)
                y -= hh
        c.box(X(0), 300, X(118), 340, BLUE * .8); c.box(X(118), 560, X(236), 592, BLUE * .8)
    c.both(side)
    for x in range(200, c.w - 200, 190):       # the overhang
        c.solid(ragged([(x - 100, 80), (x + 100, 80), (x + 86, 170 + 40 * math.sin(x)), (x, 210 + 50 * math.sin(x * 1.7)), (x - 90, 160)], x, 12, 5), ROSE * .5, bump=18, brush=6)
    for x in (620, c.w - 640):                    # a crane mast
        c.ln([(x, F), (x + 20, 200)], 26, INK, 1, None, False); c.ln([(x, F), (x + 20, 200)], 15, WOOD * .7, 1, None, False)
        c.ln([(x - 150, 230), (x + 190, 196)], 22, INK, 1, None, False); c.ln([(x - 150, 230), (x + 190, 196)], 12, WOOD * .8, 1, None, False)

@hall(C("5a4a34"), .4)
def steppe(c):      # posts of a survey: rulers driven into the plain, shrinking to the horizon
    for x, top, w in ((60, 60, 120), (230, 250, 84), (360, 430, 58), (460, 560, 40), (540, 650, 28)):
        for xx in (x, c.w - x):
            m = c.box(xx - w / 2, top, xx + w / 2, F, WOOD * (1.05 - w * .003), brush=12)
            for i, y in enumerate(range(top + 14, F, max(int(w * .16), 6))):
                c.ln([(xx - w / 2, y), (xx - w / 2 + w * (.6 if i % 5 == 0 else .3), y)], max(2, w * .035), INK, .8, m, False)
    c.solid([(80, 90), (c.w - 80, 90), (c.w - 80, 132), (c.w / 2, 150), (80, 132)], WOOD * .6, line=5, brush=10)
    for x in range(120, c.w - 100, 32): c.ln([(x, 92), (x, 116 if x % 5 else 128)], 3, INK, .7, None, False)
    for y in (700, 760, 830): c.ln([(560, y), (c.w - 560, y)], 2.5, C("3a2c1a"), .5, None, False)      # the drawn horizon

@hall(C("242a38"), .4)
def stapler(c):     # the throat of a press: rib after rib of driven staples
    for i, (x, top, w) in enumerate(((70, 110, 74), (300, 170, 54), (480, 220, 38))):
        for xx in (x, c.w - x):
            c.box(xx - w / 2, top, xx + w / 2, F, STEEL * (.85 - .15 * i), spec=1.1, bump=5)
        c.box(x - w / 2, top - w / 2, c.w - x + w / 2, top + w / 2, STEEL * (.8 - .15 * i), spec=1.1, bump=5)
    def side(X, s):
        c.box(X(0), 760, X(250), F, IRON, spec=.8); c.box(X(0), 720, X(280), 764, RED * .6)
        for x in range(30, 240, 40): c.put(c.circle((X(x), 800), 8), INK); c.put(c.circle((X(x) - 2, 798), 5), STEEL)
    c.both(side)

@hall(C("5a3a24"), .4)
def sharpener(c):   # inside the drum: a round mouth in a wall of brass and wood
    m = c.poly([(0, 60), (c.w, 60), (c.w, F), (0, F)], False)
    e = np.zeros((c.N, c.N), np.uint8)
    cv2.ellipse(e, (int(c.w / 2 * c.f), int(640 * c.f)), (int((c.w / 2 - 210) * c.f), int(500 * c.f)), 0, 0, 360, 255, -1, cv2.LINE_AA)
    c.solid(None, WOOD * .75, m=np.clip(m - e / 255., 0, 1).astype(np.float32), brush=90, line=6, bump=12)
    for a in np.linspace(math.pi * 1.02, math.pi * 1.98, 15):
        P = lambda k, o: (c.w / 2 + (c.w / 2 - 210) * k * math.cos(a + o), 640 + 500 * k * math.sin(a + o))
        c.solid([P(1.1, -.05), P(.9, .02), P(1.1, .09)], STEEL, spec=1.1, line=5, brush=3)
        c.put(c.circle(P(1.14, 0), 13), INK); c.put(c.circle(P(1.14, 0), 9), GOLD)

@hall(C("6a6250"), .38)
def folded(c):      # mountains folded from the same sheet he is
    r = c.r
    for x0, top, w in ((-40, 210, 330), (170, 430, 300), (380, 620, 240)):
        for mir in (0, 1):
            X = (lambda x: c.w - x) if mir else (lambda x: x)
            col = FOLD * (.95 - x0 * .0006)
            pk = (X(x0 + w * .42), top); a = (X(x0), F); b = (X(x0 + w), F); q = (X(x0 + w * .55), F)
            c.solid([a, pk, b], col, line=5, round_=.2, spec=.1, bump=4, brush=12)
            c.put(c.poly([q, pk, b], False), SHADOW, .45); c.ln([pk, q], 4, FOLD * 1.15, .8, None, False)
            c.ln([(X(x0 + w * .2), (top + F) / 2), (X(x0 + w * .5), (top + F * 2) / 3 + 80)], 2.5, FOLD * 1.1, .6, None, False)
    x = 0
    while x < c.w:                               # the pleated ceiling
        w = r.uniform(120, 200); d = r.uniform(150, 260)
        c.solid([(x, 70), (x + w, 70), (x + w * .5, d)], FOLD * r.uniform(.55, .8), line=4, round_=.2, spec=.1, brush=4)
        c.put(c.poly([(x + w * .5, 70), (x + w, 70), (x + w * .5, d)], False), SHADOW, .35); x += w * .8

@hall(C("4a3020"), .42)
def pinboard(c):    # a wall of cork with its frame; the country in the middle has been torn out
    m = c.poly([(0, 60), (c.w, 60), (c.w, F), (0, F)], False)
    hole = c.poly(ragged([(330, F + 60), (300, 560), (430, 250), (760, 190), (c.w - 760, 210), (c.w - 420, 260), (c.w - 290, 590), (c.w - 340, F + 60)], 4, 26, 9), False)
    q = np.clip(m - hole, 0, 1)
    c.solid(None, C("9a6c3e"), m=q, brush=60, line=5, bump=16)
    for _ in range(700):
        x, y = c.r.uniform(0, c.w), c.r.uniform(60, F); c.put(c.circle((x, y), c.r.uniform(1.5, 4)) * q, C("4a2e18") if c.r.random() < .6 else C("c8965a"), .7)
    c.box(0, 60, c.w, 118, WOOD * .55); c.box(0, 60, 54, F, WOOD * .55); c.box(c.w - 54, 60, c.w, F, WOOD * .55)
    for i in range(9):
        x = c.r.uniform(80, 250) if i % 2 else c.w - c.r.uniform(80, 250); y = 190 + i * 78
        s = c.r.uniform(50, 80)
        c.solid(ragged([(x - s, y - s * .7), (x + s, y - s * .6), (x + s * .9, y + s * .7), (x - s * .9, y + s * .8)], i, 5, 5), (MAP, C("8fa38c"), PAPER)[i % 3], line=4, round_=.2, spec=.05, brush=4)
        c.writing(x - s * .7, y - s * .2, x + s * .6, 3, 16, None if False else c.circle((x, y), s)); c.put(c.circle((x, y - s * .55), 11), INK); c.put(c.circle((x, y - s * .55), 8), RED * 1.2)

@hall(C("26402e"), .42)
def postal(c):      # the sorting wall: a hole for every town, and most of the towns are gone
    def side(X, s):
        for i in range(4 - 0):
            for j in range(8):
                if i * 100 > 330 - abs(j - 2) * 6 and j > 2: continue
                x0, y0 = X(i * 104), 110 + j * 107
                c.box(x0, y0, X(i * 104 + 104), y0 + 107, WOOD * .6, brush=3)
                a, b = sorted((X(i * 104 + 12), X(i * 104 + 92)))
                k = c.poly([(a, y0 + 12), (b, y0 + 12), (b, y0 + 96), (a, y0 + 96)], False); c.put(k, INK, .92)
                for n in range(c.r.integers(0, 4)):
                    t = c.r.uniform(-8, 8); yy = y0 + 92 - n * 15
                    c.solid([(a + 6, yy - 12 + t * .4), (b - 8, yy - 12 - t * .4), (b - 8, yy), (a + 6, yy)], PAPER * c.r.uniform(.6, 1), line=2.5, brush=0, round_=.2)
    c.both(side)
    c.box(0, 66, c.w, 116, WOOD * .5)
    p = [(410 + i * (c.w - 820) / 12, 116 + 120 * abs(i / 6 - 1) ** 3) for i in range(13)]
    c.solid(band(p, 46), WOOD * .7, line=5)

@hall(C("8094b0"), .34)
def glacier(c):     # the ice he has been lying in
    def side(X, s):
        for x0, top, w in ((-60, 180, 230), (110, 420, 180), (240, 640, 150), (340, 790, 110)):
            q = [(X(x0), F), (X(x0 + w * .1), top + 120), (X(x0 + w * .4), top), (X(x0 + w * .75), top + 90), (X(x0 + w), F)]
            m = c.solid(ragged(q, x0 + 60, 10, 5), ICE * c.r.uniform(.7, .95), spec=1, bump=16, line=5)
            c.put(c.poly([q[2], q[3], q[4], (X(x0 + w * .5), F)], False) * m, C("42608c"), .45); c.ln([q[2], (X(x0 + w * .5), F)], 4, C("f0f8ff"), .8, m, False)
    c.both(side)
    x = 40
    while x < c.w:
        L = c.r.uniform(90, 330) * (.55 + .45 * abs(x / c.w * 2 - 1)); w = c.r.uniform(34, 74)
        m = c.solid([(x - w / 2, 66), (x + w / 2, 66), (x + 3, 90 + L), (x - 3, 90 + L)], ICE * c.r.uniform(.7, 1), spec=1.2, line=4, brush=2)
        c.ln([(x - w * .15, 70), (x, 80 + L)], 3, C("f4faff"), .8, m, False); x += w * c.r.uniform(.8, 1.7)

@hall(C("0c0c18"), .3)
def highlighter(c): # a forest of dead markers in the dark
    def side(X, s):
        for x, top, w, col in ((60, 90, 130, "d8ff3a"), (220, 330, 96, "ff4fc4"), (340, 520, 70, "3affc0"), (440, 660, 50, "ff8a2a")):
            m = c.box(X(x) - w / 2, top + w * .9, X(x) + w / 2, F, NIGHT * 1.3, spec=.9, rim=C(col))
            c.solid([(X(x) - w * .3, top + w * .9), (X(x) - w * .24, top + w * .35), (X(x) + w * .26, top), (X(x) + w * .3, top + w * .9)], C(col) * .85, line=5, brush=4)
            c.add(c.blur(c.circle((X(x), top + w * .4), w * .6), 40), C(col), .35)
            c.put(c.poly([(X(x) - w / 2, top + w * 1.6), (X(x) + w / 2, top + w * 1.6), (X(x) + w / 2, top + w * 3), (X(x) - w / 2, top + w * 3)], False) * m, C(col), .5)
    c.both(side)
    for i in range(26):
        x = i * c.w / 25; c.solid([(x - 50, 66), (x + 50, 66), (x + c.r.uniform(-20, 20), 110 + c.r.uniform(20, 120))], NIGHT * .8, line=4, brush=1)

@hall(C("1c2348"), .36)
def observatory(c): # the dome: ribs of silver, the hours round its rim
    cx, cy = c.w / 2, F + 40
    for k, w in ((1.0, 62), (.8, 34)):
        p = [(cx + (c.w / 2 - 50) * k * math.cos(a), cy - 850 * k * math.sin(a) * (1 if k == 1 else 1.08)) for a in np.linspace(0, math.pi, 40)]
        c.solid(band(p, w), SILVER * .75, line=5, spec=1, brush=14)
        if k == 1:
            for i, q in enumerate(p[::2]):
                c.ln([(q[0] + (q[0] - cx) * -.02, q[1]), (q[0] - (q[0] - cx) * .035, q[1] + (cy - q[1]) * .035)], 5, GOLD, .9, None, False)
    for a in (.32, .55, .8):
        for s in (a, math.pi - a):
            q = [(cx + (c.w / 2 - 60) * k * math.cos(s), cy - 850 * k * math.sin(s)) for k in (1.0, .9, .8)]
            c.solid(band(q, 26, 18), SILVER * .6, line=4, spec=.9)
    def side(X, s):
        c.box(X(0), 700, X(150), F, SILVER * .5); c.box(X(0), 664, X(180), 704, GOLD * .7)
        c.box(X(0), 60, X(60), 700, SILVER * .4)
    c.both(side)

@hall(C("5a3034"), .38)
def scissors(c):    # cut cloth of a world: strips left hanging, blades left standing
    def side(X, s):
        for x, top, lean in ((90, 300, 40), (250, 520, -30), (370, 700, 24)):
            w = 120 - x * .16
            m = c.solid([(X(x - w / 2), F), (X(x - w / 2 + 6), F - 200), (X(x + lean), top), (X(x + w / 2), F - 200), (X(x + w / 2), F)], STEEL * .9, spec=1.2, line=5)
            c.put(c.poly([(X(x), F), (X(x + lean), top), (X(x + w / 2), F - 200), (X(x + w / 2), F)], False) * m, C("eef2fa"), .35)
    c.both(side)
    x = 0
    while x < c.w:
        w = c.r.uniform(50, 110); L = 130 + 380 * abs(x / c.w * 2 - 1) ** 2.2 + c.r.uniform(0, 90); cut = c.r.uniform(-50, 50)
        m = c.solid([(x, 66), (x + w, 66), (x + w - 6, L + cut), (x + 6, L - cut)], (PAPER * .75, RED * .6, C("8a6a5a"))[int(c.r.integers(0, 3))], line=4, round_=.3, spec=.1, brush=5)
        x += w * .93

@hall(C("2c2228"), .38)
def typewriter(c):  # inside the machine: the hammers of a bigger one stand all round
    def side(X, s):
        for i in range(9):
            a = 1.42 - i * .115; L = 900 - i * 62
            x0, y0 = X(-60 + i * 8), F + 20
            x1, y1 = x0 + s * L * math.cos(a), y0 - L * math.sin(a)
            c.solid(band([(x0, y0), (x1, y1)], 26, 18), C("7a7468") * (.6 + .05 * i), line=4.5, spec=.9, brush=3)
            u = np.array([x1 - x0, y1 - y0]) / L; n = np.array([-u[1], u[0]]); o = np.array([x1, y1])
            c.solid([tuple(o + u * p + n * q) for p, q in ((-8, -34), (62, -38), (62, 38), (-8, 34))], C("a49e90"), line=5, spec=.8, brush=3)
            c.ln([tuple(o + u * p + n * q) for p, q in ((12, -18), (46, -4), (12, 6), (46, 20))], 8, INK, .9)
    c.both(side)
    c.box(0, 62, c.w, 128, BLACK, spec=1); c.box(120, 124, c.w - 120, 146, GOLD * .8)


# --- the pieces that move, and the ledges -------------------------------------------------------------
P = []
def piece(name, w, h, px, py):
    def deco(f): P.append((name, w, h, (px, py), f)); return f
    return deco

def slab(base, edge):
    def f(c):
        c.solid(ragged([(8, 14), (252, 12), (246, 52), (200, 66), (60, 68), (14, 50)], c.seed, 4, 5), base, bump=9)
        c.ln([(12, 15), (130, 11), (250, 14)], 7, edge, .9)
    return f
for _r, _b, _e in (("quarry", ROSE * .9, C("ffd8e0")), ("folded", FOLD, C("fffaf0")), ("postal", WOOD * .8, C("e8d8a0")), ("sharpener", BRASS, C("ffe0a0")), ("stapler", IRON, C("e8eef8"))):
    P.append((_r + "_ledge", 260, 76, (130, 13), slab(_b, _e)))

@piece("pinboard_ledge", 260, 100, 130, 25)
def f(c):
    m = c.solid(ragged([(6, 26), (254, 24), (250, 78), (10, 82)], 3, 4, 6), PAPER, round_=.2, spec=.05); c.writing(30, 48, 230, 2, 18, m)
    for x in (30, 230): c.solid([(x - 14, 6), (x + 14, 6), (x + 8, 24), (x - 8, 24)], RED * 1.2, line=4, spec=.9, brush=1)
@piece("typewriter_ledge", 220, 170, 110, 15)
def f(c):
    c.solid([(84, 60), (136, 60), (130, 168), (90, 168)], IRON, line=5, spec=.8)
    c.solid([(16, 12), (204, 12), (212, 60), (190, 84), (30, 84), (8, 60)], BLACK * 1.3, line=5, spec=.9)
    c.solid([(30, 14), (190, 14), (184, 50), (36, 50)], PAPER, line=3.5, spec=.4); c.ln([(84, 40), (104, 20), (116, 42), (140, 22)], 6, INK)
@piece("quarry_hang", 230, 200, 115, 12)
def f(c):
    c.ln([(115, 12), (40, 70)], 8, INK); c.ln([(115, 12), (190, 70)], 8, INK)
    m = c.solid(ragged([(24, 66), (206, 62), (212, 180), (18, 186)], 3, 6, 5), ROSE * .75, bump=18); c.crack(120, 70, 80, 1.4, m, 5); c.put(c.poly([(0, 100), (230, 96), (230, 126), (0, 130)], False) * m, BLUE, .7)
@piece("steppe_hang", 90, 170, 45, 10)
def f(c): c.solid([(28, 20), (62, 20), (66, 90), (45, 164), (24, 90)], GOLD, spec=1.1, line=4.5); c.ln([(45, 10), (45, 26)], 6, INK)
@piece("stapler_hang", 110, 220, 55, 10)
def f(c):
    for i in range(5): c.solid(band([(16, 48 + i * 40), (16, 14 + i * 40), (94, 14 + i * 40), (94, 48 + i * 40)], 11), STEEL * (1 - i * .08), line=3.5, spec=1.1, brush=1)
@piece("folded_hang", 210, 150, 105, 20)
def f(c):
    fold(c, [(105, 70), (20, 10), (70, 86)], FOLD, ()); fold(c, [(105, 70), (190, 6), (140, 88)], FOLD * .8, ())
    fold(c, [(60, 84), (105, 62), (150, 84), (105, 124)], FOLD * .95, (((105, 62), (105, 124), .35),)); fold(c, [(140, 84), (180, 60), (204, 78), (176, 74)], FOLD, ())
@piece("pinboard_hang", 150, 180, 75, 12)
def f(c):
    m = c.solid(ragged([(14, 34), (136, 30), (130, 160), (20, 168)], 6, 5, 6), MAP, round_=.2, spec=.05); c.writing(32, 70, 120, 4, 22, m)
    c.solid([(62, 6), (88, 6), (82, 34), (68, 34)], RED * 1.2, line=4, spec=.9, brush=1)
@piece("postal_hang", 200, 240, 100, 10)
def f(c):
    m = c.solid([(80, 30), (120, 30), (180, 110), (184, 200), (140, 232), (60, 232), (16, 200), (20, 110)], C("8a7850"), True, bump=16); c.ln([(74, 42), (126, 42)], 12, RED); c.writing(56, 130, 150, 3, 26, m)
@piece("glacier_hang", 100, 260, 50, 8)
def f(c):
    m = c.solid([(14, 8), (86, 8), (60, 150), (50, 252), (40, 150)], ICE, spec=1.3, line=4.5); c.ln([(40, 14), (50, 230)], 4, C("ffffff"), .8, m, False)
@piece("scissors_hang", 90, 330, 45, 8)
def f(c): c.solid([(10, 8), (80, 8), (74, 250), (20, 322)], RED * .75, line=4.5, round_=.3, spec=.15)
@piece("sharpener_wheel", 620, 620, 310, 310)
def f(c):
    for i in range(12):
        a = i * math.tau / 12; Q = lambda r, o: (310 + r * math.cos(a + o), 310 + r * math.sin(a + o))
        c.solid([Q(296, -.2), Q(296, .28), Q(120, .9)], STEEL * (.8 if i % 2 else .6), line=5, spec=1, brush=4)
@piece("observatory_wheel", 900, 900, 450, 450)
def f(c):
    for r, w in ((430, 26), (320, 14)):
        c.solid(None, GOLD * .8, m=np.clip(c.circle((450, 450), r) - c.circle((450, 450), r - w), 0, 1), line=4, spec=.9, brush=0)
    for i in range(12):
        a = i * math.tau / 12; c.ln([(450 + 320 * math.cos(a), 450 + 320 * math.sin(a)), (450 + 406 * math.cos(a), 450 + 406 * math.sin(a))], 9 if i % 3 == 0 else 4, GOLD, .9, None, False)
    for i, (r, a) in enumerate(((417, .7), (313, 2.6), (417, 4.1), (313, 5.4))):
        o = (450 + r * math.cos(a), 450 + r * math.sin(a)); c.solid([(o[0] + (34 - i * 4) * math.cos(b), o[1] + (34 - i * 4) * math.sin(b)) for b in np.linspace(0, math.tau, 24)[:-1]], (SILVER, C("c08a5a"), C("7a5a9a"), C("5a8a9a"))[i], line=5, spec=.9)
@piece("typewriter_wheel", 300, 300, 150, 150)
def f(c):
    R = lambda r, n: [(150 + r * math.cos(a), 150 + r * math.sin(a)) for a in np.linspace(0, math.tau, n + 1)[:-1]]
    c.solid(R(140, 40), BLACK * 1.2, spec=.9, line=5); c.solid(R(108, 40), RED * .55, line=4)
    for i in range(6): a = i * math.tau / 6; c.ln([(150, 150), (150 + 104 * math.cos(a), 150 + 104 * math.sin(a))], 12, INK, .9, None, False)
    c.solid(R(30, 6), STEEL, line=4, spec=1)


def paint(job):
    kind, i = job
    if kind == "hall":
        f, fog, sink = H[i]
        c = Hall(i); f(c); c.finish(fog, sink).save(os.path.join(OUT, i + ".png"), optimize=True)
        return None
    name, w, h, piv, f = P[i]
    c = Part(w, h, 300 + i); f(c)
    if "ledge" not in name: c.rgb = c.rgb * .8 + SHADOW * .2
    c.image().crop((0, 0, w, h)).save(os.path.join(OUT, name + ".png"), optimize=True)     # not trimmed: the pivot is written in Arena.gd
    return None


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[1:]
    jobs = [("hall", k) for k in H if not only or k in only] + [("piece", i) for i, q in enumerate(P) if not only or q[0].split("_")[0] in only]
    with Pool(4) as p: p.map(paint, jobs, 1)
    print("painted", len(jobs))
