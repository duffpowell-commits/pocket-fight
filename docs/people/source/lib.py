"""Work on a MakeHuman base head (CC0): load, clean, shape, render grey."""
import bpy,bmesh,numpy as np,math
import os
C=os.path.join(os.path.dirname(os.path.abspath(__file__)),'base','')
def clear(): bpy.ops.wm.read_factory_settings(use_empty=True)
def load(name,keep=None):
    """the base meshes as objects by name ('base' = skin, 'high-poly' = eyes), in metres, z up, facing -y"""
    V=[];T=[];O={};cur=None
    for l in open(C+('woman' if 'woman' in name else 'man')+'.obj'):
        a=l.split()
        if not a: continue
        if a[0]=='o': cur=O.setdefault(a[1],[len(V),[]])
        elif a[0]=='v': V.append(tuple(map(float,a[1:4])))
        elif a[0]=='vt': T.append(tuple(map(float,a[1:3])))
        elif a[0]=='f': cur[1].append([tuple(int(k)-1 for k in q.split('/')) for q in a[1:]])
    out={}; st=sorted((v[0],k) for k,v in O.items())+[(len(V),None)]
    for (s0,k),(s1,_) in zip(st,st[1:]):
        F=O[k][1]; me=bpy.data.meshes.new(name+'.'+k); me.from_pydata(V[s0:s1],[],[[q[0]-s0 for q in f] for f in F]); u=me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv',np.array([T[q[1]] for f in F for q in f],np.float32).ravel()); o=bpy.data.objects.new(name+'.'+k,me); bpy.context.scene.collection.objects.link(o); out[k]=o
    return out
def co(o): a=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',a); return a.reshape(-1,3).astype(float)
def setco(o,a): o.data.vertices.foreach_set('co',np.asarray(a,np.float32).ravel()); o.data.update()
def crop(o,z):
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<z],context='VERTS'); bm.to_mesh(o.data); bm.free()
def mat(name,col,rough=.55,emit=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; return m
def grey(objs,target,out,size=520,dist=1.05,views=(('front',0),('three',38),('side',90)),sub=1,mats=None):
    s=bpy.context.scene; g=mat('g',(.62,.60,.58)); s.render.engine='CYCLES'; s.cycles.samples=24; s.cycles.use_denoising=False; s.render.resolution_x=s.render.resolution_y=size; s.view_settings.view_transform='Standard'
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.58,.62,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55
    for o in objs:
        if mats is None or o.name not in mats: o.data.materials.clear(); o.data.materials.append(g)
        else: o.data.materials.clear(); o.data.materials.append(mats[o.name])
        for p in o.data.polygons: p.use_smooth=True
        if sub and not o.modifiers: m=o.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=sub
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); s.collection.objects.link(cam); s.camera=cam; cam.data.lens=85; cam.data.sensor_width=36
    L=bpy.data.objects.new('l',bpy.data.lights.new('l','AREA')); s.collection.objects.link(L); L.data.energy=16; L.data.size=.7; r=[]
    from mathutils import Vector
    T=Vector(target)
    for nm,a in views:
        a=math.radians(a); d=Vector((-math.sin(a),-math.cos(a),0)); cam.location=T+d*dist+Vector((0,0,.02)); cam.rotation_euler=(T-cam.location).to_track_quat('-Z','Y').to_euler(); sd=Vector((-d.y,d.x,0)); L.location=T+d*.75-sd*-.55+Vector((0,0,.65)); L.rotation_euler=(T-L.location).to_track_quat('-Z','Y').to_euler(); s.render.filepath=f'{out}_{nm}.png'; bpy.ops.render.render(write_still=True); r.append(s.render.filepath)
    from PIL import Image
    im=Image.new('RGB',(size*len(r),size)); [im.paste(Image.open(p).convert('RGB'),(size*i,0)) for i,p in enumerate(r)]; im.save(out+'.png')
