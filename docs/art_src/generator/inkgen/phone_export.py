"""Bake one blended pet for the phone: one mesh, painted textures, a skeleton. No hair strands: the fur is thin
shells in the game's shader. Writes pet.bin (raw arrays) + PNGs; tools/build_pet.gd turns them into a Godot mesh."""
import bpy,sys,json,time,numpy as np
from numba import njit
from scipy.spatial import cKDTree
import t4; from t4 import M; from animals import blend; from creature import Creature; from coat import *; from sdf import nrm
OUT=sys.argv[sys.argv.index('--out')+1]; KEY=sys.argv[1]; FACE=sys.argv[sys.argv.index('--face')+1] if '--face' in sys.argv else None; FURRY='--furry' in sys.argv; TRIS=30000; TEX=1024 if '--quick' in sys.argv else 2048; rng=np.random.default_rng(4)
t0=time.time(); log=lambda *a: print(round(time.time()-t0,1),*a,flush=True)
KEYS=list('123456789S')+['boar','otter','bat','moss']
names,q=M[KEY]; q=dict(q); seed=q.pop('seed'); [q.pop(k,None) for k in ('yaw','pitch')]; g=blend(names,**q); g['extra']['furry']=FURRY; g['extra']['tailside']=0; g['frame']['sway']=0
if KEY not in KEYS: g['coat']['scale']=.70; g['extra'].update(scalesize=.046,snakesat=1.30,snakegain=(1.62,1.38,.95),scaletintk=.95,melt=.17)

FACES=dict(
 A=dict(face=dict(stripe=.80,scale=.30,green=.30,tone=.30,soft=.22),head=dict(er=.200,sink=.80,eo=.80,lid=.10,browridge=.75)),
 B=dict(face=dict(stripe=.88,scale=.52,green=.55,tone=.45,soft=.12),head=dict(er=.192,sink=.84,eo=.74,lid=.14,browridge=1.0)),
 C=dict(face=dict(stripe=.92,scale=.72,green=.80,tone=.65,soft=.05,bridge=.55),head=dict(er=.188,sink=.86,eo=.70,lid=.16,browridge=1.15)))
FACES['fox']=dict(face=None,head={})
if KEY in KEYS: pass
elif FACE:
    f_=FACES[FACE]; g['extra'].update(face=f_['face'],nosecol='8a4a3c',ruffhold=-.05,rim=1.13); g['head'].update(f_['head'],seated=1,nostril=.25,nose=.150,pw=.32,ph=.80,etilt=13,earl=.86,earw=.60,earp=.45,eara=30)
c=Creature(g,yaw=0,pitch=(-16 if KEY=='boar' else -3),step=0,seed=seed); b=c.b
P=np.concatenate([np.r_[t['Q']-np.maximum(t['w'],t['h'])[:,None],t['Q']+np.maximum(t['w'],t['h'])[:,None]] for t in b.tubes]+[np.array([e['c']-e['r'].max(),e['c']+e['r'].max()]) for e in b.ells])
V,F=b.mesh(P.min(0)-.04,P.max(0)+.04,.0050); log('mesh',V.shape)
from creature import smooth; V=smooth(V,F,6)
bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('p'); me.from_pydata(V,[],F); ob=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; ob.select_set(True)
# keep the face sharp: the head gets more of the budget
for part,keep in (('body',15000),('head',14000)):
    n_=len(me.vertices); co=np.empty(n_*3,np.float32); me.vertices.foreach_get('co',co); hd=np.linalg.norm(co.reshape(-1,3)-c.hc,axis=1)<c.hs*1.7; sel=hd if part=='head' else ~hd
    ff_=np.array([p.vertices[0] for p in me.polygons]); nin=sel[ff_].sum(); vg=ob.vertex_groups.new(name=part); vg.add(np.where(sel)[0].tolist(),1.0,'REPLACE'); vg.add(np.where(~sel)[0].tolist(),0.0,'REPLACE')
    m=ob.modifiers.new('d','DECIMATE'); m.ratio=(len(ff_)-nin+keep)/len(ff_); m.vertex_group=part; m.vertex_group_factor=1000.; bpy.ops.object.modifier_apply(modifier='d')
log('decimated',len(me.vertices),len(me.polygons))
nv=len(me.vertices); V=np.empty(nv*3,np.float32); me.vertices.foreach_get('co',V); V=V.reshape(-1,3).astype(float); F=np.array([p.vertices[:] for p in me.polygons])
def normals(V,F):
    a,b_,d=V[F[:,0]],V[F[:,1]],V[F[:,2]]; fn=np.cross(b_-a,d-a); N=np.zeros_like(V); [np.add.at(N,F[:,k],fn) for k in range(3)]; return nrm(N)
N=normals(V,F)
if np.mean([b.f(p) for p in (V+N*.004)[::97]])<0: F=F[:,::-1]; N=-N
# two texture sheets: 0 body, 1 head
fc=V[F].mean(1); hs=c.hs; hf=((np.linalg.norm(fc-c.hc,axis=1)<hs*1.45)|(((fc-c.hc)@c.hu>hs*.35)&(np.linalg.norm(fc-c.hc,axis=1)<hs*2.4))).astype(int)
def unwrap(Fs):
    used,inv=np.unique(Fs,return_inverse=True); f=inv.reshape(-1,3); mm=bpy.data.meshes.new('u'); mm.from_pydata(V[used],[],f); o=bpy.data.objects.new('u',mm); bpy.context.scene.collection.objects.link(o)
    [x.select_set(False) for x in bpy.context.scene.objects]; o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.25,island_margin=.004,scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    uv=np.empty(len(mm.loops)*2,np.float32); mm.uv_layers.active.data.foreach_get('uv',uv); lv=np.empty(len(mm.loops),np.int32); mm.loops.foreach_get('vertex_index',lv); uv=uv.reshape(-1,2)
    key=np.c_[lv,np.round(uv*1e5)]; _,first,ix=np.unique(key,axis=0,return_index=True,return_inverse=True); ix=ix.ravel()
    return used[lv[first]],uv[first],ix.reshape(-1,3)
@njit(cache=True)
def raster(uv,F,n,pid,bc):
    for t in range(F.shape[0]):
        x0,y0=uv[F[t,0]]*n; x1,y1=uv[F[t,1]]*n; x2,y2=uv[F[t,2]]*n; D=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
        if abs(D)<1e-9: continue
        for y in range(max(0,int(min(y0,y1,y2))-1),min(n,int(max(y0,y1,y2))+2)):
            for x in range(max(0,int(min(x0,x1,x2))-1),min(n,int(max(x0,x1,x2))+2)):
                a=((y1-y2)*(x+.5-x2)+(x2-x1)*(y+.5-y2))/D; b=((y2-y0)*(x+.5-x2)+(x0-x2)*(y+.5-y2))/D; c=1-a-b
                e=-.04
                if a>=e and b>=e and c>=e and (pid[y,x]<0 or min(a,b,c)>=0): pid[y,x]=t; bc[y,x,0]=a; bc[y,x,1]=b; bc[y,x,2]=c
def srgb(c): c=np.clip(c,0,1); return np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055)
from PIL import Image; from scipy.ndimage import distance_transform_edt
sheets=[]; allv=[]
x=g['extra']; sz=x.get('scalesize',.036)
# strands: one random height per root; shells cut them off one layer at a time
a_,b_,d_=V[F[:,0]],V[F[:,1]],V[F[:,2]]; 
_hd=np.exp(-np.maximum(0,np.linalg.norm(V-c.hc,axis=1)/c.hs-1.6)*3); i,bcx=sample(V,F,480000,rng,1+7*_hd); roots=take(V,F,i,bcx); rh=rng.random(len(roots)).astype(np.float32); rt=cKDTree(roots); rr_=.0052-.0020*take(_hd,F,i,bcx)
ov=analyse(c,V,N,seed); ar_=np.zeros(len(V)); fa_=.5*np.linalg.norm(np.cross(b_-a_,d_-a_),axis=1); [np.add.at(ar_,F[:,k],fa_/3) for k in range(3)]; pk=rng.choice(len(V),60000,p=ar_/ar_.sum()); g['extra']['_g0ref']=np.sort(ov['g0'][pk]); ov=analyse(c,V,N,seed); log('vertex coat')
i,bcx=sample(V,F,60000,rng,(ov['scale']>.2)+1e-9); sp_=take(V,F,i,bcx); al=np.ones(len(sp_),bool); hw=take(ov['headw'],F,i,bcx); lg_=take(ov['leg'],F,i,bcx); ss_=sz*(1-.5*hw)*(1-.42*lg_)*(1-(.50*np.clip((take(ov['s_'],F,i,bcx)-c.s_hip)/(1-c.s_hip),0,1) if x.get('snaketail') else 0)*(1-lg_))
nb_=cKDTree(sp_).query_ball_point(sp_,ss_*.55)
for k in range(len(sp_)):
    if al[k]:
        for m_ in nb_[k]:
            if m_>k: al[m_]=False
plate=sp_[al]; psz=ss_[al]; pjit=1+.12*rng.normal(size=al.sum()); pt=cKDTree(plate)
fs_=g['extra'].get('feathersize',.075); HASF=ov['feather'].max()>.2
if HASF:
    i,bcx=sample(V,F,50000,rng,(ov['feather']>.12)+1e-9); fp_=take(V,F,i,bcx); al=np.ones(len(fp_),bool); hw=np.maximum(ss(c.s_neck*2.6,c.s_neck*.55,take(ov['s_'],F,i,bcx))*(1-take(ov['leg'],F,i,bcx)),.9*take(ov['headw'],F,i,bcx)**3); lg_=take(ov['leg'],F,i,bcx); fz_=fs_*(1-.58*hw)*(1-.40*lg_)*(.75+.5*rng.random(len(fp_))*.4); nb_=cKDTree(fp_).query_ball_point(fp_,fz_*.50)
    for k in range(len(fp_)):
        if al[k]:
            for m_ in nb_[k]:
                if m_>k: al[m_]=False
    fplate=fp_[al]; fpsz=fz_[al]; fpt=cKDTree(fplate); fpj=1+.13*rng.normal(size=al.sum()); fbar=rng.random(al.sum())
import ink as IK; INK=IK.Inker(c,V,F,N,ov,seed,sample,take)
def tiles(pos,fl,B,pt_,plate_,psz_,pj_,wd_,lo,hi,kq=8):
    dist,ip=pt_.query(pos,k=kq,workers=4); r=pos[:,None]-plate_[ip]; S=psz_[ip]; U=np.einsum('ijk,ik->ij',r,fl)/S; Wd=np.einsum('ijk,ik->ij',r,B)/S; mid=(lo+hi)/2; hf_=(hi-lo)/2
    ins=(np.abs(Wd)<wd_*np.sqrt(np.clip(1-((U-mid)/hf_)**2,0,1)))&(U>lo)&(U<hi); top=np.where(ins,U,-9); best=top.argmax(1); R_=np.arange(len(best)); return U[R_,best],Wd[R_,best],ins[R_,best],ip[R_,best]
for s in (0,1):
    vi,uv,f=unwrap(F[hf==s]); pid=-np.ones((TEX,TEX),np.int32); bc=np.zeros((TEX,TEX,3),np.float32); raster(uv.astype(float),f,TEX,pid,bc)
    yy,xx=np.where(pid>=0); t=f[pid[yy,xx]]; w=bc[yy,xx][...,None]; pos=(V[vi][t]*w).sum(1); nn=nrm((N[vi][t]*w).sum(1)); log('sheet',s,len(pos))
    o=None; col=np.zeros((len(pos),3)); sc=np.zeros(len(pos)); fl=np.zeros((len(pos),3)); ln=np.zeros(len(pos)); fe=np.zeros(len(pos)); bib_=np.zeros(len(pos)); hw_=np.zeros(len(pos)); scu=np.zeros(len(pos)); sp_l=np.zeros(len(pos))
    for k in range(0,len(pos),400000):
        z=slice(k,k+400000); o=analyse(c,pos[z],nn[z],seed); col[z]=o['col']; sc[z]=o['scale']; fl[z]=o['flow']; ln[z]=o['len']; fe[z]=o['feather']; bib_[z]=o.get('bib',0*o['s']); scu[z]=o.get('scute',0*o['s']); sp_l[z]=o['s_']*c.spL; hw_[z]=ss(c.s_neck*1.9,c.s_neck*.6,o['s_'])*(1-o['leg'])
    dd,ii=rt.query(pos,workers=4); strand=np.clip(rh[ii]*(1.15-(dd/rr_[ii])**2),0,1)
    B=np.cross(nn,fl); nx=np.zeros(len(pos)); ny=np.zeros(len(pos)); shade=np.ones(len(pos)); on=sc>.15
    # roof tiles: of the near plates, the one furthest toward the nose lies on top
    dist,ip=pt.query(pos[on],k=6,workers=4); r=pos[on][:,None]-plate[ip]; S=psz[ip]; U=np.einsum('ijk,ik->ij',r,fl[on])/S; Wd=np.einsum('ijk,ik->ij',r,B[on])/S
    inside=(np.abs(Wd)<.50*np.sqrt(np.clip(1-((U-.04)/.80)**2,0,1)))&(U>-.55)&(U<.84); top=np.where(inside,U,-9); best=top.argmax(1); R_=np.arange(len(best)); u=U[R_,best]; wd=Wd[R_,best]; ok=inside[R_,best]
    sh=np.where(ok,(1.06-1.1*wd**2+.32*np.exp(-(wd/.13)**2)-.35*np.clip(-u,0,1))*(1-.50*np.clip((u-.45)/.27,0,1)),.38)*pjit[ip[R_,best]]; k=np.clip((sc[on]-.15)/.5,0,1); shade[on]=1-k+k*sh; nx[on]=k*np.where(ok,.35*(u-.1),0); ny[on]=k*np.where(ok,.95*wd,0)
    gm=np.clip(sc,0,1); onf=fe>.10
    if HASF and onf.any():
        u,wd,ok,ip_=tiles(pos[onf],fl[onf],B[onf],fpt,fplate,fpsz,fpj,.44,-.50,1.05); kf=np.clip((fe[onf]-.12)/.45,0,1)
        take_bib=bib_[onf]; barb=.045*np.sin(46*(np.abs(wd)*1.4-u)); shaft=np.exp(-(wd/.028)**2); bars=ss(.05,.55,np.sin(9.5*u+6.28*fbar[ip_]*.25+3*np.abs(wd)))*np.clip(1-1.0*take_bib,0,1)
        sh=np.where(ok,(1.10-.75*wd**2*2.2+barb+.16*shaft)*(1-.42*np.clip((u-.78)/.27,0,1))*(.80+.28*np.clip(u+.3,0,1)),.42)*fpj[ip_]
        br_=g['extra'].get('owl',{}).get('bars',.45); mk_=lin(g['pal']['mark']); tint=np.where(ok,np.clip(bars,0,1)*br_*(1-.72*hw_[onf]),0)[:,None]
        c0=col[onf]*(1-tint)+mk_*tint; col[onf]=c0*(1-kf+kf*sh)[:,None]; shade[onf]=np.where(kf>.5,1,shade[onf]); nx[onf]=nx[onf]*(1-kf)+kf*np.where(ok,.22*(u-.2),0); ny[onf]=ny[onf]*(1-kf)+kf*np.where(ok,.75*wd,0); gm[onf]=np.maximum(gm[onf]*(1-kf),kf*.60)
    if scu.max()>.05:                                    # belly plates: each overlaps the next toward the tail, with a shadow under its edge
        u=np.mod(sp_l/.031,1.); ed=ss(.76,.97,u); k=ss(.15,.7,scu); sh=(1.04-.10*(1-u))*(1-(.28 if FURRY else .52)*ed); shade=shade*(1-k)+k*sh; col=col*(1-k[:,None])+(col*.55+np.array([.62,.50,.34])*.45)*k[:,None]; nx=nx*(1-k)+k*(.30*(u-.4)-.55*ed); ny=ny*(1-k); gm=np.maximum(gm*(1-k),k*.85)
    col=col*shade[:,None]
    if FURRY: ha=np.clip(ln/.016,0,1)*(1-np.clip(sc,0,1))*(1-np.clip(fe,0,1)); col=col*(1+ha*((.34+.30*np.clip(hw_,0,1))*(strand-.42)))[:,None]
    img=np.zeros((TEX,TEX,3),np.float32); aux=np.zeros((TEX,TEX,4),np.float32); aux[...,2:]=.5
    img[yy,xx]=srgb(col); aux[yy,xx]=np.c_[strand,gm,np.clip(nx*.5+.5,0,1),np.clip(ny*.5+.5,0,1)]
    ind=distance_transform_edt(pid<0,return_distances=False,return_indices=True); img=img[ind[0],ind[1]]; aux=aux[ind[0],ind[1]]
    Image.fromarray((img[::1]*255).astype('uint8')).save(f'{OUT}/pet_{s}_color.png'); Image.fromarray((np.clip(aux,0,1)*255).astype('uint8'),'RGBA').save(f'{OUT}/pet_{s}_coat.png')
    who_=np.zeros((len(pos),3)); q1=np.zeros((len(pos),4)); q2=np.zeros((len(pos),4))
    for k in range(0,len(pos),300000): z=slice(k,k+300000); q1[z],q2[z]=INK.draw(pos[z],nn[z],fl[z]); who_[z]=INK.who
    for nm_,q_,dv in (('ink',q1,(0,1,.5,1)),('ink2',q2,(1,1,0,0))):
        im_=np.zeros((TEX,TEX,4),np.float32); im_[:]=dv; im_[yy,xx]=q_; im_=im_[ind[0],ind[1]]; Image.fromarray((np.clip(im_,0,1)*255).astype('uint8'),'RGBA').save(f'{OUT}/pet_{s}_{nm_}.png')
    np.savez_compressed(f'{OUT}/who_{s}.npz',yy=yy.astype(np.int16),xx=xx.astype(np.int16),who=who_.astype(np.float32),ind=ind.astype(np.int16),hip=c.s_hip)
    sheets.append((vi,uv,f)); log('baked',s)
# ------------------------------------------------------------ skeleton and weights
Q=c.sp['Q']; n=len(Q)-1; at=lambda s: Q[int(np.clip(round(s*n),0,n))]
bones=[]; idx={}
def bone(nm,p,parent): idx[nm]=len(bones); bones.append(dict(name=nm,parent=idx.get(parent,-1),pos=[float(v) for v in p]))
bone('hips',c.P0,None); bone('mid',(c.P0+c.P1)/2,'hips'); bone('chest',c.P1,'mid')
sn=[c.s_sh,c.s_sh*.66+c.s_neck*.34,c.s_sh*.33+c.s_neck*.67]; bone('neck1',at(sn[1]),'chest'); bone('neck2',at(sn[2]),'neck1'); bone('head',at(c.s_neck),'neck2')
ts=np.linspace(c.s_hip+(1-c.s_hip)*.10,1-.02,9)[:-1]
for k,s_ in enumerate(ts): bone(f'tail{k}',at(s_),'hips' if k==0 else f'tail{k-1}')
legs={}
for t in b.tubes:
    if t['meta'].get('leg'):
        L=t['name'][3:]; q_=t['Q']; m_=len(q_)-1; hind=L[0]=='H'; cuts=t['meta'].get('cuts') or ([0,.36,.72,.97] if hind else [0,.40,.74,.97]); legs[L]=(t,cuts)
        for k,cc in enumerate(cuts[:]): bone(f'{L}{k}',q_[int(cc*m_)],('hips' if hind else 'chest') if k==0 else f'{L}{k-1}')
for e in c.ears: bone('ear'+('L' if e[1]@c.hr>0 else 'R'),e[0],'head')
def weights(P_):
    D,T,_=b.attrs(P_); Dk=np.abs(np.linalg.norm((P_-c.hc)/hs,axis=1)-.95)*hs; W=np.zeros((len(P_),len(bones))); D=np.maximum(D,0); A=np.exp(-(np.c_[D,Dk]-np.minimum(D.min(1),Dk)[:,None])/.030); A/=A.sum(1,keepdims=True)
    chain=[('head',c.s_neck),('neck2',sn[2]),('neck1',sn[1]),('chest',c.s_sh),('mid',(c.s_sh+c.s_hip)/2),('hips',c.s_hip)]+[(f'tail{k}',s_) for k,s_ in enumerate(ts)]
    def along(tt,ch,w):
        ks=np.array([k for _,k in ch]); j=np.clip(np.searchsorted(ks,tt)-1,0,len(ks)-2); f_=np.clip((tt-ks[j])/(ks[j+1]-ks[j]),0,1); f_=f_*f_*(3-2*f_); ix=np.array([idx[a] for a,_ in ch]); R2=np.arange(len(tt)); np.add.at(W,(R2,ix[j]),w*(1-f_)); np.add.at(W,(R2,ix[j+1]),w*f_)
    W[:,idx['head']]+=A[:,-1]
    for j,t in enumerate(b.tubes):
        w=A[:,j]; m_=t['meta']
        if t['name']=='spine': along(T[:,j],chain,w)
        elif m_.get('neck'): along(cKDTree(Q).query(P_)[1]/n,chain,w)
        elif m_.get('leg'):
            L=t['name'][3:]; root='hips' if L[0]=='H' else 'chest'; ct=legs[L][1]; sm=lambda a,d: ss(a-d,a+d,T[:,j])      # each length of leg follows its own bone; only a short stretch at the joint is shared, so it bends like a joint and not a hose
            q_=[np.ones(len(w)),sm(.06,.10),sm(ct[1],.085),sm(ct[2],.055),sm(ct[3]-.02,.04),np.zeros(len(w))]
            for k,nm_ in enumerate([root,f'{L}0',f'{L}1',f'{L}2',f'{L}3']): W[:,idx[nm_]]+=w*np.clip(q_[k]-q_[k+1],0,1)
        elif m_.get('ear'): e_='ear'+('L' if m_['sd']>0 else 'R'); k=np.clip(T[:,j]/.35,0,1); W[:,idx[e_]]+=w*k; W[:,idx['head']]+=w*(1-k)
        elif t['name']=='fin': W[:,idx['mid']]+=w
        elif t['name']=='fluke': W[:,idx['tail7']]+=w
        elif m_.get('wing'): W[:,idx['chest']]+=w*(1-.5*T[:,j]); W[:,idx['mid']]+=w*.5*T[:,j]
        else: W[:,idx['head']]+=w
    # paws belong to their foot, whatever else is near
    Ls=list(legs); dF=np.stack([np.linalg.norm(P_[:,:2]-legs[L][0]['Q'][-1][:2]-[.03,0],axis=1) for L in Ls],1); near=dF.argmin(1)
    for i_,L in enumerate(Ls):
        k=np.clip(1-(P_[:,2]-.025)/.06,0,1)*(near==i_)*(dF[:,i_]<.2); W=W*(1-k[:,None]); W[:,idx[f'{L}3']]+=k
    o4=np.argsort(-W,1)[:,:4]; w4=np.take_along_axis(W,o4,1); return o4,w4/w4.sum(1,keepdims=True)
surf=[]
def add(nm,P_,Nn,T_,uv,colr,f,B4,W4): surf.append(dict(name=nm,nv=len(P_),nf=len(f))); return [P_.astype('<f4'),Nn.astype('<f4'),T_.astype('<f4'),uv.astype('<f4'),colr.astype('<f4'),B4.astype('<i4'),W4.astype('<f4'),f.astype('<i4')]
blob=[]
for s,(vi,uv,f) in enumerate(sheets):
    fl=ov['flow'][vi]; fl=nrm(fl-(fl*N[vi]).sum(1,keepdims=True)*N[vi]); B4,W4=weights(V[vi]); L=np.minimum(ov['len'][vi],np.where(ov.get('brush',0*ov['leg'])[vi]>.2,.10,.062))*(1-.55*(ov['ear'][vi]>.4))*(1-np.clip(ov.get('inner',0*ov['ear'])[vi]*1.6,0,1)*(FACE is not None or KEY in KEYS))*(1-np.clip(np.maximum(ov['scale'],ov['feather'])[vi]*1.4,0,1)*(1-np.clip(ov['crest'][vi]*2*(FACE is None),0,1)))
    blob+=add(['body','head'][s],V[vi],N[vi],np.c_[fl,np.ones(len(vi))],uv,np.c_[np.clip(L/.16,0,1),ov['crest'][vi],ov['headw'][vi],np.ones(len(vi))],f,B4,W4)
def eye_uv(vv):                              # where on the eye's own disc a point sits, so the look can draw the iris instead of reading it off the points
    e=min(c.eyes,key=lambda e: np.linalg.norm(vv.mean(0)-e['c'])); d=e['d']; u=nrm(e['up']-(e['up']@d)*d); rt=np.cross(d,u); r=(vv-e['c'])/e['r']; f=(r@d)>0; return np.where(f[:,None],np.c_[r@rt,r@u]*.5+.5,np.array([[9.,9.]]))
# wings: their own part on the chest bone, never welded into the skin
if '--wings' in sys.argv:
    import wings as WG, photowing as PW; WG=PW if x.get('photowing') else WG; WG.export(c,OUT,seed)
    if 'only' in sys.argv: sys.exit()
# claws
q_=np.concatenate([np.r_[t['Q']-.05,t['Q']+.05] for t in c.hard.tubes]); hv,hf_=c.hard.mesh(q_.min(0)-.02,q_.max(0)+.02,x.get('hardvox',.011 if KEY=='boar' else .0085)); hn=normals(hv,hf_); 
if np.mean([c.hard.f(p) for p in (hv+hn*.004)[::31]])<0: hf_=hf_[:,::-1]; hn=-hn
D_,T_,_=c.hard.attrs(hv); kc=srgb(lin(x.get('claw','2b2220'))); hc_=np.tile(kc,(len(hv),1)).astype(float)
for nm_,hv_ in x.get('hardcol',{}).items():
    if isinstance(hv_,tuple):
        c0_,c1_=hv_; j_=D_.argmin(1); mk_=np.array([t['name']==nm_ for t in c.hard.tubes])[j_]; tt_=T_[np.arange(len(hv)),j_][mk_][:,None]; hc_[mk_]=srgb(lin(c0_)*(1-tt_)+lin(c1_)*tt_)
B4,W4=weights(hv); blob+=add('claws',hv,hn,np.c_[np.tile([1,0,0],(len(hv),1)),np.ones(len(hv))],np.zeros((len(hv),2)),np.c_[hc_,np.ones(len(hv))],hf_,B4,W4)
if hasattr(c,'tusk'):                       # a part that can come off gets a surface of its own
    q_=np.concatenate([np.r_[t['Q']-.05,t['Q']+.05] for t in c.tusk.tubes]); tv,tf=c.tusk.mesh(q_.min(0)-.02,q_.max(0)+.02,x.get('offvox',.0125))
    if x.get('offtris') and len(tf)>x['offtris']:
        mt=bpy.data.meshes.new('off'); mt.from_pydata(tv,[],tf); ot=bpy.data.objects.new('off',mt); bpy.context.scene.collection.objects.link(ot); [q.select_set(False) for q in bpy.context.scene.objects]; ot.select_set(True); bpy.context.view_layer.objects.active=ot; dm=ot.modifiers.new('d','DECIMATE'); dm.ratio=x['offtris']/len(tf); bpy.ops.object.modifier_apply(modifier='d'); tv=np.empty(len(mt.vertices)*3,np.float32); mt.vertices.foreach_get('co',tv); tv=tv.reshape(-1,3).astype(float); tf=np.array([p.vertices[:] for p in mt.polygons]); bpy.data.objects.remove(ot)
    tn=normals(tv,tf)
    if np.mean([c.tusk.f(p) for p in (tv+tn*.004)[::31]])<0: tf=tf[:,::-1]; tn=-tn
    TT=np.max([np.where(np.abs(c.tusk.attrs(tv)[0]-c.tusk.attrs(tv)[0].min(1,keepdims=True))<1e-6,c.tusk.attrs(tv)[1],0)],axis=0).max(1)
    kc=srgb(lin('b49a6a')*(1-TT[:,None])+lin('efe4c6')*TT[:,None])
    if x.get('offcol'):
        jj=np.abs(c.tusk.attrs(tv)[0]).argmin(1) if 0 else c.tusk.attrs(tv)[0].argmin(1); nn=np.array([t['name'] for t in c.tusk.tubes])[jj]
        for nm_,(a_,b2_) in x['offcol'].items(): mk_=nn==nm_; kc[mk_]=srgb(lin(a_)*(1-TT[mk_][:,None])+lin(b2_)*TT[mk_][:,None])
    B4=np.zeros((len(tv),4),int); B4[:,0]=idx['head']; W4=np.zeros((len(tv),4)); W4[:,0]=1
    blob+=add(x.get('offname','tusks'),tv,tn,np.c_[np.tile([1,0,0],(len(tv),1)),np.ones(len(tv))],np.zeros((len(tv),2)),np.c_[kc,np.ones(len(tv))],tf,B4,W4)
# eyes: colours come from the same painter as the pictures
import render
cap=[]; render.addmesh=lambda nm,V_,F_,C_,m_,smooth=True: cap.append((V_,F_,C_)); render.mat=lambda *a,**k: None
for e in c.eyes: render.eye(e,g['head'],g['pal'])
for (V_,F_,C_),e in zip(cap,c.eyes):
    keep=np.arange(0,170,3); grid=np.arange(170*200).reshape(170,200)[np.r_[np.arange(0,150,6),149,157,169]][:,::6]; a,b2=grid.shape; vv=V_[grid.ravel()]; cc=srgb(C_[grid.ravel()]); I=np.arange(a-1)[:,None]*b2+np.arange(b2); J=np.arange(a-1)[:,None]*b2+(np.arange(b2)+1)%b2; ff=np.concatenate([np.stack([I,I+b2,J],-1).reshape(-1,3),np.stack([J,I+b2,J+b2],-1).reshape(-1,3)]); en=nrm(vv-e['c'])
    if (np.cross(vv[ff[:,1]]-vv[ff[:,0]],vv[ff[:,2]]-vv[ff[:,0]])*en[ff[:,0]]).sum(1).mean()<0: ff=ff[:,::-1]
    B4=np.zeros((len(vv),4),int); B4[:,0]=idx['head']; W4=np.zeros((len(vv),4)); W4[:,0]=1; blob+=add('eye',vv,en,np.c_[np.tile([1,0,0],(len(vv),1)),np.ones(len(vv))],eye_uv(vv),np.c_[cc,np.ones(len(vv))],ff,B4,W4)
# whiskers: thin ribbons
if g['head']['whisk']>.2:
    vv=[];ff=[];r=np.random.default_rng(1)
    for sd in (1,-1):
        for i in range(6):
            p=b.march(c.H(c.tipx-.12-.05*(i%3),0,c.zt+.02-.05*(i//3)),sd*c.hr); d=nrm(sd*c.hr*1+c.hf*(.25-.1*(i%3))+c.hu*(.18-.10*(i//2))); ln=hs*(.9+.3*r.random()); t=np.linspace(0,1,7)[:,None]; m_=p+d*ln*t+np.array([0,0,-.25])*ln*t*t; o=len(vv); wd=.0016*(1-t*.85)
            for k in range(7): vv+= [m_[k]+c.hu*wd[k],m_[k]-c.hu*wd[k]]
            for k in range(6): z=o+2*k; ff+=[(z,z+1,z+2),(z+1,z+3,z+2)]
    vv=np.array(vv); ff=np.array(ff); B4=np.zeros((len(vv),4),int); B4[:,0]=idx['head']; W4=np.zeros((len(vv),4)); W4[:,0]=1
    blob+=add('whiskers',vv,np.tile(c.hf,(len(vv),1)),np.c_[np.tile([1,0,0],(len(vv),1)),np.ones(len(vv))],np.zeros((len(vv),2)),np.full((len(vv),4),.92),ff,B4,W4)
with open(f'{OUT}/pet.bin','wb') as fh: [fh.write(np.ascontiguousarray(a).tobytes()) for a in blob]
json.dump(dict(bones=bones,surfaces=surf,legs=list(legs),feet={L:float(t['Q'][-1][0]) for L,(t,_) in legs.items()}),open(f'{OUT}/pet.json','w')); json.dump(dict(iris=g['pal']['eye'],pw=g['head']['pw'],ph=g['head']['ph'],moth=bool(x.get('photowing'))),open(f'{OUT}/look.json','w')); log('done',[(s['name'],s['nv'],s['nf']) for s in surf])
