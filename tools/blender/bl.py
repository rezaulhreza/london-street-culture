"""Small helpers shared by the Blender scripts. Game space is Y up, -Z forward. Blender space is Z up."""
import bpy,bmesh,math,numpy as np,os
from mathutils import Vector,Matrix
def g2b(v): v=np.asarray(v,float); return np.stack([v[...,0],-v[...,2],v[...,1]],-1)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name,rgb=(.5,.5,.5),rough=.6,metal=0.0,img=None,nimg=None,alpha=False,emit=None):
    m=bpy.data.materials.get(name)
    if m: return m
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*rgb,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if emit: b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=1
    if img:
        t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(img),check_existing=True)
        m.node_tree.links.new(t.outputs['Color'],b.inputs['Base Color'])
        if alpha: m.node_tree.links.new(t.outputs['Alpha'],b.inputs['Alpha'])
    if nimg:
        t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(nimg),check_existing=True); t.image.colorspace_settings.name='Non-Color'
        n=m.node_tree.nodes.new('ShaderNodeNormalMap'); m.node_tree.links.new(t.outputs['Color'],n.inputs['Color']); m.node_tree.links.new(n.outputs['Normal'],b.inputs['Normal'])
    return m
def mesh_obj(name,v,f,uv=None,mats=None,mi=None,smooth=True,game=True):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(x) for x in (g2b(v) if game else v)],[],[[i for i in q if i>=0] for q in f]); 
    if uv is not None:
        l=me.uv_layers.new(name='UVMap'); vi=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',vi); uv=np.asarray(uv); l.data.foreach_set('uv',(uv[vi] if uv.ndim==2 else np.concatenate([uv[k][:sum(i>=0 for i in q)] for k,q in enumerate(f)])).ravel())
    for m in mats or []: me.materials.append(m)
    if mi is not None: me.polygons.foreach_set('material_index',mi)
    me.polygons.foreach_set('use_smooth',[smooth]*len(me.polygons)); me.update()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def select(*obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]
def apply_mods(o):
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg)
    o.modifiers.clear(); o.data=me; return o
def export(path,obs,skins=False,image='NONE'):
    select(*obs)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(path),export_format='GLB',use_selection=True,export_apply=not skins,export_skins=skins,export_animations=False,export_image_format=image,export_tangents=True,export_yup=True,export_vertex_color='ACTIVE' ,export_all_influences=False)
def join(obs,name):
    select(*obs); bpy.ops.object.join(); o=bpy.context.view_layer.objects.active; o.name=name; o.data.name=name; return o
def preview(path,cam,look,size=(1200,700),lens=50,hdr=None,sun=3.0):
    sc=bpy.context.scene; c=bpy.data.cameras.new('c'); c.lens=lens; o=bpy.data.objects.new('cam',c); sc.collection.objects.link(o); o.location=cam
    d=Vector(look)-Vector(cam); o.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); sc.camera=o
    l=bpy.data.lights.new('s','SUN'); l.energy=sun; l.angle=.05; lo=bpy.data.objects.new('sun',l); v=Vector(look)-Vector(cam); lo.rotation_euler=(v.normalized()+Vector((-v.y,v.x,0)).normalized()*.7+Vector((0,0,-.8))).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(lo)
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
    if hdr:
        t=w.node_tree.nodes.new('ShaderNodeTexEnvironment'); t.image=bpy.data.images.load(os.path.abspath(hdr)); w.node_tree.links.new(t.outputs[0],w.node_tree.nodes['Background'].inputs[0])
    else: w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.6,.68,1)
    for e in('BLENDER_EEVEE','BLENDER_EEVEE_NEXT'):
        try: sc.render.engine=e; break
        except TypeError: pass
    sc.render.resolution_x,sc.render.resolution_y=size; sc.render.filepath=os.path.abspath(path); sc.view_settings.view_transform='AgX'
    bpy.ops.render.render(write_still=True); bpy.data.objects.remove(o); bpy.data.objects.remove(lo)
def save(path): bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(path),compress=True)
