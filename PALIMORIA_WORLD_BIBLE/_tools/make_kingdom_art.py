"""Kingdom political map and key castles/cities sheet (code-drawn concepts in the mature dark direction)."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import world_data as w
from kingdom_data import K, HOUSES
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
PAPER = (232,218,186,255); GOLD = (214,172,84,255); INK = (16,12,18,255)
ar = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩'); A = lambda v: str(v).translate(ar)
def hx(h, a=255): h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0,2,4)) + (a,)
def F(s): return ImageFont.truetype(FONT, int(s))
def T(d, xy, t, s, fill, anchor='mm', stroke=0, sf=INK):
    d.text(xy, t, font=F(s), fill=fill, anchor=anchor, direction='rtl', language='ar', stroke_width=stroke, stroke_fill=sf)
def grain(im, a=30, seed=1):
    w_, h_ = im.size
    n = Image.effect_noise((w_//3, h_//3), 50).resize((w_, h_)).convert('L')
    return Image.alpha_composite(im, Image.merge('RGBA', (n, n, n, Image.new('L', (w_, h_), a))))
def vignette(im, k=0.8):
    w_, h_ = im.size; v = Image.new('L', (w_, h_), 0); ImageDraw.Draw(v).ellipse([-w_*.1, -h_*.2, w_*1.1, h_*1.2], fill=255)
    v = v.filter(ImageFilter.GaussianBlur(w_//9)); dk = Image.new('RGBA', (w_, h_), (4,3,8,255)); dk.putalpha(Image.eval(v, lambda x: int((255-x)*k)))
    return Image.alpha_composite(im, dk)

# ---------- building silhouettes (used by map icons and the castles sheet) ----------
def tower(d, x, base, w_, h_, col, roof='spire', win=None, rng=None):
    d.rectangle([x, base-h_, x+w_, base], fill=col)
    if roof == 'spire': d.polygon([(x-w_*.12, base-h_), (x+w_/2, base-h_-w_*1.6), (x+w_*1.12, base-h_)], fill=col)
    elif roof == 'dome': d.chord([x-w_*.1, base-h_-w_*.7, x+w_*1.1, base-h_+w_*.6], 180, 360, fill=col)
    elif roof == 'crenel':
        k = max(3, int(w_/10))
        for i in range(k):
            if i % 2 == 0: d.rectangle([x+i*w_/k, base-h_-w_*.18, x+(i+1)*w_/k, base-h_], fill=col)
    elif roof == 'flat': pass
    if win and rng:
        for _ in range(int(h_/28)):
            if rng.random() < .55:
                wx = x + rng.uniform(.2, .7)*w_; wy = base - rng.uniform(.15, .9)*h_
                d.rectangle([wx, wy, wx+max(2, w_*.08), wy+max(4, w_*.16)], fill=win)
def wall(d, x0, x1, base, h_, col):
    d.rectangle([x0, base-h_, x1, base], fill=col)
    step = max(8, h_*.35)
    x = x0
    while x < x1: d.rectangle([x, base-h_-step*.5, min(x+step*.5, x1), base-h_], fill=col); x += step

def scene(kind, W, H, sky, glow, rng):
    im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / H; c = tuple(int(sky[0][i]*(1-t) + sky[1][i]*t) for i in range(3)) + (255,)
        d.line([(0, y), (W, y)], fill=c)
    # glow behind
    g = Image.new('RGBA', (W, H), (0,0,0,0)); dg = ImageDraw.Draw(g)
    dg.ellipse([W*.25, H*.05, W*.75, H*.75], fill=glow[:3]+(120,)); g = g.filter(ImageFilter.GaussianBlur(W//8)); im = Image.alpha_composite(im, g)
    base = H*.86
    def layer(col, scale, seed, fog):
        nonlocal im
        ly = Image.new('RGBA', (W, H), (0,0,0,0)); dl = ImageDraw.Draw(ly); r = random.Random(seed)
        kind(dl, W, H, base, col, scale, r, glow)
        if fog: ly = ly.filter(ImageFilter.GaussianBlur(fog))
        im = Image.alpha_composite(im, ly)
        f = Image.new('RGBA', (W, H), (0,0,0,0)); df = ImageDraw.Draw(f)
        for k in range(6): df.rectangle([0, base - H*.08*k, W, base], fill=sky[1][:3] + (18,))
        im = Image.alpha_composite(im, f.filter(ImageFilter.GaussianBlur(12)))
    layer(tuple(int(c*.75) for c in sky[1][:3]) + (255,), .55, 3, 3)
    layer((14,10,18,255), 1.0, 7, 0)
    d = ImageDraw.Draw(im); d.rectangle([0, base, W, H], fill=(8,6,10,255))
    # ash / particles
    for _ in range(120):
        x, y = rng.uniform(0, W), rng.uniform(0, H*.85); s = rng.uniform(1, 3)
        d.ellipse([x, y, x+s, y+s], fill=glow[:3] + (int(rng.uniform(60, 160)),))
    return im

def k_capital(d, W, H, base, col, sc, r, glow):  # burned dome palace in a city of numbered towers
    for i in range(14):
        w_ = r.uniform(30, 60)*sc; x = r.uniform(0, W)
        tower(d, x, base, w_, r.uniform(80, 230)*sc, col, r.choice(['spire','flat','crenel']), glow[:3]+(200,), r)
    cx = W/2; tower(d, cx-130*sc, base, 260*sc, 200*sc, col, 'flat', glow[:3]+(220,), r)
    d.chord([cx-150*sc, base-200*sc-170*sc, cx+150*sc, base-200*sc+120*sc], 180, 360, fill=col)
    for k in range(7):  # broken dome ribs
        a = math.pi + k*math.pi/6; d.line([(cx, base-330*sc), (cx+math.cos(a)*170*sc, base-200*sc+math.sin(a)*20*sc-40*sc)], fill=col, width=int(6*sc))
    d.rectangle([cx-30*sc, base-340*sc, cx+30*sc, base-250*sc], fill=(0,0,0,0)) if sc < 1 else None
    for x in (cx-210*sc, cx+170*sc): tower(d, x, base, 40*sc, 300*sc, col, 'spire', glow[:3]+(230,), r)
def k_seals(d, W, H, base, col, sc, r, glow):  # nested fortress, giant lock facade
    for i in range(10):
        w_ = r.uniform(50, 90)*sc; tower(d, r.uniform(0, W), base, w_, r.uniform(120, 260)*sc, col, 'crenel', glow[:3]+(200,), r)
    wall(d, 0, W, base, 90*sc, col)
    cx = W/2; tower(d, cx-150*sc, base, 300*sc, 260*sc, col, 'crenel', glow[:3]+(210,), r)
    d.ellipse([cx-60*sc, base-250*sc, cx+60*sc, base-130*sc], outline=col, width=int(26*sc))
    d.rectangle([cx-80*sc, base-170*sc, cx+80*sc, base-40*sc], fill=col)
    d.ellipse([cx-16*sc, base-125*sc, cx+16*sc, base-93*sc], fill=glow[:3]+(255,)); d.rectangle([cx-7*sc, base-100*sc, cx+7*sc, base-60*sc], fill=glow[:3]+(255,))
def k_white(d, W, H, base, col, sc, r, glow):  # sharp ice spires over buried city
    for i in range(18):
        x = r.uniform(0, W); w_ = r.uniform(20, 70)*sc; h_ = r.uniform(120, 420)*sc
        d.polygon([(x, base), (x+w_*.5, base-h_), (x+w_, base)], fill=col)
    cx = W/2
    for k, (dx, h_) in enumerate([(-90, 360), (0, 520), (90, 380), (-170, 260), (170, 270)]):
        d.polygon([(cx+dx*sc-50*sc, base), (cx+dx*sc, base-h_*sc), (cx+dx*sc+50*sc, base)], fill=col)
    for _ in range(25):
        x, y = r.uniform(cx-200*sc, cx+200*sc), r.uniform(base-300*sc, base-30*sc); d.rectangle([x, y, x+3*sc, y+7*sc], fill=glow[:3]+(200,))
def k_stapler(d, W, H, base, col, sc, r, glow):  # iron fortress, layered walls, cannons
    wall(d, 0, W, base, 140*sc, col); wall(d, W*.15, W*.85, base, 230*sc, col)
    for x in (W*.15, W*.32, W*.5, W*.68, W*.83):
        tower(d, x-35*sc, base, 70*sc, 330*sc, col, 'crenel', glow[:3]+(220,), r)
        d.rectangle([x+30*sc, base-300*sc, x+90*sc, base-285*sc], fill=col)
    for i in range(30): x = r.uniform(0, W); d.line([(x, base-140*sc), (x, base-180*sc)], fill=col, width=int(3*sc))
def k_wall(d, W, H, base, col, sc, r, glow):  # the great wall at the edge, torn
    for i in range(int(W/(120*sc))+1):
        x = i*120*sc; h_ = 260*sc if i % 3 else 380*sc
        if 4 <= i <= 5: h_ *= r.uniform(.2, .5)
        tower(d, x, base, 120*sc, h_, col, 'crenel' if i % 3 else 'spire', glow[:3]+(180,), r)
    d.polygon([(W*.43, base), (W*.47, base-300*sc), (W*.52, base-120*sc), (W*.56, base-320*sc), (W*.6, base)], fill=(0,0,0,0))
def k_clock(d, W, H, base, col, sc, r, glow):  # clock castle, gear towers, giant calendar face
    cx = W/2
    for x in (cx-260*sc, cx+180*sc, cx-380*sc, cx+320*sc): tower(d, x, base, 80*sc, r.uniform(240, 340)*sc, col, 'spire', glow[:3]+(200,), r)
    tower(d, cx-170*sc, base, 340*sc, 230*sc, col, 'flat', glow[:3]+(200,), r)
    d.ellipse([cx-150*sc, base-480*sc, cx+150*sc, base-180*sc], fill=col)
    d.ellipse([cx-120*sc, base-450*sc, cx+120*sc, base-210*sc], outline=glow[:3]+(220,), width=int(5*sc))
    d.line([(cx, base-330*sc), (cx, base-430*sc)], fill=glow[:3]+(255,), width=int(7*sc)); d.line([(cx, base-330*sc), (cx+60*sc, base-300*sc)], fill=glow[:3]+(255,), width=int(7*sc))
    for k in range(12):
        a = k*math.pi/6; gx, gy = cx+math.cos(a)*165*sc, base-330*sc+math.sin(a)*165*sc
        d.rectangle([gx-14*sc, gy-14*sc, gx+14*sc, gy+14*sc], fill=col)

CASTLES = [(7, k_capital, ((40,24,26),(110,52,28)), (255,122,38)), (13, k_seals, ((30,14,18),(92,30,32)), (255,190,90)),
           (23, k_white, ((40,52,70),(150,170,190)), (210,235,255)), (12, k_stapler, ((22,24,30),(70,74,86)), (255,170,80)),
           (16, k_clock, ((26,22,36),(90,70,60)), (240,200,120)), (27, k_wall, ((30,30,36),(190,184,170)), (255,240,210))]

def castles(out):
    PW, PH = 900, 560; cols = 2; W = PW*cols; H = PH*3 + 110
    sheet = Image.new('RGBA', (W, H), (10,8,14,255)); d = ImageDraw.Draw(sheet)
    T(d, (W/2, 55), 'قلاع ومدن مملكة القِرطاس (تصور بالكود للطابع والحجم، مو الرسم النهائي)', 34, GOLD)
    for i, (n, fn, sky, glow) in enumerate(CASTLES):
        rng = random.Random(n)
        p = scene(fn, PW*2, PH*2, (sky[0]+(255,), sky[1]+(255,)), glow+(255,), rng)
        p = vignette(grain(p, 22, n), .7).resize((PW-20, PH-20), Image.LANCZOS)
        c = cols-1-(i % cols); r = i // cols; ox, oy = c*PW+10, 110 + r*PH
        sheet.paste(p, (ox, oy))
        dd = ImageDraw.Draw(sheet)
        dd.rectangle([ox, oy, ox+PW-21, oy+PH-21], outline=(120,92,50,255), width=3)
        T(dd, (ox+PW-40, oy+PH-88), K[n]['title'], 28, PAPER, 'rm', 3)
        T(dd, (ox+PW-40, oy+PH-50), f"المنطقة {A(n)} · {HOUSES[K[n]['house']][0]}", 20, (200,180,140,255), 'rm', 2)
    sheet.convert('RGB').save(out, quality=92)

ICON = {'مدينة':'city','قلعة':'castle','حصن':'castle','قصر':'palace','العاصمة':'capital','معبد':'temple','دير':'temple','مرصد':'tower',
        'سلسلة':'castle','سور':'wall','أكاديمية':'palace','مقاطعة':'palace','أطلال':'ruin','عالم':'ruin','معابد':'temple'}
def icon_kind(kind):
    for k, v in ICON.items():
        if kind.startswith(k): return v
    return 'city'
def map_icon(d, cx, cy, s, kind, col):
    if kind == 'capital':
        d.rectangle([cx-s, cy-s*.3, cx+s, cy+s*.6], fill=col); d.chord([cx-s*.8, cy-s*1.3, cx+s*.8, cy+s*.2], 180, 360, fill=col)
        for x in (cx-s*1.2, cx+s*.9): d.rectangle([x, cy-s*1.1, x+s*.3, cy+s*.6], fill=col); d.polygon([(x-s*.1, cy-s*1.1), (x+s*.15, cy-s*1.7), (x+s*.4, cy-s*1.1)], fill=col)
    elif kind == 'castle':
        d.rectangle([cx-s, cy-s*.4, cx+s, cy+s*.6], fill=col)
        for x in (cx-s, cx+s*.6): d.rectangle([x, cy-s, x+s*.4, cy+s*.6], fill=col)
        for k in range(5): d.rectangle([cx-s+k*s*.45, cy-s*.6, cx-s+k*s*.45+s*.22, cy-s*.4], fill=col)
    elif kind == 'palace':
        d.rectangle([cx-s, cy-s*.2, cx+s, cy+s*.6], fill=col); d.chord([cx-s*.5, cy-s*.9, cx+s*.5, cy+s*.1], 180, 360, fill=col)
        d.polygon([(cx-s*.1, cy-s*.9), (cx, cy-s*1.4), (cx+s*.1, cy-s*.9)], fill=col)
    elif kind == 'temple':
        d.polygon([(cx-s, cy-s*.2), (cx, cy-s*.9), (cx+s, cy-s*.2)], fill=col); d.rectangle([cx-s*.8, cy-s*.2, cx+s*.8, cy+s*.6], fill=col)
    elif kind == 'tower':
        d.rectangle([cx-s*.3, cy-s, cx+s*.3, cy+s*.6], fill=col); d.chord([cx-s*.5, cy-s*1.4, cx+s*.5, cy-s*.6], 180, 360, fill=col)
    elif kind == 'wall':
        d.rectangle([cx-s*1.3, cy-s*.2, cx+s*1.3, cy+s*.6], fill=col)
        for k in range(6): d.rectangle([cx-s*1.3+k*s*.5, cy-s*.45, cx-s*1.3+k*s*.5+s*.25, cy-s*.2], fill=col)
    elif kind == 'ruin':
        for k, h_ in enumerate([.9, .4, .7, .2]): d.rectangle([cx-s+k*s*.55, cy+s*.6-h_*s*1.4, cx-s+k*s*.55+s*.35, cy+s*.6], fill=col)
    else:
        for k, h_ in enumerate([.8, 1.2, .6, 1.0]): d.rectangle([cx-s+k*s*.5, cy+s*.6-h_*s, cx-s+k*s*.5+s*.42, cy+s*.6], fill=col)

def kingdom_map(out):
    C = 26; PAD = 3; W = (78+2*PAD)*C; H = (31+2*PAD)*C + 260
    im = Image.new('RGBA', (W, H), (44,36,30,255))
    im = grain(im, 40, 9); d = ImageDraw.Draw(im)
    def P(x, y): return (x+PAD)*C, (y+PAD)*C + 90
    # roads
    for a, b, *_ in w.EDGES:
        ra, rb = w.REGIONS[a], w.REGIONS[b]
        pa = P(ra[1]+ra[3]/2, ra[2]+ra[4]/2); pb = P(rb[1]+rb[3]/2, rb[2]+rb[4]/2)
        d.line([pa, pb], fill=(120,96,60,200), width=3)
    for n, (name, x, y, bw, bh, base, acc, layer) in w.REGIONS.items():
        k = K[n]; hc = hx(HOUSES[k['house']][2])
        x0, y0 = P(x, y); x1, y1 = P(x+bw, y+bh)
        d.rounded_rectangle([x0+3, y0+3, x1-3, y1-3], radius=10, fill=hc[:3]+(70,), outline=hc[:3]+(230,), width=3)
        cx, cy = (x0+x1)/2, (y0+y1)/2 - 8
        map_icon(d, cx, cy, 16 if n not in (7, 13, 19) else 24, icon_kind(k['kind']), (16,12,18,255))
        short = k['title'].split('،')[0]
        fs = 15
        while fs > 9 and d.textlength(short, font=F(fs), direction='rtl', language='ar') > (x1-x0)-14: fs -= 1
        T(d, (cx, y1-34), short, fs, PAPER, 'mm', 3)
        T(d, (x1-14, y0+16), A(n), 14, (230,210,160,255), 'rm', 2)
    T(d, (W/2, 45), 'مملكة القِرطاس: الخريطة السياسية', 44, GOLD, 'mm', 3)
    # legend
    ly = H - 170
    for i, (key, (nm, desc, col)) in enumerate(HOUSES.items()):
        c = i % 4; r = i // 4; x = W - 60 - c*480; y = ly + r*70
        d.rounded_rectangle([x-36, y-18, x, y+18], radius=6, fill=hx(col)[:3]+(120,), outline=hx(col), width=3)
        T(d, (x-50, y), nm, 22, PAPER, 'rm', 2)
    vignette(im, .6).convert('RGB').save(out, quality=92)

if __name__ == '__main__':
    o = sys.argv[1]
    kingdom_map(os.path.join(o, 'KINGDOM_MAP.jpg')); castles(os.path.join(o, 'CASTLES.jpg'))
