"""Render the PALIMORIA world map overview (docs only). Usage: python3 make_world_map.py OUT.png"""
import sys, random, math
sys.path.insert(0, __import__('os').path.dirname(__file__))
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import world_data as w

C = 46            # pixels per map cell
S = 2             # supersample
PAD = 2
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
W = (78 + 2 * PAD) * C
H = (31 + 2 * PAD + 3) * C

def hx(h, a=255):
    h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (a,)

def px(x, y):
    return int((x + PAD) * C * S), int((y + PAD + 3) * C * S)

def rooms_for(n):
    """Random page cells inside the region box: a connected web of rectangles."""
    name, x, y, bw, bh, base, acc, layer = w.REGIONS[n]
    rng = random.Random(n * 7919)
    pages = 12 + 2 * n
    count = max(6, pages // 3)
    cells = []
    for _ in range(count):
        horiz = rng.random() < 0.6
        rw = rng.uniform(0.8, 2.6) if horiz else rng.uniform(0.35, 0.7)
        rh = rng.uniform(0.35, 0.7) if horiz else rng.uniform(0.8, 2.4)
        rw, rh = min(rw, bw - 0.3), min(rh, bh - 0.3)
        rx = x + 0.15 + rng.uniform(0, max(0.01, bw - rw - 0.3))
        ry = y + 0.15 + rng.uniform(0, max(0.01, bh - rh - 0.3))
        cells.append((rx, ry, rw, rh))
    sketches = 2 + math.ceil(n / 2)
    sk = [cells[i] for i in rng.sample(range(len(cells)), min(len(cells), sketches // 2 + 1))]
    return cells, sk

def centre(n):
    _, x, y, bw, bh, *_ = w.REGIONS[n]
    return x + bw / 2, y + bh / 2

def border_point(n, tx, ty):
    _, x, y, bw, bh, *_ = w.REGIONS[n]
    cx, cy = x + bw / 2, y + bh / 2
    dx, dy = tx - cx, ty - cy
    if dx == 0 and dy == 0: return cx, cy
    sx = (bw / 2) / abs(dx) if dx else 1e9
    sy = (bh / 2) / abs(dy) if dy else 1e9
    s = min(sx, sy)
    return cx + dx * s, cy + dy * s

def dashed(d, p, q, col, width, dash=14 * S, gap=10 * S):
    (x1, y1), (x2, y2) = p, q
    L = math.hypot(x2 - x1, y2 - y1)
    if L == 0: return
    ux, uy = (x2 - x1) / L, (y2 - y1) / L
    t = 0
    while t < L:
        e = min(L, t + dash)
        d.line([(x1 + ux * t, y1 + uy * t), (x1 + ux * e, y1 + uy * e)], fill=col, width=width)
        t += dash + gap

def main(out):
    img = Image.new('RGBA', (W * S, H * S), hx('#0b0d16'))
    ov = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    def flush():
        nonlocal ov, d
        img.alpha_composite(ov)
        ov = Image.new('RGBA', img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(ov)
    # paper grain grid
    for gx in range(0, W * S, C * S):
        d.line([(gx, 0), (gx, H * S)], fill=(255, 255, 255, 8), width=1)
    for gy in range(0, H * S, C * S):
        d.line([(0, gy), (W * S, gy)], fill=(255, 255, 255, 8), width=1)
    # layer bands
    bands = [("القمة والسماء", 0, 8.5), ("السطح", 8.5, 13.5), ("تحت السطح", 13.5, 19.5), ("الأعماق", 19.5, 25.5), ("القاع", 25.5, 30.5)]
    fsmall = ImageFont.truetype(FONT, 20 * S)
    for i, (lbl, a, b) in enumerate(bands):
        x1, y1 = px(-1.6, a); x2, y2 = px(66.2, b)
        d.rectangle([x1, y1, x2, y2], fill=(255, 255, 255, 6 if i % 2 else 12))
        d.text((x1 + 8 * S, y1 + 6 * S), lbl, font=fsmall, fill=(200, 200, 220, 120), direction='rtl', language='ar')
    # torn page edge
    ex, _ = px(66.6, 0)
    rng = random.Random(3)
    pts = []
    for yy in range(0, H * S, 18 * S):
        pts.append((ex + rng.randint(-10, 10) * S, yy))
    d.line(pts, fill=(240, 232, 210, 160), width=4 * S)
    d.text((ex + 20 * S, px(0, 30)[1]), "حافة الصفحة", font=fsmall, fill=(240, 232, 210, 160), direction='rtl', language='ar')
    flush()
    # connections under regions
    kinds = {"main": (hx('#f5c457', 230), 7), "side": (hx('#9aa0b8', 170), 4), "short": (hx('#58d6e0', 200), 4)}
    for a, b, dirn, g, k, note in w.EDGES:
        ca, cb = centre(a), centre(b)
        pa, pb = border_point(a, *cb), border_point(b, *ca)
        P, Q = px(*pa), px(*pb)
        col, wd = kinds[k]
        if k == 'short':
            dashed(d, P, Q, col, wd * S)
        else:
            d.line([P, Q], fill=col, width=wd * S)
        if g:
            mx, my = (P[0] + Q[0]) / 2, (P[1] + Q[1]) / 2
            r = 15 * S
            d.ellipse([mx - r, my - r, mx + r, my + r], fill=hx('#141826'), outline=col, width=2 * S)
            f = ImageFont.truetype(FONT, 15 * S)
            t = str(g)
            tw = d.textlength(t, font=f)
            d.text((mx - tw / 2, my - 10 * S), t, font=f, fill=(255, 255, 255, 230))
    flush()
    # regions
    fname = ImageFont.truetype(FONT, 22 * S)
    fnum = ImageFont.truetype(FONT, 30 * S)
    for n, (name, x, y, bw, bh, base, acc, layer) in w.REGIONS.items():
        x1, y1 = px(x, y); x2, y2 = px(x + bw, y + bh)
        d.rounded_rectangle([x1, y1, x2, y2], radius=10 * S, fill=hx(base, 70), outline=hx(acc, 150), width=2 * S)
        flush()
        cells, sk = rooms_for(n)
        # corridors between consecutive cells
        for c1, c2 in zip(cells, cells[1:]):
            p1 = px(c1[0] + c1[2] / 2, c1[1] + c1[3] / 2); p2 = px(c2[0] + c2[2] / 2, c2[1] + c2[3] / 2)
            d.line([p1, (p2[0], p1[1]), p2], fill=hx(acc, 110), width=3 * S)
        for c in cells:
            a1 = px(c[0], c[1]); a2 = px(c[0] + c[2], c[1] + c[3])
            if c in sk:
                d.rectangle([a1, a2], fill=hx(base, 120))
                for side in ((a1, (a2[0], a1[1])), ((a2[0], a1[1]), a2), (a2, (a1[0], a2[1])), ((a1[0], a2[1]), a1)):
                    dashed(d, side[0], side[1], hx('#ffffff', 200), 2 * S, 6 * S, 5 * S)
            else:
                d.rectangle([a1, a2], fill=hx(base, 220), outline=hx(acc, 230), width=2 * S)
        # label
        cx, cy = px(x + bw / 2, y + bh / 2)
        num = str(n)
        tw = d.textlength(num, font=fnum)
        d.ellipse([cx - 26 * S, cy - 48 * S, cx + 26 * S, cy + 4 * S], fill=hx('#0b0d16', 220), outline=hx(acc, 255), width=3 * S)
        d.text((cx - tw / 2, cy - 42 * S), num, font=fnum, fill=hx('#ffffff'))
        lw = d.textlength(name, font=fname, direction='rtl', language='ar')
        d.rounded_rectangle([cx - lw / 2 - 8 * S, cy + 8 * S, cx + lw / 2 + 8 * S, cy + 40 * S], radius=6 * S, fill=hx('#0b0d16', 200))
        d.text((cx - lw / 2, cy + 10 * S), name, font=fname, fill=hx('#f4ead0'), direction='rtl', language='ar')
    flush()
    # title and legend
    ftitle = ImageFont.truetype(FONT, 48 * S)
    t = "خريطة عالم باليموريا"
    tw = d.textlength(t, font=ftitle, direction='rtl', language='ar')
    d.text((W * S / 2 - tw / 2, 18 * S), t, font=ftitle, fill=hx('#f5c457'), direction='rtl', language='ar')
    leg = [("الطريق الرئيسي", '#f5c457', 'line'), ("فرع", '#9aa0b8', 'line'), ("طريق مختصر ينفتح من جهة وحدة", '#58d6e0', 'dash'),
           ("صفحة", '#d6d1c4', 'box'), ("سكتش", '#ffffff', 'dbox'), ("الرقم بالدائرة: المنطقة اللي تعطي القدرة المطلوبة", '#ffffff', 'circle')]
    lx = W * S - 40 * S; ly = 90 * S
    for lbl, col, kind in leg:
        tw = d.textlength(lbl, font=fsmall, direction='rtl', language='ar')
        d.text((lx - tw, ly), lbl, font=fsmall, fill=hx('#e6e2d6'), direction='rtl', language='ar')
        sx = lx - tw - 70 * S
        if kind == 'line': d.line([(sx, ly + 14 * S), (sx + 55 * S, ly + 14 * S)], fill=hx(col), width=6 * S)
        elif kind == 'dash': dashed(d, (sx, ly + 14 * S), (sx + 55 * S, ly + 14 * S), hx(col), 5 * S)
        elif kind == 'box': d.rectangle([sx, ly + 2 * S, sx + 55 * S, ly + 26 * S], fill=hx('#3b2f6e'), outline=hx('#f5c457'), width=2 * S)
        elif kind == 'dbox':
            for side in (((sx, ly + 2 * S), (sx + 55 * S, ly + 2 * S)), ((sx + 55 * S, ly + 2 * S), (sx + 55 * S, ly + 26 * S)), ((sx + 55 * S, ly + 26 * S), (sx, ly + 26 * S)), ((sx, ly + 26 * S), (sx, ly + 2 * S))):
                dashed(d, side[0], side[1], hx(col), 2 * S, 6 * S, 5 * S)
        else:
            d.ellipse([sx + 15 * S, ly, sx + 43 * S, ly + 28 * S], outline=hx(col), width=2 * S)
        ly += 40 * S
    flush()
    img = img.resize((W, H), Image.LANCZOS).convert('RGB')
    img.save(out, quality=92)

if __name__ == '__main__':
    main(sys.argv[1])
