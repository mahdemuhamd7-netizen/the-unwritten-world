"""UI mock-ups: in-game HUD with touch controls, control button designs, and the equipment screen (code-drawn concepts)."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import make_mood_sheet as mood
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
S = 2
GOLD = (242,196,90,255); INK = (18,15,28,255); PAPER = (244,234,208,255); NAVY = (20,22,48,255)
SAFF = (232,150,40,255); IVORY = (238,230,212,255); DIM = (244,234,208,150)
def age(im, seed=3):
    import random
    rng = random.Random(seed); w, h = im.size
    n = Image.effect_noise((w//4, h//4), 40).resize((w, h)).convert('L')
    tex = Image.merge('RGBA', (n, n, n, Image.new('L', (w, h), 26)))
    im = Image.alpha_composite(im, tex)
    v = Image.new('L', (w, h), 0); dv = ImageDraw.Draw(v)
    dv.ellipse([-w*0.15, -h*0.25, w*1.15, h*1.25], fill=255); v = v.filter(ImageFilter.GaussianBlur(w//10))
    dark = Image.new('RGBA', (w, h), (6,5,12,255)); dark.putalpha(Image.eval(v, lambda x: int((255-x)*0.75)))
    return Image.alpha_composite(im, dark)
def F(sz): return ImageFont.truetype(FONT, int(sz*S))
def T(d, xy, t, sz, fill=PAPER, anchor='mm'):
    d.text((xy[0]*S, xy[1]*S), t, font=F(sz), fill=fill, anchor=anchor, direction='rtl', language='ar')
def C(d, cx, cy, r, **k):
    if 'width' in k: k['width'] = int(k['width']*S)
    d.ellipse([(cx-r)*S, (cy-r)*S, (cx+r)*S, (cy+r)*S], **k)
def L(d, pts, fill=GOLD, w=4): d.line([(x*S, y*S) for x, y in pts], fill=fill, width=int(w*S), joint='curve')
def PG(d, pts, **k):
    if 'width' in k: k['width'] = int(k['width']*S)
    d.polygon([(x*S, y*S) for x, y in pts], **k)
def drop(d, cx, cy, r, fill, outline=INK, w=3):
    pts = [(cx + r*math.sin(a)*(1-0.0*a), cy + r*0.25 - r*math.cos(a)) for a in []]
    top = (cx, cy - r*1.55)
    PG(d, [top, (cx + r*0.72, cy - r*0.55)] + [(cx + r*math.cos(t), cy + r*math.sin(t)) for t in [i*math.pi/14 for i in range(-3, 18)]] + [(cx - r*0.72, cy - r*0.55)], fill=fill, outline=outline, width=w)
def head(d, cx, cy, r, full=True):  # health unit: Midad's ink-drop head
    drop(d, cx, cy, r, INK if full else (60,56,70,140), outline=PAPER if full else (150,140,130,200), w=2.2)
    if full: C(d, cx + r*0.22, cy - r*0.05, r*0.28, fill=GOLD)
def hero(d, cx, by, s=1.0):  # simple Midad silhouette, design locked
    PG(d, [(cx-32*s, by), (cx-22*s, by-70*s), (cx+22*s, by-70*s), (cx+38*s, by)], fill=IVORY, outline=INK, width=3)
    PG(d, [(cx-24*s, by-70*s), (cx+26*s, by-72*s), (cx+60*s, by-58*s), (cx+56*s, by-50*s), (cx+20*s, by-60*s), (cx-22*s, by-58*s)], fill=SAFF, outline=INK, width=2.5)
    drop(d, cx, by-98*s, 24*s, INK, outline=INK, w=1)
    C(d, cx+7*s, by-98*s, 7*s, fill=GOLD)
    L(d, [(cx-30*s, by-40*s), (cx-70*s, by-75*s)], fill=PAPER, w=5*s); L(d, [(cx-30*s, by-40*s), (cx-70*s, by-75*s)], fill=INK, w=1.5)
def btn(d, cx, cy, r, glyph, state='idle', ring=GOLD):
    a = {'idle': 215, 'faded': 90, 'pressed': 255, 'cool': 215}[state]
    C(d, cx+3, cy+5, r, fill=(0,0,0,int(a*0.35)))
    C(d, cx, cy, r, fill=(16,18,40,a), outline=ring[:3]+(a,), width=4 if state != 'pressed' else 6)
    C(d, cx, cy, r-9, outline=(242,196,90,int(a*0.35)), width=1.5)
    if state == 'pressed': C(d, cx, cy, r+10, outline=(242,196,90,110), width=6)
    glyph(d, cx, cy, r, (242,196,90,a) if state != 'cool' else (140,120,80,200))
    if state == 'cool': d.pieslice([(cx-r+4)*S, (cy-r+4)*S, (cx+r-4)*S, (cy+r-4)*S], -90, 140, fill=(242,196,90,70))
# glyphs (gold line pictograms in the ability-icon language)
def g_sword(d, x, y, r, c): L(d, [(x-r*.45, y+r*.45), (x+r*.45, y-r*.45)], c, r*.12); L(d, [(x+r*.45, y-r*.45), (x+r*.2, y-r*.5), (x+r*.5, y-r*.2)], c, r*.08); L(d, [(x-r*.3, y+r*.1), (x-r*.1, y+r*.3)], c, r*.1)
def g_jump(d, x, y, r, c): L(d, [(x-r*.4, y+r*.1), (x, y-r*.35), (x+r*.4, y+r*.1)], c, r*.13); L(d, [(x-r*.25, y+r*.4), (x+r*.25, y+r*.4)], c, r*.1)
def g_dash(d, x, y, r, c):
    for k in (-1, 0, 1): L(d, [(x-r*.45, y+k*r*.25), (x+r*.15-abs(k)*r*.15, y+k*r*.25)], c, r*.08)
    PG(d, [(x+r*.15, y-r*.35), (x+r*.5, y), (x+r*.15, y+r*.35)], fill=c)
def g_tool(d, x, y, r, c):
    L(d, [(x-r*.4, y+r*.35), (x+r*.3, y-r*.35)], c, r*.1); PG(d, [(x+r*.3, y-r*.35), (x+r*.5, y-r*.5), (x+r*.42, y-r*.22)], fill=c)
    for i in range(3): C(d, x-r*.35+i*r*.28, y+r*.62, r*.07, fill=c if i < 2 else (120,110,90,160))
def g_eye(d, x, y, r, c): d.chord([(x-r*.5)*S, (y-r*.32)*S, (x+r*.5)*S, (y+r*.32)*S], 0, 360, outline=c, width=int(r*.09*S)); C(d, x, y, r*.14, fill=c)
def g_heal(d, x, y, r, c): L(d, [(x-r*.45, y-r*.2), (x, y-r*.05), (x+r*.45, y-r*.2), (x+r*.45, y+r*.35), (x, y+r*.45), (x-r*.45, y+r*.35), (x-r*.45, y-r*.2)], c, r*.08); L(d, [(x, y-r*.05), (x, y+r*.45)], c, r*.06)
def g_spell(d, x, y, r, c): L(d, [(x-r*.4, y+r*.2), (x-r*.15, y-r*.3), (x+r*.05, y+r*.2), (x+r*.3, y-r*.3), (x+r*.45, y+r*.1)], c, r*.09)
def g_map(d, x, y, r, c): L(d, [(x-r*.45, y-r*.3), (x-r*.15, y-r*.4), (x+r*.15, y-r*.3), (x+r*.45, y-r*.4), (x+r*.45, y+r*.3), (x+r*.15, y+r*.4), (x-r*.15, y+r*.3), (x-r*.45, y+r*.4), (x-r*.45, y-r*.3)], c, r*.07)
def g_pause(d, x, y, r, c): L(d, [(x-r*.18, y-r*.35), (x-r*.18, y+r*.35)], c, r*.13); L(d, [(x+r*.18, y-r*.35), (x+r*.18, y+r*.35)], c, r*.13)
def joystick(d, cx, cy, r, kx=0, ky=0, a=200):
    C(d, cx, cy, r, fill=(16,18,40,int(a*.6)), outline=(242,196,90,a), width=3)
    for k in range(4):
        ang = k*math.pi/2; px, py = cx+math.cos(ang)*(r-14), cy+math.sin(ang)*(r-14)
        C(d, px, py, 4, fill=(242,196,90,a))
    drop(d, cx+kx, cy+ky+8, r*.36, (30,28,52,a+40 if a < 215 else 255), outline=GOLD, w=3)
def gold_count(d, x, y, n):
    drop(d, x, y, 11, GOLD, outline=INK, w=2); T(d, (x+22, y-4), n, 26, PAPER, 'lm')
def number(d, x, y, n):
    C(d, x, y, 15, fill=(214,64,52,255), outline=PAPER, width=2); T(d, (x, y), n, 17, PAPER)

def hud(out):
    W, H = 1600, 900
    t = mood.tile(1); tw_, th_ = t.size
    bg = t.crop((0, int(th_*0.2), int(tw_*0.97), int(th_*0.85))).resize((W*S, H*S), Image.LANCZOS)
    dark = Image.new('RGBA', bg.size, (8,8,20,60)); im = Image.alpha_composite(bg.convert('RGBA'), dark)
    ov = Image.new('RGBA', im.size, (0,0,0,0)); d = ImageDraw.Draw(ov)
    # gameplay floor + hero
    PG(d, [(0, 700), (1600, 690), (1600, 900), (0, 900)], fill=(22,18,40,255), outline=INK, width=4)
    L(d, [(0, 700), (1600, 690)], (240,214,150,255), 3)
    hero(d, 640, 695, 1.15)
    # top-left (shown on the right in RTL? health stays top-left per rules)
    for i in range(7): head(d, 60+i*44, 70, 17, full=i < 5)
    # memory meter: a small inkwell that fills
    PG(d, [(390, 40), (440, 40), (448, 100), (382, 100)], fill=(30,28,52,230), outline=GOLD, width=3)
    PG(d, [(386, 78), (444, 78), (447, 98), (383, 98)], fill=(120,190,255,230))
    gold_count(d, 64, 128, '1,240')
    for i in range(3): C(d, 64+i*30, 172, 10, fill=(242,196,90,255) if i < 2 else (80,70,60,200), outline=INK, width=2)
    # top-right
    btn(d, 1530, 62, 36, g_pause); btn(d, 1450, 62, 36, g_map)
    # bottom-left joystick, heal above
    joystick(d, 190, 740, 110, kx=28, ky=-6)
    btn(d, 120, 520, 48, g_heal)
    # bottom-right cluster (sized by importance)
    btn(d, 1460, 770, 80, g_jump, 'pressed')
    btn(d, 1300, 650, 66, g_sword)
    btn(d, 1300, 810, 52, g_dash)
    btn(d, 1460, 600, 52, g_tool, 'cool')
    btn(d, 1180, 560, 42, g_spell)
    btn(d, 1520, 470, 38, g_eye, 'faded')
    # design callouts
    marks = [(60, 30, '١'), (415, 25, '٢'), (40, 128, '٣'), (40, 172, '٤'), (1490, 20, '٥'), (190, 610, '٦'), (120, 455, '٧'), (1460, 670, '٨'), (1300, 570, '٩'), (1260, 780, '١٠'), (1500, 560, '١١'), (1180, 505, '١٢'), (1520, 418, '١٣')]
    for x, y, n in marks: number(d, x, y, n)
    im = Image.alpha_composite(age(im, 9), ov)
    # legend strip
    leg = Image.new('RGBA', (W*S, 210*S), (14,14,26,255)); dl = ImageDraw.Draw(leg)
    T(dl, (W/2, 30), 'شاشة اللعب (تصور بالكود): بلا أي كلام أثناء اللعب، والأرقام الحمر ملاحظات تصميم بس', 26, GOLD)
    items = ['١ رؤوس الصحة', '٢ مقياس الذاكرة (محبرة)', '٣ الحبر الذهبي', '٤ حبر العلاقات', '٥ الإيقاف والخريطة', '٦ عصا الحركة (قطرة)', '٧ الشفاء',
             '٨ القفز (الأكبر)', '٩ السيف', '١٠ الشطبة والقدرات', '١١ أداة الحزام وشحناتها', '١٢ الكلمة السحرية', '١٣ العين (تبهت لما ما تنحتاج)']
    for i, t in enumerate(items):
        c, r = i % 5, i // 5
        T(dl, (W - 30 - c*312, 85 + r*45), t, 21, PAPER, 'rm')
    full = Image.new('RGBA', (W*S, (H+210)*S)); full.paste(im, (0, 0)); full.paste(leg, (0, H*S))
    full.resize((W, H+210), Image.LANCZOS).convert('RGB').save(out, quality=92)

def controls(out):
    W, H = 1600, 1000
    im = Image.new('RGBA', (W*S, H*S), (11,13,22,255)); d = ImageDraw.Draw(im)
    T(d, (W/2, 40), 'أزرار التحكم: الشكل والحالات والتوزيعات (تصور بالكود)', 32, GOLD)
    glyphs = [(g_jump, 'قفز'), (g_sword, 'سيف'), (g_dash, 'شطبة'), (g_tool, 'أداة'), (g_spell, 'كلمة'), (g_heal, 'شفاء'), (g_eye, 'عين'), (g_map, 'خريطة')]
    for i, (g, t) in enumerate(glyphs):
        x = W - 110 - i*190
        btn(d, x, 160, 60, g); T(d, (x, 248), t, 22)
    T(d, (W - 40, 320), 'الحالات', 26, GOLD, 'rm')
    for i, (st, t) in enumerate([('idle', 'عادي'), ('pressed', 'مضغوط: يكبر ويضوي'), ('cool', 'ينتظر: يتعبى مثل ساعة'), ('faded', 'باهت: ما ينحتاج هسه')]):
        x = W - 160 - i*380
        btn(d, x, 420, 60, g_sword, st); T(d, (x, 510), t, 21)
    T(d, (W - 40, 580), 'التوزيعات', 26, GOLD, 'rm')
    def phone(ox, oy, title, layout):
        pw, ph = 460, 240
        d.rounded_rectangle([ox*S, oy*S, (ox+pw)*S, (oy+ph)*S], radius=26*S, fill=(30,32,58,255), outline=PAPER, width=3*S)
        for (fx, fy, r, g) in layout:
            if g is None: joystick(d, ox + fx*pw, oy + fy*ph, r)
            else: btn(d, ox + fx*pw, oy + fy*ph, r, g)
        T(d, (ox + pw/2, oy + ph + 30), title, 21)
    phone(1100, 630, 'الافتراضي: الحركة يسار والضرب يمين', [(.16, .72, 40, None), (.88, .76, 34, g_jump), (.75, .5, 28, g_sword), (.62, .8, 22, g_dash), (.9, .38, 22, g_tool), (.08, .25, 18, g_pause)])
    phone(590, 630, 'لليد اليسرى: معكوس', [(.84, .72, 40, None), (.12, .76, 34, g_jump), (.25, .5, 28, g_sword), (.38, .8, 22, g_dash), (.1, .38, 22, g_tool), (.92, .25, 18, g_pause)])
    phone(80, 630, 'المضغوط: أزرار أقل، والقدرات بالسحب', [(.16, .72, 40, None), (.86, .7, 40, g_jump), (.68, .62, 32, g_sword), (.92, .3, 18, g_pause)])
    im = age(im, 5); d = ImageDraw.Draw(im)
    T(d, (W/2, 960), 'كل زر: دائرة حبر كحلي بحافة ذهبية، وعصا الحركة قطرة ورمز ذهبي بنفس لغة أيقونات القدرات. الحجم والمكان والشفافية تتعدل من الإعدادات', 21, PAPER)
    im.resize((W, H), Image.LANCZOS).convert('RGB').save(out, quality=92)

def equip(out):
    W, H = 1600, 900
    im = Image.new('RGBA', (W*S, H*S), (16,14,30,255)); d = ImageDraw.Draw(im)
    # lectern page backdrop
    d.rounded_rectangle([30*S, 30*S, 1570*S, 870*S], radius=30*S, fill=(52,44,40,255), outline=(120,92,50,255), width=4*S)
    d.rounded_rectangle([50*S, 50*S, 1550*S, 850*S], radius=22*S, outline=(150,118,62,255), width=2*S)
    for x, y in [(70, 70), (1530, 70), (70, 830), (1530, 830)]: PG(d, [(x, y-14), (x+14, y), (x, y+14), (x-14, y)], fill=GOLD)
    # tabs (icons only, selected one gold)
    tabs = [g_sword, g_tool, g_heal, g_spell, g_eye]
    for i, g in enumerate(tabs):
        x = 1450 - i*110
        C(d, x, 100, 38, fill=NAVY if i else (60,40,20,255), outline=GOLD if i == 0 else (120,100,70,255), width=4 if i == 0 else 2)
        g(d, x, 100, 38, GOLD if i == 0 else (200,180,130,255))
    T(d, (1450, 158), 'الأقلام', 20, PAPER)
    # hero on the right side (RTL first)
    C(d, 1290, 520, 190, fill=(104,90,72,255), outline=(150,118,62,255), width=3)
    hero(d, 1290, 640, 2.2)
    # nib slot (big diamond) + ink slot + sharpening pips
    def diamond(cx, cy, r, fill=NAVY, ring=GOLD, w=4):
        PG(d, [(cx, cy-r), (cx+r, cy), (cx, cy+r), (cx-r, cy)], fill=fill, outline=ring, width=w)
    diamond(1000, 300, 78); g_spell(d, 1000, 300, 70, GOLD); T(d, (1000, 400), 'القلم', 21, PAPER)
    drop(d, 820, 310, 40, (200,70,40,255), outline=INK, w=3); T(d, (820, 400), 'الحبر', 21, PAPER)
    for i in range(5): PG(d, [(940+i*34, 455), (955+i*34, 440), (970+i*34, 455), (955+i*34, 470)], fill=GOLD if i < 3 else (160,140,110,255), outline=INK, width=2)
    T(d, (1010, 495), 'بري السيف', 19, PAPER)
    # belt tools
    T(d, (1060, 560), 'الحزام', 22, PAPER, 'rm')
    for i in range(4):
        x = 1000 - i*110; locked = i >= 2
        d.rounded_rectangle([(x-44)*S, 600*S, (x+44)*S, 688*S], radius=14*S, fill=NAVY if not locked else (70,62,56,255), outline=GOLD if not locked else (30,26,24,255), width=3*S)
        if not locked: (g_tool if i == 0 else g_dash)(d, x, 644, 44, GOLD)
        else: L(d, [(x-14, 630), (x+14, 658)], INK, 4); L(d, [(x+14, 630), (x-14, 658)], INK, 4)
    # spells
    T(d, (1060, 712), 'الكلمات', 22, PAPER, 'rm')
    for i in range(2):
        x = 1000 - i*110
        C(d, x, 780, 40, fill=NAVY, outline=GOLD, width=3); g_spell(d, x, 780, 40, GOLD)
    # footnote notches + collected grid (left side)
    T(d, (640, 110), 'خانات الحواشي', 22, PAPER, 'rm')
    for i in range(8):
        x = 600 - i*64; used = i < 3
        PG(d, [(x-22, 150), (x+22, 150), (x+22, 186), (x, 200), (x-22, 186)], fill=GOLD if used else (80,70,62,255), outline=INK, width=2)
    T(d, (640, 250), 'الحواشي اللي عندك', 22, PAPER, 'rm')
    for k in range(20):
        c, r = k % 7, k // 7; x = 600 - c*72; y = 310 + r*86; got = k < 14
        d.rounded_rectangle([(x-30)*S, (y-34)*S, (x+30)*S, (y+34)*S], radius=8*S, fill=(214,198,160,255) if got else (70,62,56,255), outline=(20,16,14,255), width=2*S)
        if got: T(d, (x, y-2), '*' if k % 3 == 0 else '†' if k % 3 == 1 else '‡', 30, (90,60,30,255))
        if k == 4: d.rounded_rectangle([(x-36)*S, (y-40)*S, (x+36)*S, (y+40)*S], radius=10*S, outline=(214,64,52,255), width=4*S)
    # selected card
    d.rounded_rectangle([90*S, 590*S, 580*S, 830*S], radius=18*S, fill=NAVY, outline=GOLD, width=3*S)
    T(d, (555, 630), 'حاشية الفانوس', 28, GOLD, 'rm')
    T(d, (555, 685), 'الحبر الذهبي اللي تجمعه يعمي الأعداء', 21, PAPER, 'rm')
    T(d, (555, 735), 'تاخذ خانة وحدة', 20, DIM, 'rm')
    for i in range(1): PG(d, [(140+i*50, 770), (170+i*50, 770), (170+i*50, 795), (155+i*50, 805), (140+i*50, 795)], fill=GOLD, outline=INK, width=2)
    age(im, 7).resize((W, H), Image.LANCZOS).convert('RGB').save(out, quality=92)

if __name__ == '__main__':
    o = sys.argv[1]
    hud(os.path.join(o, 'UI_HUD.jpg')); controls(os.path.join(o, 'UI_CONTROLS.jpg')); equip(os.path.join(o, 'UI_EQUIP.jpg'))
