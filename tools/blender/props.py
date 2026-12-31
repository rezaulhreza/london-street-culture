"""Street furniture. blender -b -P props.py -- assets/world/props.glb [preview.png]"""
import sys,os,random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from geo import *
av=sys.argv[sys.argv.index('--')+1:]; reset(); O={}; R=random.Random(5)
def P(n): g=Geo(); O[n]=g; return g
BK=(.03,.032,.035)
# ---- street lamp: slim heritage column with a swan neck and a lantern. Faces +z over the road? The arm points to the road (+z).
g=P('lamp_street'); g.lathe([(.16,0),(.16,.12),(.13,.16),(.12,.9),(.135,.94),(.10,1.0),(.065,1.1),(.055,3.0),(.07,3.04),(.055,3.1),(.045,4.9),(.06,4.94),(.02,5.05)],'iron',14)
g.tube([(0,4.7,0),(0,5.25,.02),(0,5.5,.16),(0,5.55,.36),(0,5.46,.52),(0,5.34,.56)],.026,'iron',8); g.tube([(0,4.45,.03),(0,4.6,.25),(0,5.0,.40),(0,5.4,.42)],.012,'iron',6)
g.lathe([(.03,5.36),(.07,5.30),(.17,5.22),(.20,5.13),(.20,5.10)],'iron',18,(0,0,.56)); g.lathe([(.05,4.93),(.12,4.96),(.165,5.03),(.18,5.10)],'lamp_w',18,(0,0,.56))
for k in(1.5,2.2): g.lathe([(.075,k),(.08,k+.03),(.075,k+.06)],'iron',14)
# ---- Thames lamp: cast plinth, two entwined fish, fluted column and a globe
g=P('lamp_thames'); g.box((0,.18,0),(.62,.36,.62),'stone',bev=.03); g.lathe([(.27,.36),(.27,.42),(.22,.47),(.20,.62),(.15,.70)],'iron',18)
for s in(0,1):
    pts=[]; rs=[]
    for i in range(26): t=i/25; a=t*math.pi*2.1+s*math.pi; r=.17*(1-t*.62)+.02; pts.append((r*math.sin(a),.52+t*1.1,r*math.cos(a))); rs.append(.105*(1-t)**.8*(1.0 if t>.08 else .75+t*3)+.018)
    g.tube(pts,rs,'iron',10); a=s*math.pi; hx,hz=.24*math.sin(a),.24*math.cos(a); g.box((hx,.53,hz),(.15,.12,.2),'iron',bev=.05,yaw=a); e=pts[-1]; g.box((e[0],e[1]+.03,e[2]),(.22,.015,.09),'iron',bev=.005,yaw=a)
g.lathe([(.07,1.2),(.055,1.7),(.09,1.74),(.05,1.80),(.045,2.55),(.085,2.60),(.05,2.66),(.11,2.72),(.12,2.76)],'iron',14); g.lathe([(.10,2.76),(.19,2.84),(.225,2.97),(.19,3.10),(.09,3.17)],'lamp_w',18); g.lathe([(.10,3.16),(.12,3.18),(.05,3.24),(.03,3.32),(.045,3.36),(.0,3.42)],'iron',12)
# ---- modern column
g=P('lamp_modern'); g.lathe([(.075,0),(.075,1.2),(.055,1.24),(.05,4.72)],'steel',14); g.lathe([(.10,0),(.10,.015)],'steel',14); g.lathe([(.05,4.72),(.24,4.80),(.25,4.84),(.05,4.90)],'iron',20); g.lathe([(.04,4.70),(.20,4.785),(.21,4.79)],'lamp_w',20)
# ---- bridge lamp with three lanterns
g=P('lamp_bridge'); g.box((0,.55,0),(.46,1.1,.46),'stone',bev=.03); g.box((0,1.12,0),(.54,.08,.54),'stone',bev=.02); g.lathe([(.16,1.16),(.15,1.3),(.09,1.4),(.06,2.0),(.08,2.05),(.05,2.1),(.045,3.55)],'iron_g',14)
def lantern(g,x,y,z):
    g.lathe([(.03,y-.04),(.085,y),(.085,y+.02)],'iron_g',8,(x,0,z)); g.lathe([(.08,y+.02),(.135,y+.34)],'lamp_w',8,(x,0,z)); g.lathe([(.16,y+.34),(.13,y+.38),(.05,y+.48),(.03,y+.50),(.045,y+.54),(0,y+.60)],'iron_g',8,(x,0,z))
lantern(g,0,3.6,0)
for s in(-1,1): g.tube([(0,2.7,0),(s*.18,2.62,0),(s*.38,2.7,0),(s*.44,2.95,0),(s*.44,3.05,0)],.022,'iron_g',8); lantern(g,s*.44,3.08,0)
# ---- crossing beacon
g=P('belisha')
for k in range(9): g.lathe([(.05,k*.3),(.05,k*.3+.3)],'paint',12,col=(.85,.85,.83) if k%2 else (.02,.02,.02),cap=False)
g.lathe([(.06,2.7),(.15,2.8),(.18,2.95),(.15,3.10),(.05,3.18)],'beacon',16)
# ---- bollard
g=P('bollard'); g.lathe([(.10,0),(.10,.05),(.08,.10),(.075,.62),(.10,.66),(.10,.70),(.07,.74),(.07,.82),(.09,.86),(.09,.92),(.05,.99),(0,1.02)],'iron',14); g.lathe([(.0815,.50),(.0805,.58)],'paint',14,col=(.8,.8,.78),cap=False)
# ---- traffic signal. Lamps are separate quads, uv.x = lamp number
def head(g,x,y,z,yaw=0.0):
    h=Geo(); h.box((0,.0,0),(.30,.92,.20),'iron',bev=.03); h.box((0,0,.06),(.52,1.16,.02),'iron',bev=.01)
    for i,yy in enumerate((.29,0,-.29)):
        h.lathe([(.0,.0),(.098,.0),(.10,.008)],'signal',18,(0,yy,-.105),(i/4,0,0),axis='z',cap=False) if 0 else h.add([(0,yy,-.112)]+[(.098*math.cos(a),yy+.098*math.sin(a),-.106) for a in np.linspace(0,2*math.pi,18,False)],[[0,1+(k+1)%18,1+k] for k in range(18)],'signal',((i+.5)/4,0,0))
        n=12; v=[];
        for a in np.linspace(-.35,math.pi+.35,n+1): v+= [(.115*math.cos(a),yy+.115*math.sin(a),-.10),(.115*math.cos(a),yy+.115*math.sin(a)-.01,-.26)]
        h.add(v,[[2*k,2*k+1,2*k+3,2*k+2] for k in range(n)]+[[2*k+2,2*k+3,2*k+1,2*k] for k in range(n)],'iron')
    g.merge(h,yaw=yaw,off=(x,y,z))
g=P('signal'); g.lathe([(.06,0),(.06,3.4),(.03,3.44)],'iron',12); head(g,0,2.75,-.17); g.box((0,1.05,-.09),(.11,.2,.08),'paint',(.75,.6,.05),bev=.02); g.box((.0,1.07,-.135),(.07,.07,.01),'paint',(.05,.05,.05))
# ---- phone box
g=P('phonebox'); RD=(1,1,1); w=.45
g.box((0,.06,0),(.94,.12,.94),'red',bev=.01)
for sx in(-1,1):
    for sz in(-1,1): g.box((sx*(w-.05),1.15,sz*(w-.05)),(.10,2.06,.10),'red',bev=.012)
for yaw in range(4):
    h=Geo(); h.box((0,.26,-w+.045),(.80,.30,.05),'red',bev=.008); h.box((0,2.13,-w+.045),(.80,.10,.05),'red',bev=.008)
    if yaw!=2:
        h.quad((.40,.40,-w+.05),(-.40,.40,-w+.05),(-.40,2.1,-w+.05),(.40,2.1,-w+.05),'boxglass')
        for k in range(9): h.box((0,.40+k*.212,-w+.04),(.80,.018,.03),'red')
        for x in(-.27,.27): h.box((x,1.25,-w+.04),(.018,1.7,.03),'red')
    else: h.box((0,1.25,-w+.05),(.8,1.75,.04),'red')
    h.box((0,2.31,-w+.02),(.88,.24,.10),'red',bev=.01); h.quad((.33,2.25,-w-.034),(-.33,2.25,-w-.034),(-.33,2.37,-w-.034),(.33,2.37,-w-.034),'boxsign',((0,0),(1,0),(1,1),(0,1)))
    g.merge(h,yaw=yaw*math.pi/2)
g.box((0,2.46,0),(.96,.05,.96),'red',bev=.02)
n=8; V=[];F=[]
for i in range(n+1):
    for j in range(n+1): x,z=-1+2*i/n,-1+2*j/n; V.append((x*.44,2.48+.24*(1-x*x)**.5*(1-z*z)**.5 if 1 else 0,z*.44))
F=[[i*(n+1)+j,i*(n+1)+j+1,(i+1)*(n+1)+j+1,(i+1)*(n+1)+j] for i in range(n) for j in range(n)]; g.add(V,F,'red')
g.box((0,1.3,.32),(.34,.62,.16),'iron',bev=.02); g.box((0,1.0,.28),(.6,.03,.22),'steel')
# ---- post box
g=P('postbox'); g.lathe([(.25,0),(.25,.16)],'iron',24); g.lathe([(.235,.16),(.235,1.28),(.27,1.31),(.275,1.36),(.26,1.40),(.20,1.47),(.10,1.52),(0,1.54)],'red',24); g.box((0,1.16,-.232),(.26,.045,.03),'dark',bev=.008); g.box((0,1.205,-.235),(.30,.03,.05),'red',bev=.01); g.box((0,.86,-.232),(.17,.13,.012),'white',bev=.004); g.lathe([(.238,.70),(.238,.72)],'dark',24,cap=False)
# ---- bench: iron ends, timber slats
g=P('bench')
for x in(-.82,.82): g.tube([(x,0,-.24),(x,.40,-.22),(x,.42,.18),(x,.88,.30)],.028,'iron',8); g.tube([(x,0,.26),(x,.40,.18)],.028,'iron',8); g.tube([(x,.42,-.22),(x,.62,-.24),(x,.64,.0),(x,.62,.22)],.022,'iron',8)
for k in range(5): g.box((0,.455,-.20+k*.095),(1.84,.03,.078),'timber',bev=.008)
for k in range(4): y=.54+k*.1; g.box((0,y,.195+k*.031),(1.84,.078,.028),'timber',bev=.008,rot=Matrix.Rotation(.29,3,'X')) 
# ---- bus shelter (open side faces +z, the road)
g=P('busstop')
for x in(-2.0,0,2.0): g.box((x,1.25,-.05),(.07,2.5,.09),'iron',bev=.01)
g.box((0,2.55,.60),(4.4,.09,1.5),'iron',bev=.03); g.box((0,2.50,.60),(4.2,.02,1.3),'lamp_w'); 
for x0,x1 in((-1.95,-.05),(.05,1.95)): g.quad((x0,.35,-.05),(x1,.35,-.05),(x1,2.3,-.05),(x0,2.3,-.05),'boxglass'); g.quad((x1,.35,-.05),(x0,.35,-.05),(x0,2.3,-.05),(x1,2.3,-.05),'boxglass'); [g.box(((x0+x1)/2,y,-.05),(1.9,.04,.05),'iron') for y in(.35,2.3)]
g.box((-.4,.52,.22),(2.6,.05,.28),'red',bev=.02); [g.tube([(x,0,.2),(x,.5,.2)],.03,'iron') for x in(-1.4,.6)]
g.box((2.1,1.3,.62),(.12,1.95,1.25),'iron',bev=.03); g.quad((2.165,.45,1.17),(2.165,.45,.07),(2.165,2.15,.07),(2.165,2.15,1.17),'ads',((0,0),(.25,0),(.25,1),(0,1))); g.quad((2.035,.45,.07),(2.035,.45,1.17),(2.035,2.15,1.17),(2.035,2.15,.07),'ads',((.25,0),(.5,0),(.5,1),(.25,1)))
g.tube([(-2.7,0,1.0),(-2.7,3.0,1.0)],.04,'iron',10); g.box((-2.7,2.72,1.0),(.05,.62,.55),'paint',(.75,.75,.74),bev=.01); [g.quad((-2.7+s*.027,2.43,1.0+s*.26),(-2.7+s*.027,2.43,1.0-s*.26),(-2.7+s*.027,3.01,1.0-s*.26),(-2.7+s*.027,3.01,1.0+s*.26),'stopsign',((0,0),(1,0),(1,1),(0,1))) for s in(1,-1)]
# ---- coffee kiosk with counter and awning
g=P('kiosk'); g.box((0,1.35,0),(3.2,2.7,2.4),'paint',(.02,.055,.05),bev=.05); g.box((0,2.78,0),(3.5,.12,2.7),'iron',bev=.03)
g.quad((-1.25,1.05,1.215),(1.25,1.05,1.215),(1.25,2.15,1.215),(-1.25,2.15,1.215),'shopglass',((0,0),(2.5,0),(2.5,1.1),(0,1.1)),(.83,1,.4)); g.box((0,1.0,1.38),(2.8,.06,.40),'timber',bev=.01); g.add([(-1.5,2.45,1.2),(1.5,2.45,1.2),(1.5,2.12,2.3),(-1.5,2.12,2.3)],[[3,2,1,0]],'canvas',(.55,.10,.05),[[(0,1.2),(3,1.2),(3,0),(0,0)]]); g.add([(-1.5,2.44,1.2),(1.5,2.44,1.2),(1.5,2.11,2.3),(-1.5,2.11,2.3)],[[0,1,2,3]],'canvas',(.45,.09,.05),[[(0,1.2),(3,1.2),(3,0),(0,0)]])
g.quad((-1.4,2.27,1.23),(1.4,2.27,1.23),(1.4,2.62,1.23),(-1.4,2.62,1.23),'signs',((.5,1-11/16),(1,1-11/16),(1,1-10/16),(.5,1-10/16))); 
for s in(-1,1): g.quad((s*1.625,.5,-s*-1.0) if 0 else (s*1.61,.6,s*1.0),(s*1.61,.6,-s*1.0),(s*1.61,2.2,-s*1.0),(s*1.61,2.2,s*1.0),'ads',((.5,0),(.75,0),(.75,1),(.5,1)))
for i in range(6): g.lathe([(.035,1.03),(.045,1.13),(.047,1.14)],'white',10,(-1.0+i*.13,0,1.45))
# ---- station entrance: stairwell with railings and an overthrow sign
g=P('tube'); g.box((0,.5,0),(5.2,1.0,.22),'tile',bev=.01); g.box((0,1.04,0),(5.3,.09,.30),'stone',bev=.02)
for s in(-1,1): g.box((s*2.5,.5,1.7),(.22,1.0,3.4),'tile',bev=.01); g.box((s*2.5,1.04,1.7),(.30,.09,3.5),'stone',bev=.02); g.box((s*2.5,1.6,3.4),(.28,3.2,.28),'iron',bev=.03); lantern(g,s*2.5,3.22,3.4)
g.quad((-2.4,.012,3.3),(2.4,.012,3.3),(2.4,.012,.1),(-2.4,.012,.1),'dark'); g.box((0,2.95,3.4),(4.8,.5,.12),'paint',(.01,.02,.09),bev=.02)
for s,z in((1,3.462),(-1,3.338)): g.quad((-s*2.3,2.76,z),(s*2.3,2.76,z),(s*2.3,3.14,z),(-s*2.3,3.14,z),'signs',((.5,0),(1,0),(1,1/16),(.5,1/16)))
for k in range(8): g.box((0,.012+.0*k,.3+k*.4),(4.7,.02,.05),'nosing')
for s in(-1,1):
    for k in range(3): g.quad((-1.9+k*1.35,.15,-.115),(-2.4+k*1.35,.15,-.115),(-2.4+k*1.35,.9,-.115),(-1.9+k*1.35,.9,-.115),'ads',((k*.25,0),(k*.25+.25,0),(k*.25+.25,1),(k*.25,1)))
# ---- market stall
g=P('stall')
for x in(-1.15,1.15):
    for z in(-.6,.6): g.tube([(x,0,z),(x,2.25+(.15 if z<0 else 0),z)],.022,'steel',8)
g.box((0,.82,0),(2.4,.05,1.25),'wood'); g.box((0,.42,.6),(2.4,.8,.02),'canvas',(.05,.12,.10))
for s,z0,z1 in((1,.0,.95),(-1,-.95,.0)): g.add([(-1.35,2.62,0),(1.35,2.62,0),(1.35,2.22,s*.95),(-1.35,2.22,s*.95)],[[3,2,1,0] if s>0 else [0,1,2,3]],'canvas',(.10,.25,.14),[[(0,1),(2.7,1),(2.7,0),(0,0)]]); g.add([(-1.35,2.61,0),(1.35,2.61,0),(1.35,2.21,s*.95),(-1.35,2.21,s*.95)],[[0,1,2,3] if s>0 else [3,2,1,0]],'canvas',(.07,.18,.10),[[(0,1),(2.7,1),(2.7,0),(0,0)]])
for i in range(5):
    for j in range(2):
        x,z=-.94+i*.47,.28-j*.55; g.box((x,.93,z),(.42,.17,.48),'timber',bev=.008); c=[(.55,.08,.03),(.60,.32,.03),(.12,.30,.04),(.62,.50,.08),(.28,.04,.10),(.35,.45,.08)][(i+j*2)%6]
        for k in range(20): g.lathe([(0,-.045),(.032,-.032),(.046,0),(.032,.032),(0,.045)],'paint',7,(x+R.uniform(-.16,.16),1.03+R.uniform(0,.05),z+R.uniform(-.18,.18)),tuple(v*R.uniform(.8,1.2) for v in c),cap=False)
# ---- planter, wheelie bin, cabinet, rack, bin
g=P('planter'); g.box((0,.27,0),(1.0,.54,1.0),'concrete',bev=.04); g.box((0,.55,0),(.86,.02,.86),'soil')
g=P('bigbin'); g.poly([(-.42,.16),(.42,.16),(.50,1.12),(-.50,1.12)],-.62,.62,'paint','x',(.03,.10,.07)); g.box((0,1.17,.0),(1.32,.08,1.08),'paint',(.02,.07,.05),bev=.035); g.box((0,1.23,-.1),(1.0,.05,.5),'paint',(.02,.07,.05),bev=.02)
for x in(-.5,.5):
    for z in(-.33,.33): g.lathe([(.085,-.025),(.085,.025)],'dark',12,(x,.085,z),axis='x')
for k in(-.4,0,.4): g.box((k,.64,-.485),(.04,.8,.03),'paint',(.025,.09,.06),bev=.01,rot=Matrix.Rotation(-.083,3,'X'))
g=P('utility'); g.box((0,.62,0),(.80,1.2,.38),'paint',(.045,.085,.06),bev=.02); g.box((0,1.24,0),(.86,.05,.44),'paint',(.045,.085,.06),bev=.02); g.box((0,.62,-.19),(.006,1.1,.01),'dark'); [g.box((x,1.0,-.195),(.2,.09,.008),'dark') for x in(-.2,.2)]; g.quad((.33,.35,-.1925),(.02,.35,-.1925),(.02,.75,-.1925),(.33,.75,-.1925),'graffiti',((.25,.5),(.5,.5),(.5,.75),(.25,.75)))
g=P('rack'); g.tube([(0,0,-.34)]+[(0,.55+.2*math.sin(a),-.34+.0+.2*(1-math.cos(a))) for a in np.linspace(0,math.pi/2,6)]+[(0,.55+.2*math.sin(a),.34-.2*(1-math.cos(a))) for a in np.linspace(math.pi/2,0,6)]+[(0,0,.34)],.026,'metal',10); [g.lathe([(.06,0),(.06,.012)],'metal',12,(0,0,z)) for z in(-.34,.34)]
g=P('bin'); g.lathe([(.21,0),(.23,.03),(.24,.80),(.26,.82),(.26,.88)],'iron',20); g.lathe([(.27,1.06),(.27,1.12),(.18,1.20),(0,1.24)],'iron',20); [g.box((.24*math.sin(a),.97,.24*math.cos(a)),(.05,.2,.05),'iron',yaw=a) for a in np.arange(4)*math.pi/2+.78]; g.lathe([(.2,.80),(.2,.86)],'dark',20); [g.lathe([(.243,y),(.246,y+.012),(.243,y+.024)],'gold',20,cap=False) for y in(.68,.74)]
# ---- cone, barrier, trolley
g=P('cone'); g.box((0,.02,0),(.37,.04,.37),'paint',(.02,.02,.02),bev=.012); g.lathe([(.14,.04),(.115,.16)],'paint',18,col=(.72,.12,.01),cap=False); g.lathe([(.115,.16),(.084,.31)],'paint',18,col=(.82,.82,.80),cap=False); g.lathe([(.084,.31),(.066,.40)],'paint',18,col=(.72,.12,.01),cap=False); g.lathe([(.066,.40),(.05,.47)],'paint',18,col=(.82,.82,.80),cap=False); g.lathe([(.05,.47),(.026,.58),(.018,.59)],'paint',18,col=(.72,.12,.01))
g=P('barrier'); OR=(.75,.16,.01)
for y in(.35,.62,.92): g.box((0,y,0),(2.0,.09,.05),'paint',OR,bev=.02)
for x in(-.96,-.5,0,.5,.96): g.box((x,.62,0),(.05,.72,.045),'paint',OR,bev=.015)
for k in range(5): g.box((-.8+k*.4,.785,-.0),(.2,.16,.03),'paint',(.82,.82,.8) if k%2 else (.6,.02,.02),bev=.004)
g.box((0,.785,0),(1.95,.17,.025),'paint',(.8,.8,.78)); [g.box((x,.08,0),(.10,.10,.62),'paint',(.02,.02,.02),bev=.02) for x in(-.72,.72)]; [g.box((x,.2,0),(.06,.3,.05),'paint',OR,bev=.01) for x in(-.72,.72)]
g=P('trolley')
for s in(-1,1): g.tube([(s*.24,.16,-.42),(s*.24,.22,.40),(s*.25,1.0,.50)],.013,'metal',6); g.tube([(s*.22,.92,.46),(s*.18,.86,-.44),(s*.17,.48,-.38),(s*.21,.42,.36),(s*.22,.92,.46)],.007,'metal',5)
g.tube([(-.26,1.0,.5),(.26,1.0,.5)],.016,'red',8)
for t in np.linspace(0,1,12):
    z=-.44+.9*t; w=.18+.04*t; y1=.86+.06*t; y0=.48-.06*t; g.tube([(-w,y1,z),(-w*.97,y0,z*.86),(w*.97,y0,z*.86),(w,y1,z)],.0035,'metal',4)
for k in range(5): f=k/5; z=-.44+.06*f; g.tube([(-.18,.48+f*.38,-.38-.06*f),(.18,.48+f*.38,-.38-.06*f)],.0035,'metal',4); [g.tube([(s*(.175+.005*f),.48+f*.38,-.38-.06*f),(s*(.215+.005*f),.42+f*.5,.36+.1*f)],.0035,'metal',4) for s in(-1,1)]
for x,z in((-.24,-.42),(.24,-.42),(-.24,.40),(.24,.40)): g.lathe([(.055,-.014),(.055,.014)],'dark',12,(x,.055,z),axis='x'); g.tube([(x,.06,z),(x,.18,z)],.012,'metal',6)
# ---- statue of a naval officer, low detail because it stands 32 m up
g=P('statue'); g.lathe([(.26,0),(.24,.4),(.22,.95),(.27,1.0),(.25,1.35),(.17,1.48),(.07,1.53),(.10,1.60),(.105,1.70),(.06,1.80),(0,1.82)],'stone',12); g.box((0,1.82,0),(.42,.06,.17),'stone',bev=.03); g.box((0,1.88,0),(.26,.10,.12),'stone',bev=.04); [g.tube([(s*.25,1.42,0),(s*.31,1.1,.03),(s*.24,.86,-.08)],.06,'stone',7) for s in(-1,1)]
# ---- cars of the big wheel and its rim
g=P('eye_rim'); RR=36.0; n=96
ring=lambda r,z:[(r*math.cos(2*math.pi*k/n),r*math.sin(2*math.pi*k/n),z) for k in range(n)]
for r,z,t in((RR,-1.1,.22),(RR,1.1,.22),(RR-2.3,0,.26)): g.tube(ring(r,z),t,'white',8,closed=True)
for k in range(n):
    a,b=2*math.pi*k/n,2*math.pi*(k+.5)/n; p=lambda r,a,z:(r*math.cos(a),r*math.sin(a),z); g.tube([p(RR,a,-1.1),p(RR-2.3,b,0)],.07,'white',4); g.tube([p(RR,a,1.1),p(RR-2.3,b,0)],.07,'white',4); g.tube([p(RR,a,-1.1),p(RR,a,1.1)],.07,'white',4)
    if k%3==0: [g.tube([p(RR-2.3,a,0),p(1.3,a+s*.5,s*2.6)],.035,'steel',4) for s in(-1,1)]
g.lathe([(1.5,-3.2),(1.5,3.2)],'white',24,axis='z'); g.lathe([(2.1,2.4),(2.1,2.9)],'white',24,axis='z'); g.lathe([(2.1,-2.9),(2.1,-2.4)],'white',24,axis='z')
g=P('eye_pod'); prof=[(0,-3.9),(.7,-3.75),(1.35,-3.2),(1.75,-2.2),(1.9,-1.0),(1.9,1.0),(1.75,2.2),(1.35,3.2),(.7,3.75),(0,3.9)]; g.lathe(prof,'podglass',20,axis='z',cap=False)
for z in(-2.6,-.9,.9,2.6): r=1.93 if abs(z)<1.5 else 1.67; g.tube([(r*math.cos(a),r*math.sin(a),z) for a in np.linspace(0,2*math.pi,24,False)],.06,'white',5,closed=True)
g.box((0,-1.25,0),(2.6,.3,5.6),'white',bev=.1); 
# ---- hanging basket
g=P('hanging_basket'); g.lathe([(.05,-.42),(.16,-.36),(.21,-.22),(.22,-.20)],'dark',12); [g.tube([(.2*math.sin(a),-.2,.2*math.cos(a)),(0,.18,0)],.004,'iron',3) for a in(0,2.1,4.2)]
for k in range(170):
    a,q=R.uniform(0,6.28),R.uniform(.05,.33); y=-.17+.16*(1-(q/.33)**2)-(R.uniform(0,.35) if q>.24 else 0); c=R.choice([(.05,.16,.03),(.04,.13,.03),(.06,.20,.04),(.62,.05,.12),(.55,.06,.32),(.75,.55,.60)]); s=R.uniform(.022,.045); e=A(R.uniform(-1,1),R.uniform(-1,1),R.uniform(-1,1)); e/=np.linalg.norm(e); f=np.cross(e,A(.3,.8,.5)); f/=np.linalg.norm(f); o=A(q*math.sin(a),y,q*math.cos(a)); g.add([o-e*s-f*s,o+e*s-f*s,o+e*s+f*s,o-e*s+f*s],[[0,1,2,3],[3,2,1,0]],'paint',c)
# ---- London plane tree: recursive limbs and leaf cards
def tree(seed):
    r=random.Random(seed); wood=Geo(); tips=[]
    def limb(p,d,L,rad,lv):
        n=5; pts=[p]; rs=[rad]; q=A(*p); d=d/np.linalg.norm(d)
        for i in range(n): d=d+A(r.uniform(-1,1),r.uniform(-.4,.7),r.uniform(-1,1))*(.10 if lv==0 else .20); d/=np.linalg.norm(d); q=q+d*L/n; pts.append(tuple(q)); rs.append(rad*(1-.42*(i+1)/n))
        wood.tube(pts,rs,'bark',[12,8,6,4][lv])
        if lv>=2: tips.extend([(pts[k],d) for k in(2,3,4,5)])
        if lv<3:
            k0=[4,3,3][lv]+r.randrange(2)
            for j in range(k0): i=n if j==0 else r.randrange(2 if lv else 4,n+1); a=j*2*math.pi/k0+r.uniform(-.5,.5); up=[.95,.55,.25][lv]; nd=A(math.sin(a),up,math.cos(a))*.9+d*.55; limb(pts[i],nd,L*r.uniform(.60,.78) if lv else L*r.uniform(.72,.92),rs[i]*.72,lv+1)
    limb((0,-.1,0),A(0,1,0),3.6,.27,0); return wood,tips
wood,tips=tree(11); O['tree']=wood; wood.lathe([(.46,-.1),(.36,.10),(.29,.45)],'bark',12,cap=False)
UVC=[(0,0,.5,.5),(.5,0,1,.5),(0,.5,.5,1),(.5,.5,1,1)]
def leaves(g,tips,num,size,rr):
    c0=np.mean([t[0] for t in tips],0)
    for k in range(num):
        p,d=tips[rr.randrange(len(tips))]; o=A(*p)+A(rr.uniform(-1,1),rr.uniform(-.7,.7),rr.uniform(-1,1))*size*.85; e=A(rr.uniform(-1,1),rr.uniform(-.35,.35),rr.uniform(-1,1)); e/=np.linalg.norm(e); f=np.cross(e,A(rr.uniform(-1,1),rr.uniform(-1,1),rr.uniform(-1,1))); f/=np.linalg.norm(f); s=size*rr.uniform(.7,1.15)
        dist=np.linalg.norm((o-c0)/A(4.2,3.4,4.2)); b=.42+.62*min(1,dist)+rr.uniform(-.08,.08); y=rr.uniform(.9,1.1); u=UVC[rr.randrange(4)]
        g.add([o-e*s-f*s,o+e*s-f*s,o+e*s+f*s,o-e*s+f*s],[[0,1,2,3]],'leaf',(b*y,b,b*.8,min(1,.3+dist)),[[(u[0],u[1]),(u[2],u[1]),(u[2],u[3]),(u[0],u[3])]])
g=P('tree_leaf'); leaves(g,tips,1500,.42,random.Random(2)); g=P('tree_leaf_far'); leaves(g,tips,230,1.05,random.Random(3))
obs=[]
for i,(n,g) in enumerate(O.items()):
    o=g.build(n)
    if 'leaf' in n:   # soft normals that point out of the crown
        c=Vector((0,0,5.0)); o.data.normals_split_custom_set([tuple(((o.data.vertices[l.vertex_index].co-c).normalized()+Vector((0,0,.35))).normalized()) for l in o.data.loops])
    obs.append(o)
print('PROPS',{o.name:sum(len(p.vertices)-2 for p in o.data.polygons) for o in obs})
save('assets/blend/props.blend'); export(av[0],obs)
