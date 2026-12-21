"""Code-drawn creature concept sheet: stationery creatures with thick ink outlines (concept only)."""
import sys, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
S = 4; CW, CH = 360, 360
INK = (18, 15, 28, 255)
def hx(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,)
def P(pts, ox, oy): return [(ox+x*S, oy+y*S) for x,y in pts]
def poly(d, pts, fill, ow=7):
    d.polygon(pts, fill=fill); d.line(pts+[pts[0]], fill=INK, width=ow*S, joint='curve')
def ell(d, box, fill, ow=7): d.ellipse(box, fill=fill, outline=INK, width=ow*S)
def eye(d, cx, cy, r, glow='#fff4d6'):
    d.ellipse([cx-r*S, cy-r*S, cx+r*S, cy+r*S], fill=hx(glow), outline=INK, width=3*S)
    d.ellipse([cx-r*0.35*S, cy-r*0.35*S, cx+r*0.35*S, cy+r*0.35*S], fill=INK)
def shadow(d, cx, y, w): d.ellipse([cx-w*S, y-6*S, cx+w*S, y+6*S], fill=(0,0,0,70))

def eraser(d, ox, oy):  # region 5: crawling eraser
    shadow(d, ox+180*S, oy+300*S, 110)
    poly(d, P([(70,290),(70,170),(110,140),(290,140),(290,290)],ox,oy), hx('#e9a6a6'))
    poly(d, P([(180,145),(290,145),(290,290),(180,290)],ox,oy), hx('#6f8fcf'), 5)
    for x in (95,135,215,255): poly(d, P([(x,288),(x+14,288),(x+10,312),(x+4,312)],ox,oy), hx('#b05d6a'), 4)
    eye(d, ox+130*S, oy+200*S, 18)
    d.line(P([(100,240),(150,250)],ox,oy), fill=INK, width=4*S)
def ruler(d, ox, oy):  # region 9: ruler soldier
    shadow(d, ox+180*S, oy+318*S, 60)
    poly(d, P([(150,40),(210,40),(210,300),(150,300)],ox,oy), hx('#e8c86a'))
    for i in range(12): d.line(P([(150,60+i*20),(170 if i%2 else 182,60+i*20)],ox,oy), fill=INK, width=3*S)
    poly(d, P([(210,120),(300,90),(305,110),(212,150)],ox,oy), hx('#c99a3a'), 5)
    eye(d, ox+190*S, oy+80*S, 15, '#e84a3c')
    for x in (158,192): poly(d, P([(x,298),(x+12,298),(x+12,320),(x,320)],ox,oy), INK, 3)
def stapler(d, ox, oy):  # region 12: stapler soldier
    shadow(d, ox+180*S, oy+305*S, 120)
    poly(d, P([(60,250),(300,250),(300,290),(60,290)],ox,oy), hx('#4b525c'))
    poly(d, P([(60,240),(80,150),(300,170),(300,240)],ox,oy), hx('#8a939e'))
    poly(d, P([(300,170),(330,190),(330,250),(300,250)],ox,oy), hx('#d23b3b'), 5)
    for x in (110,150,190): d.line(P([(x,250),(x,268)],ox,oy), fill=hx('#d3d8de'), width=4*S)
    eye(d, ox+120*S, oy+195*S, 17, '#ffd27a')
def scissors(d, ox, oy):  # region 28: walking scissors
    shadow(d, ox+180*S, oy+318*S, 70)
    poly(d, P([(175,170),(120,315),(140,318),(190,185)],ox,oy), hx('#c7ccd3'))
    poly(d, P([(185,170),(240,315),(220,318),(170,185)],ox,oy), hx('#aeb4bc'))
    ell(d, [ox+110*S,oy+60*S,ox+170*S,oy+150*S], hx('#e0473a'))
    ell(d, [ox+190*S,oy+60*S,ox+250*S,oy+150*S], hx('#e0473a'))
    ell(d, [ox+168*S,oy+160*S,ox+192*S,oy+184*S], hx('#4b3f30'), 4)
    eye(d, ox+140*S, oy+105*S, 13); eye(d, ox+220*S, oy+105*S, 13)
def inkwell(d, ox, oy):  # region 10: glass inkwell hopper
    shadow(d, ox+180*S, oy+305*S, 90)
    poly(d, P([(90,300),(80,180),(130,140),(230,140),(280,180),(270,300)],ox,oy), hx('#6fc9d6'))
    poly(d, P([(95,300),(92,230),(268,230),(265,300)],ox,oy), hx('#1d2a6a'), 5)
    poly(d, P([(150,140),(150,100),(210,100),(210,140)],ox,oy), hx('#e9fbff'), 5)
    d.line(P([(110,170),(120,280)],ox,oy), fill=(255,255,255,170), width=6*S)
    eye(d, ox+180*S, oy+190*S, 20, '#d44fd0')
def sharpener(d, ox, oy):  # region 14
    shadow(d, ox+180*S, oy+305*S, 100)
    poly(d, P([(80,300),(80,140),(280,140),(280,300)],ox,oy), hx('#8f9399'))
    poly(d, P([(140,190),(220,190),(195,240),(165,240)],ox,oy), INK, 4)
    d.line(P([(120,165),(240,165)],ox,oy), fill=hx('#d3d8de'), width=6*S)
    for i,(a,b) in enumerate([(70,220),(40,250),(300,210),(320,250)]):
        poly(d, P([(a,b),(a+30,b-10),(a+35,b+12)],ox,oy), hx(['#e8574a','#f2c14e','#3a7ca5','#7fa36a'][i]), 4)
    eye(d, ox+180*S, oy+214*S, 12, '#ffd27a')
def envelope(d, ox, oy):  # region 21: biting envelope
    shadow(d, ox+180*S, oy+300*S, 110)
    poly(d, P([(60,280),(60,150),(300,150),(300,280)],ox,oy), hx('#e8d6b0'))
    poly(d, P([(60,150),(180,235),(300,150)],ox,oy), hx('#cdb98f'), 6)
    for x in range(80,290,26): poly(d, P([(x,150),(x+13,175),(x+26,150)],ox,oy), (255,255,255,255), 3)
    poly(d, P([(250,180),(290,180),(290,215),(250,215)],ox,oy), hx('#2d6a4f'), 4)
    eye(d, ox+120*S, oy+205*S, 15)
def pin(d, ox, oy):  # region 20: pin soldier
    shadow(d, ox+180*S, oy+318*S, 40)
    poly(d, P([(176,140),(184,140),(181,318),(179,318)],ox,oy), hx('#d3d8de'), 4)
    ell(d, [ox+120*S,oy+40*S,ox+240*S,oy+150*S], hx('#cc2a2a'))
    d.ellipse([ox+140*S,oy+60*S,ox+170*S,oy+85*S], fill=(255,255,255,170))
    eye(d, ox+195*S, oy+100*S, 16)
def comma(d, ox, oy):  # region 8: comma guard
    shadow(d, ox+180*S, oy+310*S, 70)
    ell(d, [ox+110*S,oy+60*S,ox+250*S,oy+200*S], hx('#c9cfdc'))
    poly(d, P([(230,170),(250,230),(200,320),(170,310),(205,230)],ox,oy), hx('#c9cfdc'))
    eye(d, ox+180*S, oy+130*S, 22, '#9db4ff')
def drawer(d, ox, oy):  # region 7: hungry index drawer
    shadow(d, ox+180*S, oy+305*S, 120)
    poly(d, P([(60,300),(60,120),(300,120),(300,300)],ox,oy), hx('#4a3a34'))
    poly(d, P([(80,200),(280,200),(300,260),(60,260)],ox,oy), INK, 4)
    for x in range(90,280,30): poly(d, P([(x,200),(x+15,225),(x+30,200)],ox,oy), hx('#ff7a26'), 3)
    poly(d, P([(150,140),(210,140),(210,165),(150,165)],ox,oy), hx('#ffd27a'), 4)
    eye(d, ox+110*S, oy+160*S, 13, '#ff7a26'); eye(d, ox+250*S, oy+160*S, 13, '#ff7a26')
def tape(d, ox, oy):  # region 23: correction-tape coil
    shadow(d, ox+180*S, oy+305*S, 90)
    ell(d, [ox+90*S,oy+110*S,ox+270*S,oy+290*S], hx('#ffffff'))
    ell(d, [ox+150*S,oy+170*S,ox+210*S,oy+230*S], hx('#8fa3b0'), 5)
    poly(d, P([(260,220),(330,300),(310,312),(245,240)],ox,oy), hx('#dfe6ea'), 5)
    eye(d, ox+180*S, oy+200*S, 14, '#2a3540')
def letter(d, ox, oy):  # region 3: lead letter
    shadow(d, ox+180*S, oy+305*S, 90)
    poly(d, P([(100,300),(160,80),(200,80),(260,300),(220,300),(205,240),(155,240),(140,300)],ox,oy), hx('#6e6a6a'))
    poly(d, P([(162,200),(180,130),(198,200)],ox,oy), hx('#2a2420'), 4)
    eye(d, ox+180*S, oy+170*S, 13, '#ff9a3c')
ITEMS = [(eraser,'ممحاة زاحفة · ٥'),(letter,'حرف رصاصي · ٣'),(comma,'فاصلة حارسة · ٨'),(drawer,'درج جائع · ٧'),
 (ruler,'مسطرة جندي · ٩'),(inkwell,'محبرة قافزة · ١٠'),(stapler,'جندي الدبّاسة · ١٢'),(sharpener,'مبراة دوّارة · ١٤'),
 (pin,'جندي الدبوس · ٢٠'),(envelope,'ظرف عضّاض · ٢١'),(tape,'شريط التصحيح · ٢٣'),(scissors,'مقص ماشي · ٢٨')]
def main(out):
    cols, rows = 4, 3
    W, H = cols*CW, rows*(CH+50)+80
    sheet = Image.new('RGBA', (W*S, H*S), hx('#efe6d2'))
    d = ImageDraw.Draw(sheet)
    for i,(fn,label) in enumerate(ITEMS):
        c = cols-1-(i%cols); r = i//cols
        ox, oy = c*CW*S, (80 + r*(CH+50))*S
        d.rounded_rectangle([ox+8*S, oy, ox+(CW-8)*S, oy+(CH+40)*S], radius=18*S, fill=hx('#f7f1e3'), outline=hx('#c9b892'), width=3*S)
        fn(d, ox, oy)
        f = ImageFont.truetype(FONT, 26*S)
        tw = d.textlength(label, font=f, direction='rtl', language='ar')
        d.text((ox+(CW*S-tw)/2, oy+(CH-5)*S), label, font=f, fill=INK, direction='rtl', language='ar')
    f = ImageFont.truetype(FONT, 40*S)
    t = 'تصاميم أولية لأعداء القرطاسية (رسم بالكود، مو الرسم النهائي)'
    tw = d.textlength(t, font=f, direction='rtl', language='ar')
    d.text(((W*S-tw)/2, 18*S), t, font=f, fill=INK, direction='rtl', language='ar')
    sheet.resize((W, H), Image.LANCZOS).convert('RGB').save(out, quality=92)
if __name__ == "__main__":
    main(sys.argv[1])
