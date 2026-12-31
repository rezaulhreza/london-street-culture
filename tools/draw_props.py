"""Leaf cluster atlas, posters and small signs. python draw_props.py <font dir> <out dir>"""
import sys,math,random,glob,numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy import ndimage as nd
F,O=sys.argv[1:3]; font=lambda n,s:ImageFont.truetype([f for f in glob.glob(F+'/*') if n.lower() in f.lower()][0],s)
def fit(n,t,w,h):
    s=h*2
    while s>8:
        f=font(n,s); b=f.getbbox(t)
        if b[2]-b[0]<=w and b[3]-b[1]<=h: return f,b
        s-=3
    return f,b
def text(d,n,t,cx,cy,w,h,fill): f,b=fit(n,t,w,h); d.text((cx-(b[0]+b[2])/2,cy-(b[1]+b[3])/2),t,font=f,fill=fill)
# ---- leaves cut from the photographed leaf set
r=random.Random(3); cuts=[]
c=Image.open('assets/tex/LeafSet024/LeafSet024_1K-JPG_Color.jpg').convert('RGB'); a=Image.open('assets/tex/LeafSet024/LeafSet024_1K-JPG_Opacity.jpg').convert('L'); m=np.asarray(a)>120; lb,n=nd.label(m)
for s in nd.find_objects(lb):
    h,w=s[0].stop-s[0].start,s[1].stop-s[1].start
    if h*w<9000: continue
    q=c.crop((s[1].start,s[0].start,s[1].stop,s[0].stop)); q.putalpha(a.crop((s[1].start,s[0].start,s[1].stop,s[0].stop))); cuts.append(q)
print('leaves',len(cuts)); W=1024; at=Image.new('RGBA',(W,W),(58,74,28,0))
for k in range(4):
    cell=Image.new('RGBA',(512,512),(0,0,0,0)); d=ImageDraw.Draw(cell); tips=[]
    for j in range(5):
        an=math.radians(-90+(j-2)*34+r.uniform(-8,8)); L=r.uniform(150,215); p=(256,440); pts=[p]
        for i in range(6): an+=r.uniform(-.12,.12); p=(p[0]+math.cos(an)*L/6,p[1]+math.sin(an)*L/6); pts.append(p); tips.append((p,an))
        d.line(pts,fill=(74,60,40,255),width=5)
    for i in range(52):
        (x,y),an=tips[r.randrange(len(tips))]; l=cuts[r.randrange(len(cuts))]; s=r.uniform(74,112)/max(l.size); q=l.resize((max(4,int(l.width*s)),max(4,int(l.height*s)))).rotate(math.degrees(-an)-90+r.uniform(-70,70),expand=True,resample=Image.BICUBIC); f=.55+.5*i/52; q=Image.merge('RGBA',[*(ch.point(lambda v:min(255,int(v*f))) for ch in q.split()[:3]),q.split()[3]]); cell.alpha_composite(q,(int(max(0,min(511-q.width,x+r.uniform(-34,34)-q.width/2))),int(max(0,min(511-q.height,y+r.uniform(-34,34)-q.height/2)))))
    at.paste(cell,((k%2)*512,(k//2)*512))
A=np.asarray(at).astype(float); al=A[...,3]; idx=nd.distance_transform_edt(al<100,return_distances=False,return_indices=True); A[...,:3]=A[idx[0],idx[1],:3]; Image.fromarray(A.astype('u1')).save(O+'/leaves.png')
# ---- four posters
im=Image.new('RGB',(2048,1024))
def poster(i,fn): p=Image.new('RGB',(512,1024)); fn(p,ImageDraw.Draw(p)); im.paste(p,(i*512,0))
def p0(p,d):
    d.rectangle((0,0,512,1024),fill='#f04e23'); d.ellipse((66,250,446,630),fill='#ffd23f'); d.ellipse((166,350,346,530),fill='#f04e23')
    for k in range(18): a=k*math.pi/9; d.line((256,440,256+190*math.cos(a),440+190*math.sin(a)),fill='#7a1f0c',width=4)
    text(d,'Archivo','KERB JAM',256,130,450,130,'#fff6e0'); text(d,'Bebas','STREET RIDERS OF THE RIVER',256,720,440,60,'#1c0d08'); text(d,'Bebas','SATURDAY  /  UNDERCROFT',256,800,440,52,'#fff6e0'); text(d,'Bebas','FREE ENTRY. BRING A BIKE.',256,930,400,40,'#1c0d08')
def p1(p,d):
    for y in range(1024): d.line((0,y,512,y),fill=(int(12+y*.05),int(20+y*.09),int(48+y*.12)))
    for k in range(9): d.arc((-200+k*20,360+k*46,712-k*20,1100+k*46),190,350,fill=(120+k*14,190+k*6,220),width=5)
    text(d,'Abril','Tideline',256,170,430,150,'#f4efe2'); text(d,'Oswald','AN EVENING OF WATER AND LIGHT',256,300,420,34,'#a9d6e5'); text(d,'Oswald','THE GRAND HALL',256,940,330,44,'#f4efe2')
def p2(p,d):
    d.rectangle((0,0,512,1024),fill='#e9e2d0'); d.rectangle((40,40,472,700),fill='#1f5c4a'); d.ellipse((130,170,382,422),fill='#e9e2d0'); d.pieslice((130,170,382,422),20,200,fill='#e0a526'); d.rectangle((226,420,286,640),fill='#e9e2d0'); text(d,'Playfair','Copper Kettle',256,790,420,90,'#1f2a26'); text(d,'Oswald','SLOW COFFEE. FAST MORNINGS.',256,890,400,34,'#5a5348')
def p3(p,d):
    d.rectangle((0,0,512,1024),fill='#141218')
    for k in range(14): x=30+k*34; h=60+int(260*abs(math.sin(k*1.7))); d.rectangle((x,560-h,x+20,560+h*.5),fill=['#ff3d7f','#3ec6ff','#f5d400'][k%3])
    text(d,'Bebas','NIGHTSHIFT FM',256,150,440,110,'#ffffff'); text(d,'Bebas','GARAGE  GRIME  JUNGLE',256,800,420,52,'#ff3d7f'); text(d,'Oswald','ALL NIGHT ON 101.9',256,900,360,40,'#ffffff')
for i,f in enumerate((p0,p1,p2,p3)): poster(i,f)
im.save(O+'/ads.jpg',quality=92)
s=Image.new('RGB',(512,96),'#f3efe0'); text(ImageDraw.Draw(s),'Playfair','TELEPHONE',256,48,430,52,'#111111'); s.save(O+'/boxsign.png')
s=Image.new('RGB',(256,288),'#c4161c'); d=ImageDraw.Draw(s); d.rectangle((0,150,256,288),fill='#f4f1ea'); text(d,'Oswald','BUS STOP',128,74,210,70,'#ffffff'); text(d,'Oswald','FESTIVAL SQUARE',128,186,220,34,'#1a1a1a'); text(d,'Archivo','78',128,238,90,48,'#1a1a1a'); s.save(O+'/stopsign.png')
