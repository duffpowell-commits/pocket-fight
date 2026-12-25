import bpy,sys,time,numpy as np,math,warnings; warnings.filterwarnings('ignore')
from creature import Creature; from coat import *; from rig import stage; from sdf import nrm
def mat(name,rough,attr='col',coat=0.,spec=.5,sss=0.,sheen=0.,emi=0.):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; a=nt.nodes.new('ShaderNodeAttribute'); a.attribute_name=attr
    nt.links.new(a.outputs['Color'],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.12; b.inputs['Specular IOR Level'].default_value=spec
    b.inputs['Subsurface Weight'].default_value=sss; b.inputs['Subsurface Radius'].default_value=(.02,.008,.004); b.inputs['Subsurface Scale'].default_value=1.
    if emi: nt.links.new(a.outputs['Color'],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=emi
    return m
def addmesh(name,V,F,C,m,smooth=True):
    F=np.asarray(F); me=bpy.data.meshes.new(name); k=F.shape[1]; me.vertices.add(len(V)); me.vertices.foreach_set('co',np.asarray(V,np.float32).ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.ravel().astype(np.int32)); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,k,dtype=np.int32)); me.update(calc_edges=True)
    me.polygons.foreach_set('use_smooth',np.full(len(F),smooth)); a=me.attributes.new('col','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[C,np.ones(len(C))].astype(np.float32).ravel()); me.materials.append(m)
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def addhair(P,C,rad,m,tip=.15):
    n,k,_=P.shape; h=bpy.data.hair_curves.new('h'); h.add_curves([k]*n); h.attributes['position'].data.foreach_set('vector',P.ravel())
    r=h.attributes.get('radius') or h.attributes.new('radius','FLOAT','POINT'); t=np.linspace(0,1,k); r.data.foreach_set('value',(np.asarray(rad).reshape(-1,1)*(1-(1-tip)*t**1.5)[None]).astype(np.float32).ravel())
    a=h.attributes.new('col','FLOAT_COLOR','POINT'); sh=(.62+.50*t)[None,:,None]; cc=np.concatenate([np.clip(C[:,None]*sh,0,1),np.ones((n,k,1))],2); a.data.foreach_set('color',cc.astype(np.float32).ravel()); h.materials.append(m)
    o=bpy.data.objects.new('h',h); bpy.context.scene.collection.objects.link(o)
def eye(e,h,pl,glow=.10):
    n=200; r=e['r']; th=np.r_[np.linspace(0,1.3,150),np.linspace(1.32,np.pi,20)]; f=np.linspace(0,2*np.pi,n,endpoint=False); d,u=e['d'],nrm(e['up']-(e['up']@e['d'])*e['d']); rt=np.cross(d,u)
    T,Fy=np.meshgrid(th,f,indexing='ij'); X=(np.cos(T)[...,None]*d+np.sin(T)[...,None]*(np.cos(Fy)[...,None]*rt+np.sin(Fy)[...,None]*u)); V=e['c']+X.reshape(-1,3)*r
    a,b=np.sin(T)*np.cos(Fy)*np.sign(np.cos(T)+1e-9),np.sin(T)*np.sin(Fy); rad=np.where(np.cos(T)>0,np.sin(T),2)
    iris=h.get('iris',.97); c1=lin(pl['eye']); c=np.ones(T.shape+(3,))*lin('efe6d6'); q=rad/iris; k=ss(1.02,.97,q)[...,None]
    fib=(1+.10*np.sin(Fy*23+3*np.sin(Fy*5))*np.sin(Fy*9+1)+.06*np.sin(Fy*61))[...,None]
    if pl.get('iris') is not None: pr=np.asarray(pl['iris']); qq=np.clip(q,0,1)*(len(pr)-1); i0=np.minimum(qq.astype(int),len(pr)-2); fr=(qq-i0)[...,None]; ic=(pr[i0]*(1-fr)+pr[i0+1]*fr)*fib*(1-.80*ss(.90,1.0,q))[...,None]
    else: ic=c1*(.55+.85*ss(.25,.85,q))[...,None]*fib*(1-.75*ss(.86,1.0,q))[...,None]
    c=c*(1-k)+ic*k
    pw,ph=h['pw']*iris*.62,h['ph']*iris*.88; pp=np.sqrt((a/pw)**2+(b/ph)**2) if min(pw,ph)/max(pw,ph)>.6 else np.maximum(np.abs(a)/(pw*np.sqrt(np.clip(1-(b/ph)**2,1e-4,1))),np.abs(b)/ph) if ph>pw else np.maximum(np.abs(b)/(ph*np.sqrt(np.clip(1-(a/pw)**2,1e-4,1))),np.abs(a)/pw)
    p=(ss(1.12,.92,pp)*(np.cos(T)>0))[...,None]; c=c*(1-p)+.003*p
    if h.get('seated'):                       # shade from the lid, and one catchlight in the same place on both eyes
        wu=X@np.array([0,0,1.]); hu=X@u; c=c*(1-.72*ss(.18,.80,hu))[...,None]*(1-.35*ss(.55,.95,np.sin(T))*(np.cos(T)>0))[...,None]
        sp=X@nrm(d*.80+np.array([0,0,1.])*.40+np.array([0,1.,0])*.26); c=np.maximum(c,(ss(.975,.988,sp)*.95)[...,None]); sp2=X@nrm(d*.90-np.array([0,0,1.])*.34-np.array([0,1.,0])*.20); c=c+(ss(.90,.99,sp2)*.10)[...,None]*c1
    i=np.arange(169)[:,None]*n+np.arange(n)[None]; j=np.arange(169)[:,None]*n+(np.arange(n)[None]+1)%n; Fq=np.stack([i,i+n,j+n,j],-1).reshape(-1,4)
    addmesh('eye',V,Fq,c.reshape(-1,3),mat('eye',.04,coat=.45,spec=.25,emi=glow))
def build(g,seed=0,hairn=260000,**kw):
    t0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); c=Creature(g,seed=seed,**kw); V,F=c.meshes(); 
    a,b,d=V[F[:,0]],V[F[:,1]],V[F[:,2]]; fn=np.cross(b-a,d-a); Nr=np.zeros_like(V); [np.add.at(Nr,F[:,k],fn) for k in range(3)]; Nr=nrm(Nr)
    p=V[::500]+Nr[::500]*.004; 
    if np.mean([c.b.f(q) for q in p[:200]])<0: Nr=-Nr; F=F[:,::-1]
    o=analyse(c,V,Nr,seed); ct,x=g['coat'],g.get('extra',{}); gl=ct['gloss']
    wet=np.clip(o['scale'],0,1)
    addmesh('skin',V,F,o['col']*(1-.35*np.clip(wet+o['feather'],0,1))[:,None],mat('skin',.78-.3*gl*(wet.mean()>.5),coat=.35*gl*(wet.mean()>.5),spec=.22,sss=.12))
    if c.hard.tubes:
        q=np.concatenate([np.r_[t['Q']-t['w'].max()*1.5,t['Q']+t['w'].max()*1.5] for t in c.hard.tubes]); v,f=c.hard.mesh(q.min(0)-.03,q.max(0)+.03,.0045)
        kc=lin(x.get('claw','2b2220')); kt=lin(x.get('clawtip',x.get('claw','2b2220'))); 
        D,T,_=c.hard.attrs(v); j=D.argmin(1); tt=T[np.arange(len(v)),j]; cc=kc*(1-tt[:,None])+kt*tt[:,None]
        for nm,fnc in x.get('hardcol',{}).items():
            mk=np.array([t['name']==nm for t in c.hard.tubes])[j]; cc[mk]=fnc(v[mk],tt[mk])
        addmesh('hard',v,f,cc*(1+.12*fbm(v,22.,3))[:,None],mat('hard',.36,coat=.3))
    n=0
    if o['len'].max()>.004 and hairn:
        hm=mat('hair',.55,spec=.35); fc=(o['headw']>.35).astype(float)
        P,C,L=hairs(c,V,F,Nr,o,hairn,seed,1-fc*.999); addhair(P,C,np.where(L>.08,.0019,.0014),hm); n=len(P)
        P,C,L=hairs(c,V,F,Nr,o,int(hairn*1.3),seed+1,(o['headw']>.25).astype(float)); addhair(P,C,np.full(len(P),.0008),hm); n+=len(P)
    np_=0
    if o['scale'].max()>.45: v,f,C,np_=plates(c,V,F,Nr,o,x.get('scalesize',.036),seed); addmesh('scales',v,f,C,mat('scales',.40-.18*gl,coat=.55*gl))
    if o['feather'].max()>.45: v,f,C,k=plates(c,V,F,Nr,o,x.get('feathersize',.055),seed,'feather','feather'); addmesh('feathers',v,f,C,mat('fea',.6)); np_+=k
    for e in c.eyes: eye(e,g['head'],g['pal'])
    if g['head']['whisk']>.2:
        r=np.random.default_rng(1); W=[]
        for sd in (1,-1):
            for i in range(7):
                p=c.b.march(c.H(c.tipx-.12-.05*(i%3),0,c.zt+.02-.05*(i//3)),sd*c.hr); d=nrm(sd*c.hr*1+c.hf*(.25-.1*i%3)+c.hu*(.18-.10*(i//2))); ln=c.hs*(.9+.3*r.random())*g['head']['whisk']; t=np.linspace(0,1,8)[:,None]; W.append(p+d*ln*t+np.array([0,0,-.25])*ln*t*t)
        addhair(np.array(W,np.float32),np.ones((len(W),3))*.8,np.full(len(W),.0011),mat('wh',.3),.1)
    for fn in x.get('after',[]): fn(c,V,F,Nr,o)
    print('built',V.shape,'hairs',n,'plates',np_,round(time.time()-t0,1),flush=True)
    if c.hard.tubes: V=np.concatenate([V]+[np.repeat(t['Q'],40,0) for t in c.hard.tubes])
    return c,V
def shoot(V,out,**kw):
    sc=bpy.context.scene; sc.cycles_curves.shape='RIBBONS' if hasattr(sc,'cycles_curves') else None; t=time.time(); stage(sc,V,out,**kw); print(out,round(time.time()-t,1),flush=True)
def pure(n):
    from animals import A
    return {k:dict(A[n][k]) for k in ('frame','head','coat','pat','pal')}
