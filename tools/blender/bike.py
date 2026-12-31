"""Models a 20 inch street BMX with real dimensions in metres. Game space: Y up, -Z forward, origin on the ground between the axles.
blender -b -P bike.py -- <out.glb> <preview prefix>"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bl import *
out,prev=sys.argv[sys.argv.index('--')+1:][:2]; reset(); pi=math.pi
A=np.array; norm=lambda v:v/np.linalg.norm(v)
M={k:mat(k,*v) for k,v in dict(frame=((.02,.09,.10),.28,.35),fork=((.02,.02,.022),.3,.4),bar=((.02,.02,.022),.32,.4),chrome=((.75,.76,.78),.14,1),alloy=((.42,.43,.45),.32,1),black=((.018,.018,.02),.42,.3),rubber=((.022,.022,.023),.86,0),grip=((.02,.02,.022),.8,0),seat=((.02,.02,.022),.7,0),rim=((.018,.018,.02),.3,.6),spoke=((.55,.56,.58),.25,1),hub=((.05,.05,.055),.3,.8),chain=((.33,.32,.30),.34,1),steel=((.3,.3,.31),.38,1),sprocket=((.03,.03,.033),.3,.7),pedal=((.02,.02,.022),.55,0),crank=((.02,.02,.022),.3,.5),sticker=((.85,.83,.76),.5,0)).items()}
def spline(P,n=8):
    P=[A(p,float) for p in P]; Q=[P[0]*2-P[1]]+P+[P[-1]*2-P[-2]]; o=[]
    for i in range(1,len(Q)-2):
        for t in np.linspace(0,1,n,endpoint=False): a,b,c,d=Q[i-1:i+3]; o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return o+[P[-1]]
def tube(P,r,m,n=16,cap=True,sq=None):
    """Sweeps a circle. r may be a list. sq flattens the section."""
    P=[A(p,float) for p in P]; k=len(P); r=np.broadcast_to(np.array(r,float),(k,)); vs=[];fs=[]
    t0=norm(P[1]-P[0]); a=np.cross(t0,[0,1,0]); a=norm(a) if np.linalg.norm(a)>.05 else A([1.,0,0])
    for i in range(k):
        t=norm(P[min(i+1,k-1)]-P[max(i-1,0)]); a=norm(a-t*(a@t)); b=np.cross(t,a)
        for j in range(n): q=2*pi*j/n; vs.append(P[i]+(a*math.cos(q)*(sq or 1)+b*math.sin(q))*r[i])
    for i in range(k-1):
        for j in range(n): fs.append([i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j])
    if cap: fs+= [list(range(n))[::-1],[(k-1)*n+j for j in range(n)]]
    return mesh_obj('t',np.array(vs),fs,None,[M[m]])
def lathe(prof,c,axis,m,n=48,cap=False):
    """prof: (along, radius) pairs."""
    axis=norm(A(axis,float)); a=norm(np.cross(axis,[.3,1,.2])); b=np.cross(axis,a); vs=[];fs=[]; k=len(prof)
    for (x,r) in prof:
        for j in range(n): q=2*pi*j/n; vs.append(A(c)+axis*x+(a*math.cos(q)+b*math.sin(q))*r)
    for i in range(k-1):
        for j in range(n): fs.append([i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j])
    if cap: fs+=[list(range(n))[::-1],[(k-1)*n+j for j in range(n)]]
    return mesh_obj('l',np.array(vs),fs,None,[M[m]])
def cyl(c,axis,r,h,m,n=32,ch=.0015): return lathe([(-h/2,r-ch),(-h/2+ch,r),(h/2-ch,r),(h/2,r-ch)],c,axis,m,n,True)
def plate(poly,x,th,m,ch=.001):
    """Flat part in the YZ plane, extruded along X."""
    bm=bmesh.new(); vs=[bm.verts.new(g2b(A([x-th/2,p[0],p[1]]))) for p in poly]; f=bm.faces.new(vs); r=bmesh.ops.extrude_face_region(bm,geom=[f]); 
    for v in [g for g in r['geom'] if isinstance(g,bmesh.types.BMVert)]: v.co.x+=th
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free(); me.materials.append(M[m]); o=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(o)
    b=o.modifiers.new('b','BEVEL'); b.width=ch; b.segments=2; b.limit_method='ANGLE'; return apply_mods(o)
R=.254; FZ,RZ=-.50,.46; F=A([0,R,FZ]); Rr=A([0,R,RZ]); BB=A([0,.292,.105]); X=A([1.,0,0])
ha=math.radians(74.5); hdir=A([0,math.sin(ha),math.cos(ha)]); # head axis points up and back
HB=A([0,.505,-.372]); HT=HB+hdir*.117; ST=BB+A([0,math.sin(math.radians(71)),math.cos(math.radians(71))])*.225
fr=[]
fr+=[lathe([(-.002,.0172),(0,.0215),(.012,.0215),(.016,.0190),(.101,.0190),(.105,.0215),(.117,.0215),(.119,.0172)],HB,hdir,'frame',40,True)]
fr+=[tube([HB+hdir*.028+A([0,0,.012]),(HB*.93+BB*.07)+A([0,.004,0]),BB+A([0,.012,-.012])],[.0190,.0190,.0190],'frame',24)]
fr+=[tube([HT-hdir*.030+A([0,0,.012]),ST-A([0,.012,.004])],.0160,'frame',24)]
fr+=[tube([BB,ST+norm(ST-BB)*.035],.0145,'frame',24)]
fr+=[cyl(BB,X,.0215,.073,'frame',40),cyl(BB+X*.040,X,.019,.010,'alloy'),cyl(BB-X*.040,X,.019,.010,'alloy')]
for s in(-1,1):
    fr+=[tube(spline([BB+A([s*.022,-.004,.018]),BB+A([s*.034,-.008,.075]),Rr+A([s*.056,-.002,-.10]),Rr+A([s*.0585,0,-.022])]),[.0105]*24+[.0085],'frame',16)]
    fr+=[tube(spline([ST+A([s*.012,-.008,.010]),ST*.6+Rr*.4+A([s*.045,.0,0]),Rr+A([s*.0585,.026,-.012])]),.0078,'frame',14)]
    fr+=[plate([(R-.013,RZ-.03),(R+.012,RZ-.034),(R+.038,RZ-.022),(R+.036,RZ-.008),(R+.016,RZ+.012),(R+.015,RZ+.030),(R-.014,RZ+.030)],s*.0585,.0062,'frame')]
fr+=[plate([(HB[1]+.006,HB[2]+.02),(HB[1]-.022,HB[2]+.030),(HB[1]-.050,HB[2]+.085),(HB[1]-.005,HB[2]+.048)],0,.007,'frame')]
fr+=[tube([A([-.044,.40,.335]),A([.044,.40,.335])],.0062,'frame',12)]
# seat clamp, post, pivotal seat
sd=norm(ST-BB); fr+=[lathe([(-.012,.0165),(-.011,.0195),(.011,.0195),(.012,.0165)],ST+sd*.030,sd,'alloy',32,True),cyl(ST+sd*.030+A([0,0,.021]),X,.0045,.03,'steel')]
SP=ST+sd*.115; fr+=[tube([ST+sd*.01,SP],.0127,'black',24)]
def seat():
    vs=[];fs=[];nu,nv=30,20
    for i in range(nu+1):
        t=i/nu; z=-.135+.245*t; w=.017+.052*(1/(1+math.exp(-(t-.58)*11)))*(1-max(0,(t-.90)/.1)**2*.55); h=.026+.012*t; e=max(.03,math.sin(pi*min(1,t*7)/2)**.5*(1 if t<.96 else math.sqrt(max(.04,1-((t-.96)/.04)**2))))
        for j in range(nv): q=2*pi*j/nv; cs,sn=math.cos(q),math.sin(q); vs.append([w*e*np.sign(cs)*abs(cs)**.8,(h*.55*e*(np.sign(sn)*abs(sn)**.75))+.012*math.cos(t*4.2)-.006*(abs(cs)>.6)*(sn<0),z])
    for i in range(nu):
        for j in range(nv): fs.append([i*nv+j,i*nv+(j+1)%nv,(i+1)*nv+(j+1)%nv,(i+1)*nv+j])
    fs+=[list(range(nv))[::-1],[nu*nv+j for j in range(nv)]]
    vs=np.array(vs); a=math.radians(17); c,s=math.cos(a),math.sin(a); y=vs[:,1]*c-vs[:,2]*s; z=vs[:,1]*s+vs[:,2]*c; o=mesh_obj('seat',np.stack([vs[:,0],y,z],1)+SP+A([0,.030,.012]),fs,None,[M['seat']]); o.modifiers.new('s','SUBSURF').levels=1; return apply_mods(o)
fr+=[seat(),cyl(SP+A([0,.004,.002]),X,.0135,.024,'black')]
# U-brake on the seat stays, lever cable
br=A([0,.452,.300])
for s in(-1,1): fr+=[tube(spline([br+A([s*.036,-.03,.022]),br+A([s*.043,.0,.012]),br+A([s*.030,.030,.006]),br+A([s*.012,.040,.004])],5),[.0062]*15+[.0045],'black',10),cyl(br+A([s*.036,-.022,.032]),X,.0055,.022,'rubber'),cyl(br+A([s*.043,-.004,.014]),[0,0,1],.008,.018,'steel',20)]
fr+=[tube(spline([br+A([0,.040,.004]),ST+A([.018,.02,.02]),(ST+HT)/2+A([.018,.022,0]),HT+A([.022,.02,.02]),HT+A([.05,.13,-.02])],8),.0024,'black',8)]
fr+=[plate([(.40,-.255),(.418,-.262),(.352,-.150),(.336,-.146)],sx*.0192,.0006,'sticker',.0001) for sx in()]
frame=join(fr,'frame')
# ---- steering parts, modelled in place; the game turns them around the head axis
fk=[]; CR=HB-hdir*.012
fk+=[lathe([(0,.0145),(.150,.0145)],HB-hdir*.005,hdir,'fork',32,True),lathe([(-.006,.020),(0,.0225),(.004,.0215)],HB-hdir*.003,hdir,'alloy',40,True),lathe([(.119,.0215),(.124,.0225),(.130,.019)],HB,hdir,'alloy',40,True)]
ax=np.cross(hdir,X); 
for s in(-1,1):
    fk+=[tube(spline([CR+X*s*.012+hdir*.004,CR+X*s*.036-hdir*.004,CR+X*s*.053-hdir*.030,F*.5+CR*.5+X*s*.056+A([0,.0,-.004]),F+A([s*.056,.030,.004]),F+A([s*.056,.018,0])],7),[.0165]*20+list(np.linspace(.0165,.011,16)),'fork',18)]
    fk+=[plate([(R-.020,FZ-.012),(R-.020,FZ+.012),(R+.026,FZ+.015),(R+.034,FZ+.0),(R+.026,FZ-.012)],s*.056,.0062,'fork')]
fork=join(fk,'fork')
SC=HT+hdir*.030; fwdh=norm(np.cross(X,hdir)); fwdh=fwdh if fwdh[2]<0 else -fwdh
CL=SC+fwdh*.050+hdir*.004
bs=[]
def block(c,hx,hy,hz,m,bev=.004):
    vs=[c+X*x*hx+hdir*y*hy+fwdh*z*hz for x in(-1,1) for y in(-1,1) for z in(-1,1)]; o=mesh_obj('b',np.array(vs),[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]],None,[M[m]],smooth=True); b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=3; return apply_mods(o)
bs+=[lathe([(-.022,.0195),(-.020,.0215),(.020,.0215),(.022,.0195)],SC,hdir,'alloy',36,True),block(SC+fwdh*.026,.024,.019,.022,'alloy'),block(CL+fwdh*.0145,.025,.019,.0085,'alloy',.003)]
bs+=[cyl(CL+X*sx*.018+hdir*sy*.013+fwdh*.024,fwdh,.0035,.005,'steel',12,.0005) for sx in(-1,1) for sy in(-1,1)]+[cyl(SC+hdir*.024,hdir,.0125,.006,'steel',24)]
bend=norm(hdir+fwdh*-.02); RISE=.222; W=.365
def P(x,y,b): return CL+X*x+bend*y+fwdh*b
for s in(-1,1):
    lo=P(s*.055,0,0); e=P(s*.118,RISE*.985,-.004)
    bs+=[tube([P(0,0,0),lo],.0112,'bar',18),tube(spline([lo,P(s*.075,.012,0),P(s*.083,.040,0),P(s*.140,RISE-.032,-.002),P(s*.150,RISE-.008,-.004),P(s*.172,RISE,-.007),P(s*.235,RISE+.003,-.022),P(s*W,RISE+.010,-.066)],8),.0111,'bar',20)]
    a,b=P(s*(W-.142),RISE+.0035,-.024),P(s*W,RISE+.010,-.066); d=b-a; L=np.linalg.norm(d); d/=L
    prof=[(0,.0135),(.001,.0205),(.0055,.0205),(.006,.0148)]
    x=.008
    while x<L-.012: prof+=[(x,.0146),(x+.0012,.0164),(x+.0034,.0164),(x+.0046,.0146)]; x+=.0056
    prof+=[(L-.006,.0150),(L+.004,.0160),(L+.008,.0145),(L+.009,.004)]
    bs+=[lathe(prof,a,d,'grip',28)]
bs+=[tube([P(-.116,RISE*.70,-.001),P(.116,RISE*.70,-.001)],.0082,'bar',16)]
g=P(.205,RISE+.0025,-.017); bs+=[cyl(g,X,.0155,.018,'black'),tube(spline([g+fwdh*.016,g+fwdh*.034+X*.012-hdir*.008,g+fwdh*.040+X*.055-hdir*.014,g+fwdh*.030+X*.105-hdir*.012]),[.006]*10+[.005]*10+[.004]*5,'black',12,sq=.7)]
bs+=[tube(spline([g+fwdh*.018-X*.01,P(.12,RISE-.03,.055),P(.045,.09,.075),HT+A([.05,.13,-.02])],8),.0024,'black',8)]
bars=join(bs,'bars')
# ---- wheels, built around the origin
def wheel(nm,rear):
    o=[]; tr=.0255; rc=R-tr
    prof=[]; nn=30
    for i in range(nn+1):
        q=math.radians(-128+256*i/nn); x,y=math.sin(q)*tr*1.02,math.cos(q)*tr; prof.append((x,rc+y))
    o+=[lathe(prof,A([0,0,0]),X,'rubber',88)]
    # tread blocks: raised ribs across the crown
    bm=bmesh.new()
    for i in range(84):
        a0=2*pi*i/84
        for lane,(q0,q1) in enumerate(((-52,-31),(-27,-9),(-6,6),(9,27),(31,52))):
            sh=(.5 if lane%2 else 0)*2*pi/84; ww=.62*2*pi/84; vs=[]
            for lift in(-.0004,.0016):
                for q in(q0,q1):
                    for k in(0,1):
                        aa=a0+sh+k*ww+(.012*abs(q)/40); qq=math.radians(q); rr=rc+math.cos(qq)*(tr+lift); vs.append(bm.verts.new(g2b(A([math.sin(qq)*(tr+lift)*1.02,rr*math.cos(aa),rr*math.sin(aa)]))))
            for f in((4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)): bm.faces.new([vs[j] for j in f])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new('tr'); bm.to_mesh(me); bm.free(); me.materials.append(M['rubber']); t=bpy.data.objects.new('tr',me); bpy.context.scene.collection.objects.link(t); o+=[t]
    ri=.2035; o+=[lathe([(-.0170,ri+.0105),(-.0182,ri+.009),(-.0182,ri),(-.0145,ri-.006),(-.006,ri-.013),(.006,ri-.013),(.0145,ri-.006),(.0182,ri),(.0182,ri+.009),(.0170,ri+.0105)],A([0,0,0]),X,'rim',88)]
    fl=.030; hb=[(-.0465,.006),(-.0465,.013),(-.036,.016),(-.034,.0275),(-.030,.0275),(-.027,.017),(0,.0150),(.027,.017),(.030,.0275),(.034,.0275),(.036,.016),(.0465,.013),(.0465,.006)]
    o+=[lathe(hb,A([0,0,0]),X,'hub',40)]
    for i in range(36):
        s=1 if i%2 else -1; k=i//2; a1=2*pi*(i+.5)/36; lead=1 if k%2 else -1; a0=a1+lead*math.radians(62)
        p0=A([s*(fl+.0022*(1 if k%2 else -1)),.0235*math.cos(a0),.0235*math.sin(a0)]); p1=A([s*.004,(ri-.012)*math.cos(a1),(ri-.012)*math.sin(a1)])
        o+=[tube([p0,p1],.00105,'spoke',6,False),tube([p1-(p1-p0)*.055,p1],.0019,'alloy',6,False)]
    q=0.3; o+=[tube([A([0,(ri-.012)*math.cos(q),(ri-.012)*math.sin(q)]),A([0,(ri-.052)*math.cos(q),(ri-.052)*math.sin(q)])],.0028,'black',8)]
    if rear: o+=[lathe([(.036,.012),(.036,.0205),(.040,.0205),(.0405,.0185),(.044,.0185),(.044,.010)],A([0,0,0]),X,'steel',36)]+[cyl(A([.042,.0195*math.cos(2*pi*i/9),.0195*math.sin(2*pi*i/9)]),X,.0032,.003,'steel',8,.0004) for i in range(9)]
    return join(o,nm)
wf=wheel('wheel_f',False); wr=wheel('wheel_r',True)
# axles, nuts and pegs stay with the fork and the frame
def pegs(c,nm):
    o=[]
    for s in(-1,1): o+=[lathe([(.0625,.007),(.0625,.0175),(.0645,.0195),(.160,.0195),(.1625,.0180),(.1625,.0145),(.080,.0140),(.080,.004)],c,X*s,'chrome' ,36),cyl(c+X*s*.083,X,.0085,.010,'steel',6,.0008)]
    return join(o,nm)
pf=pegs(F,'pegs_f'); prr=pegs(Rr,'pegs_r')
# ---- crank set, around the bottom bracket axle at the origin
SR,NT=.0515,25; sx=.0475
def cranks():
    o=[cyl(A([0,0,0]),X,.0095,.112,'steel',24)]; pts=[]
    for i in range(NT):
        a0=2*pi*i/NT; st=2*pi/NT
        for da,r in((-.30,SR-.0032),(-.13,SR+.0030),(.0,SR+.0042),(.13,SR+.0030),(.30,SR-.0032)): pts.append((r*math.cos(a0+da*st),r*math.sin(a0+da*st)))
    o+=[plate(pts,sx,.0046,'sprocket',.0006)]
    # five cut-outs are modelled as raised spokes on a thinner web
    o+=[lathe([(sx-.0045,.012),(sx-.0045,.019),(sx+.0045,.019),(sx+.0045,.012)],A([0,0,0]),X,'alloy',36)]
    for i in range(5): q=2*pi*i/5; o+=[tube([A([sx+.003,.016*math.cos(q),.016*math.sin(q)]),A([sx+.003,.041*math.cos(q),.041*math.sin(q)])],[.006,.004],'sprocket',10)]
    for s,d in((1,1),(-1,-1)):   # right crank points forward (-Z), left crank points back
        x0=s*.056; e=A([s*.066,0,-d*.175]); o+=[tube([A([x0,0,0]),A([s*.0585,0,-d*.05]),e],[.0135,.0125,.0112],'crank',18,sq=.82),cyl(A([x0,0,0]),X,.0175,.026,'crank',32),cyl(e,X,.0135,.017,'crank',24),cyl(A([x0+s*.013,0,0]),X,.0065,.006,'steel',6)]
    return join(o,'cranks')
cr=cranks()
def pedal(nm,s):
    o=[cyl(A([s*.0105,0,0]),X,.0075,.022,'steel',16),tube([A([s*.02,0,0]),A([s*.108,0,0])],.0098,'pedal',16)]
    def bar(c,h): 
        c=A(c); vs=[c+A([x*h[0],y*h[1],z*h[2]]) for x in(-1,1) for y in(-1,1) for z in(-1,1)]; b=mesh_obj('b',np.array(vs),[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]],None,[M['pedal']]); m=b.modifiers.new('b','BEVEL'); m.width=.003; m.segments=2; return apply_mods(b)
    o+=[bar([s*.065,0,z],[.046,.0085,.0055]) for z in(-.046,.046)]+[bar([s*x,0,0],[.0045,.0085,.050]) for x in(.024,.065,.107)]
    o+=[cyl(A([s*x,y*.0105,z]),[0,1,0],.0021,.006,'steel',8,.0004) for x in(.030,.053,.077,.100) for z in(-.046,.046) for y in(-1,1)]
    return join(o,nm)
pr,pl=pedal('pedal_r',1),pedal('pedal_l',-1)
# ---- chain: links around both sprockets. The game slides it by one link pitch.
def chain():
    r1,r2=SR+.0012,.0195+.0012; c1,c2=A([BB[1],BB[2]]),A([Rr[1],Rr[2]]); D=c2-c1; L=np.linalg.norm(D); u=D/L; al=math.asin((r1-r2)/L); base=math.atan2(u[1],u[0]); pts=[]
    arc=lambda c,r,a0,a1,n:[c+r*A([math.cos(a),math.sin(a)]) for a in np.linspace(a0,a1,n)]
    A1=base+pi/2-al; A2=base-pi/2+al
    path=arc(c1,r1,A1,A1+(2*pi-(A1-A2)),60)+arc(c2,r2,A2,A1,40); path.append(path[0]); path=A(path)
    seg=np.linalg.norm(np.diff(path,axis=0),axis=1); cum=np.r_[0,np.cumsum(seg)]; T=cum[-1]; N=int(round(T/.0127/2)*2); vs=[];fs=[];mi=[]
    at=lambda s:A([np.interp(s%T,cum,path[:,0]),np.interp(s%T,cum,path[:,1])])
    bm=bmesh.new()
    for i in range(N):
        p,q=at(i*T/N),at((i+1)*T/N); d=norm(q-p); n=A([-d[1],d[0]]); w=.0037 if i%2 else .0025
        ring=[]
        for k in range(12):
            a=2*pi*k/12; cc=q if math.cos(a)>0 else p; rr=.0041; pinch=.72 if abs(math.cos(a))<.3 else 1; ring.append(cc*(1 if abs(math.cos(a))>.3 else .5)+(0 if abs(math.cos(a))>.3 else 1)*(p+q)/4+d*math.cos(a)*rr+n*math.sin(a)*rr*pinch)
        for sg in(-1,1):
            f=[bm.verts.new(g2b(A([sx+sg*w,y[0],y[1]]))) for y in ring]; b=[bm.verts.new(g2b(A([sx+sg*(w+.0009),y[0],y[1]]))) for y in ring]
            bm.faces.new(f);bm.faces.new(b)
            for k in range(12): bm.faces.new([f[k],f[(k+1)%12],b[(k+1)%12],b[k]])
        ro=[[bm.verts.new(g2b(A([sx+sg*.0026,p[0]+.0036*math.cos(2*pi*k/8),p[1]+.0036*math.sin(2*pi*k/8)]))) for k in range(8)] for sg in(-1,1)]
        for k in range(8): bm.faces.new([ro[0][k],ro[0][(k+1)%8],ro[1][(k+1)%8],ro[1][k]])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new('chain'); bm.to_mesh(me); bm.free(); me.materials.append(M['chain']); o=bpy.data.objects.new('chain',me); bpy.context.scene.collection.objects.link(o); return o
ch=chain()
parts=[frame,fork,bars,wf,wr,pf,prr,cr,pr,pl,ch]
for o in parts:
    for p in o.data.polygons: p.use_smooth=True
    m=o.modifiers.new('es','EDGE_SPLIT'); m.split_angle=math.radians(38); apply_mods(o)
print('TRIS',{o.name:sum(len(p.vertices)-2 for p in o.data.polygons) for o in parts})
import json; json.dump({'bb':BB.tolist(),'head':HB.tolist(),'hdir':hdir.tolist(),'front':F.tolist(),'rear':Rr.tolist(),'crank':.175,'pedal_x':.066+.055,'grip':P(W-.066,RISE+.007,-.046).tolist(),'grip_dir':norm(P(W,RISE+.010,-.066)-P(W-.142,RISE+.0035,-.024)).tolist(),'seat':(SP+A([0,.05,.03])).tolist()},open(out.replace('.glb','.json'),'w'),indent=1)
export(out,parts); 
wf.location=g2b(F);wr.location=g2b(Rr);cr.location=g2b(BB);pr.location=g2b(BB+A([.066,0,-.175]));pl.location=g2b(BB+A([-.066,0,.175])); save('assets/blend/bmx.blend')
H='assets/hdri/kloofendal_48d_partly_cloudy_puresky.hdr'
preview(prev+'1.png',(1.75,.15,.62),(0,0,.40),(1200,800),lens=45,hdr=H,sun=1.5); preview(prev+'2.png',(.95,1.25,1.0),(0,.1,.45),(900,800),lens=50,hdr=H,sun=1.5); preview(prev+'3.png',(.62,-.35,.42),(.03,-.22,.30),(900,800),lens=50,hdr=H,sun=1.5)
