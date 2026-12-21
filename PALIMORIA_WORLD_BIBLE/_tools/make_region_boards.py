"""Phase 7: one visual reference board per region (code-drawn concept: mood scene, palette, landmarks, ability)."""
import sys, os, glob, re
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from PIL import Image, ImageDraw, ImageFont
import world_data as w, make_mood_sheet as mm
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
FONTR = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
ROOT = os.path.dirname(HERE)
ar = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩'); A = lambda v: str(v).translate(ar)
def folder(n): return glob.glob(os.path.join(ROOT, f'R{n:02d}_*'))[0]
def landmarks(n):
    s = open(os.path.join(folder(n), 'Region_Design.md'), encoding='utf-8').read()
    sec = s.split('## المعالم')[1].split('\n## ')[0]
    return re.findall(r'- \*\*(.+?):\*\* (.+)', sec)[:3]
def idea(n):
    s = open(os.path.join(folder(n), 'Region_Design.md'), encoding='utf-8').read()
    return s.split('## الفكرة')[1].split('\n## ')[0].strip().split('\n')[0]
def wrap(d, text, font, width):
    words = text.split(); lines = []; cur = ''
    for wd in words:
        t = (cur + ' ' + wd).strip()
        if d.textlength(t, font=font, direction='rtl', language='ar') > width and cur:
            lines.append(cur); cur = wd
        else: cur = t
    if cur: lines.append(cur)
    return lines
def board(n, out):
    W, H = 1600, 900
    mm.TW, mm.TH = 1000, 562
    scene = mm.tile(n)
    im = Image.new('RGBA', (W, H), (11, 13, 22, 255))
    im.alpha_composite(scene, (W - 1000 - 30, 110))
    d = ImageDraw.Draw(im)
    gold = (242, 196, 90, 255); paper = (244, 234, 208, 255)
    ft = ImageFont.truetype(FONT, 46); f = ImageFont.truetype(FONT, 24); fr = ImageFont.truetype(FONTR, 22)
    title = f"المنطقة {A(n)}: {w.REGIONS[n][0]}"
    tw = d.textlength(title, font=ft, direction='rtl', language='ar')
    d.text((W - 30 - tw, 30), title, font=ft, fill=gold, direction='rtl', language='ar')
    # right column text sits left of the scene; we put text in the left 540px column
    x1 = 540; y = 110
    def rtext(t, font, fill, yy):
        tw = d.textlength(t, font=font, direction='rtl', language='ar')
        d.text((x1 - tw, yy), t, font=font, fill=fill, direction='rtl', language='ar')
    rtext('الفكرة', f, gold, y); y += 36
    for line in wrap(d, idea(n), fr, 500)[:5]:
        rtext(line, fr, paper, y); y += 30
    y += 14; rtext('المعالم', f, gold, y); y += 36
    for name, desc in landmarks(n):
        rtext(f"{name}: {desc}"[:60], fr, paper, y); y += 30
    y += 14; rtext('القدرة', f, gold, y); y += 36
    rtext(w.ABIL[n], fr, paper, y); y += 44
    rtext('الألوان', f, gold, y); y += 40
    for i, c in enumerate(mm.PAL[n]):
        bx = x1 - 120 - i * 125
        d.rectangle([bx, y, bx + 110, y + 70], fill=mm.hx(c), outline=(0, 0, 0, 255), width=3)
        d.text((bx + 8, y + 78), c, font=ImageFont.truetype(FONTR, 18), fill=paper)
    note = 'لوحة مرجعية بالكود: توري الألوان والطبقات والمعالم، والرسم النهائي يجي من فنان أو مولّد صور.'
    tw = d.textlength(note, font=fr, direction='rtl', language='ar')
    d.text((W - 30 - tw, H - 50), note, font=fr, fill=(170, 170, 190, 255), direction='rtl', language='ar')
    im.convert('RGB').save(out, quality=88)
if __name__ == '__main__':
    for n in range(1, 33):
        board(n, os.path.join(folder(n), 'Visual_References', 'board.jpg'))
    print('ok')
