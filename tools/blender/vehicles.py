"""Vehicles for the traffic. blender -b -P vehicles.py -- assets/vehicles.glb [preview dir]
Each vehicle is one mesh with one material. The second UV channel tells the shader what a face is:
 u2.x = class: 0 paint, 1 glass, 2 black trim, 3 chrome, 4 head light, 5 tail light, 6 indicator, 7 tyre, 8 rim, 9 atlas picture, 10 fixed colour, 11 lit interior, 12 blue beacon
Wheels: the vertex colour holds the wheel centre (x, y, z) so the shader can turn them."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from geo import *
av=sys.argv[sys.argv.index('--')+1:]; reset()
PAINT,GLASS,TRIM,CHROME,HEAD,TAIL,IND,TYRE,RIM,PIC,FIX,LIT,BLUE=range(13)
class Car:
    def __init__(s,name): s.name=name; s.g={}; s.obs=[]; s.meta={}
    def G(s,c):
        if c not in s.g: s.g[c]=Geo()
        return s.g[c]
    def ob(s,o,c,col=(1,1,1),uvfn=None): s.obs.append((o,c,col,uvfn)); return o
def interp(P,z): 
    xs=[p[0] for p in P]; return [float(np.interp(z,xs,[p[k] for p in P])) for k in range(1,len(P[0]))]
def smooth_interp(P,z):
    xs=[p[0] for p in P]; i=max(0,min(len(xs)-2,int(np.searchsorted(xs,z))-1)); t=(z-xs[i])/(xs[i+1]-xs[i]); t=min(1,max(0,t)); return [P[i][k]+(P[i+1][k]-P[i][k])*(t*t*(3-2*t)*.6+t*.4) for k in range(1,len(P[0]))]
def loft(name,stations,ring,zs):
    """Closed body. stations: (z, params...) . ring(params) gives the half outline from the bottom centre to the top centre, x>=0."""
    V=[];F=[]; m=None
    for z in zs:
        h=ring(*interp(stations,z)); full=h+[(-x,y) for x,y in h[::-1][1:-1]]; m=len(full); V+=[(x,y,z) for x,y in full]
    n=len(zs)
    for i in range(n-1):
        for k in range(m): F.append([i*m+k,i*m+(k+1)%m,(i+1)*m+(k+1)%m,(i+1)*m+k])
    for e,rev in((0,0),(n-1,1)): f=[e*m+k for k in range(m)]; F.append(f if rev else f[::-1])
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(x) for x in g2b(np.array(V))],[],F); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); return o
def cutter(pts,x0,x1,axis='x',rnd=0.0):
    """Solid prism used to cut or to pick a patch. Outline in (z,y) for axis x, (x,y) for z, (x,z) for y."""
    p=[A(*q) for q in pts]
    if rnd>0:
        o=[]; n=len(p)
        for i in range(n):
            a,b,c=p[i-1],p[i],p[(i+1)%n]; u,v=(a-b)/np.linalg.norm(a-b),(c-b)/np.linalg.norm(c-b); r=min(rnd,.45*np.linalg.norm(a-b),.45*np.linalg.norm(c-b))
            for t in(0,.33,.67,1): o.append(tuple((1-t)**2*(b+u*r)+2*t*(1-t)*b+t*t*(b+v*r)))
        p=o
    g=Geo(); g.poly([tuple(q) for q in p],x0,x1,'m',axis); o=g.build('cut'); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def boolean(o,c,op,keep=False):
    m=o.modifiers.new('b','BOOLEAN'); m.object=c; m.operation=op; m.solver='EXACT'; apply_mods(o)
    if not keep: bpy.data.objects.remove(c)
    return o
def inflate(o,d):
    q=o.copy(); q.data=o.data.copy(); bpy.context.scene.collection.objects.link(q); bm=bmesh.new(); bm.from_mesh(q.data); bm.normal_update(); vn=[v.normal.copy() for v in bm.verts]
    for v,n in zip(bm.verts,vn): v.co+=n*d
    bm.to_mesh(q.data); bm.free(); return q
def patch(body,cut,d=.004,inner=False):
    """Copies the part of the body surface inside the cutter and lifts it by d."""
    q=inflate(body,d); mk=q.data.attributes.new('keep','INT','FACE'); mk.data.foreach_set('value',[1]*len(q.data.polygons)); mm=cut.data.attributes.new('keep','INT','FACE'); mm.data.foreach_set('value',[0]*len(cut.data.polygons)); boolean(q,cut,'INTERSECT')
    bm=bmesh.new(); bm.from_mesh(q.data); l=bm.faces.layers.int.get('keep'); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f[l]==0],context='FACES'); bm.to_mesh(q.data); bm.free(); return q
def mirror_pts(p): return [(-x,y) for x,y in p]
WH={}
def wheel(car,x,y,z,r,w,style):
    s=1 if x>0 else -1; t=Geo(); t.lathe([(r*.66,-w*.5),(r*.92,-w*.5),(r*.985,-w*.40),(r,-w*.28),(r,w*.28),(r*.985,w*.40),(r*.92,w*.5),(r*.66,w*.5)],'m',28,axis='x',cap=False); m=Geo(); o=s*w*.5
    m.lathe([(r*.67,o*.98),(r*.63,o*.99),(r*.60,o*.55)][::s],'m',28,axis='x',cap=False); d=Geo(); d.lathe([(r*.60,o*.30),(0,o*.30)] if s>0 else [(0,o*.30),(r*.60,o*.30)],'m',20,axis='x',cap=False); m.lathe([(r*.17,o*.75),(r*.12,o*.98),(0,o*1.0)] if s>0 else [(0,o*1.0),(r*.12,o*.98),(r*.17,o*.75)],'m',14,axis='x',cap=False)
    def spoke(a,wd,r0=.12,r1=.63):
        c,q=math.cos(a),math.sin(a); u=A(0,c,q); v=A(0,-q,c); e=A(1,0,0); p=[u*r*r0-v*wd*1.1+e*o*.90,u*r*r1-v*wd*.75+e*o*.86,u*r*r1+v*wd*.75+e*o*.86,u*r*r0+v*wd*1.1+e*o*.90]; b=[k-e*o*.35 for k in p]; f=[[0,1,2,3],[1,0,4,5],[3,2,6,7]]; f=[k if s<0 else k[::-1] for k in f]; m.add(p+b,f,'m')
    if style=='alloy': [spoke(k*math.pi/5+(.0),r*.055) for k in range(10)]
    elif style=='five': [spoke(k*2*math.pi/5,r*.13) for k in range(5)]
    elif style=='steel':
        m.lathe([(r*.60,o*.62),(r*.42,o*.80),(r*.22,o*.62),(0,o*.62)] if s>0 else [(0,o*.62),(r*.22,o*.62),(r*.42,o*.80),(r*.60,o*.62)],'m',24,axis='x',cap=False)
        for k in range(10): a=k*math.pi/5; m.lathe([(r*.022,o*.62),(r*.022,o*.80)],'m',6,(0,r*.30*math.cos(a),r*.30*math.sin(a)),axis='x')
    elif style=='wire': [spoke(k*math.pi/8,r*.012,.1,.64) for k in range(16)]
    for g,c in((t,TYRE),(m,RIM),(d,TRIM if style!='steel' else RIM)):
        G=car.G(c); G.merge(g,off=(x,y,z)); n=len(g.f); G.c[-n:]=[(x*.1+.5,y*.1+.5,z*.1+.5,1 if c!=TRIM else 1)]*n if c in(TYRE,RIM) else [(.02,.02,.02,1)]*n
    car.meta.setdefault('wheels',[]).append([x,y,z,r])
def grid(a,b,n): return [a+(b-a)*i/n for i in range(n+1)]
# ---------------------------------------------------------------- cars built from a side profile
def car(name,L,W,prof,belt,glass_side,screen,rear,wheels,wr,style='alloy',tumble=.17,front=None,back=None,nose=.10,tail=.08,lights='hatch',flare=.0,ww=.21,roof_r=.16):
    """prof: (z, top height, body half width factor). belt: height of the shoulder line along z."""
    c=Car(name); H=L/2; zs=sorted(set([round(z,3) for z in grid(-H,H,44)]+[p[0] for p in prof])); hw=W/2; floor=.22
    def ring(top,wf,bl):
        w=hw*wf; b=min(bl,top-.03); o=[(0,floor),(w*.86,floor),(w*.955,floor+.05),(w*.985,floor+.16),(w*.985+.0,floor+(b-floor)*.45),(w,floor+(b-floor)*.62),(w*.992,b-.06),(w*.965,b)]
        g=max(0,top-b); tw=w*.965-g*tumble/.42*.42; r=min(roof_r,g*.8+.02,.16)
        if g>.12: o+=[(w*.965-(w*.965-tw)*k-.002,b+(g-r)*k) for k in(.35,.7,1.0)]; o+=[(tw-r*(1-math.cos(a)),b+g-r+r*math.sin(a)*.86) for a in(.45,.9,1.3)]; o+=[(tw*.55,top-.012),(0,top)]
        else: o+=[(w*.94,b+g*.35),(w*.90,b+g*.62),(w*.84,b+g*.80),(w*.74,b+g*.90),(w*.6,b+g*.95),(w*.45,b+g*.98),(w*.3,top-.002),(0,top)]
        return o
    st=[(z,interp(prof,z)[0],interp(prof,z)[1],interp(belt,z)[0]) for z in zs]
    bm_=loft('body',st,ring,zs); bev=None
    me=bm_.data; 
    # soften the front and rear ends
    for v in me.vertices:
        z=-v.co.y; x=v.co.x; y=v.co.z
        for e,k in((-H,nose),(H,tail)):
            d=abs(z-e)
            if d<.9: q=(1-d/.9); v.co.y-= (0 if 0 else 1)*0; v.co.y+= (-1 if e>0 else 1)*0
    sub=inflate(bm_,0)
    for z in wheels:   # wheel arches
        pts=[(z+(wr+.055)*math.cos(a),wr+(wr+.055)*math.sin(a)) for a in np.linspace(0,2*math.pi,30,False)]
        for s in(-1,1): boolean(bm_,cutter(pts,s*(hw-.27),s*(hw+.2)) if s>0 else cutter(pts,-(hw+.2),-(hw-.27)),'DIFFERENCE')
        for s in(-1,1): p2=[(z+(wr+.085)*math.cos(a),wr+(wr+.085)*math.sin(a)) for a in np.linspace(math.radians(-22),math.radians(202),20)]+[(z+(wr+.05)*math.cos(a),wr+(wr+.05)*math.sin(a)) for a in np.linspace(math.radians(202),math.radians(-22),20)]; c.ob(patch(sub,cutter(p2,0 if s>0 else -hw-.3,hw+.3 if s>0 else 0),.012),PAINT if flare==0 else TRIM)
    c.ob(bm_,PAINT)
    P=lambda pts,cls,d=.005,sides=(1,-1),rnd=.03,col=(1,1,1):[c.ob(patch(sub,cutter(pts,.05 if s>0 else -hw-.3,hw+.3 if s>0 else -.05,'x',rnd),d),cls,col) for s in sides]
    Fz=lambda pts,cls,z0,z1,d=.005,rnd=.02,col=(1,1,1):c.ob(patch(sub,cutter(pts,z0,z1,'z',rnd),d),cls,col)
    for g in glass_side: P(g,GLASS,.004,rnd=.045)
    if len(glass_side)>1:   # black surround behind the side glass
        al=[q for g in glass_side for q in g]; 
    # sill and lower trim
    P([(-H+.05,.20),(H-.05,.20),(H-.05,.315),(-H+.05,.315)],TRIM,.008,rnd=.01)
    # screens as patches seen from the front and the rear
    zc=0
    def scr(pts,z0,z1): c.ob(patch(sub,cutter(pts,z0,z1,'z',.06),.005),GLASS)
    scr(*screen); 
    if rear: scr(*rear)
    c.sub=sub; c.P=P; c.F=Fz; c.hw=hw; c.H=H
    for z in wheels:
        for s in(-1,1): wheel(c,s*(hw-ww*.5-.015),wr,z,wr,ww,style)
    c.meta.update(length=L,width=W,height=max(p[1] for p in prof)); return c
def line_z(c,z,y0,y1,w=.007): c.P([(z-w/2,y0),(z+w/2,y0),(z+w/2,y1),(z-w/2,y1)],TRIM,.0035,rnd=0)
def line_y(c,y,z0,z1,w=.007): c.P([(z0,y-w/2),(z1,y-w/2),(z1,y+w/2),(z0,y+w/2)],TRIM,.0035,rnd=0)
def plate(c,z,y,rear):
    g=c.G(PIC); s=1 if rear else -1; x=.26; e=z+s*.012; q=[A(-s*-1*x*-1 if 0 else -x*s*-1,y-.056,e),A(x*s*-1,y-.056,e),A(x*s*-1,y+.056,e),A(-x*s*-1,y+.056,e)]
    if rear: q=[A(-x,y-.056,e),A(x,y-.056,e),A(x,y+.056,e),A(-x,y+.056,e)]
    else: q=[A(x,y-.056,e),A(-x,y-.056,e),A(-x,y+.056,e),A(x,y+.056,e)]
    v=1-8/16 if rear else 1-7/16; g.quad(*q,'m',((0,v),(.25,v),(.25,v+1/16),(0,v+1/16)))
def mirror(c,z,y,cls=PAINT):
    for s in(-1,1): c.G(cls).box((s*(c.hw+.10),y,z),(.19,.13,.10),'m',bev=.045,seg=3); c.G(CHROME).box((s*(c.hw+.10),y,z+.045),(.15,.095,.02),'m',bev=.006); c.G(TRIM).box((s*(c.hw-.01),y-.05,z),(.10,.03,.05),'m',bev=.01)
CARS=[]
def finish(c,flat=30):
    obs=[]
    for k,g in c.g.items():
        o=g.build(c.name+str(k),flat); obs.append((o,k,None,None))
    for (o,k,col,_) in c.obs+obs:
        me=o.data
        if col is not None:
            bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0004); bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=.0005)
            for f in bm.faces: f.smooth=True
            for e in bm.edges: e.smooth=not(len(e.link_faces)!=2 or e.calc_face_angle(0)>math.radians(28))
            bm.to_mesh(me); bm.free()
            for a in list(me.color_attributes): me.color_attributes.remove(a)
            while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
            me.uv_layers.new(name='UVMap'); ca=me.color_attributes.new('Color','FLOAT_COLOR','CORNER'); ca.data.foreach_set('color',np.tile(np.array([*col,1],'f4'),len(me.loops)))
        while len(me.uv_layers)>1: me.uv_layers.remove(me.uv_layers[-1])
        u2=me.uv_layers.new(name='UV2'); u2.data.foreach_set('uv',np.tile(np.array([(k+.5)/16,.5],'f4'),len(me.loops)))
        me.materials.clear(); me.materials.append(mat('vehicle'))
        for p in me.polygons: p.material_index=0
        for a in [x.name for x in me.attributes if x.name=='keep']: me.attributes.remove(me.attributes[a])
    for o in list(bpy.data.objects):
        if o.name.startswith('cut') or (hasattr(c,'sub') and o==c.sub): bpy.data.objects.remove(o)
    r=join([x[0] for x in c.obs+obs],c.name); r.data.uv_layers.active_index=0; CARS.append(r); print('VEH',c.name,sum(len(p.vertices)-2 for p in r.data.polygons),{k:v for k,v in c.meta.items() if k!='wheels'}); return r
META={}
def front_lamps(c,x0,x1,y0,y1,z,rnd=.05,slant=.03):
    for s in(-1,1): p=[(s*x0,y0),(s*x1,y0+slant),(s*x1,y1),(s*x0,y1-slant)]; c.F(p,HEAD,-c.H-.3,z,.006,rnd); 
def rear_lamps(c,x0,x1,y0,y1,z,rnd=.03):
    for s in(-1,1): c.F([(s*x0,y0),(s*x1,y0),(s*x1,y1),(s*x0,y1)],TAIL,z,c.H+.3,.007,rnd)
# ---- small hatchback
H=2.0
c=car('hatch',4.0,1.76,[(-2.0,.62,.74),(-1.93,.70,.86),(-1.75,.80,.955),(-1.3,.90,1.0),(-.88,.97,1.0),(-.30,1.36,1.0),(0,1.455,1.0),(.5,1.47,1.0),(1.1,1.43,1.0),(1.45,1.36,.985),(1.62,1.18,.975),(1.80,.98,.96),(1.93,.90,.93),(2.0,.62,.87)],[(-2,.60),(-1.7,.76),(-.9,.90),(.6,.94),(1.7,1.0),(2,.9)],
 [[(-.60,.95),(.30,.955),(.30,1.36),(-.10,1.34)],[(.36,.955),(1.12,.985),(1.02,1.34),(.36,1.365)]],([(-.66,.98),(.66,.98),(.56,1.38),(-.56,1.38)],-1.2,-.02),([(-.60,1.03),(.60,1.03),(.52,1.36),(-.52,1.36)],1.3,2.2),(-1.27,1.24),.315,'alloy')
front_lamps(c,.42,.86,.60,.755,-1.4); rear_lamps(c,.52,.9,.74,1.0,1.55); c.F([(-.50,.36),(.50,.36),(.46,.52),(-.46,.52)],TRIM,-2.4,-1.5,.006); c.F([(-.34,.60),(.34,.60),(.34,.66),(-.34,.66)],TRIM,-2.4,-1.4,.006); c.F([(-.6,.30),(.6,.30),(.6,.42),(-.6,.42)],TRIM,1.5,2.4,.006)
for z in(-.70,.33,1.16): line_z(c,z,.34,.93)
line_y(c,.62,-.5,-.36,.03); [c.P([(z,.80),(z+.17,.80),(z+.17,.825),(z,.825)],TRIM,.02) for z in(.10,.92)]; plate(c,-2.0,.46,False); plate(c,1.995,.60,True); mirror(c,-.52,.98); c.G(TRIM).box((0,1.475,.95),(.03,.03,.12),'m',bev=.01); finish(c); META['hatch']=c.meta
# ---- saloon, also the base of the police car
def saloon(name):
    c=car(name,4.75,1.84,[(-2.375,.60,.72),(-2.29,.70,.86),(-2.05,.80,.96),(-1.5,.90,1.0),(-.95,.96,1.0),(-.25,1.34,1.0),(.1,1.43,1.0),(.6,1.44,1.0),(1.0,1.38,1.0),(1.55,1.10,1.0),(1.75,1.05,.99),(2.15,1.03,.96),(2.29,.96,.92),(2.375,.62,.85)],[(-2.4,.60),(-2.0,.76),(-1,.91),(.8,.94),(1.7,1.0),(2.3,.97)],
     [[(-.66,.96),(.22,.955),(.22,1.34),(-.12,1.315)],[(.28,.955),(1.06,.98),(1.0,1.30),(.72,1.36),(.28,1.345)]],([(-.68,.98),(.68,.98),(.57,1.36),(-.57,1.36)],-1.3,.0),([(-.62,1.10),(.62,1.10),(.54,1.38),(-.54,1.38)],.95,1.62),(-1.42,1.40),.33,'alloy')
    front_lamps(c,.46,.88,.62,.75,-1.7); rear_lamps(c,.40,.9,.76,.92,1.9); c.F([(-.40,.50),(.40,.50),(.36,.70),(-.36,.70)],TRIM,-2.7,-1.8,.006); c.F([(-.6,.30),(.6,.30),(.55,.42),(-.55,.42)],TRIM,-2.7,-1.8,.006); c.F([(-.41,.69),(.41,.69),(.41,.705),(-.41,.705)],CHROME,-2.7,-1.8,.009,0)
    for z in(-.76,.25,1.12): line_z(c,z,.34,.94)
    [c.P([(z,.80),(z+.18,.80),(z+.18,.825),(z,.825)],CHROME,.02) for z in(.02,.90)]; plate(c,-2.375,.42,False); plate(c,2.37,.68,True); mirror(c,-.58,.98); return c
c=saloon('saloon'); finish(c); META['saloon']=c.meta
c=saloon('police'); 
for k in range(9): z=-1.95+k*.45; [c.P([(z,.58),(z+.45,.58),(z+.45,.76),(z,.76)],FIX,.006,rnd=0,col=((.75,.68,.02) if k%2 else (.01,.04,.32)))]
c.G(TRIM).box((0,1.475,.15),(1.15,.05,.28),'m',bev=.02); [c.G(BLUE).box((x,1.525,.15),(.42,.09,.25),'m',bev=.035) for x in(-.35,.35)]; c.G(FIX).box((0,1.52,.15),(.22,.07,.24),'m',(.8,.8,.8),bev=.02); finish(c); META['police']=c.meta
# ---- London taxi: tall cabin, upright screen, round lamps, running boards
c=car('taxi',4.58,1.80,[(-2.29,.62,.66),(-2.22,.78,.80),(-2.0,.90,.90),(-1.6,.97,.955),(-1.05,1.02,1.0),(-.92,1.08,1.0),(-.42,1.62,1.0),(-.15,1.74,1.0),(.3,1.79,1.0),(1.0,1.78,1.0),(1.5,1.70,.99),(1.78,1.45,.98),(1.98,1.12,.96),(2.18,1.03,.93),(2.29,.62,.86)],[(-2.3,.60),(-1.9,.86),(-1,1.0),(1.4,1.02),(2.2,1.0)],
 [[(-.70,1.04),(.12,1.035),(.12,1.62),(-.33,1.58)],[(.19,1.035),(1.02,1.035),(1.02,1.63),(.19,1.63)],[(1.09,1.05),(1.46,1.08),(1.38,1.58),(1.09,1.62)]],([(-.68,1.07),(.68,1.07),(.60,1.62),(-.60,1.62)],-1.2,-.1),([(-.52,1.16),(.52,1.16),(.46,1.62),(-.46,1.62)],1.4,2.4),(-1.42,1.42),.335,'steel',tumble=.13)
for s in(-1,1): c.G(CHROME).lathe([(.125,-2.145),(.135,-2.13),(.13,-2.0)],'m',24,(s*.60,.74,0),axis='z') if 0 else None
for s in(-1,1):
    for (r,cl,z) in((.125,CHROME,-2.215),(.108,HEAD,-2.225)): c.G(cl).add([(s*.56,.76,z-.02)]+[(s*.56+r*math.cos(a),.76+r*math.sin(a),z) for a in np.linspace(0,2*math.pi,24,False)],[[0,1+(k+1)%24,1+k] for k in range(24)],'m')
    c.G(PAINT).lathe([(.13,-.0),(.135,.05),(.12,.24)],'m',24,(s*.56,.76,-2.215),axis='z',cap=False); c.G(IND).box((s*.76,.60,-2.09),(.12,.07,.05),'m',bev=.02)
c.F([(-.36,.50),(.36,.50),(.32,.86),(-.32,.86)],CHROME,-2.6,-1.9,.012,.05)
for k in range(9): x=-.28+k*.07; c.F([(x-.022,.53),(x+.022,.53),(x+.020,.83),(x-.020,.83)],TRIM,-2.6,-1.9,.016,0)
rear_lamps(c,.60,.84,.70,.96,1.8); c.G(TRIM).box((0,.40,-2.27),(1.62,.13,.14),'m',bev=.04); c.G(TRIM).box((0,.42,2.28),(1.66,.14,.13),'m',bev=.04); [c.G(TRIM).box((s*.86,.265,0),(.12,.05,1.9),'m',bev=.02) for s in(-1,1)]
for z in(-.78,.155,1.055): line_z(c,z,.34,1.03)
[c.P([(z,.90),(z+.17,.90),(z+.17,.925),(z,.925)],CHROME,.02) for z in(-.06,.27)]; plate(c,-2.34,.41,False); plate(c,2.345,.60,True); mirror(c,-.66,1.06,TRIM)
c.G(PAINT).box((0,1.785,-.10),(.56,.13,.20),'m',bev=.05); c.G(PIC).quad((.24,1.765,-.205),(-.24,1.765,-.205),(-.24,1.838,-.205),(.24,1.838,-.205),'m',((.25,1-7/16),(.5,1-7/16),(.5,1-6/16),(.25,1-6/16))); finish(c); META['taxi']=c.meta
# ---- delivery van
c=car('van',5.45,2.02,[(-2.725,.66,.76),(-2.62,.86,.88),(-2.40,1.02,.95),(-1.95,1.14,.99),(-1.80,1.20,1.0),(-1.10,1.92,1.0),(-.85,2.12,1.0),(-.5,2.24,1.0),(1.5,2.26,1.0),(2.5,2.24,1.0),(2.66,2.18,.985),(2.725,2.0,.97)],[(-2.8,.62),(-2.3,.92),(-1.7,1.13),(2.72,1.16)],
 [[(-1.60,1.18),(-.72,1.17),(-.72,1.80),(-1.12,1.76)]],([(-.78,1.24),(.78,1.24),(.72,1.92),(-.72,1.92)],-2.1,-.9),([(-.80,1.25),(-.06,1.25),(-.06,1.80),(-.78,1.80)],2.5,3.0),(-1.72,1.62),.345,'steel',tumble=.05,roof_r=.12)
c.F([(.06,1.25),(.80,1.25),(.78,1.80),(.06,1.80)],GLASS,2.5,3.0,.005,.05); front_lamps(c,.50,.92,.74,.98,-2.05); rear_lamps(c,.86,1.0,.80,1.35,2.5,.02); c.F([(-.46,.62),(.46,.62),(.42,.84),(-.42,.84)],TRIM,-3,-2.2,.006); c.F([(-.8,.32),(.8,.32),(.8,.52),(-.8,.52)],TRIM,-3,-2.2,.008); c.F([(-.9,.32),(.9,.32),(.9,.48),(-.9,.48)],TRIM,2.4,3.1,.012); c.F([(-.006,.5),(.006,.5),(.006,2.1),(-.006,2.1)],TRIM,2.4,3.1,.004,0)
for z in(-1.70,-.66,.55): line_z(c,z,.36,1.16 if z<-1 else 2.0)
line_y(c,1.02,.55,2.5,.03); c.P([(-.6,.60),(2.5,.60),(2.5,.68),(-.6,.68)],TRIM,.01); plate(c,-2.73,.42,False); plate(c,2.735,.62,True)
for s in(-1,1): c.G(TRIM).box((s*1.13,1.32,-1.45),(.17,.30,.12),'m',bev=.05); c.G(CHROME).box((s*1.13,1.32,-1.395),(.13,.24,.02),'m',bev=.01)
for s in(-1,1):   # side livery
    q=[A(s*1.018,1.22,.0),A(s*1.018,1.22,2.3),A(s*.985,1.92,2.3),A(s*.985,1.92,.0)]; q=q if s<0 else [q[1],q[0],q[3],q[2]]; c.G(PIC).quad(*q,'m',((.5,.75),(1,.75),(1,1),(.5,1)))
finish(c); META['van']=c.meta
# ---- double-decker bus
c=Car('bus'); BL_,BW,BH=11.2,2.52,4.36; hw=BW/2; H=BL_/2
def ring(top,w,r):
    o=[(0,.30),(w-.06,.30),(w,.38),(w,1.0),(w,1.7),(w,2.4),(w-.005,3.2),(w-.02,top-r)]; o+=[(w-.02-r*(1-math.cos(a)),top-r+r*math.sin(a)) for a in(.4,.8,1.2)]+[(w-.02-r,top),(w*.4,top+.015),(0,top+.02)]; return o
st=[(-H,BH-.55,hw-.32,.10),(-H+.03,BH-.36,hw-.20,.14),(-H+.10,BH-.20,hw-.10,.18),(-H+.24,BH-.08,hw-.03,.20),(-H+.45,BH-.02,hw,.20),(H-.35,BH-.02,hw,.20),(H-.15,BH-.07,hw-.03,.20),(H-.04,BH-.16,hw-.09,.18),(H,BH-.28,hw-.17,.14)]
b=loft('body',st,ring,[p[0] for p in st[:5]]+grid(-H+.6,H-.5,16)+[p[0] for p in st[5:]]); 
for v in b.data.vertices:   # the front leans back a little above the waist
    z=-v.co.y; y=v.co.z
    if z<-H+.5 and y>1.2: v.co.y-=(y-1.2)*.045*(1-(z+H)/.5)
sub=inflate(b,0); WZ=(-H+2.45,H-3.0)
for z in WZ:
    pts=[(z+.56*math.cos(a),.50+.56*math.sin(a)) for a in np.linspace(0,2*math.pi,28,False)]
    for s in(-1,1): boolean(b,cutter(pts,*((hw-.42,hw+.2) if s>0 else (-hw-.2,-hw+.42))),'DIFFERENCE')
c.ob(b,PAINT); c.sub=sub; c.hw=hw; c.H=H
def PS(pts,cls,d=.006,sides=(1,-1),rnd=.05,col=(1,1,1)): [c.ob(patch(sub,cutter(pts,.3 if s>0 else -hw-.3,hw+.3 if s>0 else -.3,'x',rnd),d),cls,col) for s in sides]
def PF(pts,cls,z0,z1,d=.006,rnd=.05,col=(1,1,1)): c.ob(patch(sub,cutter(pts,z0,z1,'z',rnd),d),cls,col)
c.P=PS; c.F=PF
# window bands
PS([(-H+.35,2.62),(H-.35,2.62),(H-.35,3.86),(-H+.35,3.86)],TRIM,.004,rnd=.12); PS([(-H+.30,1.12),(H-1.3,1.12),(H-1.3,2.14),(-H+.30,2.14)],TRIM,.004,rnd=.10)
n=7; w=(BL_-.9)/n
for k in range(n): z=-H+.45+k*w; PS([(z+.03,2.70),(z+w-.03,2.70),(z+w-.03,3.78),(z+.03,3.78)],GLASS,.008)
w=(BL_-2.0)/6
for k in range(6):
    z=-H+.40+k*w; PS([(z+.03,1.19),(z+w-.03,1.19),(z+w-.03,2.07),(z+.03,2.07)],GLASS,.008,sides=(1,-1) if k not in(0,3) else (1,))
for (z0,z1) in((-H+.42,-H+1.72),(-H+.40+3*w,-H+.40+3*w+1.4)):   # doors on the nearside, which is the left when facing forward
    PS([(z0,.40),(z1,.40),(z1,2.16),(z0,2.16)],TRIM,.007,(-1,),.03)
    for k in range(2): a=z0+.04+k*(z1-z0)/2; PS([(a,.48),(a+(z1-z0)/2-.08,.48),(a+(z1-z0)/2-.08,2.08),(a,2.08)],GLASS,.011,(-1,),.05)
PF([(-1.10,1.06),(1.10,1.06),(1.12,2.24),(-1.12,2.24)],TRIM,-H-.4,-H+.55,.004,.12); PF([(-1.06,1.12),(1.06,1.12),(1.08,2.16),(-1.08,2.16)],GLASS,-H-.4,-H+.5,.008,.12); PF([(-1.10,2.74),(1.10,2.74),(1.06,3.80),(-1.06,3.80)],GLASS,-H-.4,-H+.5,.008,.14); PF([(-.92,2.30),(.92,2.30),(.92,2.66),(-.92,2.66)],TRIM,-H-.4,-H+.4,.006,.03)
PF([(-1.0,2.72),(1.0,2.72),(.98,3.74),(-.98,3.74)],GLASS,H-.4,H+.4,.008,.12); PF([(-.98,1.0),(.98,1.0),(.98,2.3),(-.98,2.3)],TRIM,H-.4,H+.4,.004,.05)
for k in range(9): y=1.06+k*.085; PF([(-.9,y),(.9,y),(.9,y+.045),(-.9,y+.045)],PAINT,H-.4,H+.4,.008,0,(.7,.7,.7))
for s in(-1,1):
    PF([(s*.66,.62),(s*1.10,.66),(s*1.12,.90),(s*.70,.88)],HEAD,-H-.4,-H+.5,.010,.06); PF([(s*1.0,1.2),(s*1.16,1.2),(s*1.16,1.8),(s*1.0,1.8)],TAIL,H-.4,H+.4,.012,.03); PF([(s*1.0,1.82),(s*1.16,1.82),(s*1.16,1.98),(s*1.0,1.98)],IND,H-.4,H+.4,.012,.03)
PF([(-1.1,.32),(1.1,.32),(1.1,.52),(-1.1,.52)],TRIM,-H-.4,-H+.5,.010,.03); PF([(-1.1,.32),(1.1,.32),(1.1,.55),(-1.1,.55)],TRIM,H-.4,H+.4,.010,.03); PS([(-H+.3,.30),(H-.3,.30),(H-.3,.40),(-H+.3,.40)],TRIM,.008,rnd=.01)
zf=-H-.028
c.G(PIC).quad((.86,2.34,zf),(-.46,2.34,zf),(-.46,2.62,zf+.012),(.86,2.62,zf+.012),'m',((0,1-2/16),(.375,1-2/16),(.375,1),(0,1))); c.G(PIC).quad((-.50,2.34,zf),(-.88,2.34,zf),(-.88,2.62,zf+.012),(-.50,2.62,zf+.012),'m',((.375,1-2/16),(.5,1-2/16),(.5,1),(.375,1)))
for s in(-1,1):   # advert between the decks
    z0,z1=-2.6,3.6; e=s*(hw+.012); q=[(e,2.17,z0),(e,2.17,z1),(e,2.60,z1),(e,2.60,z0)]; q=q if s<0 else [q[1],q[0],q[3],q[2]]; c.G(PIC).quad(*q,'m',((0,1-(4 if s<0 else 6)/16),(1 if 0 else .5,1-(4 if s<0 else 6)/16),(.5,1-(2 if s<0 else 4)/16),(0,1-(2 if s<0 else 4)/16)))
for s in(-1,1): c.G(TRIM).tube([(s*1.16,2.25,-H+.10),(s*1.36,2.28,-H-.12),(s*1.38,2.12,-H-.16)],.018,'m',6); c.G(TRIM).box((s*1.38,1.95,-H-.16),(.18,.36,.09),'m',bev=.03); c.G(CHROME).box((s*1.38,1.95,-H-.112),(.14,.31,.01),'m')
for y in(1.0,2.55): c.G(LIT).box((0,y-.02 if y>2 else .55,0),(BW-.3,.02,BL_-.6),'m',(.05,.05,.06))
for z in grid(-H+1.6,H-1.2,9):   # seats, visible through the glass at night
    for x in(-.75,.75):
        for y in(.55,2.55): c.G(LIT).box((x,y+.62,z),(.86,.80,.12),'m',(.10,.13,.32),bev=.04,seg=1)
plate(c,H,.72,True); plate(c,-H-.01,.42,False)
for z in WZ:
    for s in(-1,1): wheel(c,s*(hw-.16),.50,z,.50,.29,'steel')
c.meta.update(length=BL_,width=BW,height=BH); finish(c,30); META['bus']=c.meta
# ---- motor scooter with top box
c=Car('moto'); g=c.G(PAINT); sect=lambda pts,rs,cl,n=12:c.G(cl).tube(pts,rs,'m',n)
for z,r in((-.66,.27),(.62,.26)): wheel(c,.0001,r,z,r,.12,'five'); 
c.G(CHROME).tube([(.09,.27,-.66),(.09,.62,-.58),(.04,.95,-.47)],.022,'m',8); c.G(CHROME).tube([(-.09,.27,-.66),(-.09,.62,-.58),(-.04,.95,-.47)],.022,'m',8)
c.G(PAINT).box((0,.58,-.67),(.16,.05,.50),'m',bev=.02); c.G(PAINT).box((0,.78,-.46),(.46,.62,.12),'m',bev=.055,rot=Matrix.Rotation(.22,3,'X'),seg=3); c.G(PAINT).box((0,1.02,-.50),(.36,.22,.24),'m',bev=.09,seg=3); c.G(HEAD).box((0,1.02,-.615),(.22,.12,.05),'m',bev=.025); c.G(TRIM).box((0,1.13,-.50),(.30,.10,.02),'m',bev=.008,rot=Matrix.Rotation(.5,3,'X'))
c.G(TRIM).box((0,.33,-.12),(.36,.08,.62),'m',bev=.02); c.G(PAINT).box((0,.55,.42),(.34,.36,.84),'m',bev=.10,seg=3); c.G(TRIM).box((0,.79,.34),(.30,.10,.82),'m',bev=.045,seg=3); c.G(TAIL).box((0,.66,.85),(.20,.08,.05),'m',bev=.02); c.G(TRIM).tube([(-.36,1.05,-.30),(-.2,1.10,-.42),(.2,1.10,-.42),(.36,1.05,-.30)],.018,'m',8); c.G(TRIM).lathe([(.05,-.2),(.055,.18)],'m',12,(.20,.32,.55),axis='z'); c.G(TRIM).box((0,.845,.70),(.30,.03,.44),'m',bev=.01); [c.G(TRIM).tube([(x,.70,.70),(x,.86,.74)],.015,'m',6) for x in(-.1,.1)]; c.G(FIX).box((0,1.085,.74),(.46,.46,.46),'m',(.02,.20,.18),bev=.03); plate(c,.875,.48,True)
# rider in one pose
B=lambda p,r,col,n=10:c.G(FIX).tube(p,r,'m',n,col); JK,JN=(.03,.035,.05),(.035,.05,.10)
B([(0,.86,.30),(0,1.0,.30),(0,1.22,.24),(0,1.40,.16),(0,1.47,.13)],[.16,.17,.19,.17,.08],JK,14)
for s in(-1,1): B([(s*.17,1.38,.15),(s*.27,1.17,.0),(s*.31,1.08,-.27)],[.065,.055,.04],JK); B([(s*.10,.88,.26),(s*.17,.90,-.14),(s*.17,.46,-.16),(s*.17,.42,-.20)],[.10,.085,.06,.05],JN); c.G(FIX).box((s*.17,.40,-.22),(.10,.08,.27),'m',(.02,.02,.02),bev=.03); c.G(FIX).box((s*.33,1.07,-.30),(.09,.07,.10),'m',(.02,.02,.02),bev=.03)
c.G(FIX).lathe([(.0,-.17),(.09,-.15),(.13,-.08),(.145,.0),(.13,.09),(.08,.14),(0,.155)],'m',18,(0,1.66,.10),(.6,.6,.58)); c.G(GLASS).box((0,1.655,-.02),(.21,.12,.06),'m',bev=.04)
c.meta.update(length=1.85,width=.75,height=1.8); finish(c); META['moto']=c.meta
import json; json.dump(META,open(os.path.splitext(av[0])[0]+'.json','w'))
save('assets/blend/vehicles.blend'); export(av[0],CARS)
