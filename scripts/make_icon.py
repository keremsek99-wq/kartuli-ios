import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S=1024; K=3; N=S*K
def bez(p0,p1,p2,p3,n=80):
    out=[]
    for i in range(n+1):
        t=i/n; a=(1-t)**3; b=3*(1-t)**2*t; c=3*(1-t)*t*t; d=t**3
        out.append((a*p0[0]+b*p1[0]+c*p2[0]+d*p3[0], a*p0[1]+b*p1[1]+c*p2[1]+d*p3[1]))
    return out
def jar(scale,cx,cy):
    P=lambda x,y:(cx+(x-60)*scale, cy+(y-61)*scale)
    pts=[P(46,14),P(74,14)]
    pts+=bez(P(74,14),P(74,26),P(98,38),P(98,66))
    pts+=bez(P(98,66),P(98,94),P(78,108),P(60,108))
    pts+=bez(P(60,108),P(42,108),P(22,94),P(22,66))
    pts+=bez(P(22,66),P(22,38),P(46,26),P(46,14))
    return pts,P
NIGHT=(21,16,26); DEEP=(12,8,15); AMBER=(240,178,62); EDGE=(176,122,20); TEXT=(244,238,240)
img=Image.new('RGB',(N,N),NIGHT)
# soft glow behind the jar
glow=Image.new('RGB',(N,N),DEEP); g=ImageDraw.Draw(glow)
g.ellipse([N*0.10,N*0.14,N*0.90,N*0.94],fill=(58,38,40))
glow=glow.filter(ImageFilter.GaussianBlur(N*0.11))
img=Image.blend(img,glow,0.85)
d=ImageDraw.Draw(img)
scale=N/120*0.86; cx=N/2; cy=N*0.515
pts,P=jar(scale,cx,cy)
d.polygon(pts,fill=EDGE)
# liquid: mask bottom part
mask=Image.new('L',(N,N),0); m=ImageDraw.Draw(mask); m.polygon(pts,fill=255)
level=P(0,40)[1]
m.rectangle([0,0,N,level],fill=0)
liquid=Image.new('RGB',(N,N),AMBER)
img.paste(liquid,(0,0),mask)
d=ImageDraw.Draw(img)
# lid
lw=34*scale; lh=6.4*scale; ly=P(0,14)[1]
d.rounded_rectangle([cx-lw/2-6*scale, ly-lh, cx+lw/2+6*scale, ly+lh*0.25],radius=lh/2,fill=TEXT)
# letter
font=ImageFont.truetype('Kartuli/Fonts/NotoSerifGeorgian.ttf', int(46*scale))
try: font.set_variation_by_axes([700])
except Exception as e: print('axes',e)
ch='ქ'
bb=d.textbbox((0,0),ch,font=font)
tx=cx-(bb[0]+bb[2])/2; ty=P(0,72)[1]-(bb[1]+bb[3])/2
d.text((tx,ty),ch,font=font,fill=NIGHT)
img=img.resize((S,S),Image.LANCZOS)
img.save(sys.argv[1])
