"""Ability icon sheet: gold line pictograms in diamond frames (UI concept, code-drawn)."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw, ImageFont
import world_data as w
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
S=4; C=230
GOLD=(242,196,90,255); INK=(18,15,28,255); NAVY=(20,22,48,255)
def L(d,pts,ox,oy,wd=7): d.line([(ox+x*S,oy+y*S) for x,y in pts], fill=GOLD, width=wd*S, joint='curve')
def O(d,cx,cy,r,ox,oy,wd=6,fill=None): d.ellipse([ox+(cx-r)*S,oy+(cy-r)*S,ox+(cx+r)*S,oy+(cy+r)*S], outline=GOLD, width=wd*S, fill=fill)
def arc(d,cx,cy,r,a0,a1,ox,oy,wd=7): d.arc([ox+(cx-r)*S,oy+(cy-r)*S,ox+(cx+r)*S,oy+(cy+r)*S],a0,a1,fill=GOLD,width=wd*S)
def icon(d,n,ox,oy):
    c=100
    if n==1: O(d,60,100,12,ox,oy); O(d,140,100,12,ox,oy); arc(d,100,100,40,200,340,ox,oy)
    elif n==2: L(d,[(130,40),(130,160)],ox,oy); L(d,[(130,90),(95,80),(85,110)],ox,oy)
    elif n==3: O(d,80,90,22,ox,oy); O(d,120,110,22,ox,oy,4)
    elif n==4: L(d,[(40,100),(150,100)],ox,oy,10); L(d,[(130,80),(160,100),(130,120)],ox,oy)
    elif n==5: arc(d,100,130,35,200,340,ox,oy); arc(d,100,90,35,200,340,ox,oy); O(d,100,150,6,ox,oy,4)
    elif n==6: L(d,[(100,40),(70,140)],ox,oy,5); O(d,66,150,14,ox,oy)
    elif n==7: L(d,[(100,150),(70,110),(95,90),(100,50),(130,100),(120,150),(100,150)],ox,oy)
    elif n==8: L(d,[(50,60),(150,60)],ox,oy); L(d,[(100,60),(100,140)],ox,oy); L(d,[(80,120),(100,140),(120,120)],ox,oy)
    elif n==9: L(d,[(40,130),(160,90)],ox,oy); [L(d,[(50+i*25,127-i*8),(50+i*25,140-i*8)],ox,oy,4) for i in range(5)]
    elif n==10: L(d,[(60,50),(140,50),(140,150),(60,150),(60,50)],ox,oy,5); L(d,[(75,130),(125,70)],ox,oy,4)
    elif n==11: O(d,100,100,40,ox,oy,4); O(d,100,100,10,ox,oy,6)
    elif n==12: L(d,[(100,40),(100,130)],ox,oy,9); L(d,[(70,150),(130,150)],ox,oy); L(d,[(80,110),(100,135),(120,110)],ox,oy)
    elif n==13: O(d,100,100,30,ox,oy); L(d,[(80,80),(120,120)],ox,oy); L(d,[(120,80),(80,120)],ox,oy)
    elif n==14: [arc(d,100,100,15+i*12,i*60,i*60+250,ox,oy,5) for i in range(4)]
    elif n==15: L(d,[(40,110),(100,80),(160,110)],ox,oy); L(d,[(100,80),(100,150)],ox,oy,4)
    elif n==16: O(d,100,100,40,ox,oy); L(d,[(100,100),(100,70)],ox,oy); L(d,[(100,100),(125,100)],ox,oy)
    elif n==17: L(d,[(50,60),(150,60),(150,140),(50,140),(50,60)],ox,oy,5); L(d,[(100,60),(100,140)],ox,oy,3); L(d,[(100,60),(150,140)],ox,oy,4)
    elif n==18: [arc(d,70+i*30,100+(i%2)*10,18,180,360,ox,oy,6) for i in range(3)]
    elif n==19: O(d,60,100,14,ox,oy); O(d,140,100,14,ox,oy); L(d,[(75,100),(125,100)],ox,oy,3); L(d,[(115,90),(125,100),(115,110)],ox,oy,4)
    elif n==20: O(d,70,70,14,ox,oy,6,GOLD); L(d,[(78,78),(150,150)],ox,oy,4)
    elif n==21: L(d,[(60,60),(140,60),(140,140),(60,140),(60,60)],ox,oy,5); O(d,100,100,14,ox,oy)
    elif n==22: [arc(d,100,60+i*30,30,20,160,ox,oy,6) for i in range(3)]
    elif n==23: [L(d,[(100,100),(100+45*math.cos(a),100+45*math.sin(a))],ox,oy,5) for a in [k*math.pi/3 for k in range(6)]]
    elif n==24: arc(d,100,120,50,190,350,ox,oy,9); O(d,150,120,6,ox,oy,5)
    elif n==25: L(d,[(50,140),(150,60)],ox,oy,16)
    elif n==26: O(d,100,100,15,ox,oy,6,GOLD); arc(d,100,100,45,0,300,ox,oy,4)
    elif n==27: L(d,[(50,140),(90,90),(110,110),(150,60)],ox,oy)
    elif n==28: O(d,70,140,14,ox,oy); O(d,130,140,14,ox,oy); L(d,[(75,128),(130,50)],ox,oy,5); L(d,[(125,128),(70,50)],ox,oy,5)
    elif n==29: L(d,[(60,150),(140,150)],ox,oy); L(d,[(100,150),(100,50)],ox,oy); L(d,[(80,70),(100,50),(120,70)],ox,oy)
    elif n==30: O(d,80,100,25,ox,oy,6,GOLD); O(d,120,100,25,ox,oy,6)
    elif n==31: [O(d,100+40*math.cos(a),100+40*math.sin(a),8,ox,oy,5) for a in [k*2*math.pi/5 for k in range(5)]]; O(d,100,100,14,ox,oy,6,GOLD)
def main(out):
    cols=8; rows=4; W=cols*C; H=rows*(C+40)+90
    im=Image.new('RGBA',(W*S,H*S),(11,13,22,255)); d=ImageDraw.Draw(im)
    f=ImageFont.truetype(FONT,17*S)
    for i in range(31):
        n=i+1; c=cols-1-(i%cols); r=i//cols
        ox=c*C*S+15*S; oy=(90+r*(C+40))*S
        dia=[(ox+100*S,oy+0),(ox+200*S,oy+100*S),(ox+100*S,oy+200*S),(ox+0,oy+100*S)]
        d.polygon(dia, fill=NAVY); d.line(dia+[dia[0]], fill=GOLD, width=4*S)
        icon(d,n,ox,oy)
        t=w.ABIL[n]; tw=d.textlength(t,font=f,direction='rtl',language='ar')
        d.text((ox+100*S-tw/2, oy+208*S), t, font=f, fill=(244,234,208,255), direction='rtl', language='ar')
    ft=ImageFont.truetype(FONT,38*S); t='أيقونات القدرات الـ٣١ (تصور للواجهة، رسم بالكود)'
    tw=d.textlength(t,font=ft,direction='rtl',language='ar'); d.text(((W*S-tw)/2,20*S),t,font=ft,fill=GOLD,direction='rtl',language='ar')
    im.resize((W,H),Image.LANCZOS).convert('RGB').save(out,quality=92)
if __name__ == "__main__":
    main(sys.argv[1])
