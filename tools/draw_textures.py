"""Draws the text based textures: shop signs, clock face, road words, graffiti pieces. python draw_textures.py <font dir> <out dir>"""
import sys,math,random,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops
from scipy import ndimage as nd
F,O=sys.argv[1:3]
def font(n,s): 
    import glob; return ImageFont.truetype([f for f in glob.glob(F+'/*') if n.lower() in f.lower().replace('-','')][0],s)
def fit(n,txt,w,h):
    s=h
    while s>8:
        f=font(n,s); b=f.getbbox(txt)
        if b[2]-b[0]<=w and b[3]-b[1]<=h: return f,b
        s-=2
    return f,b
# ---------------------------------------------------------------- signs
W,H=1024,128; im=Image.new('RGB',(2048,2048)); rnd=random.Random(4)
SG=[('Bramble & Finch','Playfair','#14231c','#e8d9a8'),('SIXPENCE RECORDS','Bebas','#c8371f','#fff3dc'),('Ottoline','Abril','#f0e6d2','#1c1c1c'),('KERB CYCLES','Archivo','#111214','#f2c300'),('Pickwell & Sons','IMFe','#0f1c33','#d9c48a'),('THE PRINT ROOM','Oswald','#e9e5dc','#222222'),('Marigold Florist','Lobster','#24402e','#f7d774'),('NORTHBANK NEWS','Bebas','#0a4c86','#ffffff'),('Halfpenny Books','Playfair','#5a1620','#f0dcb0'),('DECKHAND','Archivo','#efeae0','#c43a1c'),('Lantern Noodle Bar','Lobster','#8e1414','#ffe2a0'),('FOUNDRY DENIM','Oswald','#1d2a3a','#e4e0d6'),('Pearl & Tide Fish Bar','Abril','#0e4a55','#f5f0e0'),('SNAP PHONE REPAIR','Archivo','#f4c20d','#141414'),('Wren Tailoring','IMFe','#17171a','#cbb27c'),('GOLDEN SAMOSA','Bebas','#d97a0b','#2a1204'),
('TUPPENCE THEATRE TICKETS','Oswald','#7a0f2b','#ffe9c7'),('Clementine','Abril','#f6d9c9','#8a2d1b'),('SPINDLE VINYL','Bebas','#231942','#f6b2d0'),('Moth & Moon','Playfair','#1a1f2b','#dfe4ee'),('DAILY BREAD CO','Oswald','#5b3a1e','#fbeed3'),('CORNER EXPRESS 24','Archivo','#12663a','#ffffff'),('Quill Stationers','IMFe','#e6dfcf','#2c3b57'),('RIVERLINE SHOES','Bebas','#f1f1ee','#0b0b0b'),('Tansy Apothecary','Playfair','#2f4a45','#efe6cb'),('NEON BARBERS','Archivo','#101014','#5fe0d2'),
('Copper Kettle Coffee','Lobster','#3a241a','#f3d9b1'),('SLOW MORNINGS CAFE','Oswald','#dfe5da','#29352c'),('The Lamplighter','Abril','#0b1e16','#d8b25a'),('THE RED LANTERN','Playfair','#2a0606','#e2b65f'),('The Waterman\'s Rest','IMFe','#0b1024','#d9bd74'),('EMBANKMENT ROW','Oswald','#12245c','#ffffff')]
for i,(t,f,bg,fg) in enumerate(SG):
    c=Image.new('RGB',(W,H),bg); d=ImageDraw.Draw(c)
    if i==31:   # original station sign: a blue bar over a white lozenge
        d.rectangle((0,0,W,H),fill='#12245c'); d.polygon([(70,8),(140,64),(70,120),(0,64)],fill='#ffffff'); d.rectangle((6,50,134,78),fill='#c8202a'); ft,b=fit(f,t,780,70); d.text((560-(b[2]-b[0])/2-b[0],64-(b[3]+b[1])/2),t,font=ft,fill=fg)
    else:
        ft,b=fit(f,t,W-170,74); x,y=W/2-(b[2]+b[0])/2,64-(b[3]+b[1])/2; sh=tuple(int(v*.45) for v in Image.new('RGB',(1,1),bg).getpixel((0,0))); d.text((x+4,y+4),t,font=ft,fill=sh); d.text((x,y),t,font=ft,fill=fg)
        if rnd.random()<.5: d.rectangle((14,12,W-15,H-13),outline=fg,width=3)
    im.paste(c,((i//16)*W,(i%16)*H))
a=np.asarray(im).astype(float); g=nd.gaussian_filter(np.random.default_rng(1).normal(size=(2048,2048)),18); a*=(1+g/g.std()*.03)[...,None]; Image.fromarray(a.clip(0,255).astype('u1')).save(O+'/signs.jpg',quality=92)
# ---------------------------------------------------------------- clock at half past six
N=1024; c=Image.new('RGB',(N*2,N*2),'#6b5a2c'); d=ImageDraw.Draw(c); m=N; R=lambda r:(m-r,m-r,m+r,m+r)
for i in range(20):
    for j in range(20): x,y=i*110-40,j*110-40; d.rectangle((x,y,x+96,y+96),outline='#a88a3e',width=6); d.line((x,y,x+96,y+96),fill='#85702f',width=4)
d.ellipse(R(990),fill='#b89b4a'); d.ellipse(R(950),fill='#16243d'); d.ellipse(R(915),fill='#efe9d6'); d.ellipse(R(640),outline='#16243d',width=10)
P=lambda a,r:(m+r*math.sin(a),m-r*math.cos(a))
for k in range(60): a=k*math.pi/30; d.line((*P(a,880),*P(a,910)),fill='#16243d',width=14 if k%5==0 else 6)
d.ellipse(R(870),outline='#16243d',width=6)
for k,t in enumerate(['XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI']):
    a=k*math.pi/6; f=font('Playfair',150); g=Image.new('L',(460,240)); gd=ImageDraw.Draw(g); b=f.getbbox(t); gd.text((230-(b[0]+b[2])/2,120-(b[1]+b[3])/2),t,font=f,fill=255); g=g.rotate(-math.degrees(a),expand=True,resample=Image.BICUBIC); x,y=P(a,752); c.paste('#16243d',(int(x-g.width/2),int(y-g.height/2)),g)
for k in range(24): a=k*math.pi/12; d.line((*P(a,300),*P(a,630)),fill='#c9bf9f',width=5); d.ellipse((P(a,470)[0]-26,P(a,470)[1]-26,P(a,470)[0]+26,P(a,470)[1]+26),outline='#c9bf9f',width=5)
d.ellipse(R(300),outline='#c9bf9f',width=8)
def hand(a,L,w,t): s=lambda r,o:(m+r*math.sin(a)+o*math.cos(a),m-r*math.cos(a)+o*math.sin(a)); d.polygon([s(-t,w*.8),s(-t,-w*.8),s(L*.7,-w),s(L,0),s(L*.7,w)],fill='#131c30')
hand(math.radians(195),520,40,120); hand(math.radians(180),850,24,180); d.ellipse(R(55),fill='#131c30'); c.resize((N,N),Image.LANCZOS).save(O+'/clock.jpg',quality=93)
# ---------------------------------------------------------------- road words, white on transparent (alpha in red channel)
c=Image.new('L',(1024,1024)); d=ImageDraw.Draw(c)
for k,t in enumerate(['SLOW','BUS STOP','LOOK RIGHT','LOOK LEFT']): f,b=fit('Oswald',t,940,190); d.text((512-(b[0]+b[2])/2,k*256+128-(b[1]+b[3])/2),t,font=f,fill=255)
n=nd.gaussian_filter(np.random.default_rng(2).normal(size=(1024,1024)),1.6); n/=n.std(); a=np.asarray(c)*(n<1.35); Image.fromarray(a.astype('u1')).save(O+'/roadtext.png')
# ---------------------------------------------------------------- graffiti: 4 x 4 cells of 1024 x 512
CW,CHH=1024,512; at=Image.new('RGBA',(CW*4,CHH*4),(0,0,0,0)); rn=random.Random(12); ng=np.random.default_rng(5)
PAL=[('#ff3d7f','#ffd23f','#101018','#3ec6ff'),('#19c37d','#e8ff5a','#0d1a14','#ff5b2e'),('#ff7a00','#ffe14d','#2a0f3a','#7ef0ff'),('#8a4dff','#ff8ad8','#0c0a1f','#f7f34d'),('#e7e7ea','#9aa0ad','#0a0a0c','#e02b2b'),('#00b3d9','#b8fff1','#071a2b','#ff9d00'),('#e02b2b','#ff9a76','#14060a','#ffffff'),('#f5d400','#ff8c1a','#1b1b1b','#2bd1a0')]
TX=[('PEGS','Rubik'),('ldn','Sedgwick'),('KERB','Bangers'),('Mind','Lobster'),('ROSA','Archivo'),('808','Bangers'),('FLOW','Archivo'),('soup','Sedgwick'),('TIDE','Bangers'),('FOX','Archivo'),('Brix','Lobster'),('ZEBRA','Bangers'),('NITE','Archivo'),('moss','Sedgwick'),('RIOT CLUB','Permanent'),('EAST','Bangers')]
def noise(s): n=nd.gaussian_filter(ng.normal(size=(CHH,CW)),s); return n/n.std()
def warp(L,amp): 
    y,x=np.mgrid[0:CHH,0:CW].astype(float); a=np.asarray(L).astype(float); return nd.map_coordinates(a,[y+noise(60)*amp,x+noise(60)*amp],order=1)/255
for i,(t,fn) in enumerate(TX):
    p=[np.array([int(h[j:j+2],16) for j in(1,3,5)],float) for h in PAL[i%8]]; rgb=np.zeros((CHH,CW,3)); al=np.zeros((CHH,CW))
    def lay(col,mask):
        global rgb,al; mm=mask[...,None]; rgb=rgb*(1-mm)+col*mm; al=1-(1-al)*(1-mask)
    if i%5!=3: # cloud behind
        L=Image.new('L',(CW,CHH)); d=ImageDraw.Draw(L)
        for k in range(16): x,y,r=rn.uniform(150,874),rn.uniform(190,330),rn.uniform(60,130); d.ellipse((x-r,y-r*.8,x+r,y+r*.8),fill=255)
        q=warp(L.filter(ImageFilter.GaussianBlur(6)),14); lay(p[3]*(.75+.12*noise(40)[...,None]),np.clip(q*1.1,0,1)*np.clip(.92+.08*noise(3),0,1))
        for k in range(26):
            x,y,r=rn.uniform(80,944),rn.uniform(100,420),rn.uniform(4,20); yy,xx=np.mgrid[0:CHH,0:CW]; lay(p[1],np.clip(1-(np.hypot(xx-x,yy-y)-r)/3,0,1)*.8)
    # letters placed one by one with tilt and overlap
    L=Image.new('L',(CW,CHH)); f,b=fit(fn,t,760,290); x=512-f.getlength(t)*.47
    for ch in t:
        g=Image.new('L',(620,620)); ImageDraw.Draw(g).text((310,310),ch,font=f,fill=255,anchor='mm',stroke_width=9); g=g.rotate(rn.uniform(-9,9),resample=Image.BICUBIC); w=f.getlength(ch); L.paste(255,(int(x+w/2-310),int(256+rn.uniform(-16,16)-310)),g); x+=w*.94
    q=warp(L,7)>.5; dist=nd.distance_transform_edt(~q); ins=nd.distance_transform_edt(q)
    sh=np.zeros_like(q)
    for k in range(0,30,3): sh|=np.roll(np.roll(dist<11,k,0),-k,1)
    lay(p[2]*.8,nd.gaussian_filter(sh.astype(float),1.2)); lay(np.array([245.,245,245]),nd.gaussian_filter((dist<15).astype(float),1.2)*.95*(~sh|(dist<15))); lay(p[2],nd.gaussian_filter((dist<9).astype(float),1.1))
    gy=np.clip((np.mgrid[0:CHH,0:CW][0]-130)/250,0,1)[...,None]; fill=p[0]*(1-gy)+p[1]*gy; fill*=1+.05*noise(12)[...,None]; lay(fill,nd.gaussian_filter(q.astype(float),1.0))
    hi=(ins>7)&(np.roll(np.roll(ins,8,0),8,1)<=7)&q; lay(np.array([255.,255,255]),nd.gaussian_filter(hi.astype(float),1.3)*.85)
    # drips
    for k in range(9):
        cx=rn.randrange(180,850); ys=np.where(q[:,cx])[0]
        if len(ys): y0=ys.max(); ln=rn.randrange(20,80); yy,xx=np.mgrid[0:CHH,0:CW]; lay(p[2] if k%2 else p[1],np.clip(3.4-abs(xx-cx),0,1)*((yy>y0-4)&(yy<min(y0+ln,CHH-14))))
    yy,xx=np.mgrid[0:CHH,0:CW]; edge=np.clip(np.minimum(np.minimum(xx,CW-1-xx),np.minimum(yy,CHH-1-yy))/22,0,1); al=al*edge*np.clip(1.06-.1*np.abs(noise(2)),0,1)
    at.paste(Image.fromarray(np.dstack([rgb.clip(0,255),al*255]).astype('u1')),((i%4)*CW,(i//4)*CHH))
at.save(O+'/graffiti.png')
