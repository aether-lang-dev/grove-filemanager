#!/usr/bin/env python3
"""Twelve painted hills, for the README's pictures of pictures. Needs Pillow.

    hills.py DIR
"""
import random,math,sys,os
from PIL import Image,ImageDraw,ImageFilter,ImageChops
W,H=1500,1000
P={"01 First light":("#1d2b53","#f2a65a","#fbe3b5",.52),"02 Mist on the water":("#8fb1c4","#dfe9ea","#ffffff",.3),"03 Over the pass":("#3f7fc1","#bfe0f2","#ffffff",.2),"04 Heather":("#6a4c93","#f3b6c3","#ffe9d6",.6),"05 Noon":("#2a7fc9","#a9dcf5","#fffbe0",.16),"06 Weather coming in":("#3a4452","#8d99a6","#d5dbe0",.25),"07 After the rain":("#2f6f73","#bfe3c8","#fff7d1",.4),"08 Long shadows":("#c8553d","#f8c471","#fff0c2",.55),"09 Last bus":("#432371","#faae7b","#ffd9a0",.62),"10 Camp":("#0f2027","#2c7873","#cfe8dc",.48),"11 Moon over the tarn":("#0b132b","#3a506b","#e8eef2",.24),"12 Home":("#7b2d26","#f4a259","#ffe5a8",.58)}
def c(h): return tuple(int(h[i:i+2],16) for i in(1,3,5))
def mix(a,b,t): return tuple(int(x+(y-x)*t) for x,y in zip(a,b))
def ridge(r,base,amp):
    p=[(r.uniform(.6,1.4)*k,r.uniform(0,6.3),amp/k**1.05) for k in range(1,34)]
    return [base+sum(a*math.sin(x/W*6.28*f*.75+ph) for f,ph,a in p) for x in range(0,W+1,3)]
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
for i,(n,(top,low,sun,sy)) in enumerate(P.items()):
    r=random.Random(i*7+3); top,low,sun=c(top),c(low),c(sun)
    im=Image.new("RGB",(W,H)); d=ImageDraw.Draw(im)
    for y in range(H): d.line([(0,y),(W,y)],fill=mix(top,low,min(1,y/(H*.66))**.9))
    sx=int(W*r.uniform(.25,.78)); cy=int(H*sy)
    g=Image.new("RGB",(W,H)); gd=ImageDraw.Draw(g)
    for q in range(16): gd.ellipse([sx-420+q*24,cy-420+q*24,sx+420-q*24,cy+420-q*24],fill=mix((0,0,0),sun,(q/16)**2*.55))
    im=ImageChops.screen(im,g.filter(ImageFilter.GaussianBlur(40))); d=ImageDraw.Draw(im)
    d.ellipse([sx-42,cy-42,sx+42,cy+42],fill=sun)
    dark=mix(top,(8,14,20),.72); L=6
    for k in range(L):
        t=(k+1)/L; line=ridge(r,H*(.47+.085*k),62-5*k); col=mix(mix(low,top,.35),dark,t**.85)
        d.polygon([(0,H)]+[(x*3,y) for x,y in enumerate(line)]+[(W,H)],fill=col)
        if k==L-1:
            for _ in range(150):
                x=r.randrange(0,W); y=line[min(x//3,len(line)-1)]; h=r.uniform(26,78)
                for s in range(3): d.polygon([(x,y-h+s*h*.24),(x-h*.13*(s+1),y-h*.42+s*h*.24+6),(x+h*.13*(s+1),y-h*.42+s*h*.24+6)],fill=col)
    if i in(1,6,10):
        wy=int(H*.72); m=im.crop((0,wy-(H-wy),W,wy)).transpose(Image.FLIP_TOP_BOTTOM).filter(ImageFilter.GaussianBlur(5)); im.paste(Image.blend(m,Image.new("RGB",m.size,low),.28),(0,wy))
    im.save(f"{out}/{n}.jpg",quality=90)
