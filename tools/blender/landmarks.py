# The clock tower, the palace and the far-bank skyline. Executed by district.py.
FY=4.4
def ribbed(x0,z0,x1,z1,y0,y1,m='stone_g',step=1.1,dep=.22,bands=4,win=True,tint=1.0):
    """Gothic wall: vertical ribs, string courses and tall windows on all four sides."""
    box(x0,y0,z0,x1,y1,z1,m,tint=tint)
    for (a,b,fx,o) in((x0,x1,False,z1),(x0,x1,False,z0),(z0,z1,True,x1),(z0,z1,True,x0)):
        s=1 if o in(z1,x1) and o==(z1 if not fx else x1) else -1; n=max(1,int(round((b-a)/step))); w=(b-a)/n
        def bb(p,q,h0,h1,d,mm=m,t=tint): 
            lo,hi=sorted((o,o+s*d)); box(p,h0,lo,q,h1,hi,mm,None,False,False,t) if not fx else box(lo,h0,p,hi,h1,q,mm,None,False,False,t)
        for i in range(n+1): p=a+i*w; bb(p-.13,p+.13,y0,y1,dep)
        for k in range(bands+1): h=y0+(y1-y0)*k/bands; bb(a,b,h-.18,h+.18,dep*1.2)
        if win:
            for k in range(bands):
                h0,h1=y0+(y1-y0)*k/bands+.7,y0+(y1-y0)*(k+1)/bands-.7
                for i in range(n): p=a+i*w+.3; q=p+w-.6; e=o+s*.03; v=[A(p,h0,e),A(q,h0,e),A(q,h1,e),A(p,h1,e)] if not fx else [A(e,h0,q),A(e,h0,p),A(e,h1,p),A(e,h1,q)]; quad(*(v if s>0 else [v[1],v[0],v[3],v[2]]),'window_g',[(0,0),(1,0),(1,2),(0,2)],(R.random(),R.random(),R.random()))
def pyramid(cx,cz,hw,y0,y1,m,tw=0.0,n=4,rot=math.pi/4,k=math.sqrt(2)):
    P=lambda i,r,y:A(cx+r*k*math.sin(rot+2*math.pi*i/n),y,cz+r*k*math.cos(rot+2*math.pi*i/n))
    for i in range(n): quad(P(i,hw,y0),P(i+1,hw,y0),P(i+1,tw,y1),P(i,tw,y1),m) if tw else tri(P(i,hw,y0),P(i+1,hw,y0),A(cx,y1,cz),m)
def spire(cx,cz,r,y0,h,m='stone_g'): pyramid(cx,cz,r,y0,y0+h*.35,m,r,8,0,1.0); pyramid(cx,cz,r*1.2,y0+h*.35,y0+h,m,0,8,0,1.0)
# ---- the clock tower, 96 m scaled to 78 m
TX,TZ,TW=-226.0,-168.0,5.6; y=FY
ribbed(TX-TW,TZ-TW,TX+TW,TZ+TW,y,y+42,'stone_g',1.25,.3,7)
for sx in(-1,1):
    for sz in(-1,1): box(TX+sx*TW-.75,y,TZ+sz*TW-.75,TX+sx*TW+.75,y+58,TZ+sz*TW+.75,'stone_g',None,False); spire(TX+sx*TW,TZ+sz*TW,.8,y+58,5)
W2=TW+.75; box(TX-W2,y+42,TZ-W2,TX+W2,y+54.5,TZ+W2,'stone_g',None,False,True); box(TX-W2-.5,y+41.4,TZ-W2-.5,TX+W2+.5,y+42.4,TZ+W2+.5,'stone_g',None,False,True); box(TX-W2-.6,y+54.2,TZ-W2-.6,TX+W2+.6,y+55.3,TZ+W2+.6,'stone_g',None,False,True)
r=5.0; e=W2+.06; cy=y+48.3
for v in([A(TX-r,cy-r,TZ+e),A(TX+r,cy-r,TZ+e),A(TX+r,cy+r,TZ+e),A(TX-r,cy+r,TZ+e)],[A(TX+r,cy-r,TZ-e),A(TX-r,cy-r,TZ-e),A(TX-r,cy+r,TZ-e),A(TX+r,cy+r,TZ-e)],[A(TX+e,cy-r,TZ+r),A(TX+e,cy-r,TZ-r),A(TX+e,cy+r,TZ-r),A(TX+e,cy+r,TZ+r)],[A(TX-e,cy-r,TZ-r),A(TX-e,cy-r,TZ+r),A(TX-e,cy+r,TZ+r),A(TX-e,cy+r,TZ-r)]): quad(*v,'clock',[(0,0),(1,0),(1,1),(0,1)],1.0)
ribbed(TX-TW,TZ-TW,TX+TW,TZ+TW,y+55.3,y+60.5,'stone_g',1.6,.25,1)
pyramid(TX,TZ,TW+.4,y+60.5,y+67.5,'lead',3.0); ribbed(TX-2.7,TZ-2.7,TX+2.7,TZ+2.7,y+67.5,y+70.5,'gold',.9,.15,1,False); pyramid(TX,TZ,3.3,y+70.5,y+80.5,'lead',.25); tubeg(A(TX,y+80.5,TZ),A(TX,y+84,TZ),.12,'gold',6)
for k in range(3):
    for s in(-1,1): w=1.0; h=y+61.8+k*1.8; d=TW+.35-(k*1.8+1.3)*.5; box(TX-w/2+(k%2)*s*1.4,h,TZ+min(s*d,s*(d+.7)),TX+w/2+(k%2)*s*1.4,h+1.1,TZ+max(s*d,s*(d+.7)),'gold',None,False)
# ---- the palace along the river
for i in range(8):
    x1=-236-i*20; x0=x1-20; ribbed(x0,-190,x1,-156,FY,FY+19,'stone_g',1.7,.35,3); [spire(xx,-156,.8,FY+19,6.5) for xx in(x0+.8,x0+10)]; pyramid((x0+x1)/2,-173,13,FY+19,FY+27,'lead',7)
    if i%3==1: ribbed(x0+4,-162,x0+16,-150.8,FY-4,FY+28,'stone_g',1.5,.3,4); [spire(x0+4+a*12,-162+b*11,1.0,FY+28,8) for a in(0,1) for b in(0,1)]
ribbed(-410,-205,-388,-183,FY,FY+62,'stone_g',2.2,.4,6); [spire(-410+a*22,-205+b*22,2.0,FY+62,16) for a in(0,1) for b in(0,1)]; pyramid(-399,-194,9,FY+62,FY+68,'lead',2)
ribbed(-318,-196,-306,-184,FY,FY+40,'stone_g',1.5,.3,4); pyramid(-312,-190,6.5,FY+40,FY+66,'lead',0,8,0,1.0)
# ---- embankment buildings east of the bridge
rr=random.Random(3); x=-184+4
while x<270:
    w=rr.uniform(20,38); st=rr.choice(['stone','stone','stucco','dark','stone']); facade((x,-172-rr.uniform(0,5)),(0,0,1),w,FY,rr.uniform(19,31),st,int(x)+5000,'office',22,True); x+=w+rr.choice([0,0,5])
for x in range(-176,270,13): inst_add('tree',x+rr.uniform(-1,1),FY,-157+rr.uniform(-1,1),rr.random()*6,rr.uniform(1.4,1.8))
for x in range(-180,280,26): inst_add('lamp_thames',x,5.3,-150.3)
# ---- distant skyline, simple volumes in the haze
for i in range(46):
    x=rr.uniform(-420,460); z=rr.uniform(-430,-250); w,d,h=rr.uniform(16,36),rr.uniform(16,34),rr.uniform(26,62); box(x-w,FY,z-d,x+w,FY+h,z+d,rr.choice(['far_a','far_b','far_c']),'concrete',False)
for i in range(34):
    x=rr.uniform(-420,460); z=rr.uniform(260,430); w,d,h=rr.uniform(14,30),rr.uniform(14,30),rr.uniform(20,60); box(x-w,S,z-d,x+w,S+h,z+d,rr.choice(['far_a','far_b','far_c']),'concrete',False)
for (x,z,w,h) in((330,-120,16,150),(372,-60,20,118),(410,-150,17,132),(352,40,18,96),(420,60,22,140),(300,120,14,84)): box(x-w,0,z-w,x+w,h,z+w,'far_c','concrete',False)
pyramid(395,150,24,0,215,'far_c',1.0)
for i in range(16): x=rr.uniform(-420,-275); z=rr.uniform(-90,230); w,h=rr.uniform(14,28),rr.uniform(16,45); box(x-w,0,z-w,x+w,h,z+w,rr.choice(['far_a','far_b']),'concrete',False)
