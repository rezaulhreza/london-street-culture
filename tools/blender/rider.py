"""Builds a BMX rider: cloth-simulated clothes, helmet, caps, skinned to the shared skeleton.
blender -b -P rider.py -- <npz dir> <out dir> <preview.png> <rider|rider_b>"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bl import *; import mhlib as mh
from mathutils.kdtree import KDTree
from mathutils import noise
tmp,out,prev,name=sys.argv[sys.argv.index('--')+1:][:4]
reset(); d=np.load(f'{tmp}/{name}.npz'); H=1.79; s=H/d['v'][:,1].max()
J=d['j']*s; B={b:i for i,b in enumerate(mh.BONES)}
V=d['v']*s; W=d['w']; part=d['part']; F=d['f']; UV=d['uv']
tv,tf,tw=d['tights_v']*s,d['tights_f'],d['tights_w']; bv,bf=d['body_v']*s,d['body_f']
kd=KDTree(len(tv)); [kd.insert(v,i) for i,v in enumerate(tv)]; kd.balance()
def weights_for(o,mode=None):
    vs=np.array([v.co for v in o.data.vertices]); gv=np.stack([vs[:,0],vs[:,2],-vs[:,1]],-1); WW=np.zeros((len(gv),len(mh.BONES)))
    if mode is not None: WW[:,B[mode]]=1
    else:
        for i,p in enumerate(gv):
            for co,k,dist in kd.find_n(p,6): WW[i]+=tw[k]/(dist+.004)**2
        WW/=WW.sum(1,keepdims=True)
    for i,b in enumerate(mh.BONES):
        g=o.vertex_groups.new(name=b)
        for k in np.nonzero(WW[:,i]>.02)[0]: g.add([int(k)],float(WW[k,i]),'REPLACE')
def submesh(v,f,keep):
    ids=sorted({i for q in f[keep] for i in q if i>=0}); m={a:b for b,a in enumerate(ids)}
    return v[ids],[[m[i] for i in q if i>=0] for q in f[keep]],ids
body=mesh_obj('collider',bv,bf); body.modifiers.new('c','COLLISION'); body.collision.thickness_outer=.004; body.collision.damping=.6
def normals(v,f):
    n=np.zeros_like(v); q=np.array([x[:3] for x in f]); c=np.cross(v[q[:,1]]-v[q[:,0]],v[q[:,2]]-v[q[:,0]]); 
    for k in range(3): np.add.at(n,q[:,k],c)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
arm=lambda w:sum(w[:,B[b]] for b in('armL','foreL','armR','foreR')); hand=lambda w:w[:,B['handL']]+w[:,B['handR']]
legs=lambda w:sum(w[:,B[b]] for b in('thighL','shinL','thighR','shinR','footL','footR','toeL','toeR'))
def garment(nm,keepv,offs,pin,grow,frames,mt,tris):
    keep=np.array([all(keepv[i] for i in q) for q in tf]); v,f,ids=submesh(tv,tf,keep); n=normals(v,f); 
    if (n*(v-v.mean(0))).sum()<0: n=-n
    o=mesh_obj(nm,v+n*offs[ids][:,None],f,None,[mt])
    # planar cylinder uv in metres for the cloth weave
    uv=o.data.uv_layers.new(name='UVMap')
    for p in o.data.polygons:
        for l in p.loop_indices:
            c=o.data.vertices[o.data.loops[l].vertex_index].co; uv.data[l].uv=((math.atan2(c.x,-c.y) if abs(c.x)<.24 else c.y*4)*.25,c.z)
    g=o.vertex_groups.new(name='pin')
    for k,i in enumerate(ids):
        if pin[i]>0: g.add([k],float(pin[i]),'REPLACE')
    sub=o.modifiers.new('s','SUBSURF'); sub.levels=1; sub.render_levels=1; apply_mods(o)
    c=o.modifiers.new('cloth','CLOTH'); cs=c.settings; cs.vertex_group_mass='pin'; cs.shrink_min=-grow; cs.mass=.35; cs.tension_stiffness=22; cs.compression_stiffness=9; cs.shear_stiffness=6; cs.bending_stiffness=.35; cs.quality=6; cs.air_damping=3; cs.pin_stiffness=1.0
    c.collision_settings.distance_min=.006; c.collision_settings.use_self_collision=False; c.point_cache.frame_end=frames
    for fr in range(1,frames+1): bpy.context.scene.frame_set(fr)
    apply_mods(o); o.vertex_groups.clear()
    sm=o.modifiers.new('sm','SMOOTH'); sm.factor=.5; sm.iterations=3
    dc=o.modifiers.new('d','DECIMATE'); nt=sum(len(p.vertices)-2 for p in o.data.polygons); dc.ratio=min(1,tris/nt); apply_mods(o); 
    o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons)); return o
def trim(o,co,no,near=None,rib=0,grow=0.0,to=None):
    """Cuts the cloth on a plane and removes the side the normal points to. rib adds a ribbed band on the cut edge."""
    bm=bmesh.new(); bm.from_mesh(o.data); co=Vector(g2b(np.array(co,float))); no=Vector(g2b(np.array(no,float))).normalized()
    ok=lambda p:near is None or (p-Vector(g2b(np.array(near[0],float)))).length<near[1]
    gm=[g for g in bm.verts[:]+bm.edges[:]+bm.faces[:] if ok(g.co if isinstance(g,bmesh.types.BMVert) else (g.verts[0].co if isinstance(g,bmesh.types.BMEdge) else g.calc_center_median()))]
    bmesh.ops.bisect_plane(bm,geom=gm,plane_co=co,plane_no=no,dist=1e-5)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if (v.co-co).dot(no)>1e-4 and ok(v.co)],context='VERTS')
    ed=[e for e in bm.edges if e.is_boundary and all(abs((v.co-co).dot(no))<2e-4 and ok(v.co) for v in e.verts)]
    if rib and ed:
        c=sum((v.co for e in ed for v in e.verts),Vector())/(2*len(ed)); prev=ed
        for k,(dz,sc) in enumerate(((.003,1.035),(rib*.5,1.02),(rib,1.0+grow),(rib,.93+grow))):
            r=bmesh.ops.extrude_edge_only(bm,edges=prev); vs=[g for g in r['geom'] if isinstance(g,bmesh.types.BMVert)]; prev=[g for g in r['geom'] if isinstance(g,bmesh.types.BMEdge)]
            d0=[(v.co-co).dot(no) for v in vs]; pv=[1,1.035,1.02,1.0+grow][k]
            for v,q in zip(vs,d0): rad=v.co-c-no*(v.co-c).dot(no); v.co=c+no*((co-c).dot(no)+dz)+rad*(sc/pv)
        prev=[]
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons))
def box_patch(src,planes,pick,off,nm,mt):
    """A pocket with straight edges: a copy of the cloth, cut by planes, then raised."""
    bm=bmesh.new(); bm.from_mesh(src.data)
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if not pick(f.calc_center_median(),f.normal)],context='FACES')
    for co,no in planes: bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=Vector(co),plane_no=Vector(no),clear_outer=True)
    bmesh.ops.triangulate(bm,faces=bm.faces[:]); bm.normal_update(); nn={v:v.normal.copy() for v in bm.verts}
    r=bmesh.ops.extrude_face_region(bm,geom=bm.faces[:]); 
    for v in [g for g in r['geom'] if isinstance(g,bmesh.types.BMVert)]: v.co+=v.normal*off if v.normal.length>.5 else Vector()
    me=bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free(); me.materials.append(mt); o=bpy.data.objects.new(nm,me); bpy.context.scene.collection.objects.link(o)
    b=o.modifiers.new('b','BEVEL'); b.width=.003; b.segments=2; b.limit_method='ANGLE'; b.angle_limit=1.0; apply_mods(o); o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons)); return o
def patch(src,test,off,nm,mt):
    """A pocket: a raised copy of part of the cloth."""
    bm=bmesh.new(); bm.from_mesh(src.data); bm.normal_update()
    for f in [f for f in bm.faces if not test(f.calc_center_median(),f.normal)]: bm.faces.remove(f)
    for v in [v for v in bm.verts if not v.link_faces]: bm.verts.remove(v)
    g=bmesh.ops.solidify(bm,geom=bm.faces[:],thickness=-off)
    me=bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free(); me.materials.append(mt); o=bpy.data.objects.new(nm,me); bpy.context.scene.collection.objects.link(o); return o
def band(nm,center,axis,r,h,mt,squash=1.0,n=40):
    """Ribbed cuff or hem."""
    axis=np.array(axis,float); axis/=np.linalg.norm(axis); a=np.cross(axis,[0,0,1]); a/=np.linalg.norm(a); b=np.cross(axis,a); vs=[];fs=[]
    prof=[(-.5,1.0),(-.42,1.07),(.42,1.07),(.5,1.0)]
    for (t,k) in prof:
        for i in range(n):
            x=2*math.pi*i/n; rr=r*k*(1+.012*(i%2)); vs.append(center+axis*t*h+a*math.cos(x)*rr+b*math.sin(x)*rr*squash)
    for j in range(len(prof)-1):
        for i in range(n): fs.append([j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i])
    return mesh_obj(nm,np.array(vs),fs,None,[mt])
top=mat('cloth_top',(.09,.10,.11),.9); bot=mat('cloth_bottom',(.22,.21,.16),.88); rib=mat('cloth_top',(.09,.10,.11))
hipy,neck=J[B['thighL']][1],J[B['neck']]; y=tv[:,1]; xs=np.abs(tv[:,0])
wristL=np.linalg.norm(tv-J[B['handL']],axis=1); wristR=np.linalg.norm(tv-J[B['handR']],axis=1); wr=np.minimum(wristL,wristR)
elb=np.minimum(np.linalg.norm(tv-J[B['foreL']],axis=1),np.linalg.norm(tv-J[B['foreR']],axis=1))
a_=arm(tw); h_=hand(tw); l_=legs(tw); allo={}
near_neck=np.linalg.norm((tv-neck)[:,[0,2]],axis=1)
ishood=(h_<.25)&(y>hipy-.085)&(l_<1.01); hem=np.clip(1-(y-(hipy-.01))/.04,0,1)*(a_<.3); cuff=np.clip(1-(wr-.02)/.04,0,1)
collar=np.clip((y-(neck[1]-.005))/.03,0,1)*(near_neck<.12)
off=np.where(a_>.4,.022,.030)*(1-.75*np.maximum(np.maximum(hem*.15,cuff),collar))
def run_all():
    hd=garment('hoodie',ishood,off,np.clip(np.maximum(np.maximum(hem,cuff),collar),0,1),.075,26,top,7000)
    trim(hd,[0,hipy+.012,0],[0,-1,0],rib=.062,grow=.0,near=([0,hipy,0],.27))
    for sd in 'LR':
        ax=J[B['hand'+sd]]-J[B['fore'+sd]]; ax/=np.linalg.norm(ax); q=J[B['hand'+sd]]-ax*.045; trim(hd,q,ax,near=(q,.13),rib=.055,grow=-.33)
    zp=hipy+.05; pk=box_patch(hd,[((0,0,zp),(0,0,-1)),((0,0,zp+.17),(0,0,1)),((.145,0,zp+.03),(1,0,.32)),((-.145,0,zp+.03),(-1,0,.32))],lambda c,n:c.y>.02 and abs(c.x)<.2 and zp-.05<c.z<zp+.22,.006,'pocket',top)
    # hood lying on the back of the neck
    vs=[];fs=[];nu,nv=36,14
    for i in range(nu+1):
        t=(i/nu-.5)*math.radians(300)
        for k in range(nv):
            p=2*math.pi*k/nv; back=(1+math.cos(t))/2; R=.098+.018*back; rr=.030+.034*back**1.5
            cx,cz=math.sin(t)*R,math.cos(t)*R*1.05
            u=rr*math.cos(p); w=rr*1.25*math.sin(p); wob=.006*noise.noise(Vector((t*3,p*2,0)))
            vs.append([cx+math.sin(t)*(u+wob),neck[1]+.012-.035*back+w*.8+.028*(1-back)-.045*(1-back)**3,neck[2]+.012+cz+math.cos(t)*(u+wob)])
    for i in range(nu):
        for k in range(nv): fs.append([i*nv+k,i*nv+(k+1)%nv,(i+1)*nv+(k+1)%nv,(i+1)*nv+k])
    hood=mesh_obj('hood',np.array(vs),fs,None,[top]); hood.modifiers.new('s','SUBSURF').levels=1; apply_mods(hood)
    allo['hoodie']=join([hd,pk,hood],'hoodie')
    # oversized T-shirt
    sleeve=np.where(a_>.5,elb,9); fore=tw[:,B['foreL']]+tw[:,B['foreR']]
    ist=(fore<.6)&(h_<.05)&(y>hipy-.085)&(l_<1.01); te=garment('tee',ist,np.where(a_>.4,.028,.03)*(1-.8*collar),collar,.05,24,top,5000); allo['tee']=te
    trim(te,[0,hipy+.012,0],[0,-1,0],near=([0,hipy,0],.27),rib=.13,grow=.05)
    for sd in 'LR':
        ax=J[B['fore'+sd]]-J[B['arm'+sd]]; ax/=np.linalg.norm(ax); q=J[B['fore'+sd]]-ax*.045; trim(te,q,ax,near=(q,.15))
    so=te.modifiers.new('so','SOLIDIFY'); so.thickness=.003; so.offset=0; apply_mods(te)
    # trousers
    ank=np.minimum(np.linalg.norm(tv-J[B['footL']],axis=1),np.linalg.norm(tv-J[B['footR']],axis=1)); footw=sum(tw[:,B[b]] for b in('footL','footR','toeL','toeR'))
    isl=(y<hipy+.035)&(footw<.8)&(a_<.1)&(h_<.1); waist=np.clip((y-(hipy-.02))/.04,0,1); ac=np.clip(1-(y-(J[B['footL']][1]-.0))/.045,0,1)
    cg=garment('cargo',isl,.030*(1-.75*waist)*(1-.45*ac)*np.where(y>hipy-.05,.45,1),np.clip(np.maximum(waist,ac),0,1),.07,26,bot,6500)
    ky=J[B['shinL']][1]; pks=[]; ay=J[B['footL']][1]
    def ankles(o,rib):
        for sd in 'LR': q=np.array([J[B['foot'+sd]][0],ay+.012,J[B['foot'+sd]][2]]); trim(o,q,[0,-1,0],near=(q,.16),rib=rib,grow=-.06)
    ankles(cg,.035)
    for sx in(-1,1):
        x0=J[B['thighL']][0] if J[B['thighL']][0]*sx>0 else J[B['thighR']][0]; yc=-J[B['shinL']][2]-.0
        for z0,z1,of,nm in((ky+.09,ky+.26,.011,'cp'),(ky+.225,ky+.275,.018,'cf')):
            pks.append(box_patch(cg,[((0,0,z0),(0,0,-1)),((0,0,z1),(0,0,1)),((0,yc+.075,0),(0,1,0)),((0,yc-.075,0),(0,-1,0))],lambda c,n,sx=sx:(c.x-x0)*sx>.02 and z0-.05<c.z<z1+.05,of,nm,bot))
    allo['cargo']=join([cg]+pks,'cargo')
    allo['jeans']=garment('jeans',isl,.016*(1-.6*waist),np.clip(np.maximum(waist,ac),0,1),.035,22,bot,5000); ankles(allo['jeans'],0)
run_all()
for o in allo.values(): weights_for(o)
# head wear
hc=V[(part==0)&(W[:,B['head']]>.9)]; top_y=hc[:,1].max(); cz=(hc[:,2].min()+hc[:,2].max())/2+.012; hw=np.abs(hc[:,0]).max(); hd=(hc[:,2].max()-hc[:,2].min())/2
def shell(nm,scale,cut,mt,thick,n=(48,28)):
    vs=[];fs=[];cyy=top_y-.082
    for j in range(n[1]+1):
        ph=j/n[1]*math.pi*.5*1.32
        for i in range(n[0]):
            th=2*math.pi*i/n[0]; x,z=math.sin(th),math.cos(th); yy=math.cos(ph)*(.088*scale); rr=math.sin(min(ph,math.pi/2)) if ph<math.pi/2 else 1-.10*(ph-math.pi/2)
            e=1+.04*math.cos(2*th); low=cut(x,z)
            vs.append([x*rr*(.083*scale+.0)*1.0,max(cyy+yy*1.02,low),cz+z*rr*(.104*scale)*e])
        for i in range(n[0]):
            if j<n[1]: fs.append([j*n[0]+i,j*n[0]+(i+1)%n[0],(j+1)*n[0]+(i+1)%n[0],(j+1)*n[0]+i])
    o=mesh_obj(nm,np.array(vs),fs,None,[mt]); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0004); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()
    if thick: m=o.modifiers.new('so','SOLIDIFY'); m.thickness=thick; m.offset=1; b=o.modifiers.new('bv','BEVEL'); b.width=.003; b.segments=2; b.limit_method='ANGLE'; apply_mods(o)
    return o
hm=mat('helmet',(.025,.027,.03),.35); dark=mat('helmet_in',(.01,.01,.01),.9); strap=mat('strap',(.02,.02,.02),.8)
cyy=top_y-.082
he=shell('helmet',1.10,lambda x,z:cyy-(.0 if z<-.25 else .035*min(1,(z+.25)*2.2)),hm,.016)
cut=[]
for x0,z0,ln in((0,-.045,.05),(.035,-.03,.045),(-.035,-.03,.045),(0,.04,.05),(.036,.045,.045),(-.036,.045,.045)):
    bpy.ops.mesh.primitive_cylinder_add(radius=.0085,depth=.2,vertices=16,location=(x0,-(cz+z0),top_y+.02)); c=bpy.context.object; c.scale=(1,ln/.017,1); cut.append(c)
for sx in(-1,1):
    for z0 in(-.02,.035): bpy.ops.mesh.primitive_cylinder_add(radius=.008,depth=.09,vertices=16,location=(sx*.1,-(cz+z0),cyy+.045),rotation=(0,math.pi/2+sx*.45,0)); cut.append(bpy.context.object)
cj=join(cut,'cut'); bo=he.modifiers.new('b','BOOLEAN'); bo.object=cj; bo.operation='DIFFERENCE'; bo.solver='EXACT'; apply_mods(he); bpy.data.objects.remove(cj)
lin=shell('lining',1.085,lambda x,z:cyy+.004-(.0 if z<-.25 else .03*min(1,(z+.25)*2.2)),dark,0)
def tube(nm,pts,r,mt,n=8,flat=1.0):
    pts=[np.array(p,float) for p in pts]; vs=[];fs=[]
    for i,p in enumerate(pts):
        t=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]; t/=np.linalg.norm(t); a=np.cross(t,[0,0,1.0] if abs(t[2])<.9 else [1,0,0]); a/=np.linalg.norm(a); b=np.cross(t,a)
        for k in range(n): q=2*math.pi*k/n; vs.append(p+a*math.cos(q)*r+b*math.sin(q)*r*flat)
    for i in range(len(pts)-1):
        for k in range(n): fs.append([i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k])
    return mesh_obj(nm,np.array(vs),fs,None,[mt])
chin=hc[hc[:,1]<top_y-.19]; cy=chin[:,1].min()+.01 if len(chin) else top_y-.23
st=[tube('st',[[sx*(hw+.006),cyy-.02,cz-.02],[sx*(hw-.002),cyy-.07,cz-.02],[sx*.055,cy+.012,cz-.035],[sx*.02,cy-.012,cz-.045],[0,cy-.014,cz-.046]],.007,strap,flat=.25) for sx in(-1,1)]
allo['helmet']=join([he,lin]+st,'helmet')
capm=mat('cap',(.05,.06,.09),.85); cp=shell('cap',1.045,lambda x,z:cyy+.012,capm,0)
vs=[];fs=[]
for i in range(17):
    t=(i/16-.5)*math.radians(150)
    for k in range(6): r=k/5; vs.append([math.sin(t)*(.086+.004*r),cyy+.014-.012*r-.016*(abs(math.sin(t))**2)*r+.004*(1-r),cz-math.cos(t)*(.104+.068*r*math.cos(t*.62))])
for i in range(16):
    for k in range(5): fs.append([i*6+k,i*6+k+1,(i+1)*6+k+1,(i+1)*6+k])
br=mesh_obj('brim',np.array(vs),fs,None,[capm]); m=br.modifiers.new('so','SOLIDIFY'); m.thickness=.004; apply_mods(br); allo['cap']=join([cp,br],'cap')
be=shell('beanie',1.06,lambda x,z:cyy-.012,mat('beanie',(.35,.12,.05),.95),.004); bb=[]
for k in range(1): bb.append(band('bb',np.array([0,cyy+.008,cz]),[0,1,0],.0895,.045,mat('beanie'),squash=1.23,n=72))
allo['beanie']=join([be]+bb,'beanie')
for k in('helmet','cap','beanie'): weights_for(allo[k],'head')
# body parts that stay visible
m0=mat('rider_skin',img=f'{out}/{name}_d.png',nimg=f'{out}/{name}_n.jpg',alpha=True,rough=.55)
wa=W
def sub(nm,keepf):
    v,f,ids=submesh(V,F,keepf); o=mesh_obj(nm,v,f,UV[keepf],[m0]); w=W[ids]
    for i,b in enumerate(mh.BONES):
        g=o.vertex_groups.new(name=b)
        for k in np.nonzero(w[:,i]>.02)[0]: g.add([int(k)],float(w[k,i]),'REPLACE')
    allo[nm]=o
fp=part[F[:,0]]; vis=(W[:,B['head']]+W[:,B['neck']]+W[:,B['handL']]+W[:,B['handR']]+W[:,B['foreL']]+W[:,B['foreR']]+.9*(W[:,B['armL']]+W[:,B['armR']])>.5)
sub('skin',np.isin(fp,[0,4,5])&(vis[F[:,0]]|(fp>0))); sub('hair',fp==2); hy=np.array([V[[i for i in q if i>=0],1].max() for q in F]); sub('hair_under',(fp==2)&(hy<cyy+.012)); sub('shoes',fp==3)
handf=(fp==0)&np.array([all((W[i,B['handL']]+W[i,B['handR']])>.6 for i in q if i>=0) for q in F]); v,f,ids=submesh(V,F,handf); n=normals(v,f); c=np.sign(v[:,0])
gl=mesh_obj('gloves',v+n*.0022*(1 if (n*(v-np.where(v[:,:1]>0,v[v[:,0]>0].mean(0),v[v[:,0]<0].mean(0)))).sum()>0 else -1),f,None,[mat('glove',(.03,.03,.03),.7)]); allo['gloves']=gl; weights_for(gl)
ra=bpy.data.armatures.new('rig'); r=bpy.data.objects.new('rig',ra); bpy.context.scene.collection.objects.link(r); select(r); bpy.ops.object.mode_set(mode='EDIT'); EB=[]
for i,b in enumerate(mh.BONES):
    e=ra.edit_bones.new(b); e.head=g2b(J)[i]; e.tail=g2b(J)[i]+np.array([0,0,.08]); EB.append(e)
    if mh.PARENT[i]>=0: e.parent=EB[mh.PARENT[i]]
bpy.ops.object.mode_set(mode='OBJECT')
for o in allo.values(): o.parent=r; mo=o.modifiers.new('arm','ARMATURE'); mo.object=r
bpy.data.objects.remove(body)
print('TRIS',{k:sum(len(p.vertices)-2 for p in o.data.polygons) for k,o in allo.items()})
export(f'{out}/{name}.glb',[r]+list(allo.values()),skins=True); save(f'assets/blend/{name}.blend')
for k in('tee','jeans','cap','beanie'): allo[k].hide_render=True
h=J[B['handR']]; preview(prev.replace('.png','_h.png'),(g2b(h)+np.array([.25,.42,.12])),g2b(h)-np.array([0,0,.07]),(700,900),lens=60)
allo['hair'].hide_render=True
preview(prev,(1.0,2.6,1.45),(0,0,.95),(700,900),lens=42); preview(prev.replace('.png','_b.png'),(-1.3,-2.3,1.6),(0,0,.95),(700,900),lens=42)
for k in('tee','jeans','beanie'): allo[k].hide_render=False
for k in('hoodie','cargo','helmet'): allo[k].hide_render=True
preview(prev.replace('.png','_c.png'),(1.0,2.6,1.45),(0,0,.95),(700,900),lens=42)
