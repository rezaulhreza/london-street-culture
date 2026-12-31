"""Step 2 of 2: rigs, reduces and exports the pedestrians. blender -b -P people.py -- <npz dir> <out dir> <preview.png>"""
import sys,os,glob; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bl import *; import mhlib as mh
tmp,out,prev=sys.argv[sys.argv.index('--')+1:][:3]
ONLY=sys.argv[sys.argv.index('--')+4:]
H={'commuter_m':1.82,'commuter_f':1.68,'jacket_m':1.8,'jacket_m2':1.75,'shirt_m':1.79,'elder_m':1.71,'tee_m':1.84,'tee_f':1.67,'tee_f2':1.62,'jog_f':1.7,'work_m':1.76,'long_m':1.86,'elder_f':1.6}
H={k:v for k,v in H.items() if not ONLY or k in ONLY}; reset(); allo=[]; reports=[]
def rig_obj(name,J):
    a=bpy.data.armatures.new(name+'_rig'); o=bpy.data.objects.new(name+'_rig',a); bpy.context.scene.collection.objects.link(o); select(o); bpy.ops.object.mode_set(mode='EDIT')
    B=[]; jb=g2b(J)
    for i,b in enumerate(mh.BONES):
        e=a.edit_bones.new(b); e.head=jb[i]; e.tail=jb[i]+np.array([0,0,.08]); B.append(e)
        if mh.PARENT[i]>=0: e.parent=B[mh.PARENT[i]]
    bpy.ops.object.mode_set(mode='OBJECT'); return o
def weights(o,W):
    for i,b in enumerate(mh.BONES):
        g=o.vertex_groups.new(name=b)
        nz=np.nonzero(W[:,i]>.01)[0]
        for k in nz: g.add([int(k)],float(W[k,i]),'REPLACE')
for n,(name,h) in enumerate(H.items()):
    d=np.load(f'{tmp}/{name}.npz'); s=h/d['v'][:,1].max(); v=d['v']*s; J=d['j']*s
    m=mat(name,img=f'{out}/{name}_d.png',alpha=True,rough=.75); r=rig_obj(name,J); obs=[]; o=None
    for lod,tris in(('near',6500),('mid',2200),('far',760)):
        o=mesh_obj(f'{name}_{lod}',v,d['f'],d['uv'],[m]); weights(o,d['w']); nt=sum(len(p.vertices)-2 for p in o.data.polygons)
        x=o.modifiers.new('dec','DECIMATE'); x.ratio=min(1,tris/nt); x.use_collapse_triangulate=True; 
        apply_mods(o); o.parent=r; mo=o.modifiers.new('arm','ARMATURE'); mo.object=r; obs.append(o); reports.append(f'{name}_{lod}:{len(o.data.polygons)}')
    export(f'{out}/{name}.glb',[r]+obs,skins=True)
    r.location=(n*.85,0,0); obs[1].hide_render=True; obs[2].location=(.4,-1.3,0)
print(' '.join(reports)); save('assets/blend/people_%s.blend'%(ONLY[0] if ONLY else 'all')); c=(len(H)-1)*.425; preview(prev,(c+1.2,6.2,1.7),(c,0,.95),(1100,620),lens=40)
