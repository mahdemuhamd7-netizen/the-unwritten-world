"""Art pass 2: clean smooth silhouettes, gradient shading, rim light, glow and atmospheric depth.
Writes the same file names and sizes as make_art.py (the game code does not change).
Run: python3 tools/make_art_v2.py
"""
import math, os, random
import numpy as np
import cv2
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art")
def out(p):
    p = os.path.join(ROOT, p); os.makedirs(os.path.dirname(p), exist_ok=True); return p
def C(h): h = h.lstrip("#"); return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0

# ---------------------------------------------------------------- geometry
def catmull(pts, closed=True, n=10):
    P = list(pts)
    if closed: P = [P[-1]] + P + [P[0], P[1]]
    else: P = [P[0]] + P + [P[-1]]
    res = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = map(np.array, (P[i - 1], P[i], P[i + 1], P[i + 2]))
        for t in np.linspace(0, 1, n, endpoint=False):
            t2, t3 = t * t, t * t * t
            res.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    if not closed: res.append(np.array(P[-2]))
    return np.array(res, np.float32)

def rot(p, c, a):
    s, co = math.sin(a), math.cos(a); x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * co - y * s, c[1] + x * s + y * co)

OUT_K = 1.0   # output resolution multiplier: geometry stays in w x h units, the PNG is (w*k) x (h*k)
_GRAIN = {}

class Paint:
    """Float RGBA canvas at supersampled resolution; shapes are smooth masks.
    k > 1 renders the same drawing at a higher output resolution (supersampling scales with it)."""
    def __init__(self, w, h, ss=4, k=None, off=(0.0, 0.0)):
        self.k = OUT_K if k is None else k
        self.off = np.array(off, np.float32)   # shifts the drawing inside a wider canvas
        ss = max(1, int(round(ss * self.k)))
        self.w, self.h, self.ss = w, h, ss
        self.W, self.H = w * ss, h * ss
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.a = np.zeros((self.H, self.W), np.float32)
    def mask(self, pts, closed=True, smooth=True):
        m = np.zeros((self.H, self.W), np.uint8)
        q = catmull(pts, closed) if smooth else np.array(pts, np.float32)
        q = ((q + self.off) * self.ss).astype(np.int32)
        if closed: cv2.fillPoly(m, [q], 255, lineType=cv2.LINE_AA)
        return m.astype(np.float32) / 255.0
    def stroke_mask(self, pts, w0, w1=None, smooth=True):
        w1 = w0 if w1 is None else w1
        q = catmull(pts, False, 12) if smooth and len(pts) > 2 else np.array(pts, np.float32)
        m = np.zeros((self.H, self.W), np.uint8)
        for i in range(len(q) - 1):
            t = i / max(1, len(q) - 2)
            w = max(1, int((w0 + (w1 - w0) * t) * self.ss))
            cv2.line(m, tuple(((q[i] + self.off) * self.ss).astype(int)), tuple(((q[i + 1] + self.off) * self.ss).astype(int)), 255, w, cv2.LINE_AA)
        return m.astype(np.float32) / 255.0
    def circle_mask(self, c, r):
        m = np.zeros((self.H, self.W), np.uint8)
        cv2.circle(m, (int((c[0] + self.off[0]) * self.ss), int((c[1] + self.off[1]) * self.ss)), int(r * self.ss), 255, -1, cv2.LINE_AA)
        return m.astype(np.float32) / 255.0
    def put(self, m, color, alpha=1.0):
        a = m * alpha
        if np.ndim(color) == 1: color = np.broadcast_to(color, (self.H, self.W, 3))
        self.rgb = self.rgb * (1 - a[..., None]) + color * a[..., None]
        self.a = self.a + a * (1 - self.a)
    def gradient(self, c0, c1, angle_deg, bbox=None):
        """Linear gradient colour field (c0 at the lit side)."""
        yy, xx = np.mgrid[0:self.H, 0:self.W].astype(np.float32)
        ang = math.radians(angle_deg)
        d = xx * math.cos(ang) + yy * math.sin(ang)
        if bbox is not None:
            x0, y0, x1, y1 = [v * self.ss for v in bbox]
            corners = [x0 * math.cos(ang) + y0 * math.sin(ang), x1 * math.cos(ang) + y0 * math.sin(ang), x0 * math.cos(ang) + y1 * math.sin(ang), x1 * math.cos(ang) + y1 * math.sin(ang)]
            lo, hi = min(corners), max(corners)
        else:
            lo, hi = d.min(), d.max()
        t = np.clip((d - lo) / max(hi - lo, 1), 0, 1)[..., None]
        return c0 * (1 - t) + c1 * t
    def shaded(self, m, light, dark, angle=45.0, rim=None, rim_w=2.0, shadow_w=6.0):
        """Cartoon cel shading: flat light colour, one hard shadow shape on the side away from the light."""
        ys, xs = np.nonzero(m > 0.01)
        if len(xs) == 0: return
        if CEL:
            self.put(m, self.grain() * light[None, None, :] if np.ndim(light) == 1 else light)
            k = max(1, int(shadow_w * 1.8 * self.ss))
            ang = math.radians(angle)
            M = np.float32([[1, 0, -math.cos(ang) * k], [0, 1, -math.sin(ang) * k]])
            shifted = cv2.warpAffine(m, M, (self.W, self.H))
            shadow = np.clip(m - shifted, 0, 1)
            shadow = (cv2.GaussianBlur(shadow, (0, 0), 0.6 * self.ss) > 0.5).astype(np.float32) * m
            self.put(cv2.GaussianBlur(shadow, (0, 0), 0.5 * self.ss), light * 0.35 + dark * 0.65)
            if rim is not None:
                k2 = max(1, int(rim_w * 0.8 * self.ss))
                M2 = np.float32([[1, 0, math.cos(ang) * k2], [0, 1, math.sin(ang) * k2]])
                edge = np.clip(m - cv2.warpAffine(m, M2, (self.W, self.H)), 0, 1)
                self.put(edge, rim, 0.8)
            # thin inner ink line around the part, so overlapping shapes read as separate pieces
            kk = max(1, int(0.9 * self.ss))
            dil = cv2.dilate((m > 0.5).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * kk + 1, 2 * kk + 1)))
            self.put(np.clip(cv2.GaussianBlur(dil.astype(np.float32), (0, 0), 0.5 * self.ss) - m, 0, 1), OUTL_INNER, 0.85)
            return
        bbox = (xs.min() / self.ss, ys.min() / self.ss, xs.max() / self.ss, ys.max() / self.ss)
        self.put(m, self.gradient(light, dark, angle, bbox))
        k = max(1, int(shadow_w * self.ss))
        ang = math.radians(angle)
        M = np.float32([[1, 0, -math.cos(ang) * k], [0, 1, -math.sin(ang) * k]])
        shifted = cv2.warpAffine(m, M, (self.W, self.H))
        core = np.clip(m - shifted, 0, 1)
        core = cv2.GaussianBlur(core, (0, 0), k * 0.6) * m
        self.put(core, dark * 0.75, 0.55)
        if rim is not None:
            k2 = max(1, int(rim_w * self.ss))
            M2 = np.float32([[1, 0, math.cos(ang) * k2], [0, 1, math.sin(ang) * k2]])
            sh2 = cv2.warpAffine(m, M2, (self.W, self.H))
            edge = np.clip(m - sh2, 0, 1)
            self.put(cv2.GaussianBlur(edge, (0, 0), 0.8 * self.ss), rim, 0.9)
    def grain(self):
        """Fine paper grain (0.95..1.05) so flat fills feel painted, not vector-flat."""
        key = (self.W, self.H)
        if key not in _GRAIN:
            r = np.random.default_rng(77)
            g = np.zeros((self.H, self.W), np.float32)
            for octave, amp in ((64, 0.5), (16, 0.3), (4, 0.2)):
                sm = r.random((self.H // (octave) + 2, self.W // (octave) + 2)).astype(np.float32)
                g += cv2.resize(sm, (self.W, self.H), interpolation=cv2.INTER_CUBIC)[: self.H, : self.W] * amp
            _GRAIN[key] = (0.95 + 0.1 * (g - g.min()) / max(g.max() - g.min(), 1e-6))[..., None]
        return _GRAIN[key]
    def outline(self, m, width, color):
        """Hand-inked outline: thicker on the shadow side (down-right), thinner where the light hits."""
        k = max(1, int(width * (1.6 if CEL else 1.0) * self.ss))
        mb = (m > 0.5).astype(np.uint8)
        dil = cv2.dilate(mb, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * k + 1, 2 * k + 1)))
        if CEL:
            sh = max(1, int(k * 0.7))
            heavy = cv2.warpAffine(cv2.dilate(mb, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * k + 1, 2 * k + 1))), np.float32([[1, 0, sh], [0, 1, sh]]), (self.W, self.H))
            dil = np.maximum(dil, heavy)
        ring = np.clip(cv2.GaussianBlur(dil.astype(np.float32), (0, 0), 0.7 * self.ss) - m, 0, 1)
        self.put(ring, color)
    def glow(self, m, color, radius, strength=1.0):
        g = cv2.GaussianBlur(m, (0, 0), radius * self.ss)
        g = np.clip(g * strength, 0, 1)
        # additive-looking glow: lighten
        self.rgb = self.rgb * (1 - g[..., None]) + color * g[..., None] + self.rgb * g[..., None] * 0.0
        self.a = self.a + g * (1 - self.a)
    def image(self):
        ow, oh = int(round(self.w * self.k)), int(round(self.h * self.k))
        rgb = cv2.resize(self.rgb, (ow, oh), interpolation=cv2.INTER_AREA)
        a = cv2.resize(self.a, (ow, oh), interpolation=cv2.INTER_AREA)
        arr = np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(a, 0, 1) * 255]).astype(np.uint8)
        return Image.fromarray(arr, "RGBA")
    def save(self, path):
        im = self.image(); im.save(out(path)); return im

CEL = True   # cartoon look: flat colour + hard shadow, thick outlines
INK = C("181a30"); INK_L = C("3a4068"); INK_RIM = C("8e9bd8")
CLOAK_L = C("f2e6c6"); CLOAK_D = C("a88c62"); CLOAK_RIM = C("fff8e4")
RED = C("a3201e"); GOLD = C("d9ac52"); WHITE = C("fbf8ef"); OUTL = C("120f1c"); OUTL_INNER = C("1e1830")

# ---------------------------------------------------------------- مِداد
MIDAD_W, MIDAD_H, MIDAD_OX, MIDAD_OY = 352, 336, 80, 32   # frame size; the 192x288 drawing is shifted 80 right, 32 down

def midad(pose, seed):
    p = Paint(MIDAD_W, MIDAD_H, 4, off=(MIDAD_OX, MIDAD_OY))
    lean = pose.get("lean", 0.0); bob = pose.get("bob", 0.0); swing = pose.get("swing", 0.0)
    arm = pose.get("arm", -0.5); eye = pose.get("eye", 1.0); squash = pose.get("squash", 1.0)
    glow = pose.get("glow", False); hurt = pose.get("hurt", False); flow = pose.get("flow", 0.0)
    feet = (96.0, 282.0)
    R = lambda q: rot(q, feet, lean)
    top = 282 - 248 * squash + bob
    sy = top + 100 * squash                     # shoulder line
    hc = R((98 + lean * 20 + pose.get("head_dx", 0.0), top + 44 + pose.get("head_dy", 0.0)))   # head centre
    # cloak: elegant bell that ends in sharp tattered points; points trail against the motion
    sw = swing * 18
    # cloak ends mid-calf so the dark legs and boots show beneath it (art direction: hero sheet)
    cloak = [R((80, sy - 4)), R((112, sy - 4)), R((128, sy + 50)), R((144 + sw * 0.5, 236)),
             R((152 + sw, 262)), R((134 + sw * 0.8, 250)), R((120 + sw * 0.9, 266)), R((104 + sw * 0.7, 252)),
             R((90 + sw * 0.8, 266)), R((76 + sw * 0.6, 250)), R((58 + sw * 0.9, 262)), R((52 + sw * 0.4, 230)), R((66, sy + 50))]
    wave = pose.get("wave", None)
    if wave is not None:   # hem ripple: each tattered point moves on its own phase (secondary motion)
        amp = pose.get("wave_amp", 1.0)
        for i in range(3, 12):
            x, y = cloak[i]
            cloak[i] = (x + math.sin(wave + i * 0.9) * 5 * amp, y + math.cos(wave + i * 1.3) * 4 * amp)
    mc = p.mask(cloak)
    # legs: thin dark legs and small pointed boots; stride swings them apart, tuck pulls them up
    stride = pose.get("stride", 0.0); tuck = pose.get("tuck", 0.0)
    legs = np.zeros_like(mc); boots = np.zeros_like(mc)
    for side in (-1, 1):
        hip = R((96 + side * 7, 238))
        foot = R((96 + side * 9 + stride * side * 16 + lean * 10, 280 - tuck * 22 - max(0.0, stride * side) * 5))
        knee = ((hip[0] + foot[0]) / 2 + 4 + tuck * 10, (hip[1] + foot[1]) / 2 - tuck * 4)
        legs = np.maximum(legs, p.stroke_mask([hip, knee, foot], 7, 6))
        boots = np.maximum(boots, p.mask([(foot[0] - 7, foot[1] - 8), (foot[0] + 5, foot[1] - 9), (foot[0] + 15, foot[1] + 1), (foot[0] - 7, foot[1] + 2)]))
    # saffron scarf: a band round the neck and two long ends that trail against the motion
    sway = pose.get("wave", 0.0) or 0.0
    scarf_wrap = p.stroke_mask([R((80, sy + 2)), R((96, sy + 6)), R((114, sy + 1))], 9, 9)
    tails = np.zeros_like(mc)
    for k, (ln, off) in enumerate(((1.0, 0.0), (0.72, 1.3))):
        L = (46 + flow * 34) * ln
        pts = [R((84 - k * 4, sy + 4))]
        for j in range(1, 6):
            t = j / 5
            # at rest the ends hang down the back; with speed they lift and stream behind
            pts.append(R((84 - k * 5 - t * L * (0.35 + 0.55 * flow), sy + 6 + t * L * (1.05 - 0.75 * flow) + swing * 6 * t + math.sin(sway * 1.5 + t * 4 + off) * 6 * t)))
        tails = np.maximum(tails, p.stroke_mask(pts, 12 - k * 2, 4))
    scarf = np.clip(scarf_wrap + tails, 0, 1)
    cord = scarf   # kept name for the drawing order below
    # head: an ink drop whose tip flicks back and up
    tip = R((hc[0] - 30 - flow * 8, hc[1] - 58))
    head = [tip, (hc[0] - 6, hc[1] - 36), (hc[0] + 26, hc[1] - 26), (hc[0] + 36, hc[1] + 2), (hc[0] + 24, hc[1] + 30),
            (hc[0] - 4, hc[1] + 38), (hc[0] - 30, hc[1] + 24), (hc[0] - 36, hc[1] - 4), (hc[0] - 30, hc[1] - 28)]
    mh = p.mask(head)
    neck = p.stroke_mask([R((96, sy + 6)), (hc[0], hc[1] + 30)], 16, 18, smooth=False)
    # sword: drawn only when the pose names a blade angle (attacks). Otherwise it rests in its
    # scabbard at the back hip, hilt forward, so it never pokes into walls; "grip" puts the hand on
    # the hilt (the first frame of the draw).
    sheathed = "blade" not in pose
    if sheathed:
        arm = pose.get("sheath_arm", 0.95 + 0.1 * math.sin(pose.get("wave", 0.0) or 0.0) - 0.55 * pose.get("stride", 0.0))
    sh = R((112, sy + 20))
    hand = (sh[0] + math.cos(arm) * 34, sh[1] + math.sin(arm) * 34)
    # scabbard: from the back hip, slanting down and back; the hilt rises forward from its mouth
    sc_mouth = R((92, sy + 62))
    sd = (math.cos(2.25), math.sin(2.25))                 # down and back
    sc_tip = (sc_mouth[0] + sd[0] * 92, sc_mouth[1] + sd[1] * 92)
    scabbard = np.zeros_like(mc); sc_band = np.zeros_like(mc)
    if sheathed:
        scabbard = p.stroke_mask([sc_mouth, ((sc_mouth[0] + sc_tip[0]) / 2 + 3, (sc_mouth[1] + sc_tip[1]) / 2), sc_tip], 6.5, 4.0)
        for t in (0.08, 0.55, 0.97):   # gold mouth, band and chape
            c = (sc_mouth[0] + sd[0] * 92 * t, sc_mouth[1] + sd[1] * 92 * t)
            sc_band = np.maximum(sc_band, p.circle_mask(c, 5.2 if t != 0.55 else 4.4))
        d = (-sd[0], -sd[1])                              # the hilt points out of the mouth, up and forward
        hand_hilt = (sc_mouth[0] + d[0] * 12, sc_mouth[1] + d[1] * 12)
        if pose.get("grip", False):
            hand = hand_hilt
        ba = math.atan2(d[1], d[0])
    else:
        ba = pose.get("blade", arm + 1.2)
        d = (math.cos(ba), math.sin(ba))
    nx, ny = -d[1], d[0]
    # arms with real shape: an ivory sleeve from the shoulder to the elbow (the cloak's own cloth),
    # an ink forearm, and a round ink hand. The back arm hangs behind the cloak and swings against
    # the stride; with the blade out it lifts back for balance.
    def arm_parts(shoulder, hand_pt, bend):
        elbow = ((shoulder[0] + hand_pt[0]) / 2 + bend[0], (shoulder[1] + hand_pt[1]) / 2 + bend[1])
        sleeve = p.stroke_mask([shoulder, elbow], 11, 9)
        fore = p.stroke_mask([elbow, hand_pt], 7.5, 6)
        fist = p.circle_mask(hand_pt, 7.6)
        return sleeve, np.clip(fore + fist, 0, 1)
    f_sleeve, f_arm = arm_parts(sh, hand, (0, 4))
    bsh = R((86, sy + 18))
    stride_ = pose.get("stride", 0.0)
    b_ang = pose.get("back_arm", (2.55 if not sheathed else 2.0 + 0.6 * stride_))
    b_hand = (bsh[0] + math.cos(b_ang) * 34, bsh[1] + math.sin(b_ang) * 34)
    b_sleeve, b_arm = arm_parts(bsh, b_hand, (-3, 3))
    marm = np.clip(f_sleeve + f_arm, 0, 1)
    barm = np.clip(b_sleeve + b_arm, 0, 1)
    # the quill-blade: a long single-edged blade with a slight curve toward its edge, a gold ink groove,
    # a guard shaped like a pen nib, a gold pommel and a short saffron tassel that hangs with gravity
    L = 90 if not sheathed else 0.0
    hilt_at = hand if not sheathed else (sc_mouth[0] + d[0] * 12, sc_mouth[1] + d[1] * 12)
    base = (hilt_at[0] + d[0] * 9, hilt_at[1] + d[1] * 9)
    def along(t, off):   # point at fraction t of the blade, offset sideways; the spine bows a little
        bow = math.sin(t * math.pi) * 5.0
        return (base[0] + d[0] * L * t + nx * (off + bow), base[1] + d[1] * L * t + ny * (off + bow))
    if not sheathed:
        edge = [along(t / 10, -5.2 + 1.4 * t / 10) for t in range(0, 10)]
        spine = [along(t / 10, 5.6 - 3.2 * t / 10) for t in range(9, -1, -1)]
        tipb = along(1.0, -2.0)
        blade = p.mask(edge + [tipb] + spine, smooth=False)
    else:
        blade = np.zeros_like(mc)
    grip = p.stroke_mask([(hilt_at[0] - d[0] * 14, hilt_at[1] - d[1] * 14), base], 4.8, 4.8, smooth=False) if not sheathed \
        else p.stroke_mask([(sc_mouth[0] + d[0] * 2, sc_mouth[1] + d[1] * 2), (sc_mouth[0] + d[0] * 18, sc_mouth[1] + d[1] * 18)], 4.8, 4.8, smooth=False)
    gc = (hilt_at[0] + d[0] * 8, hilt_at[1] + d[1] * 8) if not sheathed else (sc_mouth[0] + d[0] * 1, sc_mouth[1] + d[1] * 1)
    guard = p.mask([(gc[0] + nx * 15 - d[0] * 4, gc[1] + ny * 15 - d[1] * 4), (gc[0] + nx * 6 + d[0] * 5, gc[1] + ny * 6 + d[1] * 5),
                    (gc[0] + d[0] * 7, gc[1] + d[1] * 7), (gc[0] - nx * 6 + d[0] * 5, gc[1] - ny * 6 + d[1] * 5),
                    (gc[0] - nx * 15 - d[0] * 4, gc[1] - ny * 15 - d[1] * 4), (gc[0] - d[0] * 3, gc[1] - d[1] * 3)], smooth=False) if not sheathed \
        else p.mask([(gc[0] + nx * 11, gc[1] + ny * 11), (gc[0] + d[0] * 4, gc[1] + d[1] * 4), (gc[0] - nx * 11, gc[1] - ny * 11), (gc[0] - d[0] * 2, gc[1] - d[1] * 2)], smooth=False)
    pend = (hilt_at[0] - d[0] * 17, hilt_at[1] - d[1] * 17) if not sheathed else (sc_mouth[0] + d[0] * 21, sc_mouth[1] + d[1] * 21)
    pc_ = pend
    pommel = p.circle_mask(pc_, 4.4)
    tassel = p.stroke_mask([pc_, (pc_[0] - d[0] * 6 + 2, pc_[1] + 10), (pc_[0] - d[0] * 8 + 5 - swing * 4, pc_[1] + 22)], 3.2, 1.2)
    mq = np.clip(blade + grip + guard + pommel + tassel + scabbard + sc_band, 0, 1)
    mv = np.zeros_like(mc)
    # --- silhouette outline first (one clean dark line around everything)
    union = np.clip(mc + mh + neck + marm + barm + mq + legs + boots + scarf, 0, 1)
    if glow:
        p.glow(mh, C("f1d27a"), 18, 1.4)
    p.outline(union, 2.2, OUTL)
    p.shaded(legs, INK_L, INK, 50); p.shaded(boots, C("2a2440"), C("120f1c"), 50)
    # back arm first, so the cloak covers its root
    p.shaded(b_sleeve, CLOAK_D, C("7d6646"), 50)
    p.outline(barm, 1.6, OUTL)
    p.shaded(b_arm, INK_L, INK, 50)
    if sheathed:   # dark lacquered scabbard with gold fittings, mostly behind the cloak
        p.shaded(scabbard, C("3a2f52"), C("1b1530"), 50, C("7c6fa8"), 1.0, 4)
        p.shaded(sc_band, C("f6cd68"), C("a87418"), 40)
    ink = INK if not hurt else C("d8dcf0")
    p.shaded(neck, INK_L, ink, 50)
    p.shaded(mc, CLOAK_L if not hurt else WHITE, CLOAK_D, 55, CLOAK_RIM, 2.2, 10)
    # faint script on the cloak: thin ink strokes following its curve
    rnd = random.Random(seed)
    for fx, hx in ((88, 76 + sw * 0.6), (100, 104 + sw * 0.7), (110, 128 + sw * 0.8)):
        fold = p.stroke_mask([R((fx, sy + 30)), R(((fx + hx) / 2 + 4, 215)), R((hx, 268))], 2.6, 0.8)
        p.put(fold * mc, C("6e5636"), 0.9)
    for i in range(2):
        y = sy + 60 + i * 50
        line = [R((74 + k * 12 + swing * i * 2, y + math.sin(k * 1.3 + i) * 2.5)) for k in range(5)]
        p.put(p.stroke_mask(line, 1.4, 0.6) * mc, C("8a7350"), 0.45)
    p.shaded(scarf, C("f2bd4e"), C("b8781e"), 45, C("ffe6a0"), 1.6, 8)
    p.outline(marm, 1.8, OUTL)   # an ink contour lifts the arm off the cloak behind it
    p.shaded(f_sleeve, CLOAK_L if not hurt else WHITE, CLOAK_D, 55, CLOAK_RIM, 1.6, 6)
    p.shaded(f_arm, INK_L, ink, 50, INK_RIM, 1.2, 5)
    p.shaded(mh, INK_L, ink, 50, INK_RIM, 2.0, 12)
    # glossy wet highlight and the white dot face
    p.put(p.stroke_mask([(hc[0] - 24, hc[1] - 14), (hc[0] - 16, hc[1] - 26), (hc[0] - 4, hc[1] - 30)], 4, 1.2), C("c9d2ff"), 0.85)
    # "look": 1 = eye toward the front (facing), 0 = straight out of the page, -1 = glancing back
    ex = 10 * pose.get("look", 1.0) + (1 - abs(pose.get("look", 1.0))) * 0.0
    p.glow(p.circle_mask((hc[0] + ex, hc[1] - 2), 7.5 * max(eye, 0.3)), C("fff4d6"), 6, 0.55)   # the eye glows softly
    p.put(p.circle_mask((hc[0] + ex, hc[1] - 2), 7.5 * eye), WHITE)
    p.put(p.circle_mask((hc[0] + ex + 2, hc[1] - 5), 2.2 * eye), C("ffffff"))
    if not sheathed:
        p.shaded(blade, C("eef1fa"), C("7d86a6"), 60, C("ffffff"), 1.4, 5)
        p.put(p.stroke_mask([along(t / 8, -4.4) for t in range(1, 9)], 1.3, 0.5) * blade, C("ffffff"), 0.95)          # bright cutting edge
        p.put(p.stroke_mask([along(t / 10, 1.6) for t in range(1, 8)], 1.6, 0.6) * blade, C("e8b64a"), 0.95)       # gold ink groove
        p.put(p.circle_mask(along(0.08, 1.6), 2.4), C("1a1530"))                                                      # ink drop where the groove starts
    p.put(grip, C("2a1e3a"))
    for k in range(3 if not sheathed else 0):   # gold wire binding on the grip
        c = (hand[0] - d[0] * (10 - k * 5), hand[1] - d[1] * (10 - k * 5))
        p.put(p.stroke_mask([(c[0] + nx * 4.6, c[1] + ny * 4.6), (c[0] - nx * 4.6, c[1] - ny * 4.6)], 1.2, 1.2, smooth=False), C("e8b64a"))
    p.shaded(guard, C("f6cd68"), C("a87418"), 40, C("fff0c0"), 1.0, 4); p.shaded(pommel, C("f6cd68"), C("a87418"), 40)
    p.shaded(tassel, C("f2bd4e"), C("b8781e"), 45)
    # evaporating ink motes behind him
    for i in range(int(4 + flow * 6)):
        c = R((50 - rnd.uniform(0, 30) - flow * 20, top + 70 + rnd.uniform(0, 140)))
        p.put(p.circle_mask(c, rnd.uniform(1.2, 3.2)), INK_L, rnd.uniform(0.35, 0.8))
    return p

def make_midad():
    T = math.tau
    anims = {
        "idle": [dict(bob=b, arm=-0.55 + b * 0.02, swing=b * 0.04) for b in (0, -1.5, -2.5, -1.5)],
        "run": [dict(lean=0.1, bob=-abs(math.sin(i / 8 * T)) * 7, swing=-1.0 + 0.5 * math.sin(i / 8 * T), arm=-0.25 + 0.25 * math.sin(i / 8 * T + 1), flow=1.0) for i in range(8)],
        "jump": [dict(squash=1.03, swing=0.5, arm=-1.1, flow=0.5), dict(squash=1.02, swing=0.3, arm=-1.25, flow=0.4)],
        "fall": [dict(squash=0.99, swing=-0.7, arm=-0.2, flow=1.3), dict(squash=0.99, swing=-0.9, arm=-0.1, flow=1.6)],
        "attack": [dict(arm=-2.2, lean=-0.05, flow=0.4), dict(arm=0.25, lean=0.14, swing=0.4, flow=0.8), dict(arm=0.6, lean=0.1, swing=0.25, flow=0.6)],
        "attack_down": [dict(arm=1.65, squash=0.97, swing=0.4, flow=0.6)],
        "read": [dict(eye=0.6, glow=True, arm=-0.9), dict(eye=0.6, glow=True, arm=-0.9, bob=-1.5)],
        "hurt": [dict(hurt=True, lean=-0.18, arm=-1.6, swing=0.7, flow=1.0)],
    }
    for name, poses in anims.items():
        for i, q in enumerate(poses):
            midad(q, 11 + i).save(f"Characters/Midad/{name}_{i}.png")

# ---------------------------------------------------------------- عُثّ الهامش
MOTH_W, MOTH_H, MOTH_OX = 256, 128, 16   # room for the antennae; ground line stays at y=100

def moth(phase, mode, seed):
    p = Paint(MOTH_W, MOTH_H, 4, off=(MOTH_OX, 0))
    cx, cy = 104.0, 72.0
    PAR_L, PAR_D = C("efe2c2"), C("a58a62")
    if mode in ("curl", "roll"):
        m = p.circle_mask((cx + 8, cy - 4), 40)
        p.outline(m, 2.2, OUTL); p.shaded(m, PAR_L, PAR_D, 50, CLOAK_RIM, 2, 10)
        a0 = phase * math.tau / 4
        for k in range(5):
            a = a0 + k * math.tau / 5
            seg = p.stroke_mask([(cx + 8 + math.cos(a) * 10, cy - 4 + math.sin(a) * 10), (cx + 8 + math.cos(a + 0.5) * 36, cy - 4 + math.sin(a + 0.5) * 36)], 2.2, 0.8)
            p.put(seg * m, C("7a6446"), 0.8)
        sac = p.circle_mask((cx + 8, cy - 4), 13)
        p.shaded(sac, C("6f86ff"), C("2a3a9a"), 45, C("c8d4ff"), 1.5, 6)
        return p
    flip = mode == "flipped"
    segs = []
    for i in range(6):
        x = cx - 64 + i * 24
        y = cy + math.sin(phase * 1.6 + i) * 3
        r = 18 + (2.5 if 1 <= i <= 4 else 0)
        segs.append(p.circle_mask((x, y), r))
    head = p.circle_mask((cx + 84, cy - 2), 15)
    union = np.clip(sum(segs) + head, 0, 1)
    legs = np.zeros_like(union)
    for i in range(6):
        lx = cx - 64 + i * 24 + math.sin(phase * 2 + i) * 4
        legs = np.maximum(legs, p.stroke_mask([(lx, cy + 14), (lx - 6, cy + 24), (lx - 10, cy + 30)], 2.2, 0.8))
    ant = np.maximum(p.stroke_mask([(cx + 90, cy - 12), (cx + 104, cy - 34 + math.sin(phase * 3) * 3), (cx + 118, cy - 42)], 2, 0.6),
                     p.stroke_mask([(cx + 86, cy - 14), (cx + 96, cy - 40), (cx + 106, cy - 50 + math.sin(phase * 3 + 1) * 3)], 2, 0.6))
    p.outline(np.clip(union + legs + ant, 0, 1), 2.0, OUTL)
    p.put(legs, OUTL); p.put(ant, OUTL)
    for i, m in enumerate(segs):
        p.shaded(m, PAR_L if i % 2 == 0 else C("e4d4ae"), PAR_D, 55, CLOAK_RIM, 1.6, 7)
        p.put(p.stroke_mask([(cx - 64 + i * 24 - 4, cy - 12), (cx - 64 + i * 24 + 2, cy + 12)], 1.4, 0.6) * m, C("7a6446"), 0.6)
    p.shaded(head, INK_L, INK, 50, INK_RIM, 1.4, 6)
    p.put(p.circle_mask((cx + 90, cy - 6), 3.5), WHITE)
    sy_ = cy + (20 if flip else -20)
    sac = p.mask([(cx - 22, sy_), (cx, sy_ - 16 - math.sin(phase) * 2), (cx + 28, sy_ - 10), (cx + 34, sy_ + 4), (cx + 8, sy_ + 14), (cx - 18, sy_ + 10)]) if not flip else p.circle_mask((cx + 6, sy_), 18)
    p.outline(sac, 1.6, OUTL)
    p.shaded(sac, C("7d93ff") if flip else C("5b70e0"), C("23308a"), 45, C("d0daff"), 1.4, 6)
    p.glow(sac, C("8ea0ff"), 6, 0.35 if flip else 0.15)
    if mode == "eat":
        for k in range(3):
            p.put(p.circle_mask((cx + 104 + k * 6, cy + 10 + ((phase + k) % 3) * 4), 2.4), INK)
    return p

def make_moth():
    for i in range(6): moth(i, "crawl", 30 + i).save(f"Enemies/MarginMoth/crawl_{i}.png")
    for i in range(4): moth(i, "eat", 40 + i).save(f"Enemies/MarginMoth/eat_{i}.png")
    for i in range(2): moth(i, "curl", 50 + i).save(f"Enemies/MarginMoth/curl_{i}.png")
    for i in range(4): moth(i, "roll", 60 + i).save(f"Enemies/MarginMoth/roll_{i}.png")
    for i in range(2): moth(i, "flipped", 70 + i).save(f"Enemies/MarginMoth/flipped_{i}.png")

# ---------------------------------------------------------------- الخطّاط الأعمى
def boss(pose, seed):
    p = Paint(640, 880, 2)
    raise_ = pose.get("raise", 0.0); bob = pose.get("bob", 0.0); step = pose.get("step", 0.0)
    slam = pose.get("slam", 0.0); dead = pose.get("dead", False); stun = pose.get("stun", False)
    ROBE_L, ROBE_D, ROBE_RIM = C("5a4a44"), C("1c1517"), C("a8928a")
    feet = 870.0; ox = 300.0
    if dead:
        body = [(110, feet), (200, feet - 120), (330, feet - 170), (470, feet - 140), (560, feet - 40), (580, feet)]
        m = p.mask(body); p.outline(m, 3, OUTL); p.shaded(m, ROBE_L, ROBE_D, 50, ROBE_RIM, 2.5, 18)
        jar = p.mask([(430, feet - 230), (540, feet - 210), (520, feet - 130), (420, feet - 150)])
        p.outline(jar, 2.5, OUTL); p.shaded(jar, C("3e4ea8"), C("141a44"), 40, C("9fb2ff"), 2, 10)
        spill = p.mask([(380, feet - 6), (470, feet - 40), (600, feet - 20), (620, feet), (380, feet + 2)])
        p.shaded(spill, C("2c3a96"), C("10153a"), 0); p.glow(spill, C("4a62ff"), 10, 0.3)
        return p
    top = 70 + bob
    # silhouette: a tall hunched reader. Hump high at the back, shoulders thrown forward, long tattered tails
    sw = step * 16
    robe = [(ox - 70, top + 90), (ox + 40, top + 120), (ox + 140, top + 190), (ox + 190, top + 300), (ox + 196, top + 470),
            (ox + 170 - sw, feet - 30), (ox + 140 - sw, feet), (ox + 104 - sw, feet - 34), (ox + 64, feet + 4), (ox + 24, feet - 30),
            (ox - 20 + sw, feet + 2), (ox - 62 + sw, feet - 36), (ox - 110 + sw, feet + 4), (ox - 150 + sw, feet - 40),
            (ox - 200 + sw * 1.4, feet - 10), (ox - 196, top + 520), (ox - 170, top + 320), (ox - 140, top + 160)]
    mr = p.mask(robe)
    hc = (ox + 150, top + 158)
    neck = p.stroke_mask([(ox + 70, top + 150), (ox + 112, top + 166), (hc[0] - 8, hc[1] + 30)], 40, 30)
    jar = p.mask([(hc[0] - 70, hc[1] - 58), (hc[0] + 66, hc[1] - 64), (hc[0] + 58, hc[1] + 34), (hc[0] + 26, hc[1] + 54), (hc[0] - 30, hc[1] + 54), (hc[0] - 60, hc[1] + 38)])
    mouth = p.mask([(hc[0] - 34, hc[1] + 48), (hc[0] + 30, hc[1] + 48), (hc[0] + 22, hc[1] + 74), (hc[0] - 24, hc[1] + 74)], smooth=False)
    arms = []
    for side in (1, -1):
        sh = (ox + 60 + side * 70, top + 230)
        lift = raise_ * (1.0 if side == 1 else 0.65) - slam * 0.9
        el = (sh[0] + side * 110, sh[1] + 110 - lift * 150)
        hand = (el[0] + side * 70, el[1] + 120 - lift * 200)
        tipp = (hand[0] + side * 130, hand[1] + 40 - lift * 170)
        arms.append((p.stroke_mask([sh, el, hand], 40 if side == 1 else 26, 12), p.stroke_mask([hand, tipp], 12, 3, smooth=False), tipp))
    scrolls = [p.mask([(ox - 200 - i * 6, top + 250 + i * 90), (ox - 80, top + 226 + i * 90), (ox - 72, top + 262 + i * 90), (ox - 194 - i * 6, top + 286 + i * 90)]) for i in range(3)]
    # a heavy cowl wraps the neck and ties the hanging head to the hunched shoulders
    cowl = p.mask([(ox - 20, top + 110), (ox + 80, top + 120), (hc[0] - 30, hc[1] + 20), (hc[0] + 40, hc[1] + 56),
                   (hc[0] + 30, hc[1] + 96), (ox + 170, top + 300), (ox + 90, top + 290), (ox + 10, top + 220)])
    union = np.clip(mr + neck + cowl + jar + mouth + sum(a[0] + a[1] for a in arms) + sum(scrolls), 0, 1)
    p.outline(union, 3.0, OUTL)
    # back arm first (darker), then robe, scrolls, front arm, head
    back_arm = arms[1]
    p.shaded(back_arm[0], C("3a2e2c"), ROBE_D, 50); p.shaded(back_arm[1], C("b89a5e"), C("6e5634"), 50)
    p.shaded(mr, ROBE_L, ROBE_D, 50, ROBE_RIM, 2.5, 26)
    for k in range(6):
        fx = ox - 150 + k * 56
        fold = p.stroke_mask([(fx + 60, top + 200 + k * 4), (fx + 30, top + 460), (fx + 4 + step * 10, feet - 40)], 6, 1.5)
        p.put(fold * mr, ROBE_D, 0.55)
    for i, m in enumerate(scrolls):
        p.shaded(m, C("efe2c2"), C("a58a62"), 50, CLOAK_RIM, 1.6, 8)
        p.put(p.stroke_mask([(ox - 140 - i * 4, top + 236 + i * 90), (ox - 132 - i * 4, top + 286 + i * 90)], 4, 4, False) * m, RED)
    p.shaded(neck, C("4a3c38"), ROBE_D, 50)
    p.shaded(cowl, C("6a5850"), ROBE_D, 50, ROBE_RIM, 2.2, 14)
    for k in range(3):
        p.put(p.stroke_mask([(ox + 20 + k * 30, top + 130 + k * 10), (hc[0] - 10 + k * 14, hc[1] + 40 + k * 12)], 4, 1.5) * cowl, ROBE_D, 0.6)
    front = arms[0]
    p.shaded(front[0], C("4e403c"), ROBE_D, 50, ROBE_RIM, 1.6, 6); p.shaded(front[1], C("e0c27c"), C("8a6a3c"), 50, C("fff0c0"), 1.2, 4)
    for a in arms: p.put(p.circle_mask(a[2], 3), OUTL)
    # inkwell head: dark blue glass, liquid ink glowing inside, gold rim and stitched eyes
    p.shaded(jar, C("4258c8"), C("10173e"), 40, C("b4c4ff"), 2.2, 22)
    liquid = p.mask([(hc[0] - 56, hc[1] - 6), (hc[0] + 52, hc[1] - 12), (hc[0] + 50, hc[1] + 30), (hc[0] - 50, hc[1] + 34)])
    p.put(liquid * jar, C("2a3cb0"), 0.6); p.glow(liquid * jar, C("6f86ff"), 8, 0.25)
    p.put(p.stroke_mask([(hc[0] - 52, hc[1] - 44), (hc[0] - 40, hc[1] + 18)], 6, 2, False), C("d8e0ff"), 0.7)
    rim = p.stroke_mask([(hc[0] - 72, hc[1] - 58), (hc[0] + 68, hc[1] - 64)], 9, 9, False)
    p.shaded(rim, C("ffe08a"), C("a07428"), 30)
    p.shaded(mouth, C("26306e"), C("0c1030"), 40); p.put(p.stroke_mask([(hc[0] - 36, hc[1] + 50), (hc[0] + 32, hc[1] + 50)], 4, 4, False), GOLD)
    for ex in (-26, 22):
        p.put(p.stroke_mask([(hc[0] + ex - 18, hc[1] - 20), (hc[0] + ex + 16, hc[1] - 22)], 3, 3, False), GOLD)
        for k in range(4):
            x = hc[0] + ex - 14 + k * 9
            p.put(p.stroke_mask([(x, hc[1] - 30), (x + 2, hc[1] - 12)], 2.2, 2.2, False), GOLD)
    for k in range(3):
        drip = p.stroke_mask([(hc[0] - 14 + k * 14, hc[1] + 74), (hc[0] - 14 + k * 14, hc[1] + 98 + (k * 17 + seed) % 30)], 6, 2, False)
        p.put(drip, C("2c3ab4")); p.glow(drip, C("5a72ff"), 5, 0.3)
    if stun:
        for k in range(3):
            a = k * math.tau / 3 + seed
            st = p.circle_mask((hc[0] + math.cos(a) * 90, hc[1] - 100 + math.sin(a) * 16), 9)
            p.put(st, C("ffe08a")); p.glow(st, C("ffd060"), 8, 0.5)
    return p

def make_boss():
    sets = {
        "idle": [dict(bob=b) for b in (0, -3, -5, -3)],
        "walk": [dict(bob=-abs(math.sin(i / 6 * math.tau)) * 8, step=math.sin(i / 6 * math.tau)) for i in range(6)],
        "raise": [dict(raise_=r) for r in (0.3, 0.7, 1.0)],
        "slam": [dict(slam=0.6), dict(slam=1.0, bob=8)],
        "stunned": [dict(stun=True, bob=6), dict(stun=True, bob=10)],
        "dead": [dict(dead=True)],
    }
    for name, poses in sets.items():
        for i, q in enumerate(poses):
            boss({("raise" if k == "raise_" else k): v for k, v in q.items()}, 90 + i).save(f"Bosses/BlindCalligrapher/{name}_{i}.png")

# ---------------------------------------------------------------- atmosphere: backgrounds
def backgrounds():
    W, H = 1888, 1152
    rng = np.random.default_rng(4)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    def periodic_noise(scale, seed):
        r = np.random.default_rng(seed)
        small = r.random((max(2, H // scale), max(2, W // scale))).astype(np.float32)
        small = np.concatenate([small, small[:, :1]], 1)
        big = cv2.resize(small, (W + W // (small.shape[1] - 1), H), interpolation=cv2.INTER_CUBIC)
        return big[:, :W]
    # far: dusk sky, sun glow behind the page, soft cloud washes, faint giant script, light shafts
    t = yy / H
    sky = (C("cdb48c") * (1 - t[..., None]) + C("f3dfb4") * t[..., None])
    sun = np.exp(-(((xx - W * 0.62) ** 2) / (2 * 420 ** 2) + ((yy - H * 0.66) ** 2) / (2 * 300 ** 2)))[..., None]
    sky = sky * (1 - sun * 0.5) + C("fff1c8") * sun * 0.5
    clouds = periodic_noise(160, 2)
    sky = sky * (1 - 0.08 * clouds[..., None]) + C("fff4da") * 0.08 * clouds[..., None]
    # light shafts
    shafts = np.zeros((H, W), np.float32)
    for k in range(5):
        x0 = W * (0.35 + 0.1 * k)
        shafts += np.clip(1 - np.abs((xx - x0) - (yy - H) * -0.35) / 40, 0, 1) * (0.5 + 0.5 * (k % 2))
    shafts = cv2.GaussianBlur(shafts, (0, 0), 24) * (yy / H)
    sky = sky * (1 - shafts[..., None] * 0.12) + C("fff6dd") * shafts[..., None] * 0.12
    script = np.zeros((H, W), np.uint8)
    r = random.Random(9)
    for row in range(7):
        yb = 140 + row * 120; x = r.uniform(-80, 0)
        while x < W:
            w = r.uniform(120, 340)
            pts = np.array([(x + s * w, yb + 9 * math.sin(s * 6 + row)) for s in np.linspace(0, 1, 16)], np.int32)
            cv2.polylines(script, [pts], False, 255, 4, cv2.LINE_AA)
            x += w + r.uniform(60, 160)
    script = cv2.GaussianBlur(script.astype(np.float32) / 255.0, (0, 0), 2)
    sky = sky * (1 - script[..., None] * 0.07) + C("9a7c58") * script[..., None] * 0.07
    far = np.dstack([np.clip(sky, 0, 1) * 255, np.full((H, W), 255.0)]).astype(np.uint8)
    Image.fromarray(far, "RGBA").save(out("Environment/CityOfMargins/bg_far.png"))

    # mid: two depth bands of page-cliff silhouettes with houses; farther band paler and blurrier
    def band(seed, base_y, height, color, blur, lit):
        r = random.Random(seed)
        m = np.zeros((H, W), np.uint8); win = np.zeros((H, W), np.uint8)
        x = -40.0
        while x < W + 40:
            w = r.uniform(200, 380); h = r.uniform(height * 0.7, height)
            top = base_y - h
            poly = np.array([(x, H), (x + w * 0.08, top + 20), (x + w * 0.2, top), (x + w * 0.85, top + r.uniform(-30, 30)), (x + w * 0.95, top + 40), (x + w, H)], np.int32)
            cv2.fillPoly(m, [poly], 255, cv2.LINE_AA)
            hx = x + w * 0.18
            while hx < x + w * 0.82:
                hw = r.uniform(30, 62); hh = r.uniform(36, 96); by = int(top + 6)
                cv2.rectangle(m, (int(hx), int(by - hh)), (int(hx + hw), by), 255, -1)
                cv2.fillPoly(m, [np.array([(hx - 6, by - hh), (hx + hw / 2, by - hh - r.uniform(22, 40)), (hx + hw + 6, by - hh)], np.int32)], 255, cv2.LINE_AA)
                if r.random() < lit:
                    wx = int(hx + hw * 0.35); cv2.rectangle(win, (wx, int(by - hh * 0.6)), (wx + 9, int(by - hh * 0.6) + 13), 255, -1)
                hx += hw + r.uniform(2, 14)
            x += w + r.uniform(-40, 30)
        mf = cv2.GaussianBlur(m.astype(np.float32) / 255.0, (0, 0), blur)
        wf = win.astype(np.float32) / 255.0
        return mf, wf
    m1, w1 = band(31, H - 260, 520, None, 3.0, 0.25)
    m2, w2 = band(12, H - 80, 640, None, 1.2, 0.45)
    rgb = np.zeros((H, W, 3), np.float32); a = np.zeros((H, W), np.float32)
    def lay(m, col_top, col_bot, alpha):
        nonlocal rgb, a
        tt = (yy / H)[..., None]
        col = col_top * (1 - tt) + col_bot * tt
        mm = m * alpha
        rgb = rgb * (1 - mm[..., None]) + col * mm[..., None]; a = a + mm * (1 - a)
    lay(m1, C("c9ad84"), C("d9c29a"), 0.75)
    lay(m2, C("8f7258"), C("b39874"), 0.92)
    for wf, strength in ((w1 * m1, 0.6), (w2 * m2, 1.0)):
        g = cv2.GaussianBlur(wf, (0, 0), 7)
        rgb = rgb * (1 - wf[..., None]) + C("ffd88a") * wf[..., None]
        rgb = rgb + C("ffcc70") * (g * strength * 0.8)[..., None]
        a = np.maximum(a, np.clip(g * 0.6, 0, 1))
    haze = np.clip((yy / H - 0.55) * 1.8, 0, 0.55)
    rgb = rgb * (1 - haze[..., None]) + C("f0dcb0") * haze[..., None]
    Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(a, 0, 1) * 255]).astype(np.uint8), "RGBA").save(out("Environment/CityOfMargins/bg_mid.png"))

    # near: a few out-of-focus hanging paper tags and drifting ink motes in front of the play layer
    rgb = np.zeros((H, W, 3), np.float32); a = np.zeros((H, W), np.float32)
    r = random.Random(21)
    for i in range(3):
        m = np.zeros((H, W), np.uint8)
        x = 260 + i * 640 + r.uniform(-120, 120); L = r.uniform(180, 380)
        cv2.line(m, (int(x), 0), (int(x + r.uniform(-14, 14)), int(L)), 255, 5, cv2.LINE_AA)
        tag = np.array([(x - 30, L), (x + 30, L), (x + 26, L + 84), (x - 26, L + 80)], np.int32)
        cv2.fillPoly(m, [tag], 255, cv2.LINE_AA)
        mf = cv2.GaussianBlur(m.astype(np.float32) / 255.0, (0, 0), 5)
        rgb = rgb * (1 - mf[..., None]) + C("2a1f1a") * mf[..., None]; a = a + mf * 0.85 * (1 - a)
    for k in range(60):
        cx, cy, rr = r.uniform(0, W), r.uniform(0, H), r.uniform(2, 7)
        m = np.zeros((H, W), np.uint8); cv2.circle(m, (int(cx), int(cy)), int(rr), 255, -1, cv2.LINE_AA)
        mf = cv2.GaussianBlur(m.astype(np.float32) / 255.0, (0, 0), rr * 0.8)
        col = C("ffe7a8") if k % 3 else C("3a4068")
        rgb = rgb * (1 - mf[..., None]) + col * mf[..., None]; a = a + mf * 0.5 * (1 - a)
    Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(a, 0, 1) * 255]).astype(np.uint8), "RGBA").save(out("Environment/CityOfMargins/bg_near.png"))

# ---------------------------------------------------------------- UI
def ui():
    def icon(name, draw):
        p = Paint(128, 128, 4); draw(p); p.save(f"UI/icon_{name}.png")
    def jump(p):
        m = np.maximum(p.stroke_mask([(64, 104), (64, 44)], 12, 9, False), p.mask([(36, 58), (64, 22), (92, 58), (64, 48)], smooth=False))
        p.outline(m, 2, OUTL); p.shaded(m, C("fff3d6"), C("cbb38a"), 45)
    def attack(p):
        m = p.stroke_mask([(28, 100), (100, 28)], 7, 2, False)
        v = p.mask([(28, 100), (40, 72), (54, 76), (46, 88)], smooth=False)
        p.outline(np.clip(m + v, 0, 1), 2, OUTL); p.shaded(np.clip(m + v, 0, 1), C("fff3d6"), C("cbb38a"), 45)
    def read(p):
        m = p.mask([(16, 64), (40, 40), (64, 34), (88, 40), (112, 64), (88, 88), (64, 94), (40, 88)])
        p.outline(m, 2, OUTL); p.shaded(m, C("fff3d6"), C("cbb38a"), 45)
        iris = p.circle_mask((64, 64), 17); p.shaded(iris, INK_L, INK, 45); p.put(p.circle_mask((58, 58), 5), WHITE)
    def cycle(p):
        m = np.maximum(p.stroke_mask([(64 + math.cos(a) * 34, 64 + math.sin(a) * 34) for a in np.linspace(0.4, 2.9, 10)], 9, 9),
                       p.stroke_mask([(64 + math.cos(a) * 34, 64 + math.sin(a) * 34) for a in np.linspace(3.5, 6.0, 10)], 9, 9))
        heads = np.maximum(p.mask([(30, 78), (44, 98), (22, 98)], smooth=False), p.mask([(98, 50), (84, 30), (106, 30)], smooth=False))
        u = np.clip(m + heads, 0, 1); p.outline(u, 2, OUTL); p.shaded(u, C("fff3d6"), C("cbb38a"), 45)
    for n, f in (("jump", jump), ("attack", attack), ("read", read), ("cycle", cycle)): icon(n, f)
    # health vessels: an ink-drop shaped flask, full / half / empty
    for state in ("full", "half", "empty"):
        p = Paint(64, 64, 4)
        shape = [(32, 4), (44, 22), (52, 38), (46, 54), (32, 60), (18, 54), (12, 38), (20, 22)]
        m = p.mask(shape)
        p.glow(m, C("fff2cf"), 4, 0.4)
        p.outline(m, 2.4, OUTL)
        p.shaded(m, C("efe2c2"), C("a58a62"), 45)
        if state != "empty":
            fill = m.copy()
            if state == "half":
                fill[:, : p.W // 2] = 0
            inner = cv2.erode(fill, np.ones((9, 9), np.uint8))
            p.shaded(inner, INK_L, INK, 45, INK_RIM, 1.2, 6)
            p.put(p.stroke_mask([(24, 26), (22, 36)], 3, 1.5, False) * inner, C("c9d2ff"), 0.9)
        p.save(f"UI/mask_{state}.png")
    # ink drops for the relation counter (tinted in code by relation colour)
    for state in ("full", "empty"):
        p = Paint(48, 48, 4)
        m = p.mask([(24, 3), (34, 20), (38, 32), (31, 43), (24, 45), (17, 43), (10, 32), (14, 20)])
        p.outline(m, 2, OUTL)
        if state == "full":
            p.shaded(m, C("ffffff"), C("9a9a9a"), 45); p.put(p.stroke_mask([(18, 24), (17, 32)], 3, 1.5, False), WHITE)
        else:
            p.shaded(m, C("e8dcc0"), C("b8a47e"), 45)
        p.save(f"UI/ink_{state}.png")
    # round touch button base: translucent parchment disc with an ink ring and a thin gold inner ring
    p = Paint(256, 256, 3)
    disc = p.circle_mask((128, 128), 120)
    p.put(disc, C("f4e8cc"), 0.55)
    p.put(np.clip(disc - p.circle_mask((128, 128), 112), 0, 1), OUTL, 0.9)
    p.put(np.clip(p.circle_mask((128, 128), 104) - p.circle_mask((128, 128), 100), 0, 1), GOLD, 0.8)
    p.save("UI/button_base.png")
    # menu / pause panel (9-slice: 48 px margins)
    p = Paint(256, 256, 3)
    m = p.mask([(8, 8), (248, 8), (248, 248), (8, 248)], smooth=False)
    p.put(m, C("f2e4c4"), 0.94)
    for inset, col, w in ((6, OUTL, 3), (18, GOLD, 1.5)):
        ring = p.mask([(inset, inset), (256 - inset, inset), (256 - inset, 256 - inset), (inset, 256 - inset)], smooth=False)
        inner = p.mask([(inset + w, inset + w), (256 - inset - w, inset + w), (256 - inset - w, 256 - inset - w), (inset + w, 256 - inset - w)], smooth=False)
        p.put(np.clip(ring - inner, 0, 1), col)
    for cx, cy in ((28, 28), (228, 28), (28, 228), (228, 228)):
        p.put(p.circle_mask((cx, cy), 7), GOLD)
    p.save("UI/panel.png")
    # title screen: the city at dusk with مِداد small on a page edge, space for the title
    far = Image.open(out("Environment/CityOfMargins/bg_far.png")).convert("RGBA").resize((1920, 1170)).crop((0, 45, 1920, 1125))
    mid = Image.open(out("Environment/CityOfMargins/bg_mid.png")).convert("RGBA").resize((1920, 1170)).crop((0, 45, 1920, 1125))
    far.alpha_composite(mid)
    q = Paint(1920, 1080, 1)
    ledge = q.mask([(1180, 1080), (1240, 820), (1560, 790), (1920, 800), (1920, 1080)])
    q.shaded(ledge, C("6e5440"), C("2a1e18"), 60, C("e8c890"), 3, 30)
    far.alpha_composite(q.image())
    md = Image.open(out("Characters/Midad/idle_0.png"))
    if md.width != 192:   # high-resolution, wider frames: bring back to title-screen scale and size
        md = md.resize((MIDAD_W, MIDAD_H), Image.LANCZOS).crop((MIDAD_OX, MIDAD_OY, MIDAD_OX + 192, MIDAD_OY + 288))
    far.alpha_composite(md, (1430, 800 - 282))
    near = Image.open(out("Environment/CityOfMargins/bg_near.png")).convert("RGBA").resize((1920, 1170)).crop((0, 45, 1920, 1125))
    far.alpha_composite(near)
    far.convert("RGB").save(out("UI/title_bg.png"))

if __name__ == "__main__":
    make_midad(); make_moth(); make_boss(); backgrounds(); ui()
    print("art v2 done")
