"""Mesh builder for props and vehicles. Game space, Y up, front is -Z. Parts carry a material name and a colour."""
from bl import *
A=lambda *v:np.array(v,float)
class Geo:
    def __init__(s): s.v=[];s.f=[];s.m=[];s.c=[];s.uv=[];s.n=0;s.names=[]
    def add(s,v,f,m,col=(1,1,1),uv=None):
        v=np.asarray(v,float).reshape(-1,3)
        if m not in s.names: s.names.append(m)
        s.v.append(v); s.f+= [[i+s.n for i in q] for q in f]; s.m+=[s.names.index(m)]*len(f); s.c+=[tuple(col)+((1,) if len(col)==3 else ())]*len(f)
        s.uv+= uv if uv is not None else [[(0,0),(1,0),(1,1),(0,1)][:len(q)] if len(q)<=4 else [(0,0)]*len(q) for q in f]; s.n+=len(v); return s
    def lathe(s,prof,m,n=16,o=(0,0,0),col=(1,1,1),axis='y',cap=True):
        P=[]; 
        for (r,y) in prof:
            for k in range(n): a=2*math.pi*k/n; q=(r*math.sin(a),y,r*math.cos(a)); q={'y':q,'x':(y,q[2],q[0]),'z':(q[0],q[2],-y) if 0 else (q[0],-q[2],y)}[axis]; P.append([q[i]+o[i] for i in range(3)])
        f=[[i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k] for i in range(len(prof)-1) for k in range(n)]
        if cap:
            if prof[-1][0]>1e-4: f.append([(len(prof)-1)*n+k for k in range(n)])
            if prof[0][0]>1e-4: f.append([k for k in range(n)][::-1])
        return s.add(P,f,m,col)
    def tube(s,pts,r,m,n=8,col=(1,1,1),closed=False):
        P=np.array(pts,float); N=len(P); rs=np.broadcast_to(np.asarray(r,float),(N,)); T=np.gradient(P,axis=0) if not closed else np.roll(P,-1,0)-np.roll(P,1,0); T/=np.linalg.norm(T,axis=1)[:,None]
        u=np.cross(T[0],A(0,1,0) if abs(T[0][1])<.9 else A(1,0,0)); V=[]
        for i in range(N):
            u=u-T[i]*(u@T[i]); u/=np.linalg.norm(u); w=np.cross(T[i],u)
            for k in range(n): a=2*math.pi*k/n; V.append(P[i]+(u*math.cos(a)+w*math.sin(a))*rs[i])
        f=[[i*n+k,i*n+(k+1)%n,((i+1)%N)*n+(k+1)%n,((i+1)%N)*n+k] for i in range(N if closed else N-1) for k in range(n)]
        if not closed: f+=[[k for k in range(n)][::-1],[(N-1)*n+k for k in range(n)]]
        return s.add(V,f,m,col)
    def box(s,c,d,m,col=(1,1,1),bev=.0,yaw=0.0,rot=None,seg=2,uvs=None):
        """Box with centre c, size d and rounded edges."""
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1.0)
        for v in bm.verts: v.co=Vector((v.co.x*d[0],v.co.y*d[1],v.co.z*d[2]))
        if bev>0: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=min(bev,min(d)*.49),segments=seg,affect='EDGES',profile=.5)
        R=rot if rot is not None else Matrix.Rotation(yaw,3,'Y'); bm.verts.ensure_lookup_table(); bm.normal_update()
        v=[(R@x.co)+Vector(c) for x in bm.verts]; f=[[x.index for x in q.verts] for q in bm.faces]; bm.free(); return s.add([tuple(x) for x in v],f,m,col)
    def quad(s,a,b,c,d,m,uv=((0,0),(1,0),(1,1),(0,1)),col=(1,1,1)): return s.add([a,b,c,d],[[0,1,2,3]],m,col,[list(uv)])
    def poly(s,pts,z0,z1,m,axis='z',col=(1,1,1),bev=0.0):
        """Extruded outline. Points are (x,y) for axis z, (z,y) for axis x, (x,z) for axis y."""
        n=len(pts); P=lambda q,e:{'z':(q[0],q[1],e),'x':(e,q[1],q[0]),'y':(q[0],e,q[1])}[axis]
        ar=sum(pts[i][0]*pts[(i+1)%n][1]-pts[(i+1)%n][0]*pts[i][1] for i in range(n)); 
        if (ar<0)!=(axis!='z'): pts=pts[::-1]
        v=[P(q,z0) for q in pts]+[P(q,z1) for q in pts]; f=[[i for i in range(n)][::-1],[n+i for i in range(n)]]+[[i,(i+1)%n,n+(i+1)%n,n+i] for i in range(n)]
        return s.add(v,f,m,col)
    def merge(s,g,M=None,yaw=0.0,off=(0,0,0),scale=1.0):
        for v,name in ((np.concatenate(g.v) if g.v else np.zeros((0,3)),None),):
            c,q=math.cos(yaw),math.sin(yaw); w=v*scale; w=np.stack([w[:,0]*c+w[:,2]*q,w[:,1],-w[:,0]*q+w[:,2]*c],1)+np.array(off)
            for i,n in enumerate(g.names):
                idx=[k for k,m in enumerate(g.m) if m==i]
                if n not in s.names: s.names.append(n)
                s.f+=[[a+s.n for a in g.f[k]] for k in idx]; s.m+=[s.names.index(n)]*len(idx); s.c+=[g.c[k] for k in idx]; s.uv+=[g.uv[k] for k in idx]
            s.v.append(w); s.n+=len(w)
        return s
    def build(s,name,ang=40,fix=True):
        me=bpy.data.meshes.new(name); V=g2b(np.concatenate(s.v)); me.from_pydata([tuple(x) for x in V],[],s.f)
        for n in s.names: me.materials.append(mat(n))
        me.polygons.foreach_set('material_index',s.m); uv=me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv',np.array([c for q in s.uv for c in q],'f4').ravel())
        ca=me.color_attributes.new('Color','FLOAT_COLOR','CORNER'); ca.data.foreach_set('color',np.array([s.c[i] for i,q in enumerate(s.f) for _ in q],'f4').ravel()); me.color_attributes.active_color=ca
        me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
        bm=bmesh.new(); bm.from_mesh(me); 
        for e in bm.edges: e.smooth=not(len(e.link_faces)!=2 or e.calc_face_angle(0)>math.radians(ang))
        if fix: pass
        bm.to_mesh(me); bm.free(); me.update(); return o
def arc(c,r,a0,a1,n,plane='xy'):
    o=[]
    for i in range(n+1): a=math.radians(a0+(a1-a0)*i/n); p,q=r*math.cos(a),r*math.sin(a); o.append(tuple(np.array(c)+{'xy':(p,q,0),'zy':(0,q,p),'xz':(p,0,q)}[plane]))
    return o
