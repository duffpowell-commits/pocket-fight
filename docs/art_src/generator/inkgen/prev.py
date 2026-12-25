"""Quick look at a head (or whole pet): python3 prev.py 1[,2] [whole]. Painted skin only, no fur. ~25 s each."""
import sys,time,math; from render import *; from animals import blend; import t4; from t4 import M; from creature import smooth
from PIL import Image; from mathutils import Vector
lin_=lambda c: np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def one(k,whole=False,res=560,spp=10):
    t0=time.time(); names,q=M[k]; q=dict(q); seed=q.pop('seed'); [q.pop(z,None) for z in('yaw','pitch')]; g=blend(names,**q); g['extra']['tailside']=0; g['frame']['sway']=0
    c=Creature(g,yaw=0,pitch=-3,step=0,seed=seed); b=c.b
    if whole: P=np.concatenate([np.r_[t['Q']-np.maximum(t['w'],t['h'])[:,None],t['Q']+np.maximum(t['w'],t['h'])[:,None]] for t in b.tubes]); lo,hi,vx=P.min(0)-.04,P.max(0)+.04,.0085
    else: lo,hi,vx=c.hc-c.hs*np.array([1.9,1.7,2.1]),c.hc+c.hs*np.array([2.6,1.7,2.7]),.0048
    V,F=b.mesh(lo,hi,vx); V=smooth(V,F,6)
    a,b_,d=V[F[:,0]],V[F[:,1]],V[F[:,2]]; fn=np.cross(b_-a,d-a); N=np.zeros_like(V); [np.add.at(N,F[:,j],fn) for j in range(3)]; N=nrm(N)
    if np.mean([b.f(p) for p in (V+N*.004)[::199]])<0: N=-N; F=F[:,::-1]
    o=analyse(c,V,N,seed) if 'clay' not in sys.argv else dict(col=np.full((len(V),3),.42)); print('mesh+paint',len(V),round(time.time()-t0,1),flush=True)
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
    addmesh('skin',V,F,o['col'],mat('skin',.75,spec=.2))
    for e in c.eyes: eye(e,g['head'],g['pal'])
    q_=np.concatenate([np.r_[t['Q']-.05,t['Q']+.05] for t in c.hard.tubes]); hv,hf_=c.hard.mesh(q_.min(0)-.02,q_.max(0)+.02,.0085); addmesh('hard',hv,hf_[:,::-1],np.full((len(hv),3),.36),mat('h',.6,spec=.2))
    if any(z.startswith('wing') for z in sys.argv):
        import wings as WG; WG.texture('/tmp/wt.png'); tx=np.asarray(Image.open('/tmp/wt.png').convert('RGB'),float)/255.; tx=lin_(tx); t_=float([z for z in sys.argv if z.startswith('wing')][0][4:] or 0)
        for sd in (1,-1):
            Vw,Nw,Uw,Fw,_=WG.build(c,sd,t_); tn_=lin_(WG.tint(c,sd,seed)); Cw=tn_*tx[np.clip((Uw[:,1]*1024).astype(int),0,1023),np.clip((Uw[:,0]*1024).astype(int),0,1023)] if 'clay' not in sys.argv else np.full((len(Vw),3),.42); addmesh('w',Vw,Fw,Cw,mat('w',.8,spec=.2))
        print('wing tris',len(Fw))
    sc.render.engine='CYCLES'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.max_bounces=2; sc.render.resolution_x=sc.render.resolution_y=res; sc.view_settings.view_transform='Standard'
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.62,.70,.85,1); w.node_tree.nodes['Background'].inputs[1].default_value=.35 if 'clay' in sys.argv else .75
    l=bpy.data.lights.new('s','SUN'); l.energy=2.6; l.angle=.12; lo_=bpy.data.objects.new('s',l); sc.collection.objects.link(lo_); lo_.rotation_euler=(math.radians(38),math.radians(28),math.radians(60))
    cam=bpy.data.cameras.new('c'); cam.lens=85; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; ims=[]
    ctr=c.hc+c.hs*np.array([.35,0,.35]) if not whole else V.mean(0)+np.array([0,0,.05]); D=(c.hs*4.6 if not whole else (3.0 if k=='6' else 2.3))*85/36
    for az,el in ((0,3),(-42,6),(-90,2)) if not whole else ((-90,4),(-42,8),(180-49+180,23)) if 'game' in sys.argv else ((-90,4),(-40,8),(-140,18)):
        a_,e_=math.radians(az),math.radians(el); d_=np.array([math.cos(e_)*math.cos(a_),math.cos(e_)*math.sin(a_),math.sin(e_)]); co.location=Vector(ctr+d_*D); co.rotation_euler=(-Vector(d_)).to_track_quat('-Z','Y').to_euler(); sc.render.filepath=f'/tmp/pv_{k}_{az}.png'; bpy.ops.render.render(write_still=True); ims.append(Image.open(sc.render.filepath).convert('RGB'))
    im=Image.new('RGB',(res*3,res)); [im.paste(q_,(i*res,0)) for i,q_ in enumerate(ims)]; im.save(f'/tmp/pv_{k}.png'); print('ok',round(time.time()-t0,1))
if __name__=='__main__':
    one(sys.argv[1],'whole' in sys.argv)
