"""Builds the London district. blender -b -P world.py -- <out dir>
Game space: Y up. -Z is north, across the Thames. Units are metres."""
import sys,os,json,random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bl import *
out=sys.argv[sys.argv.index('--')+1]; os.makedirs(out,exist_ok=True); reset()
A=lambda *v:np.array(v,float); UP=A(0,1,0); R=random.Random(7); CH=48.0
geo={}; col={}; rails=[]; inst={}; lights=[]; spots={}; occl=[]
SURF={'asphalt':'asphalt','paving':'paving','cobble':'cobble','concrete':'concrete','smooth':'concrete','board':'concrete','stone':'concrete','brick_y':'brick','brick_b':'brick','brick_r':'brick','brick_d':'brick','stucco':'concrete','metal':'metal','iron':'metal','steel':'metal','wood':'wood','grass':'grass','slate':'brick','kerb':'concrete','tactile':'paving','glass':'metal','red':'metal','corr':'metal'}
def key(p): return (int(p[0]//CH),int(p[2]//CH))
def quad(a,b,c,d,m,uv=None,tint=1.0,collide=False):
    q=np.array([a,b,c,d],float); k=key(q.mean(0)); g=geo.setdefault(k,{}).setdefault(m,([],[],[])); g[0].append(q); g[1].append(uv if uv is not None else [(0,0),(1,0),(1,1),(0,1)]); g[2].append(tint if isinstance(tint,tuple) else (tint,)*3)
    if collide: col.setdefault((k,SURF.get(m,'concrete')),[]).extend([q[[0,2,1]],q[[0,3,2]]])
def tri(a,b,c,m,tint=1.0,collide=False): 
    quad(a,b,c,c,m,None,tint,False)
    if collide: q=np.array([a,b,c],float); col.setdefault((key(q.mean(0)),SURF.get(m,'concrete')),[]).append(q[[0,2,1]])
def floor(x0,z0,x1,z1,y,m,collide=True,tint=1.0,y2=None,axis='z',step=24.0):
    """Horizontal or sloped floor. y2 is the height at the far end of axis."""
    nx=max(1,int(math.ceil((x1-x0)/step))); nz=max(1,int(math.ceil((z1-z0)/step)))
    f=lambda x,z:y if y2 is None else y+(y2-y)*((z-z0)/(z1-z0) if axis=='z' else (x-x0)/(x1-x0))
    for i in range(nx):
        for j in range(nz):
            a,b=x0+(x1-x0)*i/nx,x0+(x1-x0)*(i+1)/nx; c,d=z0+(z1-z0)*j/nz,z0+(z1-z0)*(j+1)/nz
            quad(A(a,f(a,d),d),A(b,f(b,d),d),A(b,f(b,c),c),A(a,f(a,c),c),m,None,tint,collide)
def box(x0,y0,z0,x1,y1,z1,m,top=None,collide=True,bottom=False,tint=1.0):
    p=lambda x,y,z:A(x,y,z); t=top or m
    quad(p(x0,y0,z1),p(x1,y0,z1),p(x1,y1,z1),p(x0,y1,z1),m,None,tint,collide); quad(p(x1,y0,z0),p(x0,y0,z0),p(x0,y1,z0),p(x1,y1,z0),m,None,tint,collide)
    quad(p(x1,y0,z1),p(x1,y0,z0),p(x1,y1,z0),p(x1,y1,z1),m,None,tint,collide); quad(p(x0,y0,z0),p(x0,y0,z1),p(x0,y1,z1),p(x0,y1,z0),m,None,tint,collide)
    quad(p(x0,y1,z1),p(x1,y1,z1),p(x1,y1,z0),p(x0,y1,z0),t,None,tint,collide)
    if bottom: quad(p(x0,y0,z0),p(x1,y0,z0),p(x1,y0,z1),p(x0,y0,z1),m,None,tint,collide)
def prism(pts,z0,z1,m,axis='x',top=None,collide=True):
    """Extrudes a YZ (axis x) or XY (axis z) polygon. Points run counter clockwise seen from the + end."""
    n=len(pts); P=(lambda q,e:A(e,q[1],q[0])) if axis=='x' else (lambda q,e:A(q[0],q[1],e))
    for i in range(n):
        a,b=pts[i],pts[(i+1)%n]; mm=top if top and abs(b[0]-a[0])>abs(b[1]-a[1])*.5 and (a[1]+b[1])/2>min(p[1] for p in pts)+.02 else m
        q=[P(a,z1),P(a,z0),P(b,z0),P(b,z1)] if axis=='x' else [P(a,z0),P(a,z1),P(b,z1),P(b,z0)]
        nn=np.cross(q[1]-q[0],q[2]-q[0]); c=np.mean([P(p,(z0+z1)/2) for p in pts],0)
        if nn@(np.mean(q,0)-c)<0: q=q[::-1]
        quad(*q,mm,None,1.0,collide)
    for e,s in((z0,-1),(z1,1)):
        c=P(np.mean(np.array(pts),0),e)
        for i in range(n):
            a,b=P(pts[i],e),P(pts[(i+1)%n],e); nn=np.cross(a-c,b-c); ax=0 if axis=='x' else 2
            if nn[ax]*s<0: a,b=b,a
            tri(c,a,b,m,1.0,collide)
def tubeg(a,b,r,m,n=8,collide=False):
    a,b=np.array(a,float),np.array(b,float); t=(b-a)/np.linalg.norm(b-a); s=np.cross(t,UP if abs(t[1])<.9 else A(1,0,0)); s/=np.linalg.norm(s); q=np.cross(s,t)
    ring=[s*math.cos(2*math.pi*i/n)+q*math.sin(2*math.pi*i/n) for i in range(n)]
    for i in range(n):
        u,v=ring[i]*r,ring[(i+1)%n]*r; quad(a+u,a+v,b+v,b+u,m,None,1.0,False)
        if collide and n>4 and i%2==0: w=ring[(i+2)%n]*r; col.setdefault((key((a+b)/2),SURF.get(m,'metal')),[]).extend([np.array([a+u,b+w,a+w]),np.array([a+u,b+u,b+w])])
def rail(a,b,rad=.024,kind='rail',out=None,post=None,m='metal',ends=True):
    a,b=A(*a),A(*b); rails.append({'a':a.tolist(),'b':b.tolist(),'kind':kind,'rad':rad,'out':(out if out is not None else [0,0,0])})
    if kind=='rail':
        tubeg(a,b,rad,m,10,True)
        if post is not None:
            L=np.linalg.norm(b-a); n=max(2,int(L/1.8)+1)
            for i in range(n): p=a+(b-a)*((i+.0)/(n-1)*.96+.02); tubeg(A(p[0],post(p),p[2]),p,rad*.85,m,8,True)
def ledge_edges(x0,z0,x1,z1,y,sides='nsew'):
    for s,(a,b,o) in {'n':((x0,z0),(x1,z0),(0,0,-1)),'s':((x0,z1),(x1,z1),(0,0,1)),'w':((x0,z0),(x0,z1),(-1,0,0)),'e':((x1,z0),(x1,z1),(1,0,0))}.items():
        if s in sides and math.dist(a,b)>1.2: rails.append({'a':[a[0],y,a[1]],'b':[b[0],y,b[1]],'kind':'ledge','rad':0.0,'out':list(o)})
def ledge(x0,z0,x1,z1,y0,h,m='concrete',top=None,sides='nsew',trim=True):
    box(x0,y0,z0,x1,y0+h,z1,m,top); ledge_edges(x0,z0,x1,z1,y0+h,sides)
    if trim:   # steel angle on the grind edge
        e=.03
        for s in sides:
            if s in 'ns': z=z0 if s=='n' else z1-e; box(x0,y0+h-.03,z-.003 if s=='n' else z,x1,y0+h+.004,z+e+(0 if s=='n' else .003),'steel',None,False)
            else: x=x0 if s=='w' else x1-e; box(x-.003 if s=='w' else x,y0+h-.03,z0,x+e+(0 if s=='w' else .003),y0+h+.004,z1,'steel',None,False)
def stairs(x0,x1,z_top,y_top,y_bot,rise=.15,run=.30,dirz=-1,landing=None,m='concrete',axis='z'):
    """Steps that go down from z_top in direction dirz. Returns the z of the bottom and the nosing line."""
    n=int(round((y_top-y_bot)/rise)); z=z_top; y=y_top; prof=[(z,y)]
    B=(lambda a0,y0,c0,a1,y1,c1:box(a0,y0,c0,a1,y1,c1,m,'steps')) if axis=='z' else (lambda a0,y0,c0,a1,y1,c1:box(c0,y0,a0,c1,y1,a1,m,'steps'))
    for i in range(n):
        y-=rise; ln=run if i<n-1 else 0
        if landing and i+1==landing[0]: ln=landing[1]
        if ln: z2=z+dirz*ln; B(x0,y_bot-.02,min(z,z2),x1,y,max(z,z2)); z=z2
        prof.append((z,y))
        if ln:  # contrast nosing
            zz=z-dirz*.045
            if axis=='z': box(x0+.05,y-.02,min(z,zz),x1-.05,y+.003,max(z,zz),'nosing',None,False)
            else: box(min(z,zz),y-.02,x0+.05,max(z,zz),y+.003,x1-.05,'nosing',None,False)
    return z,prof
def inst_add(n,x,y,z,yaw=0,s=1.0): inst.setdefault(n,[]).append([round(x,3),round(y,3),round(z,3),round(yaw,3),s])
# ================================================================ facades
SHOPS=32
def facade(o,n,width,y0,height,style,seed,ground='shop',depth=12.0,roof=True,back=False):
    """One building. o is the left end of the front line seen from the street, n points to the street."""
    r=random.Random(seed); n=A(*n); u=np.cross(UP,n); o=A(o[0],y0,o[1]); L=lambda s,h,d:o+u*s+UP*h+n*d
    base={'vic':r.choice(['brick_y','brick_y','brick_b','brick_r']),'stucco':'stucco','stone':'stone','glass':'glass','dark':'brick_d'}[style]
    t=r.uniform(.86,1.08); tn=(t,t*r.uniform(.97,1.0),t*r.uniform(.93,1.0)); trim_='stone' if style in('stone','dark') else 'stucco'
    def lq(s0,s1,h0,h1,d,m,uv=None,tint=None): quad(L(s0,h0,d),L(s1,h0,d),L(s1,h1,d),L(s0,h1,d),m,uv,tint or tn)
    def lb(s0,s1,h0,h1,d0,d1,m,tint=1.0,bot=True):
        lq(s0,s1,h0,h1,d1,m,None,tint if isinstance(tint,tuple) else (tint,)*3); quad(L(s0,h1,d1),L(s1,h1,d1),L(s1,h1,d0),L(s0,h1,d0),m,None,tint); quad(L(s1,h0,d1),L(s1,h0,d0),L(s1,h1,d0),L(s1,h1,d1),m,None,tint); quad(L(s0,h0,d0),L(s0,h0,d1),L(s0,h1,d1),L(s0,h1,d0),m,None,tint)
        if bot: quad(L(s0,h0,d0),L(s1,h0,d0),L(s1,h0,d1),L(s0,h0,d1),m,None,tint)
    def opening(s0,s1,h0,h1,a0,a1,b0,b1,m,rec,pane,uv=None,ptint=None):
        """Wall cell s0..s1 by h0..h1 with a recessed opening a0..a1 by b0..b1."""
        if a0>s0: lq(s0,a0,h0,h1,0,m)
        if s1>a1: lq(a1,s1,h0,h1,0,m)
        if b0>h0: lq(a0,a1,h0,b0,0,m)
        if h1>b1: lq(a0,a1,b1,h1,0,m)
        quad(L(a0,b0,0),L(a0,b0,-rec),L(a0,b1,-rec),L(a0,b1,0),trim_ ,None,tn); quad(L(a1,b0,-rec),L(a1,b0,0),L(a1,b1,0),L(a1,b1,-rec),trim_,None,tn)
        quad(L(a0,b1,-rec),L(a1,b1,-rec),L(a1,b1,0),L(a0,b1,0),trim_,None,.7); quad(L(a0,b0,0),L(a1,b0,0),L(a1,b0,-rec),L(a0,b0,-rec),trim_,None,.9)
        quad(L(a0,b0,-rec),L(a1,b0,-rec),L(a1,b1,-rec),L(a0,b1,-rec),pane,uv,ptint or (r.random(),r.random(),r.random()))
    gh={'shop':4.1,'pub':4.2,'cafe':4.1,'office':4.8,'house':3.4,'tube':4.6}[ground]; W=width
    if style=='glass': gh=5.0
    fh={'vic':3.25,'stucco':3.5,'stone':3.7,'glass':3.7,'dark':3.6}[style]; nf=max(1,int((height-gh)/fh)); H=gh+nf*fh
    # ---- ground floor
    if style=='glass':
        nb=max(2,round(W/3.0)); bw=W/nb
        for i in range(nb): lq(i*bw+.05,(i+1)*bw-.05,.12,gh-.35,-.25,'shopglass',[(0,0),(bw,0),(bw,gh),(0,gh)],(r.random(),.8,r.random())); lb(i*bw-.06,i*bw+.06,0,gh,-.3,.02,'iron')
        lb(0,W,gh-.35,gh,-.3,.12,'iron'); lb(0,W,0,.12,-.3,0,'stone')
    elif ground in('shop','cafe','pub','tube'):
        col_=r.choice([(.012,.03,.022),(.01,.018,.045),(.10,.012,.014),(.016,.016,.018),(.22,.21,.18),(.035,.075,.06),(.05,.03,.05),(.20,.13,.03),(.03,.055,.09),(.09,.05,.03),(.30,.28,.25),(.055,.07,.04)]) if ground!='pub' else r.choice([(.02,.10,.07),(.12,.02,.02),(.02,.03,.09),(.02,.02,.02)]); 
        if ground=='tube': col_=(.25,.02,.02)
        nb=max(1,round(W/5.6)); bw=W/nb; pc=col_
        lq(0,W,gh-.3,gh,0,base)
        for i in range(nb):
            a,b=i*bw,(i+1)*bw; sid=r.randrange(SHOPS-6) if ground=='shop' else {'cafe':26+r.randrange(2),'pub':28+r.randrange(3),'tube':31}[ground]
            lb(a,a+.32,0,gh-.3,-.35,.10,'paint',pc); lb(b-.32,b,0,gh-.3,-.35,.10,'paint',pc); lb(a,a+.36,gh-1.05,gh-.25,-.1,.2,'paint',pc); lb(b-.36,b,gh-1.05,gh-.25,-.1,.2,'paint',pc)
            v0=1-(sid%16+1)/16; u0=(sid//16)*.5; fa=gh-.95
            lb(a+.36,b-.36,fa,gh-.3,-.1,.12,'paint',pc); quad(L(a+.45,fa+.03,.13),L(b-.45,fa+.03,.13),L(b-.45,gh-.34,.16),L(a+.45,gh-.34,.16),'signs',[(u0,v0),(u0+.5,v0),(u0+.5,v0+1/16),(u0,v0+1/16)],1.0)
            lb(a,b,gh-.32,gh-.2,-.1,.32,'paint',pc)
            if ground=='tube': lq(a+.4,b-.4,0,fa,-1.6,'dark'); quad(L(a+.32,0,0),L(a+.32,0,-1.6),L(a+.32,fa,-1.6),L(a+.32,fa,0),'tile',None,1.0); quad(L(b-.32,0,-1.6),L(b-.32,0,0),L(b-.32,fa,0),L(b-.32,fa,-1.6),'tile',None,1.0); quad(L(a,fa,-1.6),L(b,fa,-1.6),L(b,fa,0),L(a,fa,0),'lamp_w',None,1.0); continue
            ds=a+.32+(bw-.64)*r.choice([.0,.62]); dw=1.15; sr=.55
            # stall riser, glazing, door
            segs=[(a+.32,ds),(ds+dw,b-.32)] if ds>a+.5 else [(ds+dw,b-.32)]
            for (p,q) in segs:
                if q-p<.4: continue
                lb(p,q,0,sr,-.3,-.05,'paint',pc); lq(p,q,sr,fa,-.16,'shopglass',[(0,0),(q-p,0),(q-p,fa-sr),(0,fa-sr)],(sid/32,1.0,r.random()))
                k=max(1,round((q-p)/1.5))
                for j in range(k+1): x=p+(q-p)*j/k; lb(max(p,x-.03),min(q,x+.03),sr,fa,-.2,-.08,'paint',pc,False)
                lb(p,q,fa-.75,fa-.68,-.2,-.08,'paint',pc,False)
            lb(ds,ds+dw,2.25,2.35,-.6,-.3,'paint',pc); lq(ds+.05,ds+dw-.05,.0,2.25,-.6,'door',[(0,0),(1,0),(1,1),(0,1)],(col_[0]*1.2,col_[1]*1.2,col_[2]*1.2)); lq(ds,ds+dw,2.35,fa,-.5,'shopglass',[(0,0),(dw,0),(dw,1),(0,1)],(sid/32,1.0,.5))
            quad(L(ds,0,-.16),L(ds,0,-.6),L(ds,fa,-.6),L(ds,fa,-.16),'paint',None,pc); quad(L(ds+dw,0,-.6),L(ds+dw,0,-.16),L(ds+dw,fa,-.16),L(ds+dw,fa,-.6),'paint',None,pc)
            if ground=='cafe' or (ground=='shop' and r.random()<.35):
                ac=(r.uniform(.05,.5),r.uniform(.04,.2),r.uniform(.03,.2)); e=1.25
                quad(L(a+.3,fa-.42,e),L(b-.3,fa-.42,e),L(b-.3,fa+.05,.1),L(a+.3,fa+.05,.1),'canvas',[(0,0),(bw,0),(bw,1.3),(0,1.3)],ac); quad(L(a+.3,fa-.62,e),L(b-.3,fa-.62,e),L(b-.3,fa-.42,e),L(a+.3,fa-.42,e),'canvas',[(0,0),(bw,0),(bw,.2),(0,.2)],ac); quad(L(b-.3,fa-.42,e),L(a+.3,fa-.42,e),L(a+.3,fa+.04,.1),L(b-.3,fa+.04,.1),'canvas',[(0,0),(bw,0),(bw,1.3),(0,1.3)],ac)
            if r.random()<.55 or ground=='pub':   # hanging sign
                x=b-.18; tubeg(L(x,gh+.35,.05),L(x,gh+.35,1.0),.02,'iron',6); w=A(*(u*.02)); 
                for sg in(1,-1): quad(*( [L(x+.02*sg,gh-.45,.95),L(x+.02*sg,gh-.45,.2),L(x+.02*sg,gh+.28,.2),L(x+.02*sg,gh+.28,.95)] if sg>0 else [L(x-.02,gh-.45,.2),L(x-.02,gh-.45,.95),L(x-.02,gh+.28,.95),L(x-.02,gh+.28,.2)]),'signs',[(u0+.12,v0+.004),(u0+.38,v0+.004),(u0+.38,v0+1/16-.004),(u0+.12,v0+1/16-.004)],1.0)
            if ground=='pub':
                for j in range(3): x=a+(j+.5)*bw/3; inst_add('hanging_basket',*(L(x,gh-1.15,.35)),0,r.uniform(.85,1.1)); lights.append([*(L(x,gh-.1,.5)),1])
        if r.random()<.5: lights.append([*(L(W/2,2.6,1.4)),0])
    elif ground=='office':
        nb=max(2,round(W/3.8)); bw=W/nb; dd=nb//2
        for i in range(nb):
            a=i*bw
            if i==dd: opening(a,a+bw,0,gh,a+.5,a+bw-.5,0,3.3,'stone',.7,'door',None,(.05,.05,.06)); lb(a+.2,a+bw-.2,3.45,3.75,0,.8,'stone')
            else: opening(a,a+bw,0,gh,a+.8,a+bw-.8,1.0,3.9,'stone',.35,'window',[(0,0),(2,0),(2,2),(0,2)]); lb(a+.6,a+bw-.6,.85,1.0,0,.14,'stone')
        for k in range(5): lb(0,W,gh*k/5+.02,gh*k/5+.05,0,.012,'stone',.5,False)
        lb(0,W,gh-.3,gh,0,.25,'stone')
    else: # house
        nb=max(2,round(W/2.6)); bw=W/nb; every=3
        for i in range(nb):
            a=i*bw
            if i%every==every-1: opening(a,a+bw,0,gh,a+bw/2-.5,a+bw/2+.5,.45,2.75,'stucco',.35,'door',None,r.choice([(.02,.05,.12),(.15,.02,.02),(.01,.01,.01),(.02,.09,.05),(.35,.3,.12)])); lb(a+bw/2-.75,a+bw/2+.75,2.85,3.0,0,.35,'stucco'); box_=[lb(a+bw/2-.65,a+bw/2+.65,0,.15*(3-k),0,.3*(k+1),'stone') for k in range(3)]
            else: opening(a,a+bw,0,gh,a+bw/2-.52,a+bw/2+.52,1.05,2.85,'stucco',.16,'window',[(0,0),(1,0),(1,1),(0,1)]); lb(a+bw/2-.62,a+bw/2+.62,.93,1.05,0,.12,'stucco')
        lb(0,W,gh-.18,gh,0,.12,'stucco')
    # ---- upper floors
    if style=='glass':
        nb=max(3,round(W/1.5)); bw=W/nb
        for f in range(nf):
            h=gh+f*fh
            for i in range(nb): lq(i*bw,(i+1)*bw,h+.55,h+fh,0,'window',[(0,0),(1,0),(1,2),(0,2)],(r.random(),r.random(),1.0))
            lb(0,W,h,h+.55,-.05,.03,'iron',.35)
        for i in range(nb+1): lb(i*bw-.035,i*bw+.035,gh,H,0,.16,'iron',.5,False)
    else:
        nb=max(2,round(W/(2.55 if style!='stone' else 2.9))); bw=W/nb; ww=.54 if style!='stone' else .62
        for f in range(nf):
            h=gh+f*fh; wh=[2.15,1.95,1.75,1.45,1.3][min(f,4)] if style!='stone' else 2.2; sill=.75
            for i in range(nb):
                a=i*bw; c=a+bw/2; opening(a,a+bw,h,h+fh,c-ww,c+ww,h+sill,h+sill+wh,base,.17,'window',[(0,0),(1,0),(1,1),(0,1)])
                lb(c-ww-.1,c+ww+.1,h+sill-.12,h+sill,0,.13,trim_)
                if style=='vic': lb(c-ww-.12,c+ww+.12,h+sill+wh,h+sill+wh+.24,0,.035,trim_)
                else:
                    lb(c-ww-.16,c-ww,h+sill,h+sill+wh+.02,0,.06,trim_,1.0,False); lb(c+ww,c+ww+.16,h+sill,h+sill+wh+.02,0,.06,trim_,1.0,False); lb(c-ww-.22,c+ww+.22,h+sill+wh,h+sill+wh+.2,0,.17,trim_)
                if f==0 and style=='stucco':
                    lb(c-ww-.35,c+ww+.35,h+.42,h+.55,0,.6,'stucco'); 
                    for j in range(9): x=c-ww-.3+j*(2*ww+.6)/8; lb(x-.012,x+.012,h+.55,h+1.35,.54,.565,'iron',.2,False)
                    lb(c-ww-.33,c+ww+.33,h+1.33,h+1.38,.52,.58,'iron',.2)
            if f and f%2==0: lb(0,W,h-.1,h+.08,0,.08,trim_)
        lb(0,W,gh,gh+.16,0,.12,trim_); lb(0,W,H,H+.35,-.2,.32,trim_); lb(0,W,H+.35,H+.5,-.2,.42,trim_)
        for i in range(int(W/.6)): lb(i*.6+.1,i*.6+.3,H+.12,H+.35,.3,.4,trim_,1.0,False) if style!='vic' else None
        lq(0,W,H+.5,H+1.2,-.1,base); quad(L(0,H+1.2,-.1),L(W,H+1.2,-.1),L(W,H+1.2,-.4),L(0,H+1.2,-.4),trim_,None,1.0)
        x=W-.25; tubeg(L(x,.1,.09),L(x,H,.09),.05,'iron',6)
    # ---- sides, back, roof
    if style!='glass':
        for f in range(nf+1):
            h=max(.9,gh-2.6) if f==0 else gh+(f-1)*fh+.8
            for i in range(nb):
                if r.random()<.12: continue
                c=(i+.5)*bw; quad(L(c+.5,h,-depth-.015),L(c-.5,h,-depth-.015),L(c-.5,h+1.6,-depth-.015),L(c+.5,h+1.6,-depth-.015),'window',[(0,0),(1,0),(1,1),(0,1)],(r.random(),r.random(),r.random())); lb(c-.6,c+.6,h-.1,h,-depth-.1,-depth,trim_,.8,False); quad(L(c+.6,h-.1,-depth-.1),L(c-.6,h-.1,-depth-.1),L(c-.6,h,-depth-.1),L(c+.6,h,-depth-.1),trim_,None,.8)
        for k in range(2): x=W*(.25+.5*k); tubeg(L(x,0,-depth-.08),L(x,H,-depth-.08),.055,'iron',6)
    top=H+(1.2 if style!='glass' else .4); D=-depth
    quad(L(W,0,0),L(W,0,D),L(W,top,D),L(W,top,0),base if style!='glass' else 'iron',None,tn); quad(L(0,0,D),L(0,0,0),L(0,top,0),L(0,top,D),base if style!='glass' else 'iron',None,tn); quad(L(W,0,D),L(0,0,D),L(0,top,D),L(W,top,D),base if style!='glass' else 'iron',None,tn)
    if style=='glass': quad(L(0,H,0),L(W,H,0),L(W,H,D),L(0,H,D),'concrete',None,.7); lb(W*.2,W*.8,H,H+2.6,D*.8,D*.25,'corr',.8)
    elif roof and style!='stone' and r.random()<.75:
        rh=2.7; quad(L(0,H+.6,-.5),L(W,H+.6,-.5),L(W,H+.6+rh,-1.7),L(0,H+.6+rh,-1.7),'slate'); quad(L(0,H+.6+rh,-1.7),L(W,H+.6+rh,-1.7),L(W,H+.6+rh,D+.2),L(0,H+.6+rh,D+.2),'slate',None,.8); tri(L(W,H+.6,-.5),L(W,H+.6,D),L(W,H+.6+rh,-1.7),base,tn); tri(L(W,H+.6,D),L(W,H+.6+rh,D),L(W,H+.6+rh,-1.7),base,tn); tri(L(0,H+.6,D),L(0,H+.6,-.5),L(0,H+.6+rh,-1.7),base,tn); tri(L(0,H+.6+rh,D),L(0,H+.6,D),L(0,H+.6+rh,-1.7),base,tn)
        for i in range(max(1,nb//2)):
            c=(i*2+1)*bw
            if c+.6>W: continue
            lb(c-.6,c+.6,H+.7,H+2.3,-1.9,-.62,'slate',1.0,False); lq(c-.45,c+.45,H+.95,H+2.1,-.6,'window',[(0,0),(1,0),(1,1),(0,1)],(r.random(),r.random(),r.random())); lb(c-.7,c+.7,H+2.3,H+2.4,-1.9,-.5,'stucco')
        cy=H+.6+rh
        for s in((.5,W-.5) if W>7 else (.5,)):
            lb(s-.45,s+.45,H+.5,cy+1.5,-5.2,-3.4,base,1.0,False)
            for k in range(4): p=L(s,cy+1.5,-3.65-k*.42); tubeg(p,p+UP*.5,.1,'pot',8)
    else: quad(L(0,H+.55,-.4),L(W,H+.55,-.4),L(W,H+.55,D),L(0,H+.55,D),'concrete',None,.75)
    P=[L(0,-.5,-.02),L(W,-.5,-.02),L(W,-.5,D),L(0,-.5,D)]; k=key(np.mean(P,0))
    for i in range(4):
        a,b=P[i],P[(i+1)%4]; h=UP*(min(top,30)+.5); col.setdefault((k,'brick'),[]).extend([np.array([a,b+h,b]),np.array([a,a+h,b+h])])
    c=np.mean(P,0); ex=np.abs(u)*W/2+np.abs(n)*depth/2; occl.append([float(c[0]),float(y0+H/2),float(c[2]),float(ex[0]*2-.8),float(H-.5),float(ex[2]*2-.8)])
    return H
def row(p,n,total,y,styles,grounds,hr=(12,17),wr=(7,13),depth=13,seed=0,first=None):
    """A terrace of buildings along the street."""
    n=A(*n); u=np.cross(UP,n); s=0; k=0; r=random.Random(seed)
    while s<total-.5:
        w=min(total-s,r.uniform(*wr)); 
        if total-s-w<wr[0]*.8: w=total-s
        st=r.choice(styles); g=first if (first and k==1) else r.choice(grounds); st2='stone' if g=='office' and st not in('glass',) else st
        facade((p[0]+u[0]*s,p[1]+u[2]*s),n,w,y,r.uniform(*hr),st2,seed*100+k,g,depth); s+=w; k+=1
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'district.py')).read())
# ================================================================ output
mats={}
def M(n): return mat(n,(.5,.5,.5))
tot=0; chunks=[]; obs=[]
for k,g in sorted(geo.items()):
    vs=[];fs=[];uv=[];mi=[];ms=[];cl=[]; n=0
    for m,(q,t,c) in g.items():
        ms.append(M(m)); q=np.array(q); N=len(q); deg=np.all(q[:,2]==q[:,3],1); vs.append(q.reshape(-1,3)); 
        for i in range(N): fs.append([n+i*4,n+i*4+1,n+i*4+2]+([] if deg[i] else [n+i*4+3]))
        for i in range(N): uv.append(list(t[i])); cl+= [c[i]]*(3 if deg[i] else 4)
        mi+=[len(ms)-1]*N; n+=N*4
    fs=[f if len(f)==4 else f+[-1] for f in fs]
    nm=f'chunk_{k[0]}_{k[1]}'.replace('-','m'); o=mesh_obj(nm,np.concatenate(vs),fs,np.array(uv),ms,mi,False); ca=o.data.color_attributes.new('Color','FLOAT_COLOR','CORNER'); ca.data.foreach_set('color',np.c_[np.array(cl),np.ones(len(cl))].ravel().astype('f4')); o.data.color_attributes.active_color=ca
    tot+=sum(len(p.vertices)-2 for p in o.data.polygons); obs.append(o); chunks.append(nm)
print('WORLD chunks',len(obs),'tris',tot,'rails',len(rails),'inst',{k:len(v) for k,v in inst.items()},'lights',len(lights))
save('assets/blend/london.blend'); export(f'{out}/london.glb',obs)
C=[]; blob=b''
for (k,s),t in col.items():
    a=np.array(t,'f4').reshape(-1,3); C.append({'surface':s,'ofs':len(blob)//4,'n':int(a.size)}); blob+=a.tobytes()
open(f'{out}/collision.bin','wb').write(blob)
json.dump({'collision':C,'rails':rails,'instances':inst,'lights':[[round(float(x),2) for x in l] for l in lights],'spots':spots,'occluders':occl,'lanes':LANES,'walks':WALKS,'signals':SIGNALS},open(f'{out}/london.json','w'))
