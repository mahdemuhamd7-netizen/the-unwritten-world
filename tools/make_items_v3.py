"""Item and tool art, third pass: mature, painted, real objects (Docs/ArtDirection + world bible
ITEMS_ART_LIST.md). No flasks, no potions, no cute round shapes. Each object is an old, used thing of
the kingdom or of the Writer, lit by one small light of its own; the rest stays dark.

Volume comes from a height field built from each shape's distance to its edge, lit from the upper
left, with paper/metal grain, a thin ink contour and a warm rim from the object's own light.
Outputs (new names, the old art stays on disk):
  Items/writer_tear_0..7.png      دمعة الكاتب     (was heart_shard)
  Items/deputy_quill_0..7.png     ريشة نائب       (was ink_vessel)
  Items/vellum_line_0..7.png      سطر أصلي        (was original_line)
  Items/raven_quill_0..7.png      ريشة الهامش     (was quill_margin)
  Items/tool_ember.png  tool_stub.png  tool_spool.png   tools, 128 px icons, drawn in code
Run: python3 tools/make_items_v3.py
"""
import math, os, glob
import numpy as np
import cv2
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art", "Items")
TAU = math.tau
LIGHT = np.array([-0.55, -0.7, 0.45]); LIGHT = LIGHT / np.linalg.norm(LIGHT)


def C(h):
    h = h.lstrip("#"); return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


INK = C("0d0a12")


class Canvas:
    """Float RGBA canvas. Geometry in `u` units (160 for an item), painted at `px` pixels per unit."""
    def __init__(self, u=160, out=240, ss=4):
        self.u, self.out = u, out
        self.N = out * ss
        self.f = self.N / u
        self.rgb = np.zeros((self.N, self.N, 3), np.float32)
        self.a = np.zeros((self.N, self.N), np.float32)

    def P(self, pts):
        return (np.array(pts, np.float32) * self.f).astype(np.int32)

    def poly(self, pts, smooth=True):
        q = np.array(pts, np.float32)
        if smooth and len(q) > 3:
            q = catmull(q)
        m = np.zeros((self.N, self.N), np.uint8)
        cv2.fillPoly(m, [(q * self.f).astype(np.int32)], 255, cv2.LINE_AA)
        return m.astype(np.float32) / 255

    def stroke(self, pts, w0, w1=None, smooth=True):
        w1 = w0 if w1 is None else w1
        q = np.array(pts, np.float32)
        if smooth and len(q) > 2:
            q = catmull(q, closed=False)
        m = np.zeros((self.N, self.N), np.uint8)
        for i in range(len(q) - 1):
            t = i / max(1, len(q) - 2)
            w = max(1, int(round((w0 + (w1 - w0) * t) * self.f)))
            cv2.line(m, tuple((q[i] * self.f).astype(int)), tuple((q[i + 1] * self.f).astype(int)), 255, w, cv2.LINE_AA)
        return m.astype(np.float32) / 255

    def circle(self, c, r):
        m = np.zeros((self.N, self.N), np.uint8)
        cv2.circle(m, (int(c[0] * self.f), int(c[1] * self.f)), max(1, int(r * self.f)), 255, -1, cv2.LINE_AA)
        return m.astype(np.float32) / 255

    def put(self, m, col, alpha=1.0):
        a = np.clip(m * alpha, 0, 1)
        if np.ndim(col) == 1:
            col = np.broadcast_to(col, self.rgb.shape)
        self.rgb = self.rgb * (1 - a[..., None]) + col * a[..., None]
        self.a = self.a + a * (1 - self.a)

    def add(self, m, col, k=1.0):
        """Light that adds (a glow, a flame): brightens what is there and shows on empty air."""
        g = np.clip(m * k, 0, 1)
        self.rgb = np.clip(self.rgb + col * g[..., None], 0, 1.2)
        self.a = np.clip(self.a + g * (1 - self.a), 0, 1)

    def blur(self, m, r):
        return cv2.GaussianBlur(m, (0, 0), max(0.3, r * self.f))

    def contour(self, m, w=0.9, col=INK, alpha=0.95):
        k = max(1, int(w * self.f))
        mb = (m > 0.5).astype(np.uint8)
        dil = cv2.dilate(mb, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * k + 1, 2 * k + 1))).astype(np.float32)
        ring = np.clip(self.blur(dil, 0.25) - m, 0, 1)
        self.put(ring, col, alpha)

    def volume(self, m, base, dark, hi, rough=0.5, spec=0.6, shine=24.0, grain=None, curve=1.0):
        """Paint `m` as a lit solid: height from the distance to the edge, normals from its slope."""
        mb = (m > 0.5).astype(np.uint8)
        if mb.sum() == 0:
            return
        d = cv2.distanceTransform(mb, cv2.DIST_L2, 5).astype(np.float32)
        dm = max(d.max(), 1.0)
        h = np.sqrt(np.clip(d / dm, 0, 1)) ** curve * dm * 0.9
        h = cv2.GaussianBlur(h, (0, 0), 1.2 * self.f)
        gy, gx = np.gradient(h)
        nz = np.ones_like(h)
        nrm = np.sqrt(gx * gx + gy * gy + nz)
        nx, ny, nz = -gx / nrm, -gy / nrm, nz / nrm
        lam = np.clip(nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2], 0, 1)
        if grain is not None:
            lam = np.clip(lam * (1 - rough * 0.4) + grain * rough * 0.4, 0, 1)
        col = dark[None, None, :] * (1 - lam[..., None]) + base[None, None, :] * lam[..., None]
        # half-vector specular
        H = LIGHT + np.array([0, 0, 1.0]); H = H / np.linalg.norm(H)
        sp = np.clip(nx * H[0] + ny * H[1] + nz * H[2], 0, 1) ** shine * spec
        col = col + hi[None, None, :] * sp[..., None]
        self.put(m, np.clip(col, 0, 1))

    def image(self):
        rgb = cv2.resize(self.rgb, (self.out, self.out), interpolation=cv2.INTER_AREA)
        a = cv2.resize(self.a, (self.out, self.out), interpolation=cv2.INTER_AREA)
        arr = np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(a, 0, 1) * 255]).astype(np.uint8)
        return Image.fromarray(arr, "RGBA")

    def save(self, name):
        os.makedirs(ROOT, exist_ok=True)
        self.image().save(os.path.join(ROOT, name + ".png"))


def catmull(P, closed=True, n=8):
    P = list(P)
    P = ([P[-1]] + P + [P[0], P[1]]) if closed else ([P[0]] + P + [P[-1]])
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = (np.array(P[j], np.float32) for j in (i - 1, i, i + 1, i + 2))
        for t in np.linspace(0, 1, n, endpoint=False):
            t2, t3 = t * t, t * t * t
            out.append(0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    if not closed:
        out.append(np.array(P[-2], np.float32))
    return np.array(out, np.float32)


def noise(N, seed, scales=((48, 0.45), (16, 0.35), (5, 0.2))):
    r = np.random.default_rng(seed)
    g = np.zeros((N, N), np.float32)
    for s, amp in scales:
        sm = r.random((N // s + 2, N // s + 2)).astype(np.float32)
        g += cv2.resize(sm, (N, N), interpolation=cv2.INTER_CUBIC)[:N, :N] * amp
    return (g - g.min()) / max(g.max() - g.min(), 1e-6)


def rot(p, c, a):
    s, co = math.sin(a), math.cos(a); x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * co - y * s, c[1] + x * s + y * co)


def ragged(pts, seed, amp, n=6):
    """Tear an outline: subdivide and push points in and out (torn vellum, broken edges)."""
    r = np.random.default_rng(seed)
    out = []
    for i in range(len(pts)):
        a, b = np.array(pts[i]), np.array(pts[(i + 1) % len(pts)])
        for t in np.linspace(0, 1, n, endpoint=False):
            p = a + (b - a) * t
            d = b - a; L = np.linalg.norm(d) + 1e-6; nrm = np.array([-d[1], d[0]]) / L
            out.append(tuple(p + nrm * r.uniform(-amp, amp)))
    return out


# ------------------------------------------------------------------ دمعة الكاتب
def writer_tear(i):
    cv = Canvas(); ph = i / 8 * TAU
    bob = 3 * math.sin(ph)
    cx, top, bot = 80, 24 + bob, 128 + bob
    body = []
    for th in np.linspace(0, TAU, 80, endpoint=False):   # the classic drop: pointed top, full belly
        x = 40 * math.sin(th) * math.sin(th / 2) ** 1.6
        y = -math.cos(th)
        body.append((cx + x, top + (y + 1) * 0.5 * (bot - top)))
    m = cv.poly(body, smooth=False)
    m = cv.blur(m, 0.4)
    # shadow it throws on the air (a soft dark halo so it reads on light backgrounds)
    cv.put(cv.blur(m, 5), INK, 0.35)
    g = noise(cv.N, 11)
    cv.volume(m, C("2a3550"), C("06070d"), C("e8f0ff"), rough=0.3, spec=0.9, shine=40, grain=g, curve=0.7)
    # depth: the ink is darker at the rim and clears toward a lit core where the flame sits
    core_c = (cx, bot - 30)
    fl = 1 + 0.18 * math.sin(ph * 3) + 0.08 * math.sin(ph * 7 + 1)
    core = cv.circle(core_c, 26) * m
    cv.put(cv.blur(core, 10) * m, C("3a2a1c"), 0.55)
    # candle flame inside the drop
    flame = cv.poly([(cx, core_c[1] - 22 * fl), (cx + 6, core_c[1] - 6), (cx + 5, core_c[1] + 4), (cx, core_c[1] + 7),
                     (cx - 5, core_c[1] + 4), (cx - 6, core_c[1] - 6)])
    cv.add(cv.blur(flame, 9) * m, C("ff9a3a"), 0.9)
    cv.add(cv.blur(flame, 2.5), C("ffb050"), 0.9)
    inner = cv.poly([(cx, core_c[1] - 12 * fl), (cx + 3, core_c[1] - 2), (cx, core_c[1] + 4), (cx - 3, core_c[1] - 2)])
    cv.add(cv.blur(inner, 1), C("fff1c8"), 1.0)
    cv.put(cv.stroke([(cx, core_c[1] + 6), (cx, core_c[1] + 12)], 1.2), C("1a120c"), 0.9)   # wick
    # refraction: a bent, warm reflection of the flame along the belly
    refl = cv.stroke([(cx - 24, bot - 22), (cx - 14, bot - 8), (cx + 6, bot - 4)], 2.4, 0.6) * m
    cv.add(cv.blur(refl, 1.2), C("ff9a40"), 0.45)
    # glass highlight: a sharp crescent upper left, a soft second one lower right
    hl = cv.stroke([(cx - 10, top + 30), (cx - 20, top + 52), (cx - 22, top + 72)], 3.2, 1.0) * m
    cv.add(cv.blur(hl, 0.6), C("f4f8ff"), 0.75 + 0.15 * math.sin(ph))
    cv.add(cv.blur(cv.circle((cx + 18, bot - 16), 2.2), 0.8) * m, C("ffffff"), 0.5)
    cv.contour(m, 0.8, INK, 0.9)
    # a thin trail of ink above, as if it is still falling from the page
    trail = cv.stroke([(cx, top - 18 + bob * 0.5), (cx + 0.6, top - 6), (cx, top + 2)], 0.6, 1.6)
    cv.put(trail, C("141826"), 0.8)
    # ash motes rising past it
    for k in range(4):
        t = (i / 8 + k / 4) % 1
        p = (cx - 40 + k * 26 + 6 * math.sin(ph + k), 140 - t * 120)
        cv.add(cv.blur(cv.circle(p, 0.9), 0.6), C("ffb868"), 0.7 * math.sin(math.pi * t))
    return cv


# ------------------------------------------------------------------ feathers (ريشة نائب، ريشة الهامش)
def feather(cv, base, tip, width, vane_l, vane_d, shaft_col, seed, gaps=3, sheen=None, ph=0.0):
    """A real writing quill: a curved rachis, a vane of fine barbs with splits, a thin after-feather."""
    r = np.random.default_rng(seed)
    b = np.array(base, np.float32); t = np.array(tip, np.float32)
    axis = t - b; L = np.linalg.norm(axis); u = axis / L; n = np.array([-u[1], u[0]])
    bend = lambda s: b + axis * s + n * (math.sin(math.pi * s) * L * 0.06)
    # vane outline: starts 28% up the shaft, widest at 60%, a narrow tip
    left, right = [], []
    for s in np.linspace(0.26, 1.0, 22):
        p = bend(s)
        prof = math.sin(math.pi * min(1, (s - 0.26) / 0.74) ** 0.6) * (1 - 0.35 * s)
        left.append(tuple(p + n * width * prof * 1.15))
        right.append(tuple(p - n * width * prof * 0.75))
    vane_pts = left + list(reversed(right))
    vane = cv.poly(ragged(vane_pts, seed, 1.2, 3), smooth=False)
    vane = cv.blur(vane, 0.3)
    # split gaps in the vane: wedge-shaped tears from the edge in
    for gidx in range(gaps):
        s = r.uniform(0.4, 0.9); side = 1 if r.random() < 0.6 else -1
        p = bend(s)
        edge = p + n * side * width * 1.3
        tear = cv.poly([tuple(p + n * side * width * 0.25), tuple(edge + u * 5), tuple(edge - u * 3)], smooth=False)
        vane = np.clip(vane - tear, 0, 1)
    g = noise(cv.N, seed + 1, ((24, 0.5), (6, 0.3), (2, 0.2)))
    cv.put(cv.blur(vane, 4), INK, 0.4)
    cv.volume(vane, vane_l, vane_d, vane_l * 0.6 + 0.4, rough=0.9, spec=0.15, shine=8, grain=g, curve=1.6)
    # barbs: many fine diagonal strokes, lighter on one side
    for s in np.linspace(0.28, 0.98, 46):
        p = bend(s)
        for side, wfac, ang in ((1, 1.15, 0.55), (-1, 0.75, 0.6)):
            prof = math.sin(math.pi * min(1, (s - 0.26) / 0.74) ** 0.6) * (1 - 0.35 * s)
            end = p + n * side * width * wfac * prof + u * width * prof * ang
            mm = cv.stroke([tuple(p), tuple(p + (end - p) * 0.5 + u * 1.5), tuple(end)], 0.45, 0.25) * vane
            cv.put(mm, vane_d * 0.6, 0.55)
            mm2 = cv.stroke([tuple(p + u * 1.2), tuple(end + u * 1.2)], 0.3, 0.2) * vane
            cv.put(mm2, vane_l * 1.15, 0.25)
    if sheen is not None:   # an oily sheen sliding along the vane (raven feather)
        s = 0.45 + 0.35 * (0.5 + 0.5 * math.sin(ph))
        p = bend(s)
        cv.add(cv.blur(cv.circle(tuple(p + n * width * 0.4), width * 0.9), 4) * vane, sheen, 0.35)
    # rachis
    spine = [tuple(bend(s)) for s in np.linspace(0.0, 1.0, 14)]
    sm = cv.stroke(spine, 2.6, 0.5)
    cv.volume(sm, shaft_col, shaft_col * 0.35, C("fff6e0"), spec=0.6, shine=30, curve=1.0)
    cv.contour(np.clip(vane + sm, 0, 1), 0.55, INK, 0.85)
    return bend, u, n


def deputy_quill(i):
    cv = Canvas(); ph = i / 8 * TAU
    a = 0.06 * math.sin(ph)
    c = (80, 80)
    base = rot((34, 140), c, a); tip = rot((132, 14), c, a)
    bend, u, n = feather(cv, base, tip, 24, C("8a7460"), C("1a1210"), C("d8c8a4"), seed=5, gaps=4)
    # the broken nib: a cut quill end, snapped short, iron-dark with dried ink
    p0 = bend(0.0); p1 = bend(0.08)
    nib = cv.poly([tuple(p1 + n * 2.6), tuple(p1 - n * 2.6), tuple(p0 - n * 1.6 + u * 2), tuple(p0 - n * 0.4 - u * 2.5),
                   tuple(p0 + n * 0.8 + u * 0.5), tuple(p0 + n * 2.0 - u * 1.2)], smooth=False)
    cv.volume(nib, C("3a3430"), C("080608"), C("d0d8ff"), spec=0.9, shine=40)
    cv.contour(nib, 0.5)
    # a gold band engraved with a deputy's name, round the barrel
    bc = bend(0.17)
    band = cv.poly([tuple(bc + n * 3.6 - u * 4.5), tuple(bc + n * 3.6 + u * 4.5), tuple(bc - n * 3.6 + u * 4.5), tuple(bc - n * 3.6 - u * 4.5)], smooth=False)
    # cylindrical metal: bands of light across the barrel
    yy, xx = np.mgrid[0:cv.N, 0:cv.N].astype(np.float32) / cv.f
    across = ((xx - bc[0]) * n[0] + (yy - bc[1]) * n[1]) / 3.6
    metal = np.clip(0.55 + 0.45 * np.cos(across * 2.2 + 0.9), 0, 1)
    gold = C("6a4a18")[None, None, :] * (1 - metal[..., None]) + C("f2cd78")[None, None, :] * metal[..., None]
    cv.put(band, gold)
    for k in range(5):   # engraved script on the band
        s0 = -3.2 + k * 1.6
        q0 = bc + u * s0 + n * 1.8; q1 = bc + u * (s0 + 0.9) - n * 1.4
        cv.put(cv.stroke([tuple(q0), tuple(q0 + (q1 - q0) * 0.5 + u * 0.6), tuple(q1)], 0.35) * band, C("3a2408"), 0.9)
    glint = 0.5 + 0.5 * math.cos(ph)
    gp = bc + n * (3.0 - 6.0 * glint)
    cv.add(cv.blur(cv.circle(tuple(gp), 1.0), 0.8) * band, C("fff4d0"), 0.9)
    cv.contour(band, 0.5)
    # its one light: wet ink still shining on the broken nib, a drop gathering
    cv.add(cv.blur(cv.circle(tuple(p0 + n * 0.4), 1.2), 1.0), C("9fc8ff"), 0.7)
    k = (i % 8) / 8
    drop_c = p0 - u * (2.5 + 6 * k * k)
    dm = cv.circle(tuple(drop_c), 1.4 + 0.6 * k)
    cv.put(dm, C("0c0f1c")); cv.add(cv.blur(cv.circle(tuple(drop_c - n * 0.5 + u * 0.4), 0.5), 0.3), C("cfe0ff"), 0.8)
    return cv


def raven_quill(i):
    cv = Canvas(); ph = i / 8 * TAU
    a = 0.05 * math.sin(ph)
    c = (80, 80)
    base = rot((30, 142), c, a); tip = rot((134, 12), c, a)
    bend, u, n = feather(cv, base, tip, 26, C("1f2436"), C("040509"), C("2c2f3c"), seed=9, gaps=2, sheen=C("4a6fb0"), ph=ph)
    # a sharp silver-cut nib with a slit that glows gold: the margin's line
    p0 = bend(-0.02); p1 = bend(0.1)
    nib = cv.poly([tuple(p1 + n * 3.0), tuple(p1 - n * 3.0), tuple(p0 - u * 5)], smooth=False)
    cv.volume(nib, C("c9ced8"), C("2a2c34"), C("ffffff"), spec=1.0, shine=50)
    cv.contour(nib, 0.5)
    slit = cv.stroke([tuple(p0 - u * 4.2), tuple(p1 - u * 2)], 0.5)
    tw = 0.6 + 0.4 * math.sin(ph * 2)
    cv.add(cv.blur(slit, 1.5), C("ffb040"), 0.6 * tw)
    cv.add(slit, C("ffe9a8"), 0.9)
    return cv


# ------------------------------------------------------------------ سطر أصلي
def vellum_line(i):
    cv = Canvas(); ph = i / 8 * TAU
    outline = ragged([(20, 44), (138, 32), (144, 120), (22, 132)], 21, 3.2, 8)
    m = cv.poly(outline, smooth=False)
    # flutter: warp the page with a travelling wave
    yy, xx = np.mgrid[0:cv.N, 0:cv.N].astype(np.float32)
    wave = (np.sin(xx / cv.f * 0.07 + ph) * 3.0 * cv.f * (xx / cv.N)).astype(np.float32)
    def warp(img):
        return cv2.remap(img, xx, yy - wave, cv2.INTER_LINEAR)
    m = warp(m)
    cv.put(cv.blur(m, 5), INK, 0.4)
    g = noise(cv.N, 3, ((40, 0.5), (10, 0.3), (3, 0.2)))
    # a page bent along a crease: two slopes of light
    shade = np.clip(0.55 + 0.45 * np.sin(xx / cv.f * 0.05 + ph * 0.5), 0, 1)
    paper = C("4a3a24")[None, None, :] * (1 - shade[..., None]) + C("cdb488")[None, None, :] * shade[..., None]
    paper = paper * (0.82 + 0.18 * g[..., None])
    cv.put(m, paper)
    # stains, foxing and a burnt corner
    for k, (p, r_) in enumerate([((44, 64), 11), ((108, 110), 8), ((86, 50), 5)]):
        cv.put(warp(cv.blur(cv.circle(p, r_), 3)) * m, C("6a4e2a"), 0.35)
    burn = warp(cv.blur(cv.poly(ragged([(116, 22), (152, 26), (150, 70), (128, 56)], 4, 3, 5), smooth=False), 2)) * m
    cv.put(burn, C("1c120a"), 0.95)
    edge = np.clip(cv.blur(burn, 2.5) - burn, 0, 1) * m
    cv.put(edge, C("5a3414"), 0.8)
    emb = 0.5 + 0.5 * math.sin(ph * 2)
    cv.add(np.clip(cv.blur(burn, 1.2) - cv.blur(burn, 0.3), 0, 1) * m, C("ff7a20"), 0.6 + 0.4 * emb)
    # ruling lines and the Writer's line of script that still glows
    for rr in range(4):
        y = 58 + rr * 22
        cv.put(warp(cv.stroke([(30, y + 2), (134, y - 3)], 0.35)) * m, C("6a5434"), 0.45)
    rng = np.random.default_rng(8)
    sm = np.zeros_like(m)
    x = 128.0; base_y = 84.0
    while x > 36:   # right to left: tall strokes, bowls under the line, long joined stretches
        kind = rng.random()
        if kind < 0.28:      # a tall upright stroke
            sm = np.maximum(sm, cv.stroke([(x, base_y - 16), (x - 0.6, base_y - 6), (x - 1.2, base_y)], 0.8, 1.9))
            x -= 4
        elif kind < 0.55:    # a deep bowl below the line
            bowl = [(x, base_y), (x - 2, base_y + 6), (x - 7, base_y + 8), (x - 12, base_y + 4), (x - 12, base_y - 1)]
            sm = np.maximum(sm, cv.stroke(bowl, 1.9, 0.7))
            x -= 13
        elif kind < 0.75:    # a small loop on the line
            loop = [(x, base_y), (x - 2, base_y - 5), (x - 5, base_y - 3), (x - 3, base_y), (x - 7, base_y)]
            sm = np.maximum(sm, cv.stroke(loop, 1.5, 1.2))
            x -= 7
        else:                # a stretched joining line
            L = rng.uniform(8, 14)
            sm = np.maximum(sm, cv.stroke([(x, base_y), (x - L * 0.5, base_y + 0.8), (x - L, base_y)], 1.6, 1.4))
            x -= L
        if rng.random() < 0.35:
            sm = np.maximum(sm, cv.circle((x + 3, base_y - 9 if rng.random() < 0.6 else base_y + 11), 1.2))
    sm = warp(sm)
    glow = 0.65 + 0.35 * math.sin(ph)
    cv.add(cv.blur(sm, 3) * m, C("ff9e30"), 0.55 * glow)
    cv.put(sm * m, C("3a2208"), 0.95)
    cv.add(sm * m, C("ffcf6a"), 0.55 * glow)
    cv.contour(m, 0.6, C("1a120a"), 0.85)
    return cv


# ------------------------------------------------------------------ tools (one 128 px icon each)
def tool_ember():
    """جمرة العرش: a lump of charcoal that was a carved scroll of the throne's armrest."""
    cv = Canvas(160, 128)
    outline = ragged([(40, 112), (34, 82), (46, 56), (70, 40), (100, 38), (122, 52), (128, 78), (114, 100), (88, 118)], 31, 3.5, 4)
    m = cv.poly(outline, smooth=False)
    cv.put(cv.blur(m, 6), C("ff5a10"), 0.25)
    g = noise(cv.N, 31, ((20, 0.5), (6, 0.3), (2, 0.2)))
    cv.volume(m, C("3a3230"), C("050404"), C("a0a0b0"), rough=1.0, spec=0.25, shine=12, grain=g, curve=1.3)
    # the carved volute of the armrest, still legible in the charcoal
    spiral = [(84 + 20 * math.cos(t) * (1 - t / 14), 78 + 20 * math.sin(t) * (1 - t / 14)) for t in np.linspace(0, 11, 40)]
    sp = cv.stroke(spiral, 3.0, 1.2) * m
    cv.put(sp, C("030303"), 0.85)
    cv.put(cv.stroke([(p[0] - 1, p[1] - 1.2) for p in spiral], 1.0, 0.4) * m, C("6a625e"), 0.6)
    # glowing cracks: thin ridges of a noise field, inside the lump only
    nz = noise(cv.N, 77, ((40, 0.6), (12, 0.3), (4, 0.1)))
    nz2 = noise(cv.N, 78, ((60, 1.0),))
    cr = np.clip(1 - np.abs(nz - 0.5) / 0.016, 0, 1) * (nz2 > 0.45)
    inner = cv.blur((cv2.erode((m > 0.5).astype(np.uint8), np.ones((int(6 * cv.f), int(6 * cv.f)), np.uint8))).astype(np.float32), 1.5)
    cr = cr * inner
    cv.add(cv.blur(cr, 3.5) * m, C("ff4a08"), 0.9)
    cv.add(cr, C("ff9c30"), 1.0)
    cv.add(cv.blur(cr, 0.4) * cv.blur(cr, 0.2), C("fff0b0"), 0.6)
    cv.contour(m, 0.7)
    # ash and a thread of smoke
    sm = cv.stroke([(92, 36), (88, 24), (96, 14), (90, 2)], 2.5, 0.6)
    cv.put(cv.blur(sm, 2.0), C("6a6060"), 0.45)
    for p in [(60, 34), (110, 28), (76, 18)]:
        cv.add(cv.blur(cv.circle(p, 0.9), 0.5), C("ffb060"), 0.8)
    return cv


def tool_stub():
    """عقب القلم الأخير: the Writer's last pencil, worn to a stub, its wood scorched, its lead lit gold."""
    cv = Canvas(160, 128)
    c = (80, 80); a = -math.pi / 4   # lies along the diagonal, tip up-right
    def R(p): return rot(p, c, a)
    body = cv.poly([R(p) for p in [(46, 66), (100, 66), (100, 94), (46, 94)]], smooth=False)
    yy, xx = np.mgrid[0:cv.N, 0:cv.N].astype(np.float32) / cv.f
    u = np.array([math.cos(a), math.sin(a)]); n = np.array([-u[1], u[0]])
    across = ((xx - c[0]) * n[0] + (yy - c[1]) * n[1]) / 14.0
    facets = np.floor((across + 1) * 3) / 6          # a hexagonal pencil: three flat faces show
    lit = np.clip(0.95 - facets * 0.9, 0.12, 1)
    g = noise(cv.N, 41, ((30, 0.4), (8, 0.35), (2, 0.25)))
    wood = C("140c08")[None, None, :] * (1 - lit[..., None]) + C("7a5032")[None, None, :] * lit[..., None]
    wood = wood * (0.7 + 0.3 * g[..., None])
    cv.put(cv.blur(body, 4), INK, 0.4)
    cv.put(body, wood)
    for k in (-1, 1):   # facet edges
        cv.put(cv.stroke([R((46, 80 + k * 4.7)), R((100, 80 + k * 4.7))], 0.5) * body, C("0a0604"), 0.7)
    scorch = cv.blur(cv.poly([R(p) for p in [(46, 64), (64, 64), (58, 96), (46, 96)]], smooth=False), 4) * body
    cv.put(scorch, C("070404"), 0.85)
    # the cut cone and the graphite tip
    cone = cv.poly([R(p) for p in [(100, 66), (126, 78), (126, 82), (100, 94)]], smooth=False)
    cv.volume(cone, C("c9a27a"), C("4a3020"), C("fff0d0"), rough=0.8, spec=0.2, grain=g, curve=1.2)
    for k in range(4):
        cv.put(cv.stroke([R((100, 68 + k * 8)), R((114, 76 + k * 3))], 0.4) * cone, C("6a4a2a"), 0.6)
    lead = cv.poly([R(p) for p in [(118, 76), (136, 80), (118, 84)]], smooth=False)
    cv.put(lead, C("2a2620"))
    tipc = R((134, 80))
    cv.add(cv.blur(cv.circle(tipc, 3), 5), C("ffb040"), 0.9)
    cv.add(cv.blur(lead, 0.8), C("ffd070"), 0.75)
    cv.add(cv.blur(cv.circle(tipc, 1.2), 0.5), C("fff6d8"), 1.0)
    cv.contour(np.clip(body + cone, 0, 1), 0.7)
    # a brass ferrule at the bitten end
    fer = cv.poly([R(p) for p in [(40, 65), (50, 65), (50, 95), (40, 95)]], smooth=False)
    met = np.clip(0.5 + 0.5 * np.cos(across * 2.5 + 0.8), 0, 1)
    cv.put(fer, C("3a2a10")[None, None, :] * (1 - met[..., None]) + C("d8b060")[None, None, :] * met[..., None])
    for k in range(3):
        cv.put(cv.stroke([R((42 + k * 3, 65)), R((42 + k * 3, 95))], 0.4) * fer, C("2a1c08"), 0.8)
    cv.contour(fer, 0.6)
    return cv


def tool_spool():
    """خيط المسّاح: an old brass spool, its thread pulled taut with measure knots, a pointed lead plumb."""
    cv = Canvas(160, 128)
    sc = (64, 66)
    # spool: two flanges and the wound thread between
    fl0 = cv.poly([(34, 40), (94, 40), (94, 48), (34, 48)], smooth=False)
    fl1 = cv.poly([(34, 86), (94, 86), (94, 94), (34, 94)], smooth=False)
    core = cv.poly([(40, 48), (88, 48), (88, 86), (40, 86)], smooth=False)
    cv.put(cv.blur(np.clip(fl0 + fl1 + core, 0, 1), 5), INK, 0.4)
    yy, xx = np.mgrid[0:cv.N, 0:cv.N].astype(np.float32) / cv.f
    across = (xx - sc[0]) / 26.0
    g = noise(cv.N, 52, ((20, 0.5), (5, 0.3), (2, 0.2)))
    thread_light = np.clip(0.55 + 0.45 * np.cos(across * 1.8 + 0.7), 0, 1) * (0.8 + 0.2 * np.sin(yy * cv.f / 3.0))
    thread = C("3a0c0e")[None, None, :] * (1 - thread_light[..., None]) + C("a8282a")[None, None, :] * thread_light[..., None]
    cv.put(core, thread)
    for y in np.arange(50, 86, 2.2):
        cv.put(cv.stroke([(40, y), (88, y + 1.0)], 0.35) * core, C("200406"), 0.5)
    met = np.clip(0.5 + 0.5 * np.cos(across * 2.0 + 0.8), 0, 1) * (0.75 + 0.25 * g)
    brass = C("2a1e0c")[None, None, :] * (1 - met[..., None]) + C("d0a656")[None, None, :] * met[..., None]
    for f in (fl0, fl1):
        cv.put(f, brass)
        cv.contour(f, 0.55)
    cv.contour(core, 0.5)
    for k in range(5):   # graduation marks stamped on the flange
        x = 40 + k * 12
        cv.put(cv.stroke([(x, 40), (x, 44)], 0.5), C("1a1208"), 0.9)
    # the pulled thread runs off to the right and down to a plumb weight; knots mark the measures
    path = [(88, 70), (108, 74), (122, 84), (128, 98)]
    cv.put(cv.stroke(path, 1.1), C("8a1c1e"))
    for k, t in enumerate((0.3, 0.6, 0.85)):
        p = np.array(catmull(np.array(path, np.float32), closed=False)[int(t * 24)])
        cv.put(cv.circle(tuple(p), 1.7), C("5a0e10")); cv.add(cv.circle(tuple(p - 0.6), 0.6), C("ff9a90"), 0.5)
    plumb = cv.poly([(122, 98), (134, 98), (132, 110), (128, 124), (124, 110)], smooth=False)
    cv.volume(plumb, C("8a8c96"), C("1a1a22"), C("ffffff"), spec=0.8, shine=30)
    cv.contour(plumb, 0.6)
    cv.add(cv.blur(cv.circle((128, 123), 1.4), 1.5), C("ffd27a"), 0.8)   # its light: a gold point at the tip
    return cv


# ------------------------------------------------------------------ the relation seals (hidden finds)
def wax_seal(kind, i):
    """A heavy disc of old wax pressed with the relation's sigil, hanging from a torn ribbon; the
    sigil's cut lines hold a slow light of their own. Inversion: red wax, two arrows that trade
    places. Recurrence: amber wax, an arrow running round a ring."""
    cv = Canvas(); ph = i / 8 * TAU
    wax, wax_d, glow = {"inversion": (C("7a1a1c"), C("1e0406"), C("ff6040")),
                        "recurrence": (C("8a5a16"), C("221204"), C("ffc050")),
                        "rebound": (C("1a5a52"), C("041412"), C("60ffe0")),
                        "dash": (C("8a3a10"), C("200a02"), C("ff9a40")),
                        "spring": (C("3e5a14"), C("0c1404"), C("b8ff60")),
                        "feather": (C("6a6a78"), C("141418"), C("f0f0ff")),
                        "pause": (C("4a2a6a"), C("0e0618"), C("c890ff")),
                        "echo": (C("4a4656"), C("0c0a12"), C("d8d0ff")),
                        "quill": (C("8a7438"), C("1e1606"), C("fff0b0"))}[kind]
    sway = 0.08 * math.sin(ph)
    c = rot((80, 92), (80, 20), sway)
    # the ribbon it hangs from, torn at the top
    for dx, col in ((-7, C("3a1a10")), (7, C("2a120a"))):
        rib = cv.poly(ragged([(80 + dx - 5, 18), (80 + dx + 5, 18), (c[0] + dx * 1.6 + 5, c[1] - 30), (c[0] + dx * 1.6 - 5, c[1] - 30)], 10 + dx, 0.8, 3), smooth=False)
        cv.volume(rib, col * 2.2, col * 0.4, C("d0a080"), rough=0.8, spec=0.1)
        cv.contour(rib, 0.4)
    # the wax disc: an irregular blob, thick rim, pressed centre
    pts = []
    r = np.random.default_rng(len(kind) * 3 + ord(kind[0]))
    for k in range(18):
        a = k / 18 * TAU
        rr = 42 + r.uniform(-3.5, 3.5) + (4 if k % 5 == 0 else 0)
        pts.append((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr))
    disc = cv.poly(pts)
    cv.put(cv.blur(disc, 5), INK, 0.4)
    g = noise(cv.N, 21, ((24, 0.5), (6, 0.3), (2, 0.2)))
    cv.volume(disc, wax, wax_d, C("ffd8c0"), rough=0.5, spec=0.55, shine=20, grain=g, curve=0.8)
    well = cv.circle(c, 30)
    cv.put(cv.blur(np.clip(cv.blur(well, 1.0) - cv.circle(c, 28), 0, 1), 0.5), wax_d, 0.8)   # the press ring
    cv.put(cv.blur(well, 6) * well, wax_d, 0.35)
    # the sigil, cut into the wax
    if kind == "inversion":
        off = 5 * math.sin(ph)
        sig = cv.stroke([(c[0] - 16 + off, c[1] - 8), (c[0] + 16 + off, c[1] - 8)], 2.6)
        sig = np.maximum(sig, cv.poly([(c[0] + 16 + off, c[1] - 14), (c[0] + 24 + off, c[1] - 8), (c[0] + 16 + off, c[1] - 2)], smooth=False))
        sig = np.maximum(sig, cv.stroke([(c[0] + 16 - off, c[1] + 9), (c[0] - 16 - off, c[1] + 9)], 2.6))
        sig = np.maximum(sig, cv.poly([(c[0] - 16 - off, c[1] + 3), (c[0] - 24 - off, c[1] + 9), (c[0] - 16 - off, c[1] + 15)], smooth=False))
    elif kind == "rebound":
        sig = cv.stroke([(c[0] - 16, c[1] - 14), (c[0] + 8, c[1]), (c[0] - 16, c[1] + 14)], 2.6, smooth=False)
        sig = np.maximum(sig, cv.stroke([(c[0] + 15, c[1] - 18), (c[0] + 15, c[1] + 18)], 2.8))
    elif kind == "dash":
        sig = np.zeros_like(disc)
        for dx in (-12, 2):
            sig = np.maximum(sig, cv.stroke([(c[0] + dx - 4 + 3 * math.sin(ph), c[1] - 13), (c[0] + dx + 9 + 3 * math.sin(ph), c[1]), (c[0] + dx - 4 + 3 * math.sin(ph), c[1] + 13)], 2.8, smooth=False))
    elif kind == "spring":
        sig = cv.stroke([(c[0] - 12, c[1] + 16), (c[0] + 12, c[1] + 11), (c[0] - 12, c[1] + 6), (c[0] + 12, c[1] + 1)], 2.4, smooth=False)
        sig = np.maximum(sig, cv.stroke([(c[0], c[1] - 1), (c[0], c[1] - 16)], 2.6))
        sig = np.maximum(sig, cv.poly([(c[0], c[1] - 22), (c[0] + 7, c[1] - 12), (c[0] - 7, c[1] - 12)], smooth=False))
    elif kind == "feather":
        sig = cv.stroke([(c[0] - 14, c[1] + 16), (c[0] + 14, c[1] - 16)], 2.0)
        sig = np.maximum(sig, cv.poly([(c[0] + 14, c[1] - 16), (c[0] + 2, c[1] - 12), (c[0] - 8, c[1] + 6), (c[0] + 6, c[1] + 1)]))
    elif kind == "pause":
        sig = np.maximum(cv.poly([(c[0] - 12, c[1] - 15), (c[0] - 4, c[1] - 15), (c[0] - 4, c[1] + 15), (c[0] - 12, c[1] + 15)], smooth=False),
                         cv.poly([(c[0] + 4, c[1] - 15), (c[0] + 12, c[1] - 15), (c[0] + 12, c[1] + 15), (c[0] + 4, c[1] + 15)], smooth=False))
    elif kind == "echo":   # a mark and its copy, the copy a step behind
        sig = np.zeros_like(disc)
        for dx, w in ((-7 + 2 * math.sin(ph), 2.0), (6, 2.8)):
            sig = np.maximum(sig, cv.stroke([(c[0] + dx, c[1] - 16), (c[0] + dx + 6, c[1] - 2), (c[0] + dx - 2, c[1] + 6), (c[0] + dx + 4, c[1] + 16)], w))
    elif kind == "quill":   # a nib writing a line under itself
        sig = cv.poly([(c[0] + 4, c[1] - 18), (c[0] + 12, c[1] - 10), (c[0] - 2, c[1] + 6), (c[0] - 6, c[1] + 2)], smooth=False)
        sig = np.maximum(sig, cv.stroke([(c[0] - 18, c[1] + 14), (c[0] - 4 + 8 * (0.5 + 0.5 * math.sin(ph)), c[1] + 12)], 2.4))
    else:
        ring = [(c[0] + math.cos(t) * 17, c[1] + math.sin(t) * 17) for t in np.linspace(ph, ph + TAU * 0.8, 24)]
        sig = cv.stroke(ring, 2.6)
        a = ph + TAU * 0.8
        tip = (c[0] + math.cos(a) * 17, c[1] + math.sin(a) * 17)
        tg = (-math.sin(a), math.cos(a)); nm = (math.cos(a), math.sin(a))
        sig = np.maximum(sig, cv.poly([(tip[0] + tg[0] * 9, tip[1] + tg[1] * 9), (tip[0] + nm[0] * 6, tip[1] + nm[1] * 6), (tip[0] - nm[0] * 6, tip[1] - nm[1] * 6)], smooth=False))
    sig = sig * well
    cv.put(sig, wax_d * 0.5, 0.95)
    pulse = 0.55 + 0.45 * math.sin(ph)
    cv.add(cv.blur(sig, 2.5), glow, 0.55 * pulse)
    cv.add(cv.blur(sig, 0.4) * sig, glow * 0.6 + 0.4, 0.5 * pulse)
    cv.contour(disc, 0.7)
    return cv


SETS = {**{f"wax_seal_{k}": (lambda kk: (lambda i: wax_seal(kk, i)))(k) for k in ("inversion", "recurrence", "rebound", "dash", "spring", "feather", "pause", "echo", "quill")},
        "writer_tear": writer_tear, "deputy_quill": deputy_quill, "vellum_line": vellum_line, "raven_quill": raven_quill}
TOOLS = {"tool_ember": tool_ember, "tool_stub": tool_stub, "tool_spool": tool_spool}


def build():
    for name, fn in SETS.items():
        for f in glob.glob(os.path.join(ROOT, name + "_*.png")):
            os.remove(f)
        for i in range(8):
            fn(i).save(f"{name}_{i}")
    for name, fn in TOOLS.items():
        fn().save(name)


if __name__ == "__main__":
    build()
