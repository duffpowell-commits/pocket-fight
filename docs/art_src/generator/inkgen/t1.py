import sys,time,numpy as np
from animals import *; from animals import _mix,_w; from creature import Creature
import bpy
sys.argv
def pure(n): return {k:dict(A[n][k]) for k in ('frame','head','coat','pat','pal')}
def quick(g,out,**kw):
    t=time.time(); c=Creature(g,**kw); V,F=c.meshes(); print(out,V.shape,round(time.time()-t,1))
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    def add(V,F,col,rough=.6):
        m=bpy.data.meshes.new('m'); m.from_pydata(V.tolist() if len(V)<100 else V,[],F); m.polygons.foreach_set('use_smooth',[True]*len(F)); o=bpy.data.objects.new('o',m); sc.collection.objects.link(o)
        mt=bpy.data.materials.new('x'); mt.use_nodes=True; b=mt.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; m.materials.append(mt); return o
    add(V,F,(.55,.5,.45))
    if c.hard.tubes:
        a=np.concatenate([t['Q'] for t in c.hard.tubes]); v,f=c.hard.mesh(a.min(0)-.06,a.max(0)+.06,.005); add(v,f,(.05,.04,.04),.3)
    for e in c.eyes:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=e['r'],location=e['c'],segments=48,ring_count=24); o=bpy.context.object
        mt=bpy.data.materials.new('e'); mt.use_nodes=True; mt.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.02,.02,.02,1); mt.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.1; o.data.materials.append(mt)
    from rig import stage
    stage(sc,V,out,res=700,spp=24)
if __name__=='__main__':
    for n in sys.argv[1:]: quick(pure(n),f'/home/user/wm/t_{n}.png')
