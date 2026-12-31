# Layout of the district. Executed by world.py. Street level is y=3, the promenade and the undercroft are y=0.
S=3.0; RD=S-.12; WX=-230; EX=230
def road_y(z): return S if z>=58 else (S+(6.5-S)*(58-z)/58 if z>0 else (6.5 if z>-150 else max(4.5,6.5-(-150-z)*.08)))
def mark(x0,z0,x1,z1,y,c='w',t=None):
    quad(A(x0,y,z1),A(x1,y,z1),A(x1,y,z0),A(x0,y,z0),'paint',None,t or {'w':(.78,.78,.74),'y':(.80,.58,.06),'r':(.42,.07,.05)}[c])
def kerb_x(x0,x1,z,side,y=S):   # kerb along x; side is the direction of the road
    z0,z1=(z,z+.15) if side<0 else (z-.15,z); box(x0,RD-.05,z0,x1,y+.004,z1,'kerb'); ledge_edges(x0,z0,x1,z1,y,'n' if side<0 else 's')
def kerb_z(x,z0,z1,side):
    x0,x1=(x,x+.15) if side<0 else (x-.15,x); box(x0,RD-.05,z0,x1,S+.004,z1,'kerb'); ledge_edges(x0,z0,x1,z1,S,'w' if side<0 else 'e')
# ---------------------------------------------------------------- roads
C=[-200.0,10.0,200.0]; ZA,ZB=68.0,168.0; HW=5.0
for z in(ZA,ZB): floor(C[0]-HW,z-HW,C[2]+HW,z+HW,RD,'asphalt')
for x in C: floor(x-HW,ZA+HW,x+HW,ZB-HW,RD,'asphalt')
gaps=[(c-HW,c+HW) for c in C]
def marks_x(z,x0,x1):
    x=x0+12
    while x<x1-12: mark(x,z-.05,x+2,z+.05,RD+.012); x+=6
    for s in(-1,1):
        for d in(.35,.55): mark(x0+10,z+s*(HW-d)-.04,x1-10,z+s*(HW-d)+.04,RD+.012,'y')
def marks_z(x,z0,z1):
    z=z0+12
    while z<z1-12: mark(x-.05,z,x+.05,z+2,RD+.012); z+=6
    for s in(-1,1):
        for d in(.35,.55): mark(x+s*(HW-d)-.04,z0+10,x+s*(HW-d)+.04,z1-10,RD+.012,'y')
for z in(ZA,ZB):
    for a,b in((C[0],C[1]),(C[1],C[2])): marks_x(z,a,b)
for x in C: marks_z(x,ZA,ZB)
# crossings and stop lines on each arm of each junction
def studs(x0,z0,x1,z1,horizontal):
    n=9
    for i in range(n):
        t=(i+.5)/n
        if horizontal: z=z0+(z1-z0)*t; [mark(xx-.05,z-.05,xx+.05,z+.05,RD+.013) for xx in(x0,x1)]
        else: x=x0+(x1-x0)*t; [mark(x-.05,zz-.05,x+.05,zz+.05,RD+.013) for zz in(z0,z1)]
SIGNALS=[]; ARMS={}
for i,x in enumerate(C):
    for j,z in enumerate((ZA,ZB)):
        arms=[]
        if i>0: arms.append('w'); 
        if i<2: arms.append('e')
        if j==0: arms.append('s')
        if j==1: arms.append('n')
        if i==0 and j==0: arms.append('n')
        ARMS[(i,j)]=arms; sid=len(SIGNALS); SIGNALS.append({'x':x,'z':z,'y':S,'arms':arms})
        for a in arms:
            if a in 'ew': s=1 if a=='e' else -1; studs(x+s*6.0,z-HW,x+s*8.6,z+HW,True); zz=z+(HW/2 if a=='e' else -HW/2); mark(x+s*9.3-.12,zz-HW/2+.1,x+s*9.3+.12,zz+HW/2-.1,RD+.013)
            else: s=1 if a=='s' else -1; studs(x-HW,z+s*6.0,x+HW,z+s*8.6,False); xx=x+(-HW/2 if a=='s' else HW/2); mark(xx-HW/2+.1,z+s*9.3-.12,xx+HW/2-.1,z+s*9.3+.12,RD+.013)
# bus lane and stop box on the riverside street
mark(-60,ZA-HW+.7,-34,ZA-HW+.82,RD+.013,'y'); mark(-60,ZA-HW+3.2,-34,ZA-HW+3.32,RD+.013,'y')
quad(A(-55,RD+.014,ZA-HW+2.9),A(-39,RD+.014,ZA-HW+2.9),A(-39,RD+.014,ZA-HW+1.0),A(-55,RD+.014,ZA-HW+1.0),'roadtext',[(0,.5),(1,.5),(1,.75),(0,.75)],1.0)
for x in(-120,95): quad(A(x,RD+.014,ZA+2.6),A(x,RD+.014,ZA+.6),A(x+7,RD+.014,ZA+.6),A(x+7,RD+.014,ZA+2.6),'roadtext',[(0,.75),(0,1),(1,1),(1,.75)][::1],1.0)
# zebra crossing by the square
for k in range(8): mark(-78,ZA-HW+.35+k*1.22,-74.4,ZA-HW+.95+k*1.22,RD+.014)
inst_add('belisha',-79,S,ZA-HW-.6); inst_add('belisha',-73.6,S,ZA+HW+.6)
# pavements
def pave(x0,z0,x1,z1,m='paving'): floor(x0,z0,x1,z1,S,m)
for a,b in((C[0]+HW,C[1]-HW),(C[1]+HW,C[2]-HW)):
    pave(a,ZA+HW,b,ZA+HW+5); pave(a,ZB-HW-5,b,ZB-HW); kerb_x(a,b,ZA+HW,-1); kerb_x(a,b,ZB-HW,1)
    for x,s in((a,-1),(b,1)): x0,x1=(x,x+4) if s<0 else (x-4,x); pave(x0,ZA+HW+5,x1,ZB-HW-5); kerb_z(x,ZA+HW,ZB-HW,s)
pave(C[0]+9,40,C[2]+9,ZA-HW); kerb_x(C[0]+HW,C[2]+HW,ZA-HW,1); pave(C[2]+HW,ZA-HW,C[2]+9,ZB+HW+5); kerb_z(C[2]+HW,ZA-HW,ZB+HW,-1)
pave(C[0]-9,ZA-HW-5,C[0]-HW,ZB+HW+5); kerb_z(C[0]-HW,ZA-HW-5,ZB+HW,1); pave(C[0]-HW,ZB+HW,C[2]+HW,ZB+HW+5); kerb_x(C[0]-HW,C[2]+HW,ZB+HW,-1)
# ---------------------------------------------------------------- bridge road, north of the junction
def slope(x0,x1,m,dy=0):
    zs=[63,58,0,-20,-60,-110,-150,-175,-215]
    for a,b in zip(zs[:-1],zs[1:]):
        n=max(1,int((a-b)/20))
        for k in range(n): z1=a+(b-a)*k/n; z0=a+(b-a)*(k+1)/n; quad(A(x0,road_y(z1)+dy,z1),A(x1,road_y(z1)+dy,z1),A(x1,road_y(z0)+dy,z0),A(x0,road_y(z0)+dy,z0),m,None,1.0,True)
bx=C[0]; slope(bx-HW,bx+HW,'asphalt',-.12); slope(bx-9,bx-HW,'paving'); slope(bx+HW,bx+9,'paving')
for z in range(52,-205,-6): quad(A(bx-.05,road_y(z)-.105,z),A(bx+.05,road_y(z)-.105,z),A(bx+.05,road_y(z-2)-.105,z-2),A(bx-.05,road_y(z-2)-.105,z-2),'paint',None,(.78,.78,.74))
for s in(-1,1):
    zs=[58,0,-20,-60,-110,-150,-175,-215]
    for a,b in zip(zs[:-1],zs[1:]):
        x=bx+s*HW; e=s*.15; q=[A(x,road_y(a)-.13,a),A(x,road_y(b)-.13,b),A(x,road_y(b)+.004,b),A(x,road_y(a)+.004,a)]; quad(*(q[::-1] if s<0 else q)[::1],'kerb',None,1.0,True)
        X0,X1=sorted((bx+s*9,bx+s*9.4)); top=1.05
        if a<=0 or True:
            L0,L1=road_y(a),road_y(b); m='iron_g' if a<=-20 and b>=-150 else 'stone'
            for xx,sg in((X0,-1),(X1,1)):
                q=[A(xx,L0-(4.5 if a>0 else .9),a),A(xx,L1-(4.5 if a>0 else .9),b),A(xx,L1+top,b),A(xx,L0+top,a)]; quad(*(q if sg>0 else q[::-1]),m,None,1.0,True)
            quad(A(X0,L0+top,a),A(X1,L0+top,a),A(X1,L1+top,b),A(X0,L1+top,b),'stone',None,1.0,True)
            rails.append({'a':[bx+s*9.0,L0+top,a],'b':[bx+s*9.0,L1+top,b],'kind':'ledge','rad':0.0,'out':[-s,0,0]})
# embankment under the slope, tunnel beside the river, bridge arches
for x,sg in((bx-9,-1),(bx+9,1)):
    q=[A(x,-.2,40),A(x,-.2,4),A(x,road_y(4),4),A(x,road_y(40),40)]; quad(*(q if sg>0 else q[::-1]),'brick_y',None,.8,True)
box(bx-9,-.2,3,bx+9,5.7,4,'brick_y',tint=.8); box(bx-9,5.7,-20,bx+9,6.05,4,'concrete',bottom=True,tint=.8)
for x in(bx-8.6,bx+7.8): box(x,-.1,-1.5,x+.8,5.7,3,'brick_y',tint=.8); box(x,-.1,-20,x+.8,5.7,-15.5,'brick_y',tint=.8)
for x in(bx-3,bx+2.2): box(x,0,-15,x+.8,5.7,-14.2,'concrete'); box(x,0,-6,x+.8,5.7,-5.2,'concrete')
for i in range(4): x=bx-6+i*4; lights.append([x,5.4,-9,2]); box(x-.6,5.62,-9.08,x+.6,5.7,-8.92,'lamp_w',None,False,True)
spans=5; zz0,zz1=-20.0,-150.0; sp=(zz1-zz0)/spans
for i in range(spans):
    a=zz0+sp*i; b=a+sp; N=16
    for x in np.linspace(bx-9.3,bx+9.3,7):
        for k in range(N):
            t0,t1=k/N,(k+1)/N; f=lambda t:-2.2+7.4*math.sqrt(max(0,1-(2*t-1)**2)); za,zb=a+2+(b-a-0)*t0*1-2*0,a+2+(b-a)*t1
            za,zb=a+(b-a)*(.04+.92*t0),a+(b-a)*(.04+.92*t1); ya,yb=f(t0),f(t1); w=.28
            quad(A(x-w,ya,za),A(x-w,yb,zb),A(x+w,yb,zb),A(x+w,ya,za),'iron_g',None,.7)
            if abs(x-bx)>9:
                s=1 if x>bx else -1; q=[A(x+s*.3,ya,za),A(x+s*.3,yb,zb),A(x+s*.3,5.75,zb),A(x+s*.3,5.75,za)]; quad(*(q if s>0 else q[::-1]),'iron_g',[(t0*spans,0),(t1*spans,0),(t1*spans,1),(t0*spans,1)],.9)
    quad(A(bx-9.3,5.7,a),A(bx-9.3,5.7,b),A(bx+9.3,5.7,b),A(bx+9.3,5.7,a),'iron_g',None,.5)
    if i: prism([(bx-10.6,-7),(bx+10.6,-7),(bx+10.6,-.9),(bx-10.6,-.9)],a-1.4,a+1.4,'stone','z')
for z in range(40,-160,-22):
    for s in(-1,1): inst_add('lamp_bridge',bx+s*8.6,road_y(z),z)
# ---------------------------------------------------------------- promenade
floor(WX,-20,EX,40,0,'paving'); 
for x in range(-228,230,8): 
    if not -45<x<-19: floor(x,-16.2,x+8,-15.6,.004,'cobble',False)
box(WX,-6,-20.6,EX,0,-20,'stone')
x=WX
while x<EX:   # river wall
    x1=min(x+18,EX); box(x,0,-20.6,x1,.92,-20.0,'stone',tint=.95); box(x-.0,.92,-20.7,x1,1.06,-19.9,'stone'); box(x-.35,0,-20.75,x+.35,1.25,-19.85,'stone'); inst_add('lamp_thames',x,1.25,-20.3); rails.append({'a':[x+.4,1.06,-19.9],'b':[x1-.4,1.06,-19.9],'kind':'ledge','rad':0.0,'out':[0,0,1]}); x=x1
for i,x in enumerate(range(-90,220,16)):   # granite seating blocks that street riders wax
    if i%4!=3: ledge(x,-18.3,x+6.5,-17.7,0,.42 if i%2 else .5,'stone')
TREES=[]
for i,x in enumerate(range(-222,226,15)):
    if -214<x<-186: continue
    TREES.append((x+R.uniform(-.4,.4),0,-11.5+R.uniform(-.3,.3))); box(x-.9,-.02,-12.4,x+.9,.015,-10.6,'grate',None,False)
for x,z in((-160,25),(-150,18),(-120,24),(-105,16),(-80,25),(-66,17),(-55,28),(128,24),(145,16),(160,26),(178,18),(200,25),(215,14)): TREES.append((x,0,z)); ledge(x-1.6,z-1.6,x+1.6,z+1.6,0,.46,'concrete','soil')
for (x,y,z) in TREES: inst_add('tree',x,y,z,R.uniform(0,6.28),R.uniform(1.15,1.5))
for x in range(-216,226,12):
    if x%24==0: inst_add('bin',x,0,-14.6,0)
    elif not -214<x<-186: inst_add('bench',x+3,0,-14.9,math.pi)
for x in list(range(-176,-50,18))+list(range(110,226,18)): inst_add('lamp_modern',x,0,5.5)
# ---------------------------------------------------------------- the 3 m wall between the promenade and the street
OPEN=[(-190,-176),(-46,-18),(2,9),(104,113)]
def wall40(a,b,front='brick_y'):
    box(a,-.1,39.5,b,3.0,40,'concrete' if a>-60 else 'stone'); box(a,3.0,39.55,b,3.16,39.95,'concrete')
    for k in range(int((b-a)/2)+1): x=min(a+k*2,b-.06); tubeg(A(x,3.16,39.75),A(x,4.15,39.75),.02,'metal',6)
    for h in(3.45,3.75): tubeg(A(a,h,39.75),A(b,h,39.75),.011,'metal',5)
    rail((a,4.15,39.75),(b,4.15,39.75),.026)
xs=[-191]+[v for o in OPEN for v in o]+[EX-21]
for a,b in zip(xs[::2],xs[1::2]):
    if a<9<=b or (a>=9 and b<=104): continue
    wall40(a,b)
box(WX,0,39.5,-209,9,40,'brick_y',tint=.8); box(209,0,39.5,EX,3,40,'brick_y')
# S1: the main stair set. Two flights of ten, handrails and hubba ledges
SX0,SX1=-46,-18
zb,prof=stairs(SX0+.6,SX1-.6,40,S,0,landing=(10,2.2))
for x in(SX0,SX1-.6):   # sloped concrete hubbas
    for (z0,y0,z1,y1) in((40,3.0,37.3,1.5),(35.1,1.5,32.4,0)):
        prism([(z1,-.02),(z0,-.02),(z0,y0+.5),(z1,y1+.5)],x,x+.6,'concrete','x'); 
        for xx,o in((x,-1),(x+.6,1)): rails.append({'a':[xx,y0+.5,z0],'b':[xx,y1+.5,z1],'kind':'ledge','rad':0.0,'out':[o,0,0]})
    prism([(35.1,-.02),(37.3,-.02),(37.3,2.0),(35.1,2.0)],x,x+.6,'concrete','x'); 
    for xx,o in((x,-1),(x+.6,1)): rails.append({'a':[xx,2.0,37.3],'b':[xx,2.0,35.1],'kind':'ledge','rad':0.0,'out':[o,0,0]})
for x in(-39,-32,-25):   # handrails, 0.78 m over the nosing
    rail((x,3.72,40.3),(x,2.22,37.3),post=lambda p:max(1.5,p[2]*.5-17.0)-.0); rail((x,2.22,37.3),(x,2.22,34.95),post=lambda p:1.5); rail((x,2.22,34.95),(x,.72,31.95),post=lambda p:max(0,(p[2]-32.4)*.5556))
spots['stairs']=[-34.5,S,52,0]
# S2: straight run-up set of eight beside the terrace, S3: narrow stairs west of the undercroft
zb2,_=stairs(104,113,40,S,0,rise=.1666,run=.32); rail((108.5,3.74,40.3),(108.5,.70,33.9),post=lambda p:max(0,(p[2]-34.56)*.5515)); 
for x in(103.4,113): prism([(34.3,-.02),(40,-.02),(40,3.45),(34.3,.45)],x,x+.6,'concrete','x'); [rails.append({'a':[xx,3.45,40],'b':[xx,.45,34.3],'kind':'ledge','rad':0.0,'out':[o,0,0]}) for xx,o in((x,-1),(x+.6,1))]
stairs(2,9,40,S,0,landing=(10,1.5)); rail((5.5,3.72,40.3),(5.5,2.22,37.3),post=lambda p:max(1.5,p[2]*.5-17.0)); rail((5.5,2.22,37.3),(5.5,2.22,35.6),post=lambda p:1.5); rail((5.5,2.22,35.6),(5.5,.72,32.6),post=lambda p:max(0,(p[2]-33.1)*.5556))
for x in(2,9): box(x-.15,-.1,32,x+.15,3.9,40,'board')
# ramp beside the bridge
floor(-190,8,-176,40,0,'concrete',True,1.0,S); box(-176,-.1,8,-175.6,3.9,40,'concrete'); rails.append({'a':[-175.6,3.9,8],'b':[-175.6,3.9,40],'kind':'ledge','rad':0.0,'out':[1,0,0]}); 
# bridge stairs down to the promenade, going east
stairs(-19.4,-14.4,bx+9.4,6.5,0,rise=.1625,run=.31,dirz=1,landing=(20,2.0),axis='x',m='stone'); 
# ---------------------------------------------------------------- the undercroft skatepark
U0,U1,V0,V1=10,102,8,40; TY=4.5
floor(U0,V0-1.5,U1,V1,.006,'smooth')
box(U0-.4,3.75,V0-.6,U1+.4,TY,V1,'board','paving',True,True)
box(U0-.4,TY,V0-.6,U1+.4,TY+1.0,V0-.3,'board'); ledge_edges(U0-.4,V0-.6,U1+.4,V0-.3,TY+1.0,'ns')
box(U0,-.1,V1-.4,U1,3.75,V1,'board'); box(U0-.4,-.1,30,U0,3.75,V1,'board'); box(U1,-.1,20,U1+.4,3.75,V1,'board')
for i,x in enumerate(np.arange(U0+4,U1-2,11.0)):   # mushroom columns
    for z in(12.5,23.5):
        if 38<x<44 and z>20: continue
        n=8; r0=.42; 
        for k in range(n):
            a0,a1=2*math.pi*(k+.5)/n,2*math.pi*(k+1.5)/n; p=lambda a,r,y:A(x+r*math.sin(a),y,z+r*math.cos(a)); quad(p(a0,r0,0),p(a1,r0,0),p(a1,r0,2.7),p(a0,r0,2.7),'board',None,1.0,True); quad(p(a0,r0,2.7),p(a1,r0,2.7),p(a1,2.1,3.76),p(a0,2.1,3.76),'board',None,.9,True)
        if z<20 and i%2==0: ledge(x-1.6,z-.75,x+1.6,z+.75,0,.38,'smooth')
def bank(x0,x1,z_lo,z_hi,y0,h,m='smooth'):   # bank that rises towards z_hi
    a,b=(z_lo,z_hi); q=[A(x0,y0,a),A(x1,y0,a),A(x1,y0+h,b),A(x0,y0+h,b)]; quad(*(q if b<a else q[::-1]),m,None,1.0,True)
    for x,s in((x0,-1),(x1,1)): t=[A(x,y0,a),A(x,y0,b),A(x,y0+h,b)]; nn=np.cross(t[1]-t[0],t[2]-t[0])[0]; tri(*(t if nn*s>0 else [t[0],t[2],t[1]]),m,1.0,True)
def quarter(x0,x1,z0,dirz,y0,r,h,m='smooth',deck=1.6):
    """Quarter pipe across x. The transition starts at z0 and rises in dirz."""
    th=math.acos(1-h/r); N=14; P=[(z0+dirz*r*math.sin(th*i/N),y0+r-r*math.cos(th*i/N)) for i in range(N+1)]
    for (za,ya),(zb_,yb) in zip(P[:-1],P[1:]): q=[A(x0,ya,za),A(x1,ya,za),A(x1,yb,zb_),A(x0,yb,zb_)]; quad(*(q if dirz<0 else q[::-1]),m,None,1.0,True)
    ze=P[-1][0]; zd=ze+dirz*deck; za,zb_=sorted((ze,zd)); box(x0,y0,za,x1,y0+h,zb_,m)
    for x,s in((x0,-1),(x1,1)):
        for (a,ya),(b,yb) in zip(P[:-1],P[1:]): q=[A(x,y0,a),A(x,y0,b),A(x,yb,b),A(x,ya,a)]; nn=np.cross(q[1]-q[0],q[2]-q[0])[0]; quad(*(q if nn*s>0 else q[::-1]),m,None,1.0,True)
    rail((x0,y0+h+.012,ze-dirz*.012),(x1,y0+h+.012,ze-dirz*.012),.03,m='steel')
def quarter_x(z0,z1,x0,dirx,y0,r,h,m='smooth',deck=1.6):
    th=math.acos(1-h/r); N=14; P=[(x0+dirx*r*math.sin(th*i/N),y0+r-r*math.cos(th*i/N)) for i in range(N+1)]
    for (a,ya),(b,yb) in zip(P[:-1],P[1:]): q=[A(a,ya,z1),A(a,ya,z0),A(b,yb,z0),A(b,yb,z1)]; quad(*(q if dirx<0 else q[::-1]),m,None,1.0,True)
    xe=P[-1][0]; a,b=sorted((xe,xe+dirx*deck)); box(a,y0,z0,b,y0+h,z1,m)
    for z,s in((z0,-1),(z1,1)):
        for (a,ya),(b,yb) in zip(P[:-1],P[1:]): q=[A(a,y0,z),A(b,y0,z),A(b,yb,z),A(a,ya,z)]; nn=np.cross(q[1]-q[0],q[2]-q[0])[2]; quad(*(q if nn*s>0 else q[::-1]),m,None,1.0,True)
    rail((xe-dirx*.012,y0+h+.012,z0),(xe-dirx*.012,y0+h+.012,z1),.03,m='steel')
quarter_x(24,37,16.2,-1,0,2.1,1.65,deck=2.4)            # west wall
quarter_x(16,36,95.6,1,0,2.3,1.85,deck=3.2)             # east end
bank(24,48,36.6,39.6,0,1.5); bank(52,72,36.6,39.6,0,1.15)  # back wall banks
box(48,-.05,37.6,52,.9,39.6,'smooth'); ledge_edges(48,37.6,52,39.6,.9,'nwe')
prism([(26,0),(29.4,0),(29.4,.82)],62,65.5,'smooth','x') if False else None
def kicker(x0,x1,z0,z1,h,m='wood'): 
    pts=[(z0+(z1-z0)*t,h*t*t*.55+h*t*.45) for t in np.linspace(0,1,7)]; dirz=1 if z1>z0 else -1
    for (a,ya),(b,yb) in zip(pts[:-1],pts[1:]): q=[A(x0,ya,a),A(x1,ya,a),A(x1,yb,b),A(x0,yb,b)]; quad(*(q if dirz<0 else q[::-1]),m,None,1.0,True)
    q=[A(x0,0,z1),A(x1,0,z1),A(x1,h,z1),A(x0,h,z1)]; quad(*(q if dirz>0 else q[::-1]),m,None,.8,True)
    for x,s in((x0,-1),(x1,1)):
        for (a,ya),(b,yb) in zip(pts[:-1],pts[1:]): q=[A(x,0,a),A(x,0,b),A(x,yb,b),A(x,ya,a)]; nn=np.cross(q[1]-q[0],q[2]-q[0])[0]; quad(*(q if nn*s>0 else q[::-1]),m,None,.85,True)
def kicker_x(z0,z1,x0,x1,h,m='wood'):
    pts=[(x0+(x1-x0)*t,h*t*t*.55+h*t*.45) for t in np.linspace(0,1,7)]; d=1 if x1>x0 else -1
    for (a,ya),(b,yb) in zip(pts[:-1],pts[1:]): q=[A(a,ya,z1),A(a,ya,z0),A(b,yb,z0),A(b,yb,z1)]; quad(*(q if d<0 else q[::-1]),m,None,1.0,True)
    q=[A(x1,0,z1),A(x1,0,z0),A(x1,h,z0),A(x1,h,z1)]; quad(*(q if d>0 else q[::-1]),m,None,.8,True)
    for z,s in((z0,-1),(z1,1)):
        for (a,ya),(b,yb) in zip(pts[:-1],pts[1:]): q=[A(a,0,z),A(b,0,z),A(b,yb,z),A(a,ya,z)]; nn=np.cross(q[1]-q[0],q[2]-q[0])[2]; quad(*(q if nn*s>0 else q[::-1]),m,None,.85,True)
kicker_x(27,30,54.8,58,.9); box(60.2,0,26.6,66.5,.9,30.4,'smooth'); ledge_edges(60.2,26.6,66.5,30.4,.9,'ns'); kicker_x(27,30,69.7,66.5,.9)   # fun box gap
rail((30,.46,29),(38,.46,29),.03,post=lambda p:0); rail((74,.62,20),(82,.62,20),.03,post=lambda p:0)
ledge(26,19.4,36,20.4,0,.44,'smooth'); ledge(56,19,64,20.6,0,.30,'smooth')      # ledge and manual pad
# raised floor with a five stair, rail and hubba
box(76,-.02,27.5,90,.75,37,'smooth'); 
for k in range(4): box(76-.3*(4-k)+0,-.02,30.5,76-.3*(3-k),.75-.15*(4-k),35.5,'smooth','steps')
prism([(74.6,-.02),(76,-.02),(76,1.15),(74.6,.42)],30.0,30.5,'smooth','z'); [rails.append({'a':[76,1.15,z],'b':[74.6,.42,z],'kind':'ledge','rad':0.0,'out':[0,0,o]}) for z,o in((30.0,-1),(30.5,1))]
rail((76.4,1.42,33),(74.2,.62,33),.026,post=lambda p:.75 if p[0]>76 else 0); quad(A(74,.0,37),A(74,0,35.5),A(76,.75,35.5),A(76,.75,37),'smooth',None,1.0,True) if False else None
q=[A(73.6,0,30.0),A(73.6,0,27.5),A(76,.75,27.5),A(76,.75,30.0)]; quad(*q[::-1],'smooth',None,1.0,True); q=[A(92.4,0,27.5),A(92.4,0,37),A(90,.75,37),A(90,.75,27.5)]; quad(*q[::-1],'smooth',None,1.0,True); ledge_edges(76,27.5,90,37,.75,'n')
for x in np.arange(U0+9,U1,11): lights.append([x,3.55,18,2]); box(x-.75,3.68,17.93,x+.75,3.76,18.07,'lamp_w',None,False,True); lights.append([x,3.55,31,2]); box(x-.75,3.68,30.93,x+.75,3.76,31.07,'lamp_w',None,False,True)
def graf(o,u,w,h,i,y=0.0): 
    u=A(*u); o=A(*o); c,rw=i%4,i//4; quad(o,o+u*w,o+u*w+UP*h,o+UP*h,'graffiti',[(c/4,1-(rw+1)/4),((c+1)/4,1-(rw+1)/4),((c+1)/4,1-rw/4),(c/4,1-rw/4)],1.0)
g=0
for x in np.arange(11,99,5.6): z=39.585; yb=1.55 if 24<=x+2<48 or 52<=x+2<72 else (.95 if 47<x+2<53 else .05); graf((x+5.4,yb+.0,z),(-1,0,0),5.3,min(2.1,3.7-yb-.05),g%16); g+=1
for z in(30.4,): graf((U0+.012,1.7,z+6.5),(0,0,-1),6.4,1.9,(g+3)%16)
for z in(20.5,28): graf((U1-.012,1.95,z),(0,0,1),6.6,1.75,(g+6)%16); g+=1
for i,x in enumerate(np.arange(U0+4,U1-2,11.0)): graf((x-.4,.3,12.5-.425),(-1,0,0),-.8,1.1,(i*5)%16) if False else None
for i in range(4):   # tunnel art under the bridge
    graf((bx-8.6+16.4*0+.0+.812-.0,.2,-1.6+0),(0,0,1),4.5,2.6,(i*3+1)%16) if i==0 else None
for i in range(3): graf((bx+7.79-.0,.1,-15.6-4.3*0+.0),(0,0,-1),4.3,2.7,(i*5+2)%16) if i==0 else None
for i in range(3): graf((bx-8.4+i*5.6,.1,2.985+0*i)[:3],(1,0,0),5.5,3.0,(i*4+3)%16) if False else graf((bx-8.4+i*5.6+5.5,.1,2.985),(-1,0,0),5.5,3.0,(i*4+3)%16)
for i,x in enumerate(np.arange(-230,-211,6.3)): graf((x+6.1,.1,39.485),(-1,0,0),6.0,3.2,(i*7+5)%16)
spots['skatepark']=[44,.03,12,math.pi]
# the riverside floor: a small market along the wall, and a street plaza to ride
for i,x in enumerate(range(-108,-50,8)): inst_add('stall',x,0,35.5,math.pi)
for i in range(7): inst_add('cafe_set',-104+i*7.6,0,31.2+(i%2)*.7,R.random()*6)
for x in(-112,-84,-54,-12): inst_add('lamp_modern',x,0,29.0)
for x in(-126,-98,-70,-46,-18,4): inst_add('lamp_modern',x,0,13.4)
for x0 in(-101,-91): ledge(x0,18.6,x0+6,19.2,0,.42,'concrete')
box(-76,-.02,16.8,-69,.24,19.6,'concrete'); ledge_edges(-76,16.8,-69,19.6,.24)
rail((-60,.44,17.6),(-50,.44,17.6),.03,post=lambda p:0)
kicker_x(16.4,19.0,-44,-41.4,.7); box(-41.4,-.02,16.4,-37,.7,19.0,'smooth'); ledge_edges(-41.4,16.4,-37,19.0,.7,'ns'); kicker_x(16.4,19.0,-34.4,-37,.7)
bank(-14,-1,30,33.4,0,1.3); box(-14,-.02,33.4,-1,1.3,34.6,'smooth'); ledge_edges(-14,33.4,-1,34.6,1.3,'n')
for i,x in enumerate((-119,-62,-22)):
    for zz in(24,): ledge(x-1.6,zz-1.6,x+1.6,zz+1.6,0,.45,'concrete','soil'); inst_add('tree',x,0,zz,R.random()*6,.95)
# terrace on top, reached from the street
box(U0-.4,S-.2,V1,U1+.4,TY,V1+.0,'board') if False else None
stairs(24,60,40+.30*9,TY,S,dirz=1,run=.3) if False else None
n=10
for k in range(n): zz=40+.3*k; box(20,S-.02,zz,58,TY-.15*(k+1)+.15*0,zz+.3,'concrete','steps') if k<n-1 else None
for x in(29,38,47): rail((x,TY+.72,39.7),(x,S+.72,42.7),post=lambda p:max(S,TY-(p[2]-39.9)*.5))
for x in(19.4,58): prism([(40,S-.02),(43,S-.02),(43,S+.45),(40,TY+.45)],x,x+.6,'concrete','x'); [rails.append({'a':[xx,TY+.45,40],'b':[xx,S+.45,43],'kind':'ledge','rad':0.0,'out':[o,0,0]}) for xx,o in((x,-1),(x+.6,1))]
quad(A(62,S,52),A(72,S,52),A(72,TY,40),A(62,TY,40),'concrete',None,1.0,True)
for x in(61.6,72): prism([(40,S-.02),(52,S-.02),(52,S+.4),(40,TY+.4)],x,x+.4,'concrete','x'); [rails.append({'a':[xx,TY+.4,40],'b':[xx,S+.4,52],'kind':'ledge','rad':0.0,'out':[o,0,0]}) for xx,o in((x,-1),(x+.4,1))]
for a,b in((10,19.4),(58.6,61.6),(72.4,102)): box(a,S-.1,39.7,b,TY+1.0,40.1,'board'); ledge_edges(a,39.7,b,40.1,TY+1.0,'ns')
# hall above the terrace: brutalist blocks with lift towers
def brut(x0,z0,x1,z1,y0,h):
    box(x0,y0,z0,x1,y0+h,z1,'board'); 
    for k in range(int((x1-x0)/2.4)): x=x0+1.2+k*2.4; box(x-.18,y0,z0-.35,x+.18,y0+h+.5,z0,'board',None,False); box(x-.18,y0,z1,x+.18,y0+h+.5,z1+.35,'board',None,False)
    box(x0-.5,y0+h,z0-.6,x1+.5,y0+h+1.0,z1+.6,'board',None,True,True)
brut(34,20,56,34,TY,8.5); brut(66,18,92,35,TY,6.0); box(56,TY,23,66,TY+11,31,'board'); 
for (x0,x1,z,s) in((36,54,19.6,-1),(68,90,17.6,-1)):
    for k in range(int((x1-x0)/3)): x=x0+k*3; quad(A(x+2.8,TY+.3,z-.01),A(x,TY+.3,z-.01),A(x,TY+3.2,z-.01),A(x+2.8,TY+3.2,z-.01),'shopglass',[(0,0),(2.8,0),(2.8,2.9),(0,2.9)],(R.random(),.9,R.random()))
quad(A(66,TY+7.6,17.35),A(56,TY+7.6,17.35),A(56,TY+9.4,17.35),A(66,TY+9.4,17.35),'signs',[(0,0),(.5,0),(.5,1/16),(0,1/16)],1.0) if False else None
for x in range(14,100,14): ledge(x,10.4,x+4,11.2,TY,.45,'concrete'); inst_add('planter',x+6,TY,11)
for x in range(16,102,16): inst_add('lamp_modern',x,TY,9.2)
# ---------------------------------------------------------------- Festival Square, between the street and the river wall
for x in(-58,-14,-6): ledge(x,46,x+3.2,54,S,.45,'concrete','soil'); inst_add('tree',x+1.6,S,48,R.random()*6,.9); inst_add('tree',x+1.6,S,52.5,R.random()*6,.8)
ledge(-52,55.6,-24,56.2,S,.42,'stone'); ledge(-4,42.2,6,42.8,S,.4,'stone') if False else None
for x in(-50,-42,-26,-20,14,70,86,98): inst_add('lamp_modern',x,S,58.2)
for i,x in enumerate((76,82,88,94)): inst_add('stall',x,S,48,math.pi if i%2 else 0)
for i in range(5): inst_add('cafe_set',74+i*3.4,S,55.2+(i%2)*.8,R.random()*6)
inst_add('kiosk',-10,S,43.5,0); inst_add('tube',-64,S,50,0)
spots['square']=[-20,S,56,0]
# ---------------------------------------------------------------- the big wheel
EC=A(-135,41,-31); ER=36.0
for s in(-1,1):   # A frame legs on the embankment
    tubeg(A(EC[0]+s*20,0,-8),A(EC[0]+s*1.2,41,-24),1.05,'white',14,True); box(EC[0]+s*20-2,-.1,-10,EC[0]+s*20+2,.6,-6,'concrete')
tubeg(A(EC[0],41,-22),A(EC[0],41,-37),1.5,'white',18); tubeg(A(EC[0],41,-24),A(EC[0]-8,0,14),.12,'steel',6); tubeg(A(EC[0],41,-24),A(EC[0]+8,0,14),.12,'steel',6)
box(EC[0]-16,-5,-36,EC[0]+16,.05,-20.6,'steel','wood'); box(EC[0]-17,-6,-37,EC[0]-15,2.2,-20.6,'white'); box(EC[0]+15,-6,-37,EC[0]+17,2.2,-20.6,'white')
# ---------------------------------------------------------------- far bank: Westminster
floor(-420,-420,300,-150.6,4.4,'paving',True,.8); box(-420,-7,-150.6,300,5.3,-150,'stone',tint=.9)
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'landmarks.py')).read())
# ---------------------------------------------------------------- street buildings
row((-191,78),(0,0,-1),64,S,['vic','vic','stucco','dark'],['shop','shop','cafe','pub','house'],(13,18),(8,12),13,1,'pub') if False else None
N_=(0,0,-1); S_=(0,0,1); E_=(1,0,0); W_=(-1,0,0)
# rows that face north start at their east end, rows that face south start at their west end
row((-127,78),N_,64,S,['vic','vic','stucco','dark'],['shop','shop','cafe','house'],(13,18),(8,12),13,1,'pub')
row((1,78),N_,34,S,['vic','stucco'],['shop','cafe','shop'],(13,17),(8,11),13,2,'tube')
row((58,78),N_,39,S,['vic','vic','stucco'],['shop','cafe','shop','house'],(12,17),(7,11),13,3,'pub')
row((191,78),N_,127,S,['vic','dark','stucco','vic','stone'],['shop','shop','office','cafe','house','pub'],(12,19),(8,13),13,4,'cafe')
row((-191,158),S_,64,S,['vic','stucco'],['shop','pub','cafe','shop'],(13,17),(7,11),13,5)
row((-33,158),S_,34,S,['vic','dark'],['shop','cafe'],(13,17),(7,11),13,6,'pub')
row((19,158),S_,109,S,['vic','stucco','vic','dark'],['shop','shop','cafe','pub'],(12,17),(7,11),13,7)
row((134,158),S_,57,S,['vic','stucco'],['shop','pub','cafe'],(12,17),(7,11),13,8)
row((205,178),N_,410,S,['vic','vic','stucco','dark','stone','vic'],['shop','shop','cafe','pub','house','shop','office'],(13,20),(8,13),13,9)
row((-191+0,91),(-1,0,0),54,S,['vic','stucco'],['house','house','shop'],(12,15),(8,11),13,10)
row((-127,145),(1,0,0),54,S,['stucco','vic'],['cafe','shop','pub'],(13,16),(8,11),13,11,'cafe')
row((-33,91),(-1,0,0),54,S,['stucco','stone'],['cafe','shop','office'],(14,17),(8,12),13,12,'pub')
row((1,145),(1,0,0),54,S,['vic','vic'],['house','house','shop'],(12,15),(7,10),13,13)
row((19,91),(-1,0,0),54,S,['vic','vic','dark'],['shop','house'],(12,15),(7,10),13,14)
row((191,145),(1,0,0),54,S,['stucco','vic'],['house','house','house'],(12,15),(7,10),13,15)
row((-209,178),(1,0,0),118,S,['stone','vic','dark'],['office','shop','cafe'],(15,20),(10,15),13,16)
row((209,58),(-1,0,0),124,S,['vic','stucco','dark'],['house','shop','house','pub'],(12,17),(8,12),13,17)
# north side of the riverside street: a stone hall and two glass offices
facade((-166,58),S_,94,S,19,'stone',901,'office',14,False); facade((-72,43.8),N_,94,0,24,'stone',902,'office',2,False)
facade((-71.7,58),E_,14.2,S,19,'stone',907,'office',.5,False); facade((-166.3,43.8),W_,14.2,S,19,'stone',908,'office',.5,False)
facade((114,58),S_,42,S,34,'glass',903,'office',15); facade((160,58),S_,44,S,26,'glass',904,'office',15); facade((156,43),N_,42,0,37,'glass',905,'office',1.5); facade((204,43),N_,44,0,29,'glass',906,'office',1.5)
# ---------------------------------------------------------------- the square: fountains, column, steps and gallery
floor(-127,78,-33,158,S,'paving',True,.95)
def basin(cx,cz,r,y,h,n=20):
    P=[(cx+r*math.sin(2*math.pi*i/n),cz+r*math.cos(2*math.pi*i/n)) for i in range(n)]; I=[(cx+(r-.55)*math.sin(2*math.pi*i/n),cz+(r-.55)*math.cos(2*math.pi*i/n)) for i in range(n)]
    for i in range(n):
        a,b,c,d=P[i],P[(i+1)%n],I[(i+1)%n],I[i]; quad(A(a[0],y,a[1]),A(b[0],y,b[1]),A(b[0],y+h,b[1]),A(a[0],y+h,a[1]),'stone',None,1.0,True); quad(A(a[0],y+h,a[1]),A(b[0],y+h,b[1]),A(c[0],y+h,c[1]),A(d[0],y+h,d[1]),'stone',None,1.0,True); quad(A(c[0],y,c[1]),A(d[0],y,d[1]),A(d[0],y+h,d[1]),A(c[0],y+h,c[1]),'stone',None,.8,True)
        o=norm2(A((a[0]+b[0])/2-cx,0,(a[1]+b[1])/2-cz)); rails.append({'a':[a[0],y+h,a[1]],'b':[b[0],y+h,b[1]],'kind':'ledge','rad':0.0,'out':o.tolist(),'chain':1})
        tri(A(cx,y+h-.14,cz),A(d[0],y+h-.14,d[1]),A(c[0],y+h-.14,c[1]),'pool')
def norm2(v): return v/np.linalg.norm(v)
for x in(-102,-58):
    basin(x,102,6.5,S,.52); 
    for r0,y0,y1 in((.55,S,S+1.5),(1.5,S+1.5,S+1.7),(.3,S+1.7,S+2.5),(.8,S+2.5,S+2.62)): 
        for k in range(12): a0,a1=2*math.pi*k/12,2*math.pi*(k+1)/12; p=lambda a,y:A(x+r0*math.sin(a),y,102+r0*math.cos(a)); quad(p(a0,y0),p(a1,y0),p(a1,y1),p(a0,y1),'stone',None,1.0,r0<1); tri(A(x,y1,102),p(a0,y1),p(a1,y1),'stone')
    spots.setdefault('fountains',[]).append([x,S+2.62,102])
for k,(w,h) in enumerate(((6.5,.38),(5.6,.38),(4.7,.38))): box(-80-w,S+k*.38,102-w,-80+w,S+(k+1)*.38,102+w,'stone'); ledge_edges(-80-w,102-w,-80+w,102+w,S+(k+1)*.38)
box(-82.2,S+1.14,99.8,-77.8,S+6.2,104.2,'stone'); box(-82.7,S+6.2,99.3,-77.3,S+6.7,104.7,'stone',None,True,True)
for k in range(20):
    a0,a1=2*math.pi*k/20,2*math.pi*(k+1)/20
    for (y0,y1,r0,r1) in((S+6.7,S+7.3,1.9,1.55),(S+7.3,S+27,1.45,1.25),(S+27,S+28.2,1.3,2.0),(S+28.2,S+28.8,2.1,2.1)): p=lambda a,r,y:A(-80+r*math.sin(a),y,102+r*math.cos(a)); quad(p(a0,r0,y0),p(a1,r0,y0),p(a1,r1,y1),p(a0,r1,y1),'stone')
inst_add('statue',-80,S+28.8,102,math.pi,1.6)
for sx in(-1,1): 
    for sz in(-1,1): ledge(-80+sx*9.6-1.1,102+sz*9.6-2.2,-80+sx*9.6+1.1,102+sz*9.6+2.2,S,1.0,'stone')
# twelve steps up to the gallery terrace
for k in range(12): 
    zz=126+.32*k; box(-112,S-.02,zz,-48,S+.15*(k+1),zz+.33,'stone','steps'); box(-111.9,S+.15*(k+1)-.02,zz,-48.1,S+.15*(k+1)+.003,zz+.045,'nosing',None,False)
GY=S+1.8; floor(-127,126+3.84,-33,145,GY,'paving'); 
for x in(-112.8,-48): box(x,S,126,x+.8,GY+.0,129.9,'stone')
for a,b in((-127,-112),(-48,-33)): box(a,S,129.4,b,GY+.45,129.9,'stone'); ledge_edges(a,129.4,b,129.9,GY+.45,'ns')
for x in(-112.8,-48): prism([(126,S-.02),(129.84,S-.02),(129.84,GY+.5),(126,S+.5)],x,x+.8,'stone','x'); [rails.append({'a':[xx,GY+.5,129.84],'b':[xx,S+.5,126],'kind':'ledge','rad':0.0,'out':[o,0,0]}) for xx,o in((x,-1),(x+.8,1))]
for x in(-98,-89,-71,-62): rail((x,GY+.74,130.2),(x,S+.74,125.7),post=lambda p:max(S,min(GY,S+(p[2]-126)*.4688)))
# gallery front with a portico
box(-120,GY,142,-40,GY+11.5,158,'stone'); box(-120.6,GY+11.5,141.5,-39.4,GY+12.6,158,'stone',None,True,True)
for k in range(8):
    x=-91.5+k*3.29
    for j in range(14):
        a0,a1=2*math.pi*j/14,2*math.pi*(j+1)/14; p=lambda a,r,y:A(x+r*math.sin(a),y,137.6+r*math.cos(a)); quad(p(a0,.62,GY),p(a1,.62,GY),p(a1,.52,GY+9.3),p(a0,.52,GY+9.3),'stone',None,1.0,True)
    box(x-.75,GY+9.3,136.85,x+.75,GY+9.8,138.35,'stone',None,False,True); box(x-.72,GY,136.9,x+.72,GY+.35,138.3,'stone')
box(-93,GY+9.8,136.3,-67.0,GY+11.6,142,'stone',None,True,True); prism([(-93.6,GY+11.6),(-66.4,GY+11.6),(-80,GY+16)],135.9,142,'stone','z')
for k in range(5): x=-90+k*5; quad(A(x+2.6,GY,141.98),A(x,GY,141.98),A(x,GY+6.5,141.98),A(x+2.6,GY+6.5,141.98),'door',None,(.08,.05,.03))
for s in(-1,1):
    for k in range(3): x=-80+s*(17+k*7.5); quad(A(x+1.6,GY+2,141.98),A(x-1.6,GY+2,141.98),A(x-1.6,GY+8,141.98),A(x+1.6,GY+8,141.98),'window',[(0,0),(2,0),(2,3),(0,3)],(R.random(),R.random(),R.random())); box(x-1.9,GY+1.7,141.7,x+1.9,GY+2,142,'stone',None,False); box(x-1.9,GY+8,141.6,x+1.9,GY+8.4,142,'stone',None,False)
for x,z in((-118,86),(-118,118),(-42,86),(-42,118)): ledge(x-2,z-2,x+2,z+2,S,.46,'stone','soil'); inst_add('tree',x,S,z,R.random()*6,1.4)
for x in(-110,-92,-68,-50): inst_add('lamp_modern',x,S,90); inst_add('lamp_modern',x,S,118)
for i in range(6): inst_add('cafe_set',-124+0*i,S,97+i*3.2,R.random()*6); inst_add('cafe_set',-36.4,S,95+i*3.4,R.random()*6)
spots['trafalgar']=[-80,S,86,math.pi]
# ---------------------------------------------------------------- the yard in the east block: brick, loading docks, construction
floor(32,91,178,145,S,'asphalt',True,.8); floor(58,78,64,91,S,'cobble'); floor(128,145,134,158,S,'cobble')
floor(19,91,32,145,S,'asphalt',False) if False else None
def yardwall(x0,z0,x1,z1): box(x0,S-.1,z0,x1,S+.0001,z1,'asphalt') if False else None
for i in range(2): 
    x0=70+i*26; box(x0,S,134,x0+16,S+1.1,145,'concrete'); ledge_edges(x0,134,x0+16,145,S+1.1,'nwe'); box(x0,S+1.02,133.94,x0+16,S+1.12,134.02,'steel',None,False)
    for k in range(3): quad(A(x0+4.4+k*5,S+1.1,144.98),A(x0+1.2+k*5,S+1.1,144.98),A(x0+1.2+k*5,S+4.4,144.98),A(x0+4.4+k*5,S+4.4,144.98),'corr',None,(.25,.3,.35))
    q=[A(x0-5,S,137),A(x0-5,S,143),A(x0,S+1.1,143),A(x0,S+1.1,137)]; quad(*q,'concrete',None,1.0,True); [tri(*t,'concrete',1.0,True) for t in([A(x0-5,S,137),A(x0,S+1.1,137),A(x0,S,137)],[A(x0-5,S,143),A(x0,S,143),A(x0,S+1.1,143)])]
for i,(x,z,yw) in enumerate(((36,98,0),(36,103,0),(36.5,120,0),(118,141.5,1.57),(121,141.5,1.57))): inst_add('bigbin',x,S,z,yw)
for i in range(9): graf((40+i*6.8+6.4,S+.1,91.02-0),(1,0,0),-6.2,3.0,(i*3)%16) if False else (graf((40+i*6.8,S+.1,91.03),(1,0,0),6.2,3.0,(i*3+1)%16) if not 57<40+i*6.8+3<66 and not 51<40+i*6.8<58 else None)
for i in range(7): graf((32.03,S+.1,97+i*6.4+5.9),(0,0,-1),5.8,2.9,(i*5+2)%16)
def scaffold(x0,z0,nx,nz,lv,y=S,bay=2.4,dp=1.3):
    for i in range(nx+1):
        for j in range(nz+1): tubeg(A(x0+i*bay,y,z0+j*dp),A(x0+i*bay,y+lv*2.1+1,z0+j*dp),.025,'steel',6,True)
    for l in range(1,lv+1):
        h=y+l*2.1
        for j in range(nz+1): tubeg(A(x0-.2,h-.05,z0+j*dp),A(x0+nx*bay+.2,h-.05,z0+j*dp),.025,'steel',6); rail((x0,h+.95,z0+j*dp),(x0+nx*bay,h+.95,z0+j*dp),.025,m='steel') if l==lv else tubeg(A(x0,h+.95,z0+j*dp),A(x0+nx*bay,h+.95,z0+j*dp),.025,'steel',6)
        for i in range(nx+1): tubeg(A(x0+i*bay,h-.1,z0-.1),A(x0+i*bay,h-.1,z0+nz*dp+.1),.025,'steel',6)
        box(x0,h-.04,z0+.05,x0+nx*bay,h,z0+nz*dp-.05,'wood',None,True,True)
    for i in range(0,nx,2): tubeg(A(x0+i*bay,y,z0),A(x0+(i+1)*bay,y+2.1,z0),.022,'steel',6)
scaffold(150,96,8,1,3); kicker_run=[A(142.5,S,99.2),A(142.5,S,96),A(150,S+2.1,96),A(150,S+2.1,99.2)]; quad(A(142.5,S,97.3),A(142.5,S,96),A(150,S+2.1,96),A(150,S+2.1,97.3),'wood',None,1.0,True) if False else quad(*[A(142.5,S,96),A(142.5,S,97.3),A(150,S+2.1,97.3),A(150,S+2.1,96)],'wood',None,1.0,True)
for k in range(12): box(124+k*4,S,110,124+k*4+3.9,S+2.4,110.06,'ply',None,True) if not k in(4,5) else None
quarter_x(116,130,166,1,S,2.4,1.9,'wood',2.4); quarter_x(116,130,134,-1,S,2.4,1.9,'wood',2.4); kicker_x2=None
ledge(146,122,154,122.6,S,.45,'concrete'); box(147,S,125,153,S+.35,127.5,'wood'); ledge_edges(147,125,153,127.5,S+.35)
for i in range(6): inst_add('cone',140+i*1.7,S,111.4+(i%2)*.4,0)
for i in range(5): inst_add('barrier',126+i*2.3,S,113,0)
for i,(x,z,yw) in enumerate(((44,106,.2),(45.2,106.3,1.2),(44.5,107.5,.7),(100,130,.1),(101.3,130.4,.5),(100.6,131.6,1.9),(136,120,.3),(137.2,120.2,1.1))): inst_add('crate',x,S,z,yw)
for i,(x,z,yw) in enumerate(((46.4,104.8,.4),(47,107.4,2.0),(102.6,131.4,1.0),(72,131.6,.6),(73.1,131.4,1.8))): inst_add('box',x,S,z,yw)
for x,z,yw in((60,112,.5),(112,126,2.2)): inst_add('trolley',x,S,z,yw)
ledge(52,100,60,100.5,S,.38,'concrete'); ledge(52,108,58,110.5,S,.22,'wood'); rail((66,S+.42,104),(74,S+.42,104),.03,post=lambda p:S)
kicker_run2=[A(80,S,103),A(80,S,106),A(83,S+.75,106),A(83,S+.75,103)]; quad(*kicker_run2,'wood',None,1.0,True); box(83,S,103,83.1,S+.75,106,'wood')
spots['yard']=[110,S,115,-1.57]
for x,z in((45,118),(90,118),(130,104)): inst_add('lamp_modern',x,S,z)
# ---------------------------------------------------------------- street furniture
def every(a,b,st,fn):
    x=a
    while x<b: 
        if not any(c-11<x<c+11 for c in C): fn(x)
        x+=st
every(-190,190,24,lambda x:(inst_add('lamp_street',x,S,ZA-HW-.7,0),inst_add('lamp_street',x+12,S,ZA+HW+.7,math.pi)) if not -4<x<0 else None)
every(-190,190,24,lambda x:(inst_add('lamp_street',x,S,ZB-HW-.7,0),inst_add('lamp_street',x+12,S,ZB+HW+.7,math.pi)))
for x in C:
    for z in range(84,156,24): inst_add('lamp_street',x-HW-.7,S,z,math.pi/2); inst_add('lamp_street',x+HW+.7,S,z+12,-math.pi/2)
every(-186,190,7.5,lambda x:inst_add('bollard',x,S,ZA+HW+.55) if int(x)%3 else None); every(-186,190,9,lambda x:inst_add('bollard',x,S,ZB-HW-.55) if int(x)%2 else None)
for x in(-150,-22,60,150): inst_add('rack',x,S,ZA+HW+1.4,0); inst_add('rack',x+1.2,S,ZA+HW+1.4,0); inst_add('rack',x+2.4,S,ZA+HW+1.4,0); rails.append({'a':[x,S+.78,ZA+HW+1.05],'b':[x,S+.78,ZA+HW+1.75],'kind':'rail','rad':.025,'out':[0,0,0]}) if False else None
inst_add('busstop',-48,S,ZA-HW-1.9,0); inst_add('busstop',70,S,ZA-HW-1.9,0); inst_add('busstop',-60,S,ZB+HW+1.9,math.pi)
for x,z,yw in((-16,ZA+HW+1.3,math.pi),(-18.2,ZA+HW+1.3,math.pi),(-130.5,ZB-HW-1.4,0),(120,ZA-HW-1.4,0),(24,ZB+HW+1.4,math.pi)): inst_add('phonebox',x,S,z,yw)
for x,z in((-100,ZA+HW+1.0),(40,ZB-HW-1.0),(160,ZA+HW+1.0),(-20,ZB+HW+1.0)): inst_add('postbox',x,S,z)
for x in range(-180,190,33): inst_add('bin',x,S,ZA+HW+.95); inst_add('bin',x+9,S,ZB-HW-.95)
for i,x in enumerate((-152,-99,-8,48,84,140,170)): inst_add('trash',x,S,76.9,R.random()*6); inst_add('trash',x+.6,S,77.2,R.random()*6)
for i,x in enumerate((-160,-60,100,30)): inst_add('utility',x,S,77.4,math.pi)
for i,x in enumerate((-145,-120,30,64,118)): [inst_add('cafe_set',x+k*2.6,S,76.7,R.random()*6) for k in range(2)]
for i,x in enumerate((-172,-150,44,72,150)): [inst_add('cafe_set',x+k*2.6,S,159.4,R.random()*6) for k in range(2)]
spots['street']=[-60,S,60.5,-1.57]; spots['soho']=[60,S,160.5,-1.57]; spots['bridge']=[-193,6.52,-40,.5]
# world edges
for (x0,z0,x1,z1) in((WX-1,-21,WX,40),(EX,-21,EX+1,40),(-222,-216,-178,-215)): 
    for q in([A(x0,-2,z0),A(x1,-2,z1)],): a,b=A(x0,-2,z0),A(x1 if x1-x0>2 else x0,-2,z1 if z1-z0>2 else z0); h=UP*14; col.setdefault((key(a),'concrete'),[]).extend([np.array([a,b,b+h]),np.array([a,b+h,a+h]),np.array([a,b+h,b]),np.array([a,a+h,b+h])])
box(WX-13,0,-20,WX,17,40,'brick_y'); box(EX,0,-20,EX+13,15,40,'brick_d'); 
# ---------------------------------------------------------------- traffic lanes (left-hand traffic) and pavement graph
LANES=[]; 
def lane(pts,sig=-1,phase=0,conn=False): LANES.append({'pts':[[round(float(v),2) for v in p] for p in pts],'next':[],'sig':sig,'phase':phase,'conn':conn}); return len(LANES)-1
IN={};OUT={}
def sidx(i,j): return i*2+j
o=2.5; g_=9.6
for j,z in enumerate((ZA,ZB)):
    for i in(0,1):
        a,b=C[i],C[i+1]; l=lane([[a+g_,RD,z-o],[b-g_,RD,z-o]],sidx(i+1,j),0); OUT[(i,j,'e')]=l; IN[(i+1,j,'w')]=l
        l=lane([[b-g_,RD,z+o],[a+g_,RD,z+o]],sidx(i,j),0); OUT[(i+1,j,'w')]=l; IN[(i,j,'e')]=l
for i,x in enumerate(C):
    l=lane([[x+o,RD,ZA+g_],[x+o,RD,ZB-g_]],sidx(i,1),1); OUT[(i,0,'s')]=l; IN[(i,1,'n')]=l
    l=lane([[x-o,RD,ZB-g_],[x-o,RD,ZA+g_]],sidx(i,0),1); OUT[(i,1,'n')]=l; IN[(i,0,'s')]=l
zs=[58,40,20,0,-20,-60,-110,-150,-175,-205]; l1=lane([[bx-o,road_y(z)-.12,z] for z in zs]+[[bx+6,4.4,-222],[bx+30,4.4,-226],[bx+40,4.4,-236],[bx+30,4.4,-246],[bx+10,4.4,-240],[bx+o,4.4,-215]]+[[bx+o,road_y(z)-.12,z] for z in zs[::-1]],sidx(0,0),1); OUT[(0,0,'n')]=l1; IN[(0,0,'n')]=l1
D={'e':(1,0),'w':(-1,0),'s':(0,1),'n':(0,-1)}; OPP={'e':'w','w':'e','n':'s','s':'n'}
for (i,j,a),li in list(IN.items()):
    for b in ARMS[(i,j)]:
        if b==a: continue
        lo=OUT[(i,j,b)]; p0,p1=np.array(LANES[li]['pts'][-1]),np.array(LANES[lo]['pts'][0]); d0=A(-D[a][0],0,-D[a][1]); d1=A(D[b][0],0,D[b][1]); 
        k=.5*np.linalg.norm(p1-p0)*(1.0 if b==OPP[a] else .82); pts=[(1-t)**3*p0+3*(1-t)**2*t*(p0+d0*k)+3*(1-t)*t*t*(p1-d1*k)+t**3*p1 for t in np.linspace(0,1,9)]
        c=lane(pts,-1,0,True); LANES[li]['next'].append(c); LANES[c]['next'].append(lo)
WN=[];WE=[]
def wn(x,z,y=None): WN.append([x,S if y is None else y,z]); return len(WN)-1
def we(a,b,w=1.6,sig=-1,ph=0): WE.append([a,b,w,sig,ph])
def chain(pts,w=1.6,y=None): ids=[wn(*p,y) if len(p)==2 else wn(p[0],p[1],p[2]) for p in pts]; [we(a,b,w) for a,b in zip(ids[:-1],ids[1:])]; return ids
corner={}
for i,x in enumerate(C):
    for j,z in enumerate((ZA,ZB)):
        for sx in(-1,1):
            for sz in(-1,1): corner[(i,j,sx,sz)]=wn(x+sx*7.3,z+sz*7.3)
        for sz in(-1,1): 
            if ('n' if sz<0 else 's') in ARMS[(i,j)]: we(corner[(i,j,-1,sz)],corner[(i,j,1,sz)],1.0,sidx(i,j),0)
            else: we(corner[(i,j,-1,sz)],corner[(i,j,1,sz)],1.0)
        for sx in(-1,1):
            if ('w' if sx<0 else 'e') in ARMS[(i,j)]: we(corner[(i,j,sx,-1)],corner[(i,j,sx,1)],1.0,sidx(i,j),1)
            else: we(corner[(i,j,sx,-1)],corner[(i,j,sx,1)],1.0)
def link(a,b,xs,z,w):
    ids=[a]+[wn(x,z) for x in xs]+[b]; [we(p,q,w) for p,q in zip(ids[:-1],ids[1:])]; return ids[1:-1]
nA0=link(corner[(0,0,1,-1)],corner[(1,0,-1,-1)],[-160,-120,-76,-53.4,-19,-8.4],60.6,1.5); nA1=link(corner[(1,0,1,-1)],corner[(2,0,-1,-1)],[40,67,90,120,160],60.6,1.5)
sA0=link(corner[(0,0,1,1)],corner[(1,0,-1,1)],[-160,-124,-76,-36,-14],75.4,1.5); sA1=link(corner[(1,0,1,1)],corner[(2,0,-1,1)],[40,61,90,130,165],75.4,1.5)
nB0=link(corner[(0,1,1,-1)],corner[(1,1,-1,-1)],[-160,-130,-80,-30],160.6,1.5); nB1=link(corner[(1,1,1,-1)],corner[(2,1,-1,-1)],[50,90,131,165],160.6,1.5)
sB0=link(corner[(0,1,1,1)],corner[(1,1,-1,1)],[-150,-100,-50],175.5,1.5); sB1=link(corner[(1,1,1,1)],corner[(2,1,-1,1)],[60,110,160],175.5,1.5)
for i in range(3):
    for sx in(-1,1): we(corner[(i,0,sx,1)],corner[(i,1,sx,-1)],1.2)
we(nA0[2],sA0[2],1.4,-2,0)   # zebra
sq=chain([(-76,82),(-92,88),(-92,112),(-80,122),(-66,112),(-66,88)],3.0); we(sq[-1],sq[0],3.0); we(sA0[2],sq[0],2.0); s2=chain([(-118,97),(-110,112),(-118,122)],1.5); we(s2[1],sq[2],2.0); s3=chain([(-40,92),(-46,108),(-40,122)],1.5); we(s3[1],sq[4],2.0)
top1=wn(-80,GY and 131.5,GY); we(sq[3],top1,3.0); top2=wn(-104,134,GY); top3=wn(-56,134,GY); we(top1,top2,2.0); we(top1,top3,2.0)
fs_=chain([(-53.4,51),(-50,48),(-20,45)],1.2); we(nA0[3],fs_[0],.7); we(nA0[4],fs_[2],2.0); we(nA0[5],wn(-8.4,50),1.2)
st0=wn(-28.5,40.5); st1=wn(-28.5,31.5,0); we(fs_[2],st0,1.6); we(st0,st1,1.6)
pr=[wn(x,z,0) for x,z in((-222,-6),(-190,-7),(-168,-3),(-140,-2),(-110,-6),(-80,-5),(-50,-6),(-28,-5),(5,-6),(40,-4),(75,-6),(108,-5),(140,-6),(175,-5),(222,-7))]; [we(a,b,4.0) for a,b in zip(pr[:-1],pr[1:])]
p2=[wn(x,z,0) for x,z in((-160,8),(-120,8),(-85,9),(-50,14),(-28,20),(-4,14),(8,2))]; [we(a,b,3.0) for a,b in zip(p2[:-1],p2[1:])]; we(p2[0],pr[2],2); we(p2[-1],pr[8],2); we(p2[4],st1,2.0); we(p2[4],pr[7],2.5)
r0,r1=wn(-183,41),wn(-183,7,0); we(r0,r1,2.0); we(r1,pr[1],2.0); we(corner[(0,0,1,-1)],r0,1.5)
br=[wn(bx+7.2,z,road_y(z)) for z in(40,0,-60,-120,-172)]; we(corner[(0,0,1,-1)],br[0],1.0); [we(a,b,1.0) for a,b in zip(br[:-1],br[1:])]
bl_=[wn(bx-7.2,z,road_y(z)) for z in(40,0,-60,-120,-172)]; we(corner[(0,0,-1,-1)],bl_[0],1.0); [we(a,b,1.0) for a,b in zip(bl_[:-1],bl_[1:])]; we(br[-1],bl_[-1],1.0) if False else None
te=chain([(20,12.8),(60,13),(98,12.8)],1.0,TY); tz=wn(66,38,TY); 
mk=chain([(74,45),(97,45)],1.5); we(nA1[1],mk[0],1.5); we(nA1[2],mk[1],1.5)
WALKS={'nodes':WN,'edges':WE}
