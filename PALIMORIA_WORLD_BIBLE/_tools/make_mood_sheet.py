"""Code-drawn mood tiles for the 32 regions: palette, layer depth and a shape motif (not final art)."""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import world_data as w
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
TW, TH = 480, 270
MOTIF = {1:'towers',2:'arches',3:'gears',4:'terraces',5:'blobs',6:'threads',7:'drawers',8:'hanging',9:'triangles',
 10:'crystals',11:'caves',12:'walls',13:'domes',14:'cones',15:'rocks',16:'gears',17:'folds',18:'waves',19:'arches',
 20:'grid',21:'pipes',22:'falls',23:'peaks',24:'letters',25:'neon',26:'orbits',27:'void',28:'canyon',29:'keys',
 30:'curtains',31:'candle',32:'sketch'}
PAL = {1:('#1b1838','#3b2f6e','#f5c457','#efe3c4'),2:('#0f2a33','#1f5560','#7fc7c2','#e8c070'),3:('#20160f','#5a3a24','#c8743a','#ff9a3c'),
 4:('#cfe3c8','#7fa36a','#3d5a30','#f3e6a0'),5:('#e9a6a6','#b05d6a','#f6efe8','#5b3846'),6:('#3a0e14','#b8222d','#d9c9b0','#c0c4cc'),
 7:('#1a1210','#4a3a34','#ff7a26','#ffd27a'),8:('#c9cfdc','#7d87a3','#2f3550','#ffffff'),9:('#f0d98a','#c99a3a','#2e4a6b','#e84a3c'),
 10:('#0d2430','#6fc9d6','#e9fbff','#d44fd0'),11:('#3a2a16','#b38b4d','#f2dfae','#4ee08a'),12:('#2b2f36','#6b7480','#d3d8de','#d23b3b'),
 13:('#3a0a0f','#a3161f','#e0b04a','#f4e2c4'),14:('#6b4426','#d89a58','#f6dcb0','#3b3f45'),15:('#bcd9ef','#f3eee0','#5d86a8','#e8574a'),
 16:('#2c2210','#b8862e','#f2d58a','#5c8f8a'),17:('#f7f1e1','#e85d4a','#3a7ca5','#f2c14e'),18:('#0a1f3a','#25578a','#9fd4e8','#efe2c0'),
 19:('#2a2214','#8a7340','#f0d27a','#5a4a7a'),20:('#7a5634','#c49a6c','#cc2a2a','#f4f0e4'),21:('#3d2a1f','#b8743a','#e8d6b0','#2d6a4f'),
 22:('#05070d','#1a2338','#4a6fa5','#c9d6ea'),23:('#ffffff','#dfe6ea','#8fa3b0','#2a3540'),24:('#10261f','#2f6b55','#c9a54a','#f4ead0'),
 25:('#08080c','#1c1c26','#d8ff3a','#3affd0'),26:('#070b1f','#1f2a5c','#e6c45a','#9db4ff'),27:('#f9f7f2','#d6d1c4','#8c8576','#1a1a1a'),
 28:('#e9e0cf','#9b8a6e','#4b3f30','#e0473a'),29:('#1d1d1f','#5b5b5f','#e8e2d0','#b8283a'),30:('#2a0f1a','#8a1f3a','#f2c46a','#1a1a2a'),
 31:('#1a120c','#5c3b22','#ffcf7a','#1d2340'),32:('#fbfaf6','#bdbab2','#5c5a55','#181a30')}
def hx(h,a=255): h=h.lstrip('#'); return tuple(int(h[i:i+2],16) for i in (0,2,4))+(a,)
def mix(a,b,t): return tuple(int(a[i]*(1-t)+b[i]*t) for i in range(3))+(255,)
def lum(c): return 0.3*c[0]+0.59*c[1]+0.11*c[2]

def shapes(d, motif, rng, y0, scale, col, W):
    x = -20
    while x < W + 40:
        s = rng.uniform(0.6, 1.3) * scale
        if motif in ('towers','drawers','walls','grid','keys','pipes'):
            w_ = 26*s; h = rng.uniform(60,140)*s
            d.rectangle([x, y0-h, x+w_, y0], fill=col)
            if motif=='towers': d.polygon([(x-4,y0-h),(x+w_/2,y0-h-30*s),(x+w_+4,y0-h)], fill=col)
            if motif=='keys': d.ellipse([x-4,y0-h-18*s,x+w_+4,y0-h+10*s], fill=col)
            x += w_ + rng.uniform(6,30)
        elif motif in ('arches','domes'):
            w_ = 60*s; h = rng.uniform(70,130)*s
            d.rectangle([x, y0-h, x+w_, y0], fill=col)
            d.pieslice([x, y0-h-w_/2, x+w_, y0-h+w_/2], 180, 360, fill=col)
            x += w_ + rng.uniform(10,30)
        elif motif in ('gears','orbits'):
            r = rng.uniform(25,55)*s; cx, cy = x+r, y0-r-rng.uniform(0,60)
            if motif=='gears':
                for k in range(10):
                    a = k*math.pi/5
                    d.rectangle([cx+math.cos(a)*r-6,cy+math.sin(a)*r-6,cx+math.cos(a)*r+6,cy+math.sin(a)*r+6], fill=col)
                d.ellipse([cx-r,cy-r,cx+r,cy+r], fill=col)
            else:
                d.ellipse([cx-r,cy-r,cx+r,cy+r], outline=col, width=4); d.ellipse([cx-r/4,cy-r/4,cx+r/4,cy+r/4], fill=col)
            x += 2*r + rng.uniform(10,40)
        elif motif in ('triangles','peaks','cones','folds','canyon','crystals'):
            w_ = rng.uniform(50,110)*s; h = rng.uniform(60,150)*s
            d.polygon([(x,y0),(x+w_/2,y0-h),(x+w_,y0)], fill=col)
            x += w_*0.7
        elif motif in ('waves','falls','void','neon'):
            pts=[(x,y0)]
            for k in range(12): pts.append((x+k*12*s, y0-30*s-math.sin(k*0.9+x)*18*s))
            pts.append((x+132*s,y0)); d.polygon(pts, fill=col); x += 120*s
        elif motif in ('hanging','threads','curtains','candle'):
            w_ = 18*s; h = rng.uniform(80,180)*s
            d.rectangle([x, 0, x+w_, h], fill=col); x += w_ + rng.uniform(10,40)
        else:  # blobs, caves, rocks, terraces, letters, sketch
            w_ = rng.uniform(50,100)*s; h = rng.uniform(30,80)*s
            d.ellipse([x, y0-h, x+w_, y0+h*0.3], fill=col); x += w_*0.8

def tile(n):
    sky, mid, acc, light = [hx(c) for c in PAL[n]]
    S = 2; W, H = TW*S, TH*S
    rng = random.Random(n)
    im = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(im)
    top = mix(sky, (0,0,0,255), 0.25); bot = mix(sky, mid, 0.5)
    for y in range(H):
        d.line([(0,y),(W,y)], fill=mix(top, bot, y/H))
    motif = MOTIF[n]
    far = Image.new('RGBA', (W,H)); fd = ImageDraw.Draw(far)
    shapes(fd, motif, rng, H*0.72, 2.2, mix(mid, sky, 0.55)[:3]+(255,), W)
    im.alpha_composite(far.filter(ImageFilter.GaussianBlur(5)))
    midl = Image.new('RGBA', (W,H)); md = ImageDraw.Draw(midl)
    shapes(md, motif, rng, H*0.82, 3.0, mix(mid, (0,0,0,255), 0.25)[:3]+(255,), W)
    im.alpha_composite(midl.filter(ImageFilter.GaussianBlur(1.5)))
    # light shafts / glow in accent
    glow = Image.new('RGBA', (W,H)); gd = ImageDraw.Draw(glow)
    for k in range(3):
        gx = rng.uniform(0.1,0.9)*W
        gd.polygon([(gx,0),(gx+60,0),(gx+180,H),(gx+60,H)], fill=acc[:3]+(28,))
    for k in range(40):
        px_, py_ = rng.uniform(0,W), rng.uniform(0,H*0.85); r = rng.uniform(1.5,4)
        gd.ellipse([px_-r,py_-r,px_+r,py_+r], fill=acc[:3]+(160,))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(2)))
    # gameplay ground with walkable edge
    g = mix(sky, (0,0,0,255), 0.55) if lum(sky) > 90 else mix(mid, (0,0,0,255), 0.45)
    d = ImageDraw.Draw(im)
    gy = H*0.84
    d.rectangle([0, gy, W, H], fill=g)
    d.rectangle([0, gy-5, W, gy+3], fill=light)
    d.rectangle([W*0.55, gy-120, W*0.8, gy-100], fill=g); d.rectangle([W*0.55, gy-125, W*0.8, gy-118], fill=light)
    # near silhouettes
    d.polygon([(0,0),(70,0),(30,H*0.5),(0,H*0.6)], fill=(8,8,12,235))
    d.polygon([(W,H*0.2),(W-50,H*0.45),(W-20,H),(W,H)], fill=(8,8,12,235))
    # hero silhouette for scale: ink head + ivory cloak
    hx0, hy0 = W*0.3, gy
    d.polygon([(hx0-16,hy0),(hx0+16,hy0),(hx0+10,hy0-46),(hx0-10,hy0-46)], fill=hx('#f2e6c6'))
    d.ellipse([hx0-17,hy0-80,hx0+17,hy0-44], fill=hx('#181a30')); d.ellipse([hx0+2,hy0-66,hx0+10,hy0-58], fill=hx('#fbf8ef'))
    im = im.resize((TW, TH), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(FONT, 22)
    name = f"{n} · {w.REGIONS[n][0]}"
    tw = d.textlength(name, font=f, direction='rtl', language='ar')
    d.rounded_rectangle([TW-tw-22, 8, TW-8, 42], radius=6, fill=(10,10,16,200))
    d.text((TW-tw-15, 12), name, font=f, fill=(244,234,208,255), direction='rtl', language='ar')
    # palette chips
    for i, c in enumerate(PAL[n]):
        d.rectangle([10+i*30, TH-34, 34+i*30, TH-10], fill=hx(c), outline=(10,10,16,255), width=2)
    return im

def main(out):
    cols, rows = 4, 8
    sheet = Image.new('RGBA', (cols*TW + (cols+1)*12, rows*TH + (rows+1)*12 + 70), hx('#0b0d16'))
    d = ImageDraw.Draw(sheet)
    f = ImageFont.truetype(FONT, 40)
    t = 'لوحات أجواء المناطق الـ٣٢ (رسم بالكود، مو الرسم النهائي)'
    tw = d.textlength(t, font=f, direction='rtl', language='ar')
    d.text(((sheet.width-tw)/2, 14), t, font=f, fill=hx('#f5c457'), direction='rtl', language='ar')
    for n in range(1, 33):
        i = n-1; c = cols-1-(i % cols); r = i // cols
        sheet.alpha_composite(tile(n), (12 + c*(TW+12), 70 + 12 + r*(TH+12)))
    sheet.convert('RGB').save(out, quality=90)
if __name__ == "__main__":
    main(sys.argv[1])
