"""Art pass 3 (art bible: Docs/ArtDirection/ART_BIBLE.md).
City of Margins at night: deep ink-blue world, luminous teal fog, warm lamp accents, so the
parchment-and-ink characters pop. Rebuilds the environment layers, the wall/edge tiles, the boss
and the title screen; keeps every file name and size the game code loads.
Run: python3 tools/make_art_v3.py
"""
import math, random, os, sys
import numpy as np
import cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
import make_art_v2 as v2
from make_art_v2 import Paint, C, out, OUTL, GOLD, RED, CLOAK_RIM

# ---------------------------------------------------------------- palette (see ART_BIBLE.md)
NIGHT = C("0b1226"); DEEP = C("142347"); FOG = C("5fa6c4"); FOG_HI = C("bfe8f0")
TOWER_FAR = C("2f5f86"); TOWER_MID = C("1c3358"); TOWER_MID_HI = C("3f6c92")
LAMP = C("ffcf7a"); LAMP_HOT = C("fff2c8")
STONE = C("261d3d"); STONE_CELL = C("3b2d58"); STONE_HI = C("5e4a82"); PAGE_EDGE = C("efe3c4")
W, H = 1888, 1152

def to_img(rgb, a=None):
    a = np.ones(rgb.shape[:2], np.float32) if a is None else a
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 1) * 255, np.clip(a, 0, 1) * 255]).astype(np.uint8), "RGBA")

def lay(rgb, a, m, col, alpha=1.0):
    mm = (m * alpha)[..., None]
    rgb = rgb * (1 - mm) + (col if np.ndim(col) > 1 else col[None, None, :]) * mm
    return rgb, a + m * alpha * (1 - a)

def wrap_poly(mask, pts):
    """Fill a polygon on a horizontally tiling canvas (draws the wrapped copies too)."""
    for dx in (-mask.shape[1], 0, mask.shape[1]):
        cv2.fillPoly(mask, [np.int32(np.array(pts) + (dx, 0))], 255, cv2.LINE_AA)

def tower(mask, detail, x, base, w, h, r):
    """A tower of stacked books and page cliffs with a pointed reading-room roof."""
    y = base; pts_l, pts_r = [], []
    while y > base - h:
        bh = r.uniform(26, 60); off = r.uniform(-w * 0.08, w * 0.08); ww = w * r.uniform(0.82, 1.08)
        wrap_poly(mask, [(x + off - ww / 2, y), (x + off + ww / 2, y), (x + off + ww / 2 - 2, y - bh), (x + off - ww / 2 + 2, y - bh)])
        # spine lines on every book block
        for k in range(int(ww // 16)):
            sx = x + off - ww / 2 + 8 + k * 16 + r.uniform(-3, 3)
            for dx in (-W, 0, W):
                cv2.line(detail, (int(sx + dx), int(y - 4)), (int(sx + dx), int(y - bh + 4)), 255, 2, cv2.LINE_AA)
        y -= bh
    roof = [(x - w * 0.62, y + 2), (x, y - h * 0.28 - r.uniform(0, 40)), (x + w * 0.62, y + 2)]
    wrap_poly(mask, roof)
    return y

# ---------------------------------------------------------------- far layer (opaque)
def far_layer():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    t = (yy / H)[..., None]
    rgb = NIGHT * (1 - t) + DEEP * t
    # luminous fog bank low in the centre: the brightest value in the picture sits behind gameplay
    fog = np.exp(-((yy - H * 0.62) ** 2) / (2 * 260 ** 2))[..., None] * (0.75 + 0.25 * np.cos(xx / W * math.tau)[..., None])
    rgb = rgb * (1 - fog * 0.85) + FOG * fog * 0.85
    core = np.exp(-((yy - H * 0.6) ** 2) / (2 * 120 ** 2))[..., None] * (0.6 + 0.4 * np.cos(xx / W * math.tau + 0.6)[..., None])
    rgb = rgb * (1 - core * 0.45) + FOG_HI * core * 0.45
    # colossal distant towers, blurred and fog-tinted (atmospheric perspective)
    r = random.Random(3)
    m = np.zeros((H, W), np.uint8); det = np.zeros((H, W), np.uint8)
    x = 0.0
    while x < W:
        tower(m, det, x, H, r.uniform(110, 190), r.uniform(520, 860), r); x += r.uniform(220, 360)
    mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 7)
    col = TOWER_FAR * (1 - t) + FOG * t * 0.9 + TOWER_FAR * t * 0.1
    rgb, _ = lay(rgb, np.ones((H, W)), mf, col, 0.55)
    # god rays from upper left
    shafts = np.zeros((H, W), np.float32)
    rr = np.random.default_rng(5)
    for k in range(7):
        x0 = W * (0.1 + 0.13 * k) + rr.uniform(-40, 40); width = rr.uniform(30, 90)
        for dx in (-W, 0, W):
            shafts += np.clip(1 - np.abs((xx - x0 - dx) - yy * 0.42) / width, 0, 1) * rr.uniform(0.4, 1.0)
    shafts = cv2.GaussianBlur(shafts, (0, 0), 30) * np.clip(1.1 - yy / H, 0, 1)
    rgb = rgb + FOG_HI[None, None, :] * shafts[..., None] * 0.16
    # bokeh orbs
    orbs = np.zeros((H, W), np.float32)
    for _ in range(18):
        cx, cy, rad = r.uniform(0, W), r.uniform(H * 0.25, H * 0.8), r.uniform(18, 60)
        for dx in (-W, 0, W):
            cv2.circle(orbs, (int(cx + dx), int(cy)), int(rad), r.uniform(0.3, 0.8), -1, cv2.LINE_AA)
    orbs = cv2.GaussianBlur(orbs, (0, 0), 10)
    rgb = rgb + FOG_HI[None, None, :] * orbs[..., None] * 0.35
    # tiny dither against banding on phone screens
    rgb = rgb + (np.random.default_rng(1).random((H, W, 1)).astype(np.float32) - 0.5) / 255.0
    to_img(rgb).save(out("Environment/CityOfMargins/bg_far.png"))
    return rgb

# ---------------------------------------------------------------- mid layer (alpha)
def mid_layer():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rgb = np.zeros((H, W, 3), np.float32); a = np.zeros((H, W), np.float32)
    r = random.Random(17)
    m = np.zeros((H, W), np.uint8); det = np.zeros((H, W), np.uint8); win = np.zeros((H, W), np.uint8)
    x = 60.0; tops = []
    while x < W - 40:
        w = r.uniform(120, 200); h = r.uniform(420, 760)
        ytop = tower(m, det, x, H + 10, w, h, r); tops.append((x, ytop, w))
        for _ in range(r.randint(2, 5)):   # lamp-lit reading windows
            wx, wy = x + r.uniform(-w * 0.3, w * 0.3), r.uniform(ytop + 40, H - 120)
            for dx in (-W, 0, W):
                cv2.ellipse(win, (int(wx + dx), int(wy)), (7, 11), 0, 180, 360, 255, -1, cv2.LINE_AA)
                cv2.rectangle(win, (int(wx - 7 + dx), int(wy)), (int(wx + 7 + dx), int(wy + 12)), 255, -1)
        x += w + r.uniform(60, 180)
    # bridges of hanging paper strips between towers, with lanterns
    cords = np.zeros((H, W), np.uint8); lamps = []
    for (x0, y0, w0), (x1, y1, w1) in zip(tops, tops[1:]):
        ya, yb = y0 + r.uniform(60, 200), y1 + r.uniform(60, 200)
        pts = [(x0 + (x1 - x0) * s, ya + (yb - ya) * s + math.sin(s * math.pi) * 60) for s in np.linspace(0, 1, 24)]
        cv2.polylines(cords, [np.int32(pts)], False, 255, 3, cv2.LINE_AA)
        for s in (0.33, 0.66):
            i = int(s * 23); lamps.append(pts[i])
            cv2.line(cords, tuple(np.int32(pts[i])), (int(pts[i][0]), int(pts[i][1] + 30)), 255, 2, cv2.LINE_AA)
    mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 1.6)
    t = (yy / H)[..., None]
    body = TOWER_MID * (1 - t) + (TOWER_MID * 0.5 + FOG * 0.5) * t   # foot of the towers sinks into the fog
    rgb, a = lay(rgb, a, mf, body)
    # rim light from the fog side and spine detail
    df = cv2.GaussianBlur(det.astype(np.float32) / 255, (0, 0), 0.8) * mf
    rgb, a = lay(rgb, a, df, TOWER_MID * 0.6, 0.6)
    edge = np.clip(mf - np.roll(mf, 4, axis=1), 0, 1)
    rgb, a = lay(rgb, a, edge, TOWER_MID_HI, 0.7)
    rgb, a = lay(rgb, a, cv2.GaussianBlur(cords.astype(np.float32) / 255, (0, 0), 0.8), TOWER_MID * 0.8, 0.9)
    wf = win.astype(np.float32) / 255 * mf
    glow = np.zeros((H, W), np.float32)
    for (lx, ly) in lamps:
        for dx in (-W, 0, W):
            cv2.circle(wf, (int(lx + dx), int(ly + 38)), 9, 1.0, -1, cv2.LINE_AA)
    glow = cv2.GaussianBlur(wf, (0, 0), 14)
    rgb, a = lay(rgb, a, wf, LAMP)
    rgb = rgb + LAMP[None, None, :] * (glow * 1.4)[..., None]
    a = np.maximum(a, np.clip(glow * 1.2, 0, 0.9))
    to_img(rgb, a).save(out("Environment/CityOfMargins/bg_mid.png"))

# ---------------------------------------------------------------- foreground (alpha, in front of play)
def near_layer():
    rgb = np.zeros((H, W, 3), np.float32); a = np.zeros((H, W), np.float32)
    r = random.Random(29)
    m = np.zeros((H, W), np.uint8)
    # torn scroll ribbons hanging from the top edge, sparse, kept away from the play band
    for i in range(4):
        x = 140 + i * 470 + r.uniform(-60, 60); L = r.uniform(120, 300); w = r.uniform(26, 54)
        pts_l = [(x - w / 2 + math.sin(s * 3) * 10, s * L) for s in np.linspace(0, 1, 12)]
        pts_r = [(x + w / 2 + math.sin(s * 3) * 10, s * L) for s in np.linspace(1, 0, 12)]
        tip = [(x + w / 2 + 4, L), (x + r.uniform(-6, 6), L + r.uniform(30, 60)), (x - w / 2 - 4, L)]
        wrap_poly(m, [(-0.0 + p[0], p[1] - 10) for p in pts_l + tip + pts_r])
    # (no fringe along the bottom edge: it floated over the floor as a dark stripe)
    for k in range(0, W, 14):
        r.uniform(0, 26)   # keep the random sequence, so the motes below stay where they were
    mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 6)   # out of focus
    rgb, a = lay(rgb, a, mf, C("060912"), 0.96)
    # floating dust motes (warm and cool) in front
    for k in range(46):
        cx, cy, rad = r.uniform(0, W), r.uniform(0, H), r.uniform(2, 6)
        mm = np.zeros((H, W), np.float32)
        cv2.circle(mm, (int(cx), int(cy)), int(rad), 1.0, -1, cv2.LINE_AA)
        mm = cv2.GaussianBlur(mm, (0, 0), rad * 0.9)
        rgb, a = lay(rgb, a, mm, LAMP_HOT if k % 3 == 0 else FOG_HI, 0.55)
    to_img(rgb, a).save(out("Environment/CityOfMargins/bg_near.png"))

# ---------------------------------------------------------------- gameplay tiles
def wall_tile():
    S = 192; ss = 4; N = S * ss
    rgb = np.broadcast_to(STONE, (N, N, 3)).copy(); a = np.ones((N, N), np.float32)
    r = random.Random(8)
    cells = [(r.uniform(0, S), r.uniform(0, S), r.uniform(10, 26)) for _ in range(34)]
    for (cx, cy, rad) in sorted(cells, key=lambda c: c[1]):
        k = r.randint(6, 9); ang0 = r.uniform(0, math.tau)
        base = [(cx + math.cos(ang0 + i * math.tau / k) * rad * r.uniform(0.75, 1.1), cy + math.sin(ang0 + i * math.tau / k) * rad * r.uniform(0.7, 1.0)) for i in range(k)]
        sm = v2.catmull(base, True, 8)
        for dx in (-S, 0, S):
            for dy in (-S, 0, S):
                q = np.int32((sm + (dx, dy)) * ss)
                body = np.zeros((N, N), np.uint8); cv2.fillPoly(body, [q], 255, cv2.LINE_AA)
                if body.max() == 0: continue
                b = body.astype(np.float32) / 255
                ring = cv2.dilate(body, np.ones((7, 7), np.uint8)).astype(np.float32) / 255
                rgb, _ = lay(rgb, a, ring, OUTL)
                rgb, _ = lay(rgb, a, b, STONE_CELL)
                hi = np.clip(b - np.roll(b, 3 * ss, axis=0), 0, 1)   # lit top edge of each cell
                rgb, _ = lay(rgb, a, hi, STONE_HI, 0.9)
    img = cv2.resize(rgb, (S, S), interpolation=cv2.INTER_AREA)
    to_img(img).save(out("Environment/wall_tile.png"))

def surface_edge():
    Wt, Ht, ss = 192, 40, 4
    p = Paint(Wt, Ht, ss)
    r = random.Random(12)
    # walkable lip: a bright page edge, the one consistent "you can stand here" signal
    lip = np.zeros((p.H, p.W), np.uint8)
    pts = [(x, 7 + 1.5 * math.sin(x / Wt * math.tau * 2)) for x in np.linspace(-2, Wt + 2, 30)]
    poly = pts + [(Wt + 2, 15), (-2, 15)]
    cv2.fillPoly(lip, [np.int32(np.array(poly) * ss)], 255, cv2.LINE_AA)
    lm = lip.astype(np.float32) / 255
    # hanging tatters and ink drips under the lip (decoration, below the walk line)
    hang = np.zeros((p.H, p.W), np.uint8)
    # (Dec 21) uneven torn shreds in neutral ink, not a row of even purple teeth: the old ones read
    # as spikes and kept the city's purple in every region
    x = 6.0
    while x < Wt - 8:
        L = r.uniform(3, 15); w = r.uniform(3, 9); lean = r.uniform(-3, 3)
        cv2.fillPoly(hang, [np.int32(np.array([(x - w * 0.5, 13), (x + w * 0.5, 13), (x + w * 0.2 + lean, 13 + L * 0.6), (x + lean, 13 + L)]) * ss)], 255, cv2.LINE_AA)
        x += r.uniform(9, 30)
    hm = hang.astype(np.float32) / 255
    p.outline(np.clip(lm + hm, 0, 1), 1.6, OUTL)
    p.put(hm, C("1a1420"))
    p.put(lm, PAGE_EDGE)
    p.put(np.clip(lm - np.roll(lm, -3 * ss, axis=0), 0, 1), C("b59f74"), 0.9)   # underside shade of the page edge
    p.save("Environment/surface_edge.png")

# ---------------------------------------------------------------- boss: hunched reader, layered mantle
def boss_v3(pose, seed):
    """Silhouette: a hump-backed giant leaning forward, inkwell head hanging low in front,
    long thin arms ending in reed pens, robe flaring into tattered points. Layers back to front:
    back arm, robe, mantle over the hump, page-scarf, neck, front arm, head."""
    p = Paint(640, 880, 2)
    if pose.get("dead"):
        feet = 870.0
        heap = p.mask([(90, feet), (150, feet - 150), (270, feet - 230), (400, feet - 200), (520, feet - 90), (580, feet)])
        p.outline(heap, 3, OUTL); p.shaded(heap, C("7a5488"), C("2c1a38"), 50, C("d6b4e6"), 2.4, 24)
        for k in range(14):
            x = 120 + k * 32
            p.put(p.stroke_mask([(x, feet - 30 - 8 * math.sin(k)), (x + 8, feet - 22), (x + 14, feet - 28)], 2.4, 1.2) * heap, GOLD, 0.9)
        scarf = p.stroke_mask([(260, feet - 200), (330, feet - 120), (420, feet - 60), (520, feet - 10)], 30, 8)
        p.outline(scarf, 2, OUTL); p.shaded(scarf, C("efe2c2"), C("a58a62"), 50, CLOAK_RIM, 1.6, 8)
        jar = p.mask([(420, feet - 150), (530, feet - 120), (515, feet - 40), (405, feet - 66)])
        p.outline(jar, 2.5, OUTL); p.shaded(jar, C("4258c8"), C("10173e"), 40, C("b4c4ff"), 2, 10)
        spill = p.mask([(470, feet - 8), (540, feet - 34), (630, feet - 16), (636, feet), (470, feet + 2)])
        p.shaded(spill, C("2c3a96"), C("10153a"), 0); p.glow(spill, C("4a62ff"), 10, 0.35)
        return p
    raise_ = pose.get("raise", 0.0); bob = pose.get("bob", 0.0); step = pose.get("step", 0.0)
    slam = pose.get("slam", 0.0); stun = pose.get("stun", False)
    feet = 870.0; ox = 240.0; top = 60 + bob; sw = step * 18
    ROBE_L, ROBE_D, ROBE_RIM = C("4a3a52"), C("1a1222"), C("9d86b0")
    MAN_L, MAN_D, MAN_RIM = C("7a5488"), C("2c1a38"), C("d6b4e6")
    robe = [(ox - 60, top + 250), (ox + 90, top + 260), (ox + 150, top + 420), (ox + 200, feet - 60), (ox + 214 - sw, feet - 4),
            (ox + 176 - sw, feet - 30), (ox + 140 - sw, feet + 2), (ox + 96, feet - 34), (ox + 52, feet + 2), (ox + 8, feet - 32),
            (ox - 40 + sw, feet + 2), (ox - 86 + sw, feet - 30), (ox - 132 + sw, feet + 2), (ox - 176 + sw, feet - 34),
            (ox - 226 + sw * 1.3, feet - 2), (ox - 200, feet - 90), (ox - 160, top + 420)]
    mr = p.mask(robe)
    # mantle: a big rounded hump on the back, sloping forward to the shoulders
    mantle = [(ox - 190, top + 360), (ox - 200, top + 210), (ox - 150, top + 90), (ox - 60, top + 40), (ox + 40, top + 60),
              (ox + 120, top + 130), (ox + 160, top + 230), (ox + 150, top + 330), (ox + 110, top + 372), (ox + 66, top + 346),
              (ox + 20, top + 392), (ox - 30, top + 352), (ox - 82, top + 400), (ox - 130, top + 356), (ox - 170, top + 410)]
    mm = p.mask(mantle)
    hc = (ox + 210, top + 300 + slam * 30)          # head hangs low in front of the chest
    neck = p.stroke_mask([(ox + 100, top + 170), (ox + 170, top + 210), (hc[0] - 10, hc[1] - 50)], 44, 30)
    jar = p.mask([(hc[0] - 70, hc[1] - 58), (hc[0] + 66, hc[1] - 64), (hc[0] + 58, hc[1] + 34), (hc[0] + 26, hc[1] + 54), (hc[0] - 30, hc[1] + 54), (hc[0] - 60, hc[1] + 38)])
    mouth = p.mask([(hc[0] - 34, hc[1] + 48), (hc[0] + 30, hc[1] + 48), (hc[0] + 22, hc[1] + 74), (hc[0] - 24, hc[1] + 74)], smooth=False)
    arms = []
    for side in (1, -1):
        sh = (ox + 90 + (0 if side == 1 else -70), top + 250)
        lift = raise_ * (1.0 if side == 1 else 0.7) - slam * 0.9
        el = (sh[0] + 90 + (0 if side == 1 else -40), sh[1] + 140 - lift * 170)
        hand = (el[0] + 80, el[1] + 120 - lift * 220)
        tipp = (hand[0] + 110, hand[1] + 30 - lift * 150)
        arms.append((p.stroke_mask([sh, el, hand], 30 if side == 1 else 22, 12), p.stroke_mask([hand, tipp], 12, 3, smooth=False), tipp, hand))
    # page-scarf: an S-curve that narrows toward a torn tip and swings opposite to the step
    sc = [(ox + 58 + math.sin(k * 0.55) * 18 - sw * (k / 9) * 1.2, top + 120 + k * 52) for k in range(10)]
    ms = p.stroke_mask(sc, 34, 10)
    union = np.clip(mr + mm + neck + jar + mouth + ms + sum(a[0] + a[1] for a in arms), 0, 1)
    p.outline(union, 3.0, OUTL)
    back = arms[1]
    p.shaded(back[0], C("33263a"), ROBE_D, 50); p.shaded(back[1], C("b89a5e"), C("6e5634"), 50)
    p.shaded(mr, ROBE_L, ROBE_D, 50, ROBE_RIM, 2.4, 26)
    for k in range(6):
        fx = ox - 170 + k * 66
        p.put(p.stroke_mask([(fx + 40, top + 420), (fx + 20, top + 640), (fx + 6 + sw * 0.6, feet - 40)], 6, 1.5) * mr, ROBE_D, 0.6)
    # mantle with a gold script hem
    p.outline(mm, 2.4, OUTL)
    p.shaded(mm, MAN_L, MAN_D, 50, MAN_RIM, 2.4, 24)
    for k in range(4):
        fx = ox - 150 + k * 80
        p.put(p.stroke_mask([(fx + 40, top + 100 + k * 10), (fx + 20, top + 250), (fx + 6, top + 370)], 5, 1.4) * mm, MAN_D, 0.75)
    for k in range(17):
        x = ox - 176 + k * 19
        y = top + 370 + 14 * math.sin(k * 1.9)
        p.put(p.stroke_mask([(x, y - 4), (x + 6, y + 3), (x + 12, y - 2)], 2.4, 1.2) * mm, GOLD, 0.95)
    # page-scarf hanging from the hump, written on
    p.outline(ms, 2.2, OUTL)
    p.shaded(ms, C("efe2c2"), C("a58a62"), 50, CLOAK_RIM, 1.6, 8)
    for k in range(1, 9):
        cx_, cy_ = sc[k]
        w_ = 15 - k * 1.2
        p.put(p.stroke_mask([(cx_ - w_, cy_), (cx_ + w_, cy_ + 3)], 2.4, 1.0) * ms, C("3a3048"), 0.8)
    p.put(p.stroke_mask([(sc[0][0] - 18, sc[0][1] + 20), (sc[0][0] + 18, sc[0][1] + 24)], 6, 6, False), RED)
    p.shaded(neck, C("5a4266"), MAN_D, 50, MAN_RIM, 1.6, 10)
    front = arms[0]
    p.shaded(front[0], C("4a3a52"), ROBE_D, 50, ROBE_RIM, 1.6, 6)
    p.shaded(front[1], C("e0c27c"), C("8a6a3c"), 50, C("fff0c0"), 1.2, 4)
    for a in arms:   # long bony fingers wrapped round each reed pen
        hx, hy = a[3]; k = 1.0 if a is front else 0.75
        for f in range(3):
            ang = -0.9 + f * 0.55
            fm = p.stroke_mask([(hx, hy), (hx + math.cos(ang) * 22 * k, hy + math.sin(ang) * 22 * k), (hx + math.cos(ang + 0.9) * 30 * k, hy + math.sin(ang + 0.9) * 30 * k)], 7 * k, 3 * k)
            p.outline(fm, 1.2, OUTL); p.put(fm, C("d8c8b0"))
        p.put(p.circle_mask(a[2], 3), OUTL)
    # inkwell head: dark blue glass, glowing ink inside, gold rim, stitched-shut eyes
    p.shaded(jar, C("4258c8"), C("10173e"), 40, C("b4c4ff"), 2.2, 22)
    liquid = p.mask([(hc[0] - 56, hc[1] - 6), (hc[0] + 52, hc[1] - 12), (hc[0] + 50, hc[1] + 30), (hc[0] - 50, hc[1] + 34)])
    p.put(liquid * jar, C("2a3cb0"), 0.6); p.glow(liquid * jar, C("6f86ff"), 8, 0.25)
    p.put(p.stroke_mask([(hc[0] - 52, hc[1] - 44), (hc[0] - 40, hc[1] + 18)], 6, 2, False), C("d8e0ff"), 0.7)
    rim = p.stroke_mask([(hc[0] - 72, hc[1] - 58), (hc[0] + 68, hc[1] - 64)], 9, 9, False)
    p.shaded(rim, C("ffe08a"), C("a07428"), 30)
    p.shaded(mouth, C("26306e"), C("0c1030"), 40)
    p.put(p.stroke_mask([(hc[0] - 36, hc[1] + 50), (hc[0] + 32, hc[1] + 50)], 4, 4, False), GOLD)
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

# ---------------------------------------------------------------- full animation sets
import glob, shutil

def _clear(folder):
    for f in glob.glob(out(folder + "/*.png")):
        os.remove(f)

def dissolve(img, amount, seed):
    """Ink evaporating upward: pixels vanish by a noise threshold, biased so the top goes first."""
    a = np.array(img).astype(np.float32)
    h, w = a.shape[:2]
    rng = np.random.default_rng(seed)
    n = cv2.resize(rng.random((h // 8 + 1, w // 8 + 1)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
    bias = np.linspace(0.0, 0.45, h, dtype=np.float32)[:, None]
    keep = np.clip(((n * 0.55 + bias) - amount) * 12.0, 0, 1)
    a[..., 3] *= keep
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")

def make_midad_v3():
    T = math.tau
    _clear("Characters/Midad")
    A = {}
    A["idle"] = [dict(bob=-2.5 * (1 - math.cos(i / 12 * T)) / 2, head_dy=-1.2 * (1 - math.cos(i / 12 * T - 0.8)) / 2,
                      arm=-0.55 + 0.04 * math.sin(i / 12 * T), swing=0.08 * math.sin(i / 12 * T), wave=i / 12 * T, wave_amp=0.6,
                      eye=0.15 if i == 9 else (0.6 if i in (8, 10) else 1.0)) for i in range(12)]
    # standing still a while: he looks back over his shoulder, then the other way, then ahead again
    LOOK = [1, 1, 0.7, 0.2, -0.4, -0.85, -0.95, -0.95, -0.95, -0.7, -0.1, 0.5, 0.9, 1, 1, 1]
    A["look"] = [dict(look=l, head_dx=2.5 * l - 2.5, head_dy=-0.6 * (1 - abs(l)), arm=-0.55, swing=0.05 * l,
                      wave=i / 16 * T, wave_amp=0.5, eye=0.2 if i == 13 else 1.0) for i, l in enumerate(LOOK)]
    A["run"] = [dict(lean=0.12, bob=-abs(math.sin(i / 12 * T)) * 8, head_dy=-abs(math.sin(i / 12 * T - 0.6)) * 4, head_dx=-2,
                     swing=-1.0 + 0.45 * math.sin(i / 12 * T), arm=-0.25 + 0.3 * math.sin(i / 12 * T + 1), flow=1.0,
                     wave=i / 12 * T * 2, wave_amp=1.4, stride=math.sin(i / 12 * T)) for i in range(12)]
    # jump: crouch, push off, rise with the cloak trailing, tuck at the top (6 frames)
    A["jump"] = [dict(squash=0.86, swing=0.15, arm=-0.55, wave=0.0, tuck=0.2),
                 dict(squash=0.94, swing=0.35, arm=-0.65, wave=0.5, tuck=0.4, flow=0.3),
                 dict(squash=1.1, swing=0.6, arm=-0.75, flow=0.6, wave=1.0, tuck=0.8),
                 dict(squash=1.07, swing=0.5, arm=-0.8, flow=0.55, wave=1.6, tuck=1.0),
                 dict(squash=1.04, swing=0.4, arm=-0.78, flow=0.45, wave=2.3, tuck=0.95),
                 dict(squash=1.01, swing=0.28, arm=-0.72, flow=0.4, wave=3.0, tuck=0.8)]
    # fall: cloak and scarf lifted by the air, a slow flutter (6 frames)
    A["fall"] = [dict(squash=0.99, swing=-0.75 - 0.15 * math.sin(i / 6 * T), arm=-0.15 + 0.05 * math.sin(i / 6 * T), flow=1.4,
                      wave=i / 6 * T * 2, wave_amp=1.8, tuck=0.4) for i in range(6)]
    # land: impact squash, rebound, settle (5 frames)
    A["land"] = [dict(squash=0.8, swing=0.55, arm=-0.15, wave=0.5, wave_amp=1.6, tuck=0.3),
                 dict(squash=0.88, swing=0.45, arm=-0.25, wave=1.0, wave_amp=1.4),
                 dict(squash=1.03, swing=0.3, arm=-0.35, wave=1.5, wave_amp=1.0),
                 dict(squash=0.99, swing=0.15, arm=-0.45, wave=2.2, wave_amp=0.8),
                 dict(squash=1.0, swing=0.05, arm=-0.52, wave=2.8, wave_amp=0.6)]
    # sword (8 frames): anticipation, deep wind-up behind the head, the cut level forward with a
    # step, follow-through low, recover to guard
    A["attack"] = [dict(grip=True, lean=-0.03, flow=0.15, wave=0.0),                       # hand on the hilt: the draw
                   dict(arm=-1.6, blade=-1.4, lean=-0.02, flow=0.2, wave=0.0),
                   dict(arm=-2.2, blade=-2.0, lean=-0.08, flow=0.3, wave=0.3, squash=0.98),
                   dict(arm=-2.55, blade=-2.45, lean=-0.12, flow=0.4, wave=0.6, squash=0.96),
                   dict(arm=-1.1, blade=-1.05, lean=0.08, swing=0.3, flow=0.8, wave=0.9, wave_amp=1.4, stride=0.35),
                   dict(arm=0.1, blade=-0.05, lean=0.18, swing=0.55, flow=1.0, wave=1.3, wave_amp=1.7, stride=0.7, squash=1.02),
                   dict(arm=0.55, blade=0.6, lean=0.15, swing=0.45, flow=0.8, wave=1.8, wave_amp=1.4, stride=0.55),
                   dict(arm=0.5, blade=0.95, lean=0.08, swing=0.25, flow=0.5, wave=2.4, wave_amp=1.0, stride=0.3),
                   dict(arm=-0.1, blade=0.6, lean=0.02, swing=0.1, flow=0.3, wave=3.0)]
    A["attack_down"] = [dict(grip=True, squash=1.02, swing=0.15, flow=0.3, tuck=0.3),
                        dict(arm=0.6, blade=0.9, squash=1.02, swing=0.2, flow=0.4, tuck=0.4),
                        dict(arm=1.2, blade=1.45, squash=1.0, swing=0.3, flow=0.5, tuck=0.6),
                        dict(arm=1.65, blade=1.57, squash=0.97, swing=0.45, flow=0.7, tuck=0.8),
                        dict(arm=1.75, blade=1.6, squash=0.96, swing=0.5, flow=0.8, tuck=0.8),
                        dict(arm=1.5, blade=1.4, squash=0.99, swing=0.35, flow=0.6, tuck=0.6)]
    A["read"] = [dict(eye=0.6, glow=True, arm=-0.9, bob=-1.5 * math.sin(i / 8 * T), wave=i / 8 * T, wave_amp=0.5) for i in range(8)]
    A["hurt"] = [dict(hurt=True, lean=-0.24, arm=-1.8, swing=0.85, flow=1.3, wave=0.0, wave_amp=2.0, squash=0.95),
                 dict(hurt=True, lean=-0.2, arm=-1.6, swing=0.75, flow=1.2, wave=0.6, wave_amp=1.8),
                 dict(hurt=False, lean=-0.15, arm=-1.35, swing=0.6, flow=1.0, wave=1.2, wave_amp=1.6),
                 dict(hurt=True, lean=-0.1, arm=-1.0, swing=0.35, flow=0.7, wave=1.8, wave_amp=1.2),
                 dict(hurt=False, lean=-0.04, arm=-0.7, swing=0.15, flow=0.4, wave=2.4)]
    for name, poses in A.items():
        for i, q in enumerate(poses):
            v2.midad(q, 11 + i).save(f"Characters/Midad/{name}_{i}.png")
    # death: stagger, kneel, then the ink evaporates
    kneel = [dict(hurt=True, lean=-0.2, arm=-1.5, swing=0.6), dict(lean=-0.1, squash=0.9, arm=-0.3, swing=0.2),
             dict(lean=0.05, squash=0.8, arm=0.6, swing=-0.2, eye=0.4), dict(lean=0.1, squash=0.74, arm=0.9, swing=-0.3, eye=0.2)]
    k = 0
    for q in kneel:
        v2.midad(q, 70 + k).save(f"Characters/Midad/death_{k}.png"); k += 1
    base = v2.midad(kneel[-1], 80).image()
    for j in range(6):
        im = dissolve(base, 0.1 + j * 0.16, 7)
        im.save(out(f"Characters/Midad/death_{k}.png")); k += 1

def make_moth_v3():
    _clear("Enemies/MarginMoth")
    for i in range(12): v2.moth(i / 12 * math.tau * 2.5, "crawl", 30 + i).save(f"Enemies/MarginMoth/crawl_{i}.png")
    for i in range(6): v2.moth(i, "eat", 40 + i).save(f"Enemies/MarginMoth/eat_{i}.png")
    for i in range(3): v2.moth(i, "curl", 50 + i).save(f"Enemies/MarginMoth/curl_{i}.png")
    for i in range(8): v2.moth(i / 2, "roll", 60 + i).save(f"Enemies/MarginMoth/roll_{i}.png")
    for i in range(4): v2.moth(i / 4 * math.pi, "flipped", 70 + i).save(f"Enemies/MarginMoth/flipped_{i}.png")

def make_boss_v3():
    T = math.tau
    _clear("Bosses/BlindCalligrapher")
    sets = {
        "idle": [dict(bob=-5 * (1 - math.cos(i / 8 * T)) / 2, step=0.25 * math.sin(i / 8 * T)) for i in range(8)],
        "walk": [dict(bob=-abs(math.sin(i / 8 * T)) * 10, step=math.sin(i / 8 * T)) for i in range(8)],
        "raise": [dict(raise_=r, bob=-r * 6) for r in (0.15, 0.4, 0.65, 0.85, 1.0)],
        "slam": [dict(slam=0.5, bob=2), dict(slam=1.0, bob=10), dict(slam=1.0, bob=7)],
        "stunned": [dict(stun=True, bob=6 + 4 * math.sin(i / 4 * T), step=0.3 * math.sin(i / 4 * T)) for i in range(4)],
        "dead": [dict(dead=True)],
    }
    for name, poses in sets.items():
        for i, q in enumerate(poses):
            q = {("raise" if k == "raise_" else k): v for k, v in q.items()}
            boss_v3(q, 90 + i).save(f"Bosses/BlindCalligrapher/{name}_{i}.png")

def fog_band():
    """A soft, horizontally seamless fog band that drifts slowly in front of the mid layer."""
    Wf, Hf = 1888, 420
    rng = np.random.default_rng(23)
    small = rng.random((14, 40)).astype(np.float32)
    small = np.concatenate([small, small[:, :1]], 1)
    n = cv2.resize(small, (Wf + Wf // 40, Hf), interpolation=cv2.INTER_CUBIC)[:, :Wf]
    yy = np.linspace(-1, 1, Hf, dtype=np.float32)[:, None]
    band = np.clip(n * 0.9 + 0.1, 0, 1) * np.exp(-yy ** 2 * 3.0)
    to_img(np.broadcast_to(FOG_HI, (Hf, Wf, 3)), band * 0.38).save(out("FX/fog_band.png"))


def dust_mote():
    S = 32; yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    g = np.exp(-((xx - 15.5) ** 2 + (yy - 15.5) ** 2) / (2 * 5.0 ** 2))
    to_img(np.broadcast_to(C("ffffff"), (S, S, 3)), g).save(out("FX/dust_mote.png"))

if __name__ == "__main__":
    only = sys.argv[1:]
    if not only or "env" in only:
        far_layer(); mid_layer(); near_layer(); wall_tile(); surface_edge(); dust_mote(); fog_band()
    if not only or "chars" in only:
        v2.OUT_K = 1.5   # high-resolution character frames (ArtLibrary.K in the game)
        make_midad_v3(); make_moth_v3()
        v2.OUT_K = 1.0
    make_boss_v3()
    v2.ui()          # title screen recomposed over the new far layer
    print("art v3 done")
