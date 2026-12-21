"""Code-drawn concept sheet for enemies added in the story pass (concept only, not final art)."""
import sys, math
from PIL import Image, ImageDraw, ImageFont
from make_creature_sheet import S, CW, CH, INK, FONT, hx, P, poly, ell, eye, shadow

def arc(d, box, a0, a1, fill, w):
    d.arc(box, a0, a1, fill=INK, width=(w+6)*S); d.arc(box, a0, a1, fill=fill, width=w*S)
def B(ox, oy, x0, y0, x1, y1): return [ox+x0*S, oy+y0*S, ox+x1*S, oy+y1*S]

def crumple(d, ox, oy):  # R1 crumpled draft
    shadow(d, ox+180*S, oy+300*S, 90)
    pts=[(180+math.cos(a)*r, 200+math.sin(a)*r) for a,r in [(i*math.pi/9, 95 if i%2 else 70) for i in range(18)]]
    poly(d, P(pts,ox,oy), hx('#efe7d4'))
    for a,b in [((130,170),(210,150)),((150,240),(230,210)),((200,130),(190,260))]: d.line(P([a,b],ox,oy), fill=hx('#a89b7e'), width=3*S)
    eye(d, ox+200*S, oy+190*S, 16, '#ffd27a')
def compass(d, ox, oy):  # R9 small compass
    shadow(d, ox+180*S, oy+318*S, 80)
    poly(d, P([(176,70),(186,70),(120,310),(108,306)],ox,oy), hx('#9aa3ad'))
    poly(d, P([(176,70),(186,70),(260,300),(248,306)],ox,oy), hx('#9aa3ad'))
    poly(d, P([(248,300),(262,296),(258,322)],ox,oy), hx('#3c4b6b'), 4)
    ell(d, B(ox,oy,150,40,212,102), hx('#c9a24a'))
    eye(d, ox+181*S, oy+71*S, 15, '#e84a3c')
def bubble(d, ox, oy):  # R10 glass bubble
    d.ellipse(B(ox,oy,90,70,270,250), fill=(170,215,230,120), outline=INK, width=7*S)
    d.arc(B(ox,oy,115,95,205,185), 200, 260, fill=(255,255,255,230), width=8*S)
    for x,y in [(140,280),(220,295),(180,310)]: poly(d, P([(x,y-14),(x+12,y),(x,y+14),(x-12,y)],ox,oy), hx('#bfe3ee'), 3)
    eye(d, ox+180*S, oy+160*S, 18, '#fff4d6')
def brackets(d, ox, oy):  # R11 little brackets
    shadow(d, ox+180*S, oy+305*S, 100)
    arc(d, B(ox,oy,70,70,210,300), 120, 240, hx('#d9b46a'), 22)
    arc(d, B(ox,oy,150,70,290,300), -60, 60, hx('#d9b46a'), 22)
    eye(d, ox+120*S, oy+150*S, 12); eye(d, ox+240*S, oy+150*S, 12)
def alarm(d, ox, oy):  # R16 alarm clock
    shadow(d, ox+180*S, oy+312*S, 90)
    for cx in (115,245): ell(d, B(ox,oy,cx-38,55,cx+38,115), hx('#d4a640'))
    ell(d, B(ox,oy,85,85,275,275), hx('#c4443c'))
    ell(d, B(ox,oy,112,112,248,248), hx('#f4ecd8'), 5)
    d.line(P([(180,180),(180,130)],ox,oy), fill=INK, width=6*S); d.line(P([(180,180),(220,200)],ox,oy), fill=INK, width=6*S)
    for x in (120,240): poly(d, P([(x,265),(x+14,265),(x+20,310),(x-6,310)],ox,oy), INK, 3)
    eye(d, ox+180*S, oy+215*S, 12, '#ffd27a')
def boat(d, ox, oy):  # R17 paper boat
    poly(d, P([(60,220),(300,220),(250,290),(110,290)],ox,oy), hx('#f2ead6'))
    poly(d, P([(180,80),(250,220),(110,220)],ox,oy), hx('#e4d7b8'))
    d.line(P([(180,80),(180,220)],ox,oy), fill=hx('#a89b7e'), width=3*S)
    poly(d, P([(270,150),(340,120),(345,135),(278,168)],ox,oy), hx('#8b6a3a'), 4)
    eye(d, ox+180*S, oy+255*S, 15, '#7fd6ff')
def jelly(d, ox, oy):  # R18 comma jellyfish
    for i,x in enumerate((130,160,200,230)):
        d.line([(ox+x*S, oy+200*S)]+[(ox+(x+math.sin(t/3+i)*14)*S, oy+(200+t*10)*S) for t in range(1,12)], fill=hx('#5b3f8a'), width=7*S)
    d.chord(B(ox,oy,90,70,270,250), 180, 360, fill=hx('#7a5bb5'), outline=INK, width=7*S)
    d.line(P([(90,160),(270,160)],ox,oy), fill=INK, width=7*S)
    poly(d, P([(170,100),(198,100),(196,140),(176,168),(172,140)],ox,oy), INK, 2)
    eye(d, ox+230*S, oy+125*S, 13, '#d6f7ff')
def lens(d, ox, oy):  # R20 magnifying lens
    shadow(d, ox+180*S, oy+318*S, 60)
    poly(d, P([(220,210),(240,195),(320,300),(300,315)],ox,oy), hx('#5a3b22'))
    d.ellipse(B(ox,oy,60,60,250,250), fill=(210,235,245,150), outline=hx('#b38a2e'), width=18*S)
    d.ellipse(B(ox,oy,52,52,258,258), outline=INK, width=5*S)
    eye(d, ox+155*S, oy+155*S, 30, '#fff4d6')
def mailbox(d, ox, oy):  # R21 mailbox
    shadow(d, ox+180*S, oy+318*S, 70)
    poly(d, P([(170,230),(190,230),(190,315),(170,315)],ox,oy), hx('#4b525c'), 4)
    d.chord(B(ox,oy,90,70,270,170), 180, 360, fill=hx('#2f6db0'), outline=INK, width=7*S)
    poly(d, P([(90,120),(270,120),(270,235),(90,235)],ox,oy), hx('#2f6db0'))
    poly(d, P([(110,150),(250,150),(250,172),(110,172)],ox,oy), INK, 3)
    poly(d, P([(270,95),(285,95),(285,170),(270,170)],ox,oy), hx('#d23b3b'), 4)
    eye(d, ox+180*S, oy+205*S, 15, '#ffd27a')
def bee(d, ox, oy):  # R24 calligrapher bee
    for s in (-1,1): d.ellipse(B(ox,oy,150+s*20-45,70,150+s*20+45,150), fill=(235,240,250,170), outline=INK, width=5*S)
    ell(d, B(ox,oy,90,130,280,250), hx('#e6b43a'))
    for x in (150,195,240): d.line(P([(x,135),(x-8,245)],ox,oy), fill=INK, width=12*S)
    poly(d, P([(275,180),(335,195),(275,205)],ox,oy), hx('#2a2240'), 4)
    eye(d, ox+120*S, oy+180*S, 16)
def spider(d, ox, oy):  # R25 shadow spider
    d.line(P([(180,10),(180,140)],ox,oy), fill=hx('#7a7a8a'), width=3*S)
    for s in (-1,1):
        for k in range(4):
            a=(150+k*30)*math.pi/180
            d.line([(ox+180*S, oy+200*S),(ox+(180+s*90*abs(math.cos(a))+s*20)*S, oy+(200-60+k*35)*S),(ox+(180+s*140)*S, oy+(200+k*30)*S)], fill=INK, width=8*S, joint='curve')
    ell(d, B(ox,oy,125,145,235,255), hx('#2b2440'))
    eye(d, ox+160*S, oy+195*S, 12, '#b48bff'); eye(d, ox+200*S, oy+195*S, 12, '#b48bff')
def letterq(d, ox, oy):  # R29 Latin Q, rolling typewriter letter
    shadow(d, ox+180*S, oy+312*S, 90)
    arc(d, B(ox,oy,80,70,280,270), 0, 360, hx('#2a2a2e'), 34)
    poly(d, P([(220,220),(250,205),(310,300),(280,312)],ox,oy), hx('#2a2a2e'))
    ell(d, B(ox,oy,120,110,240,230), hx('#d9cfb8'), 5)
    eye(d, ox+180*S, oy+170*S, 18, '#ffd27a')

ITEMS = [(crumple,'ورقة المسودة المجعدة · ١'),(compass,'الفرجار الصغير · ٩'),(bubble,'الفقاعة الزجاجية · ١٠'),(brackets,'الأقواس الصغيرة · ١١'),
 (alarm,'المنبّه · ١٦'),(boat,'القارب الورقي · ١٧'),(jelly,'قنديل الفاصلة · ١٨'),(lens,'العدسة المكبرة · ٢٠'),
 (mailbox,'صندوق البريد · ٢١'),(bee,'النحلة الخطاطة · ٢٤'),(spider,'العنكبوت الظلي · ٢٥'),(letterq,'حرف الـQ · ٢٩')]
def main(out):
    cols, rows = 4, 3
    W, H = cols*CW, rows*(CH+50)+80
    sheet = Image.new('RGBA', (W*S, H*S), hx('#efe6d2'))
    for i,(fn,label) in enumerate(ITEMS):
        c = cols-1-(i%cols); r = i//cols
        ox, oy = c*CW*S, (80 + r*(CH+50))*S
        base = ImageDraw.Draw(sheet)
        base.rounded_rectangle([ox+8*S, oy, ox+(CW-8)*S, oy+(CH+40)*S], radius=18*S, fill=hx('#f7f1e3'), outline=hx('#c9b892'), width=3*S)
        ov = Image.new('RGBA', sheet.size, (0,0,0,0)); d = ImageDraw.Draw(ov)
        fn(d, ox, oy); sheet = Image.alpha_composite(sheet, ov)
        d = ImageDraw.Draw(sheet); f = ImageFont.truetype(FONT, 24*S)
        tw = d.textlength(label, font=f, direction='rtl', language='ar')
        d.text((ox+(CW*S-tw)/2, oy+(CH-5)*S), label, font=f, fill=INK, direction='rtl', language='ar')
    d = ImageDraw.Draw(sheet); f = ImageFont.truetype(FONT, 38*S)
    t = 'أعداء جدد من مرحلة القصة (رسم بالكود، مو الرسم النهائي)'
    tw = d.textlength(t, font=f, direction='rtl', language='ar')
    d.text(((W*S-tw)/2, 18*S), t, font=f, fill=INK, direction='rtl', language='ar')
    sheet.resize((W, H), Image.LANCZOS).convert('RGB').save(out, quality=92)
if __name__ == "__main__":
    main(sys.argv[1])
