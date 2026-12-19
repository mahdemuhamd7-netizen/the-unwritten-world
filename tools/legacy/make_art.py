"""Generates the prototype art set in an ink-on-parchment style.
Output: Assets/Art/** (PNG). Run: python3 tools/make_art.py
These are procedurally drawn production placeholders: they set the final silhouettes, palette,
sizes and animation timing. Hand-painted frames replace them file-for-file later (same names and sizes).
"""
import math, os, random
import numpy as np
import cv2
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art")
SS = 3  # supersampling factor

INK = (24, 26, 48)
INK_SOFT = (52, 48, 70)
PARCH = (226, 208, 166)
PARCH_D = (186, 160, 118)
GOLD = (214, 168, 70)
RED = (150, 28, 26)
WHITE = (250, 248, 240)

def out(path):
    p = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    return p

def smooth_noise(w, h, scale, seed):
    rng = np.random.default_rng(seed)
    small = rng.random((max(2, h // scale), max(2, w // scale))).astype(np.float32)
    return cv2.resize(small, (w, h), interpolation=cv2.INTER_CUBIC)

def jitter_poly(pts, amount, seed, steps=6):
    rnd = random.Random(seed)
    res = []
    n = len(pts)
    for i in range(n):
        x0, y0 = pts[i]; x1, y1 = pts[(i + 1) % n]
        for k in range(steps):
            t = k / steps
            x = x0 + (x1 - x0) * t; y = y0 + (y1 - y0) * t
            res.append((x + rnd.uniform(-amount, amount), y + rnd.uniform(-amount, amount)))
    return res

class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img, "RGBA")
    def P(self, p): return (p[0] * SS, p[1] * SS)
    def poly(self, pts, fill, outline=None, width=2.0):
        q = [self.P(p) for p in pts]
        self.d.polygon(q, fill=fill)
        if outline:
            self.d.line(q + [q[0]], fill=outline, width=max(1, int(width * SS)), joint="curve")
    def circle(self, c, r, fill, outline=None, width=2.0):
        x, y = self.P(c); R = r * SS
        self.d.ellipse([x - R, y - R, x + R, y + R], fill=fill, outline=outline, width=max(1, int(width * SS)) if outline else 0)
    def ellipse(self, c, rx, ry, fill, outline=None, width=2.0):
        x, y = self.P(c)
        self.d.ellipse([x - rx * SS, y - ry * SS, x + rx * SS, y + ry * SS], fill=fill, outline=outline, width=max(1, int(width * SS)) if outline else 0)
    def stroke(self, pts, color, w0, w1=None):
        """Brush stroke with tapering width (pen pressure)."""
        w1 = w0 if w1 is None else w1
        dense = []
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            n = max(2, int(math.hypot(x1 - x0, y1 - y0) * SS / 2))
            for k in range(n):
                t = k / n; dense.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
        dense.append(pts[-1])
        for i, p in enumerate(dense):
            t = i / max(1, len(dense) - 1)
            r = (w0 + (w1 - w0) * t) * 0.5
            self.circle(p, max(0.4, r), color)
    def wash(self, mask_pts, color, seed, strength=40, scale=18):
        """Watercolour-like fill: base colour modulated by smooth noise, clipped to a polygon."""
        m = Image.new("L", self.img.size, 0)
        ImageDraw.Draw(m).polygon([self.P(p) for p in mask_pts], fill=255)
        n = smooth_noise(self.img.size[0], self.img.size[1], scale * SS, seed)
        base = np.zeros((self.img.size[1], self.img.size[0], 4), np.float32)
        for c in range(3):
            base[..., c] = np.clip(color[c] + (n - 0.5) * strength, 0, 255)
        base[..., 3] = np.array(m, np.float32)
        layer = Image.fromarray(base.astype(np.uint8), "RGBA")
        self.img.alpha_composite(layer)
    def paint(self, pts, color, seed, shade=0.35, pool=0.35, mottle=22, scale=22, alpha=1.0, light=(-0.55, -0.85)):
        """Watercolour fill: lit from the top-left, pigment pooling darker at the edges, mottled."""
        W, H = self.img.size
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).polygon([self.P(p) for p in pts], fill=255)
        M = np.array(m)
        if M.max() == 0:
            return
        ys, xs = np.nonzero(M)
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        sub = M[y0:y1 + 1, x0:x1 + 1]
        dist = cv2.distanceTransform((sub > 0).astype(np.uint8), cv2.DIST_L2, 5)
        edge = np.exp(-dist / (5.0 * SS))
        hh, ww = sub.shape
        gy, gx = np.mgrid[0:hh, 0:ww].astype(np.float32)
        u = -((gx / max(ww, 1) - 0.5) * light[0] + (gy / max(hh, 1) - 0.5) * light[1])  # >0 facing the light
        n = smooth_noise(ww, hh, scale * SS, seed)
        fine = smooth_noise(ww, hh, 2 * SS, seed + 1)
        out = np.zeros((hh, ww, 4), np.float32)
        for c in range(3):
            v = color[c] * (1.0 + shade * u) * (1.0 - pool * edge) + (n - 0.5) * mottle + (fine - 0.5) * 8
            out[..., c] = np.clip(v, 0, 255)
        out[..., 3] = (sub / 255.0) * np.clip(alpha * (0.94 + 0.06 * n), 0, 1) * 255
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        layer.paste(Image.fromarray(out.astype(np.uint8), "RGBA"), (int(x0), int(y0)))
        self.img.alpha_composite(layer)
    def ink_outline(self, pts, w, seed, color=INK):
        """Outline with reed-pen pressure: width swells and thins along the contour."""
        rnd = random.Random(seed)
        n = len(pts)
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]
            k = 0.55 + 0.9 * abs(math.sin(i * 0.7 + seed)) * rnd.uniform(0.8, 1.1)
            self.stroke([a, b], color, w * k, w * k * rnd.uniform(0.7, 1.0))
    def save(self, path, size=None):
        im = self.img.resize((self.w, self.h), Image.LANCZOS)
        if size: im = im.resize(size, Image.LANCZOS)
        im.save(out(path))
        return im

def rot(p, c, a):
    s, co = math.sin(a), math.cos(a)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * co - y * s, c[1] + x * s + y * co)

# ---------------------------------------------------------------- مِداد
MW, MH = 192, 288  # frame size; in game shown at 0.5 (96x144), feet at bottom centre

def midad(pose, seed):
    cv = Canvas(MW, MH)
    lean = pose.get("lean", 0.0); bob = pose.get("bob", 0.0); swing = pose.get("swing", 0.0)
    arm = pose.get("arm", -0.4); eye = pose.get("eye", 7.0); squash = pose.get("squash", 1.0)
    glow = pose.get("glow", False); hurt = pose.get("hurt", False); wisp = pose.get("wisp", 0.0)
    feet = (96, 282)
    top = 282 - 250 * squash + bob
    pivot = feet
    def R(p): return rot(p, pivot, lean)
    # trailing ink wisps (evaporating edges)
    rnd = random.Random(seed)
    for i in range(7):
        y = top + 80 + i * 22
        x = 96 - 40 - rnd.uniform(10, 34) - wisp * 18
        cv.stroke([R((x + 22, y)), R((x + 8, y - 6)), R((x, y - 14))], INK_SOFT + (120,), 4, 0.5)
    # cloak (parchment strips) — hem swings with movement
    hem_y = 276
    shoulders_y = top + 96 * squash
    cloak = [R((70, shoulders_y)), R((122, shoulders_y)), R((140 + swing * 10, hem_y - 8)), R((52 + swing * 10, hem_y - 8))]
    cv.paint(jitter_poly(cloak, 1.6, seed), PARCH, seed, shade=0.4, pool=0.3)
    # torn strips at the hem
    for i in range(5):
        x = 56 + i * 19 + swing * 10
        l = 18 + (i * 7 + seed) % 12
        sw = swing * (8 + i * 2)
        cv.poly(jitter_poly([R((x, hem_y - 12)), R((x + 15, hem_y - 12)), R((x + 13 + sw, hem_y + l - 10)), R((x + 3 + sw, hem_y + l - 14))], 1.0, seed + i, 3), PARCH_D)
    # faint script on the cloak
    for i in range(5):
        y = shoulders_y + 26 + i * 26
        pts = [R((72 + k * 9 + swing * i * 2, y + math.sin(k * 1.7 + i) * 3)) for k in range(6)]
        cv.stroke(pts, (120, 96, 70, 150), 2.2, 1.0)
    cv.ink_outline(jitter_poly(cloak, 1.2, seed + 9, 3), 3.2, seed)
    # ink body (neck and chest visible above the cloak)
    body = [R((78, shoulders_y + 10)), R((114, shoulders_y + 10)), R((108, top + 64)), R((84, top + 64))]
    cv.paint(jitter_poly(body, 1.2, seed + 2), INK if not hurt else (180, 180, 200), seed + 2, shade=0.9, pool=-0.4, mottle=10)
    # head: an ink drop
    hc = R((96 + lean * 10, top + 40))
    head = [(hc[0] + math.cos(a) * 34 * (1.0 + 0.08 * math.sin(a * 3 + seed)), hc[1] + math.sin(a) * 36) for a in np.linspace(0, 2 * math.pi, 28, endpoint=False)]
    head = [(x, y - max(0, (hc[1] - y)) * 0.25) for x, y in head]
    if glow:
        cv.circle(hc, 50, (240, 210, 110, 90))
    cv.paint(head, INK if not hurt else (200, 200, 220), seed + 4, shade=1.1, pool=-0.5, mottle=8)
    cv.ink_outline(head, 2.6, seed + 4)
    # wet ink gloss on the upper-left of the drop
    cv.stroke([(hc[0] - 22 + k * 6, hc[1] - 20 - math.sin(k / 5 * math.pi) * 8) for k in range(6)], (150, 160, 220, 170), 4, 1.5)
    # the white dot face
    cv.circle((hc[0] + 8, hc[1] - 2), eye, WHITE)
    # quill arm
    sh = R((112, shoulders_y + 22))
    hand = (sh[0] + math.cos(arm) * 46, sh[1] + math.sin(arm) * 46)
    cv.stroke([sh, hand], INK, 11, 8)
    tip = (hand[0] + math.cos(arm - 0.9) * 70, hand[1] + math.sin(arm - 0.9) * 70)
    cv.stroke([hand, tip], (200, 186, 150), 5, 2)
    vane = [(hand[0] + (tip[0] - hand[0]) * t + math.cos(arm + 0.7) * 9 * math.sin(t * math.pi), hand[1] + (tip[1] - hand[1]) * t + math.sin(arm + 0.7) * 9 * math.sin(t * math.pi)) for t in np.linspace(0.3, 1.0, 8)]
    cv.stroke(vane, (232, 222, 196), 4, 1)
    cv.circle(tip, 3, INK)
    return cv

def make_midad():
    anims = {
        "idle": [dict(bob=b, arm=-0.5 + b * 0.02, swing=b * 0.05) for b in (0, -2, -3, -2)],
        "run": [dict(lean=0.12, bob=-abs(math.sin(i / 8 * math.tau)) * 8, swing=-1.0 + 0.6 * math.sin(i / 8 * math.tau), arm=-0.2 + 0.3 * math.sin(i / 8 * math.tau + 1), wisp=1.0) for i in range(8)],
        "jump": [dict(squash=1.04, swing=0.4, arm=-1.1), dict(squash=1.02, swing=0.2, arm=-1.3)],
        "fall": [dict(squash=0.98, swing=-0.6, arm=-0.2, wisp=1.5), dict(squash=0.98, swing=-0.8, arm=-0.1, wisp=2.0)],
        "attack": [dict(arm=-2.2, lean=-0.05), dict(arm=0.2, lean=0.15, swing=0.3), dict(arm=0.6, lean=0.1, swing=0.2)],
        "attack_down": [dict(arm=1.6, squash=0.96, swing=0.3)],
        "read": [dict(eye=4, glow=True, arm=-0.9), dict(eye=4, glow=True, arm=-0.9, bob=-2)],
        "hurt": [dict(hurt=True, lean=-0.2, arm=-1.6, swing=0.6)],
    }
    for name, poses in anims.items():
        for i, p in enumerate(poses):
            midad(p, 11 + i).save(f"Characters/Midad/{name}_{i}.png")
    return anims

# ---------------------------------------------------------------- عُثّ الهامش
TW, TH = 224, 112  # shown at 0.5 -> 112x56 (body 96x48)

def moth(phase, mode, seed):
    cv = Canvas(TW, TH)
    cx, cy = 112, 70
    if mode in ("curl", "roll"):
        a0 = phase * math.tau / 4
        cv.circle((cx, cy - 4), 46, PARCH, INK, 3)
        for k in range(4):
            a = a0 + k * math.tau / 4
            cv.stroke([(cx + math.cos(a) * 12, cy - 4 + math.sin(a) * 12), (cx + math.cos(a + 0.6) * 40, cy - 4 + math.sin(a + 0.6) * 40)], (120, 96, 70), 4, 1.5)
        cv.circle((cx, cy - 4), 14, (40, 44, 110) if mode == "roll" else (60, 60, 120))
        return cv
    flip = mode == "flipped"
    segs = 6
    for i in range(segs):
        x = cx - 70 + i * 28
        wob = math.sin(phase * 1.6 + i) * 4
        y = cy + wob * (0.5 if mode != "eat" else 1.0)
        cv.ellipse((x, y), 24, 22, tuple(max(0, c - (i % 2) * 14) for c in PARCH), INK, 2.5)
        cv.stroke([(x - 8, y - 12), (x + 4, y + 10)], (130, 104, 76), 2.5, 1)
        # little legs
        lx = x + math.sin(phase * 2 + i) * 4
        cv.stroke([(lx, y + 18), (lx - 6, y + 30)], INK, 3, 1.5)
    # ink sac (weak point) on the back, or belly-up when flipped
    sy = cy + (24 if flip else -24)
    cv.ellipse((cx + 6, sy), 26, 18 + math.sin(phase) * 2, (46, 56, 150, 230) if not flip else (70, 90, 230, 255), INK, 2.5)
    cv.ellipse((cx - 2, sy - 5), 8, 5, (180, 190, 255, 160))
    # head and antennae
    hx = cx + 92
    cv.circle((hx, cy - 2), 18, INK_SOFT, INK, 2)
    cv.circle((hx + 6, cy - 6), 4, WHITE)
    for k in (-1, 1):
        cv.stroke([(hx + 4, cy - 14), (hx + 20, cy - 40 + k * 6 + math.sin(phase * 3) * 4), (hx + 34, cy - 46 + k * 10)], INK, 3, 1)
    if mode == "eat":
        for k in range(3):
            cv.circle((hx + 22 + k * 6, cy + 14 + ((phase + k) % 3) * 4), 3, INK)
    return cv

def make_moth():
    for i in range(6): moth(i, "crawl", 30 + i).save(f"Enemies/MarginMoth/crawl_{i}.png")
    for i in range(4): moth(i, "eat", 40 + i).save(f"Enemies/MarginMoth/eat_{i}.png")
    for i in range(2): moth(i, "curl", 50 + i).save(f"Enemies/MarginMoth/curl_{i}.png")
    for i in range(4): moth(i, "roll", 60 + i).save(f"Enemies/MarginMoth/roll_{i}.png")
    for i in range(2): moth(i, "flipped", 70 + i).save(f"Enemies/MarginMoth/flipped_{i}.png")

# ---------------------------------------------------------------- الخطّاط الأعمى
BW, BH = 640, 880  # shown at 0.5 -> 320x440 (body 220x400, room for arms)

def boss(pose, seed):
    cv = Canvas(BW, BH)
    raise_ = pose.get("raise", 0.0); bob = pose.get("bob", 0.0); step = pose.get("step", 0.0)
    slam = pose.get("slam", 0.0); dead = pose.get("dead", False); stun = pose.get("stun", False)
    ox = 320; feet = 870
    if dead:
        body = [(120, feet), (560, feet), (520, feet - 170), (160, feet - 150)]
        cv.paint(jitter_poly(body, 3, seed), (60, 50, 46), seed, shade=0.5, pool=0.35, mottle=14, scale=40)
        cv.poly(jitter_poly(body, 2, seed + 1), None, INK, 4)
        cv.poly([(400, feet - 220), (520, feet - 220), (520, feet - 150), (400, feet - 150)], (28, 28, 60), GOLD, 3)
        for k in range(6):
            cv.stroke([(330 + k * 30, feet - 10), (300 + k * 34, feet + 4)], (20, 20, 50), 10, 2)
        return cv
    top = 90 + bob
    hunch = 70
    # robe: wide hunched shoulders thrown forward, a hump on the back, tattered flaring hem
    hem = []
    for i in range(13):
        x = ox - 175 + i * (330 / 12) + step * 14
        hem.append((x, feet - (0 if i % 2 == 0 else 26 + (i * 7 + seed) % 14)))
    robe = hem + [(ox + 160 - step * 10, feet - 30), (ox + 172, top + 470), (ox + 188, top + 310), (ox + 128, top + 210),
            (ox + 40, top + 150), (ox - 40, top + 104), (ox - 128, top + 150), (ox - 182, top + 300), (ox - 196, feet - 40)]
    robe = hem[::-1][-1:] + robe
    cv.paint(jitter_poly(robe, 2.5, seed, 3), (58, 46, 42), seed, shade=0.55, pool=0.35, mottle=16, scale=40)
    # folds: long tapering ink strokes following the hunch
    for k in range(6):
        fx = ox - 130 + k * 50
        cv.stroke([(fx + hunch * 0.6, top + 170 + k * 6), (fx + 14, top + 430), (fx - 4 + step * 10, feet - 30)], (26, 20, 18, 210), 8, 2)
    # scrolls tied to the back
    for i in range(3):
        y = top + 230 + i * 100
        x0 = ox - 190 - i * 4
        scroll = [(x0, y), (x0 + 120, y - 24), (x0 + 128, y + 10), (x0 + 8, y + 34)]
        cv.paint(scroll, PARCH, seed + 20 + i, shade=0.5, pool=0.3)
        cv.ink_outline(scroll, 2.4, seed + i)
        cv.circle((x0 + 2, y + 17), 16, PARCH_D, INK, 2.5)
        for k in range(4):
            cv.stroke([(x0 + 24 + k * 22, y + 2 - k * 4), (x0 + 36 + k * 22, y + 8 - k * 4)], (110, 90, 70), 2, 1)
        cv.stroke([(x0 + 60, y - 10), (x0 + 70, y + 30)], RED, 4, 4)
    cv.ink_outline(jitter_poly(robe, 1.5, seed + 3, 2), 4.2, seed + 3)
    # head: upside-down inkwell with gold rim, eyes stitched shut with gold thread
    hc = (ox + 128, top + 150)   # pushed forward and hanging below the hump: a hunched reader
    cv.stroke([(ox + 60, top + 190), (hc[0] - 10, hc[1] + 40)], (40, 32, 30), 46, 34)
    jar = [(hc[0] - 72, hc[1] - 54), (hc[0] + 72, hc[1] - 54), (hc[0] + 60, hc[1] + 40), (hc[0] - 60, hc[1] + 40)]
    cv.paint(jar, (34, 40, 96), seed + 5, shade=0.9, pool=0.2, mottle=12)
    cv.stroke([(hc[0] - 52, hc[1] - 40), (hc[0] - 40, hc[1] + 20)], (170, 190, 255, 150), 7, 2)   # glass highlight
    cv.poly(jar, None, GOLD, 4)
    cv.poly([(hc[0] - 34, hc[1] + 40), (hc[0] + 34, hc[1] + 40), (hc[0] + 26, hc[1] + 66), (hc[0] - 26, hc[1] + 66)], (24, 24, 52), GOLD, 3)
    for ex in (-30, 26):
        cv.stroke([(hc[0] + ex - 18, hc[1] - 6), (hc[0] + ex + 18, hc[1] - 6)], GOLD, 4, 4)
        for k in range(4):
            x = hc[0] + ex - 14 + k * 9
            cv.stroke([(x, hc[1] - 14), (x + 3, hc[1] + 2)], GOLD, 2.5, 2.5)
    # dripping ink from the open mouth of the inkwell
    for k in range(3):
        cv.stroke([(hc[0] - 14 + k * 14, hc[1] + 66), (hc[0] - 14 + k * 14, hc[1] + 92 + (k * 17 + seed) % 30)], (30, 40, 120), 7, 2)
    # arms with reed pens
    for side, phase in ((1, 0.0), (-1, 0.5)):
        sh = (ox + 70 + side * 60, top + 225)
        lift = raise_ * (1.0 if side == 1 else 0.6) - slam * 0.8
        hand = (sh[0] + side * 160, sh[1] + 150 - lift * 260)
        elbow = ((sh[0] + hand[0]) / 2 + side * 30, (sh[1] + hand[1]) / 2 + 40)
        cv.stroke([sh, elbow, hand], (40, 32, 30), 30, 20)
        pen_tip = (hand[0] + side * 110, hand[1] + 70 - lift * 140)
        cv.stroke([hand, pen_tip], (196, 170, 104), 14, 6)
        cv.stroke([(pen_tip[0] - side * 6, pen_tip[1] - 6), pen_tip], INK, 6, 2)
    if stun:
        for k in range(3):
            a = k * math.tau / 3 + seed
            cv.circle((hc[0] + math.cos(a) * 90, hc[1] - 90 + math.sin(a) * 18), 10, GOLD)
    return cv

def make_boss():
    sets = {
        "idle": [dict(bob=b) for b in (0, -4, -6, -4)],
        "walk": [dict(bob=-abs(math.sin(i / 6 * math.tau)) * 10, step=math.sin(i / 6 * math.tau)) for i in range(6)],
        "raise": [dict(raise_=r) for r in (0.3, 0.7, 1.0)],
        "slam": [dict(slam=0.6), dict(slam=1.0, bob=8)],
        "stunned": [dict(stun=True, bob=6), dict(stun=True, bob=10)],
        "dead": [dict(dead=True)],
    }
    for name, poses in sets.items():
        for i, p in enumerate(poses):
            q = {("raise" if k == "raise_" else k): v for k, v in p.items()}
            boss(q, 90 + i).save(f"Bosses/BlindCalligrapher/{name}_{i}.png")

# ---------------------------------------------------------------- environment
def tile_textures():
    S = 192
    n1 = smooth_noise(S * 3, S * 3, 30, 3)[S:2 * S, S:2 * S]
    n2 = smooth_noise(S * 3, S * 3, 6, 4)[S:2 * S, S:2 * S]
    base = np.array([92, 70, 52], np.float32)
    img = np.zeros((S, S, 3), np.float32)
    for c in range(3):
        img[..., c] = base[c] + (n1 - 0.5) * 34 + (n2 - 0.5) * 18
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(im, "RGBA")
    rnd = random.Random(5)
    # ink hatching and paper fibres; drawn wrapped so the texture tiles seamlessly
    for _ in range(60):
        x, y = rnd.uniform(0, S), rnd.uniform(0, S)
        l = rnd.uniform(10, 26)
        for dx in (-S, 0, S):
            for dy in (-S, 0, S):
                d.line([(x + dx, y + dy), (x + dx + l, y + dy + l * 0.5)], fill=(130, 104, 80, 90), width=2)
    for _ in range(14):
        x, y = rnd.uniform(0, S), rnd.uniform(0, S)
        for dx in (-S, 0, S):
            for dy in (-S, 0, S):
                d.arc([x + dx - 10, y + dy - 6, x + dx + 10, y + dy + 6], 200, 340, fill=(48, 34, 26, 140), width=2)
    # make it tile without visible seams: blend with a half-shifted copy, weighted away from the edges
    a = np.array(im).astype(np.float32)
    b = np.roll(np.roll(a, S // 2, 0), S // 2, 1)
    r = np.abs(np.linspace(-1, 1, S, dtype=np.float32))
    w = np.maximum(r[:, None], r[None, :]) ** 2
    a = a * (1 - w[..., None]) + b * w[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(out("Environment/wall_tile.png"))
    # surface edge: torn lighter parchment with an ink line, tiles horizontally
    E = Image.new("RGBA", (S, 40), (0, 0, 0, 0)); de = ImageDraw.Draw(E, "RGBA")
    pts = [(x, 14 + 5 * math.sin(x / S * math.tau * 3) + 3 * math.sin(x / S * math.tau * 7)) for x in range(0, S + 1, 4)]
    de.polygon([(0, 0), (S, 0)] + pts[::-1], fill=(200, 176, 132, 255))
    de.line(pts, fill=(36, 26, 20, 255), width=4)
    for x in range(0, S, 24):
        de.line([(x + 6, 6), (x + 16, 2)], fill=(110, 84, 60, 200), width=2)
    E.save(out("Environment/surface_edge.png"))

def backgrounds():
    W, H = 2048, 1152
    # far: warm parchment sky, a low sun behind the page, giant faded script
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    sky = np.zeros((H, W, 3), np.float32)
    top_c = np.array([214, 196, 160], np.float32); bot_c = np.array([240, 222, 184], np.float32)
    for c in range(3):
        sky[..., c] = top_c[c] + (bot_c[c] - top_c[c]) * y
    xx, yy = np.meshgrid(np.arange(W), np.arange(H))
    sun = np.exp(-(((xx - W * 0.7) ** 2 + (yy - H * 0.62) ** 2) / (2 * 260.0 ** 2))).astype(np.float32)
    for c, k in zip(range(3), (40, 26, 0)):
        sky[..., c] += sun * k
    grain = smooth_noise(W, H, 3, 8)
    sky += (grain[..., None] - 0.5) * 14
    far = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(far, "RGBA")
    rnd = random.Random(9)
    for row in range(9):
        yb = 120 + row * 110
        x = rnd.uniform(-100, 0)
        while x < W:
            w = rnd.uniform(80, 300)
            pts = [(x + t * w, yb + 10 * math.sin(t * 6 + row) + rnd.uniform(-2, 2)) for t in np.linspace(0, 1, 12)]
            d.line(pts, fill=(150, 120, 90, 16), width=5, joint="curve")
            x += w + rnd.uniform(40, 120)
    # seamless horizontally: crossfade the edges
    a = np.array(far).astype(np.float32); bw = 160
    for i in range(bw):
        t = i / bw
        a[:, i] = a[:, i] * t + a[:, W - bw + i] * (1 - t)
    Image.fromarray(a[:, :W - bw].astype(np.uint8), "RGBA").save(out("Environment/CityOfMargins/bg_far.png"))
    # mid: page cliffs with stacked houses on their margins, silhouettes with a few lit windows
    mid = Image.new("RGBA", (W, H), (0, 0, 0, 0)); dm = ImageDraw.Draw(mid, "RGBA")
    rnd = random.Random(12)
    x = 0
    while x < W:
        w = rnd.uniform(220, 420); h = rnd.uniform(420, 760)
        col = (164, 138, 108, 120)
        dm.polygon([(x, H), (x + w * 0.1, H - h), (x + w * 0.9, H - h - rnd.uniform(-40, 40)), (x + w, H)], fill=col)
        # houses on the page edge
        hx = x + w * 0.12
        while hx < x + w * 0.85:
            hw = rnd.uniform(36, 70); hh = rnd.uniform(40, 110)
            base_y = H - h + 4
            dm.rectangle([hx, base_y - hh, hx + hw, base_y], fill=(140, 114, 90, 150))
            dm.polygon([(hx - 6, base_y - hh), (hx + hw / 2, base_y - hh - 30), (hx + hw + 6, base_y - hh)], fill=(126, 100, 78, 160))
            if rnd.random() < 0.5:
                wx = hx + hw * 0.35
                dm.rectangle([wx, base_y - hh * 0.6, wx + 10, base_y - hh * 0.6 + 14], fill=(250, 210, 120, 200))
            hx += hw + rnd.uniform(2, 12)
        # ruled lines of the page
        for k in range(6):
            ly = H - h + 140 + k * 70
            dm.line([(x + w * 0.15, ly), (x + w * 0.85, ly + rnd.uniform(-6, 6))], fill=(110, 86, 66, 50), width=3)
        x += w + rnd.uniform(-30, 40)
    mid = mid.filter(ImageFilter.GaussianBlur(1.6))
    # atmospheric haze: the lower part of the layer fades into the warm sky so it sits behind the play layer
    a = np.array(mid).astype(np.float32)
    haze = np.linspace(0.0, 0.45, H, dtype=np.float32)[:, None]
    for c, v in zip(range(3), (236, 220, 186)):
        a[..., c] = a[..., c] * (1 - haze) + v * haze
    mid = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    mid.crop((0, 0, W - 160, H)).save(out("Environment/CityOfMargins/bg_mid.png"))
    # near: hanging threads with paper tags (foreground, in front of the play layer)
    near = Image.new("RGBA", (W, H), (0, 0, 0, 0)); dn = ImageDraw.Draw(near, "RGBA")
    rnd = random.Random(21)
    for i in range(4):
        x = 200 + i * 470 + rnd.uniform(-80, 80)
        L = rnd.uniform(160, 420)
        dn.line([(x, 0), (x + rnd.uniform(-20, 20), L)], fill=(40, 30, 24, 220), width=5)
        tx, ty = x, L
        dn.polygon([(tx - 26, ty), (tx + 26, ty), (tx + 22, ty + 70), (tx - 22, ty + 66)], fill=(216, 196, 150, 235), outline=(40, 30, 24, 255))
        for k in range(3):
            dn.line([(tx - 14, ty + 16 + k * 16), (tx + 12, ty + 18 + k * 16)], fill=(90, 70, 50, 200), width=3)
    near.crop((0, 0, W - 160, H)).save(out("Environment/CityOfMargins/bg_near.png"))

def fx_and_ui():
    cv = Canvas(64, 64)
    cv.poly([(32, 4), (48, 36), (32, 60), (16, 36)], INK)
    cv.circle((26, 34), 5, (120, 130, 200, 160))
    cv.save("FX/ink_drop.png")
    cv = Canvas(48, 48); cv.circle((24, 24), 20, (200, 176, 132)); cv.circle((24, 24), 20, None, INK, 2); cv.save("FX/paper_bit.png")
    icons = {
        "jump": lambda c: c.stroke([(64, 100), (64, 34)], INK, 14, 10) or c.poly([(32, 52), (64, 18), (96, 52)], INK),
        "attack": lambda c: c.stroke([(30, 98), (98, 30)], (160, 140, 100), 12, 4) or c.stroke([(80, 30), (98, 30), (98, 48)], INK, 8, 8),
        "read": lambda c: c.ellipse((64, 64), 44, 26, None, INK, 7) or c.circle((64, 64), 13, INK),
        "cycle": lambda c: [c.stroke([(64 + math.cos(a) * 36, 64 + math.sin(a) * 36) for a in np.linspace(0.3, 2.8, 10)], INK, 9, 9),
                            c.stroke([(64 + math.cos(a) * 36, 64 + math.sin(a) * 36) for a in np.linspace(3.4, 5.9, 10)], INK, 9, 9)],
    }
    for name, fn in icons.items():
        c = Canvas(128, 128); fn(c); c.save(f"UI/icon_{name}.png")

def preview_sheet():
    """Contact sheet of everything, for review."""
    import glob
    groups = [("Characters/Midad", 0.5), ("Enemies/MarginMoth", 0.6), ("Bosses/BlindCalligrapher", 0.3)]
    rows = []
    for g, sc in groups:
        files = sorted(glob.glob(os.path.join(ROOT, g, "*.png")))
        ims = [Image.open(f) for f in files]
        ims = [i.resize((int(i.width * sc), int(i.height * sc)), Image.LANCZOS) for i in ims]
        rows.append(ims)
    W = 1800
    lines = []
    for ims in rows:
        line, x = [], 0
        for im in ims:
            if x + im.width > W: lines.append(line); line, x = [], 0
            line.append(im); x += im.width + 8
        lines.append(line)
    H = sum(max(i.height for i in l) + 16 for l in lines) + 20
    sheet = Image.new("RGBA", (W, H), (236, 224, 196, 255))
    y = 10
    for l in lines:
        x = 10
        for im in l:
            sheet.alpha_composite(im, (x, y)); x += im.width + 8
        y += max(i.height for i in l) + 16
    sheet.save("/home/claude/out/art_characters.png")

if __name__ == "__main__":
    make_midad(); make_moth(); make_boss(); tile_textures(); backgrounds(); fx_and_ui()
    os.makedirs("/home/claude/out", exist_ok=True)
    preview_sheet()
    print("art done")
