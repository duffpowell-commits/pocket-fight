import bpy,math,numpy as np
from mathutils import Vector
def stage(sc,V,out,res=900,spp=64,az=-52,el=9,lens=70,film=True,margin=1.12,resy=None,frame=None):
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.use_adaptive_sampling=True; sc.cycles.adaptive_threshold=.03
    sc.cycles.max_bounces=5; sc.cycles.diffuse_bounces=2; sc.cycles.glossy_bounces=2; sc.cycles.transparent_max_bounces=6
    sc.render.resolution_x=res; sc.render.resolution_y=resy or res; sc.render.film_transparent=film
    sc.view_settings.view_transform='Khronos PBR Neutral'
    sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
    V=np.asarray(V); lo,hi=V.min(0),V.max(0)
    a,e=math.radians(az),math.radians(el); d=np.array([math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e)])
    r=np.array([-math.sin(a),math.cos(a),0]); u=np.cross(d,r); 
    S=V[::max(1,len(V)//4000)]; pr=S@r; pu=S@u
    ar=(resy or res)/res; T0=lens/36; ctr=S.mean(0); dist=3.0
    for _ in range(25):                                  # frame it in true perspective
        q=S-ctr; dep=dist-q@d; X=(q@r)/dep*T0; Y=(q@u)/dep*T0
        cx,cy=(X.max()+X.min())/2,(Y.max()+Y.min())/2; ctr=ctr+(r*cx+u*cy)*dist/T0
        ext=max(X.max()-X.min(),(Y.max()-Y.min())/ar)*margin
        if frame is None: dist*=1+(ext-1)*.7
        else: dist=frame*T0
    span=dist/T0
    cam=bpy.data.cameras.new('c'); cam.lens=lens; cam.sensor_width=36; cam.sensor_fit='HORIZONTAL'; o=bpy.data.objects.new('c',cam); sc.collection.objects.link(o); sc.camera=o
    o.location=Vector(ctr+d*dist); o.rotation_euler=(Vector(ctr)-o.location).to_track_quat('-Z','Y').to_euler()
    def area(pos,size,power,col):
        l=bpy.data.lights.new('l','AREA'); l.size=size; l.energy=power; l.color=col; q=bpy.data.objects.new('l',l); sc.collection.objects.link(q); q.location=Vector(ctr+np.asarray(pos)); q.rotation_euler=(Vector(ctr)-q.location).to_track_quat('-Z','Y').to_euler()
    rr=r; k=span/1.6
    area((d*1.6-rr*1.7+np.array([0,0,2.2]))*k,1.3*k,115*k*k,(1,.93,.82))
    area((-d*1.9+rr*1.7+np.array([0,0,1.5]))*k,1.2*k,170*k*k,(.62,.80,1.0))
    area((-d*1.7-rr*2.0+np.array([0,0,.9]))*k,1.0*k,60*k*k,(1,.75,.5))
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.50,.60,.78,1); w.node_tree.nodes['Background'].inputs[1].default_value=.42
    # ground: catches the shadow only
    if film:
        m=bpy.data.meshes.new('g'); g=12; m.from_pydata([(-g,-g,0),(g,-g,0),(g,g,0),(-g,g,0)],[],[(0,1,2,3)]); go=bpy.data.objects.new('g',m); sc.collection.objects.link(go); go.is_shadow_catcher=True
    sc.render.filepath=out; bpy.ops.render.render(write_still=True)
