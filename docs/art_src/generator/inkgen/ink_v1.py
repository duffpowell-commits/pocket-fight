"""Ink sheets: each animal's own marks, drawn where that animal is on the body, along the way its coat runs.
pet_N_ink.png   r line, how strongly it is wanted (255 always drawn, lower only in shadow)   g pane edge (0 on the lead, 255 deep inside)   b pane id   a distance from the join between two animals
pet_N_ink2.png  r engraver's line round the body   g engraver's line along it   b folk ornament mask   a folk ornament part (petal, leaf, heart, vine)"""
import numpy as np
from scipy.spatial import cKDTree
from coat import ss,vn
from sdf import nrm
def poisson(P,r,rng,cap=None):
    """thin a dense cloud so no two points sit closer than r (r may differ per point)"""
    o=rng.permutation(len(P)); P=P[o]; r=np.broadcast_to(r,len(o))[o] if np.ndim(r) else np.full(len(P),r); t=cKDTree(P); al=np.ones(len(P),bool)
    for k,nb in enumerate(t.query_ball_point(P,r)):
        if al[k]:
            for m in nb:
                if m>k: al[m]=False
    return o[al]
class Inker:
    def __init__(s,c,V,F,N,ov,seed,sample,take,mir=True):
        s.c=c; rng=np.random.default_rng(seed+77); hd=ov['headw']; i,bc=sample(V,F,160000,rng,1+3*hd); T=lambda k: take(k,F,i,bc); s.P=T(V); s.N=nrm(T(N)); s.fl=nrm(T(ov['flow'])); s.o={k:T(ov[k]) for k in ('scale','feather','headw','leg','ear','s_','up','len','mark','de','dn','legt')}; s.tr=cKDTree(s.P)
        ix=s.tr.query(s.P,k=40,workers=4)[1]; sc=s.o['scale'][ix].mean(1); fe=s.o['feather'][ix].mean(1); s.kind=np.where(fe>.38,2,np.where(sc>.36,1,0))                       # 0 fur 1 scale 2 feather, islands smoothed away
        for _ in range(3): k=s.kind[ix]; s.kind=np.stack([(k==j).sum(1) for j in range(3)],1).argmax(1)
        s.trees=[cKDTree(s.P[s.kind==j]) if (s.kind==j).sum()>400 else None for j in range(3)]; print('ink kinds',np.bincount(s.kind,minlength=3)/len(s.kind),flush=True)
        o=s.o; hw=o['headw']; lg=o['leg']; small=(1-.45*hw)*(1-.25*lg)*(1-.35*o['ear'])
        def seeds(r,mask=None): q=np.where(mask)[0] if mask is not None else np.arange(len(s.P)); return q[poisson(s.P[q],r[q],rng)]
        s.lk=seeds(.044*small); s.lz=.118*small[s.lk]*(1+.35*np.clip(s.o['len'][s.lk]/.06,0,1))*(1+.22*rng.normal(size=len(s.lk))); s.lt=cKDTree(s.P[s.lk]); s.lr=rng.random(len(s.lk)); s.lb=rng.normal(size=len(s.lk))*.22      # fur locks
        s.sk=seeds(.040*(1-.40*hw)*(1-.38*lg)*(1-.35*ss(c.s_hip,1,o['s_'])*(1-lg)),s.kind==1) if (s.kind==1).sum()>400 else None
        s.fk=seeds(.040*(1-.45*hw)*(1-.2*lg),s.kind==2) if (s.kind==2).sum()>400 else None
        # panes: mirrored left to right, so the pattern looks designed
        h=np.where(s.P[:,1]>.0)[0]; r=.060*(1-.42*hw)*(1-.30*lg)*(1-.3*o['ear']); q=h[poisson(s.P[h],r[h],rng)]; q=q[(np.abs(s.P[q,1])>.018)]; Pm=s.P[q]*np.array([1,-1,1]); d,j=s.tr.query(Pm); mid=np.where(np.abs(s.P[:,1])<.004)[0]; md=mid[poisson(s.P[mid],r[mid]*1.05,rng)]
        s.pk=np.r_[q,j,md]; s.pid=np.r_[np.arange(len(q)),np.arange(len(q)),len(q)+np.arange(len(md))]; s.pt=cKDTree(s.P[s.pk]); s.ph=rng.random(s.pid.max()+1)
        # ornament: a flower on each shoulder, hip and cheek, leaves and hearts between, a vine down the back
        f=c.g['frame']; big=[]; 
        for x,y,z,R in ((c.P1[0]-.03,1,c.P1[2]-.01,.105),(c.P0[0]+.02,1,c.P0[2]-.03,.105),((c.P0[0]+c.P1[0])/2,1,c.P1[2]+.02,.062),(c.P1[0]+.10,1,c.P1[2]+.10,.060)):
            d,k=s.tr.query(np.array([[x,sg*f['cw']*1.05,z] for sg in (1,-1)])); big+=[(kk,R,0) for kk in k]
        ck=s.tr.query(np.array([c.H(-.05,sg*c.g['head']['sw'],-.30) for sg in (1,-1)]))[1]; big+=[(k,.040,0) for k in ck]; fh=s.tr.query(c.H(.55,0,.62))[1]; big+=[(fh,.034,2)]
        s.big=big; sp=np.where((o['up']>.97)&(lg<.2)&(o['ear']<.2)&(hw<.4))[0]; s.vine=sp[poisson(s.P[sp],.062,rng)]
    def local(s,pos,fl,B,ix,seeds):
        r=pos[:,None]-s.P[seeds[ix]]; return np.einsum('ijk,ik->ij',r,fl),np.einsum('ijk,ik->ij',r,B)
    def roof(s,U,W,wd,lo,hi,pw=2.):
        """tiles: the one furthest up the coat lies on top. Returns along (0..1), across (-1..1) and which"""
        t=(U-lo)/(hi-lo); w=wd*np.clip(1-np.abs(2*np.clip(t,0,1)**.8-1)**pw,0,1)**.5; ins=(t>0)&(t<1)&(np.abs(W)<w); a=np.where(ins,t,-9); b=a.argmax(1); R=np.arange(len(b)); return t[R,b],W[R,b]/np.maximum(w[R,b],1e-4),ins[R,b],b,w[R,b]
    def draw(s,pos,nn,fl):
        n=len(pos); B=np.cross(nn,fl); d,ix=s.tr.query(pos,k=6,workers=4); wt=1/(d+1e-4); wt/=wt.sum(1,keepdims=True); G={k:(v[ix]*wt).sum(1) for k,v in s.o.items()}; kd=np.stack([((s.kind[ix]==j)*wt).sum(1) for j in range(3)],1); kind=kd.argmax(1)
        seam=np.full(n,.2)
        for j in range(3):
            if s.trees[j] is not None: m=kind!=j; dd=s.trees[j].query(pos[m],workers=4)[0]; seam[m]=np.minimum(seam[m],dd)
        line=np.zeros(n); up=lambda m,v: line.__setitem__(m,np.maximum(line[m],v)); rb=lambda x,w,a=.0009: ss(w+a,w-a*.3,np.abs(x))                                 # a line of half width w metres
        bare=np.clip(ss(1.35,1.05,G['de'])+ss(.26,.18,G['dn']),0,1)
        # FUR: pointed locks laid like tiles, only their tips and undersides drawn, with a few hairs inside each
        m=(kind==0); 
        if m.any():
            _,q=s.lt.query(pos[m],k=12,workers=4); U,W=s.local(pos[m],fl[m],B[m],q,s.lk); z=s.lz[q]; W=W-s.lb[q]*z*(U/z)**2; t,w,ok,b,wm=s.roof(U/z,W/z,.27,-.42,.98,1.25); R=np.arange(len(b)); zz=z[R,b]; rr=s.lr[q[R,b]]; e=(1-np.abs(w))*wm*zz                       # metres in from the lock's edge
            tip=ss(.38,.85,t); v=rb(e,.0019+.0019*tip)*ok*(.52+.46*tip)*(.78+.22*(rr>.30)); hair=np.zeros(len(b))
            for k,(o_,L0) in enumerate(((-.36,.45),(.10,.30),(.46,.52))): hair=np.maximum(hair,rb((w-o_*(1-.55*t))*wm*zz,.0009*ss(L0,L0+.3,t)+.0002)*ss(L0,L0+.12,t)*ss(.97,.86,t)*(.18+.26*np.mod(rr*7.3+k*.37,1)))
            up(m,np.clip(np.maximum(v,hair*ok),0,1)*(1-bare[m])*(1-.72*G['headw'][m]*(1-G['ear'][m])*ss(1.25,.85,G['dn'][m])*ss(3.6,2.6,G['de'][m]))*(1-.5*G['ear'][m]))
        # SCALES: a full diamond each, heavier at the back edge, with a keel line
        m=(kind==1)
        if m.any() and s.sk is not None:
            _,q=cKDTree(s.P[s.sk]).query(pos[m],k=8,workers=4); U,W=s.local(pos[m],fl[m],B[m],q,s.sk); r=s.P[s.sk]; dn_=cKDTree(r).query(r,k=4)[0][:,1:].mean(1); z=dn_[q]*.98; g=np.sqrt((U/1.25)**2+(W/.95)**2)+.22*(np.abs(U)/1.25+np.abs(W)); a=np.sort(g,1); near=g.argmin(1); R=np.arange(len(near)); e=(a[:,1]-a[:,0])*.5; u=U[R,near]/z[R,near]; w=W[R,near]/z[R,near]
            v=rb(e,.0022+.0016*ss(-.2,.5,u)); keel=rb(w*z[R,near],.0010)*ss(-.38,-.2,u)*ss(.34,.1,u)*.62; sh=ss(.012,.002,e)*ss(.0,.45,u)*.50; up(m,np.maximum.reduce([v*.98,keel,sh])*(1-bare[m]))
        # FEATHERS: rounded blades with a shaft and barbs
        m=(kind==2)
        if m.any() and s.fk is not None:
            _,q=cKDTree(s.P[s.fk]).query(pos[m],k=12,workers=4); U,W=s.local(pos[m],fl[m],B[m],q,s.fk); z=(.092*(1-.45*G['headw'][m])*(1-.2*G['leg'][m]))[:,None]; t,w,ok,b,wm=s.roof(U/z,W/z,.36,-.45,.85,3.2); e=(1-np.abs(w))*wm*z[:,0]; v=rb(e,.0021)*ok*.95; sh=rb(w*wm*z[:,0],.0013)*ss(.12,.3,t)*ss(.96,.85,t)*.85; barb=rb(((t*13+np.abs(w)*2.6)%1-.5)*z[:,0]/13,.0008)*ss(.15,.35,np.abs(w))*ss(.95,.7,np.abs(w))*.42
            up(m,np.maximum.reduce([v,sh*ok,barb*ok])*(1-bare[m]))
        # PANES
        _,q=s.pt.query(pos,k=10,workers=4); U,W=s.local(pos,fl,B,q,s.pk); kd_=kind[:,None]; ra=np.where(kd_==2,2.1,np.where(kd_==1,1.0,1.75)); g=np.sqrt((U/ra)**2+W**2)+np.where(kd_==1,.35*(np.abs(U)+np.abs(W)),0); sk=s.kind[s.pk][q]; g=g+(sk!=kd_)*.030; od=np.argsort(g,1)[:,:2]; R=np.arange(n); a,b_=g[R,od[:,0]],g[R,od[:,1]]; edge=(b_-a)*.5; idn=s.pid[q[R,od[:,0]]]; edge=np.where(s.pid[q[R,od[:,1]]]==idn,.03,edge); edge=np.minimum(edge,seam*.9)
        # ENGRAVER: lines round the body and along it
        s_=G['s_']*s.c.spL; lg=G['leg']; ph=s_*(1-lg)+pos[:,2]*lg; r1=np.abs(np.mod(ph/.0135+.25*vn(pos,8.,3),1)-.5)*2; ang=G['up']; r2=np.abs(np.mod(ang*9+.3*vn(pos,7.,5),1)-.5)*2
        # ORNAMENT
        fm=np.zeros(n); fp=np.zeros(n)
        def put(M,part): k=M>fm; fm[k]=M[k]; fp[k]=part
        def frame(k): f0=s.fl[k]; n0=s.N[k]; f0=nrm(f0-(f0@n0)*n0); return s.P[k],f0,np.cross(n0,f0),n0
        for k,Rr,typ in s.big:
            p0,f0,b0,n0=frame(k); r=pos-p0; near=(np.linalg.norm(r,axis=1)<Rr*1.9)&((nn@n0)>.15); x,y=(r[near]@f0)/Rr,(r[near]@b0)/Rr; rad=np.hypot(x,y); th=np.arctan2(y,x); M=np.zeros(near.sum()); pt=np.zeros(near.sum())
            def pp(v,p): kk=v>M; M[kk]=v[kk]; pt[kk]=p
            pp(ss(.03,-.03,rad-(.62+.26*np.abs(np.cos(3*th))**.7)*.92)*ss(.24,.30,rad),1); pp(ss(.03,-.03,np.abs(rad-.20)-.045)*1.,2); pp(ss(.13,.09,rad),3); seam_=np.abs(np.sin(3*th))*rad; M*=np.where((pt==1)&(np.abs(np.cos(3*th))*rad<.05),0,1); pp(ss(.02,-.01,np.abs(np.sin(3*th))*rad*.33-.012)*ss(.35,.42,rad)*ss(.68,.6,rad),2)
            for j in range(6): a_=np.pi/6+j*np.pi/3; xx=x*np.cos(a_)+y*np.sin(a_)-1.18; yy=-x*np.sin(a_)+y*np.cos(a_); lf=(xx/.40)**2+(yy/(.17*(1-np.clip(xx,-.4,.4)*.8)))**2; pp(ss(1.1,.9,lf)*np.where(np.abs(yy)<.016,0,1),4)
            L_=np.where(near)[0]; kk=M>fm[L_]; fm[L_[kk]]=M[kk]; fp[L_[kk]]=pt[kk]
        for j,k in enumerate(s.vine):
            p0,f0,b0,n0=frame(k); r=pos-p0; L_=np.where((np.linalg.norm(r,axis=1)<.06)&((nn@n0)>.2))[0]; 
            if not len(L_): continue
            x,y=(r[L_]@f0)/.05,(r[L_]@b0)/.05; M=np.zeros(len(L_)); pt=np.zeros(len(L_))
            hx,hy=np.abs(y)*1.5,x*1.5+.25; hv=(hx**2+hy**2-.36)**3-hx**2*hy**3*1.0; v=ss(.004,-.004,hv); kk=v>M; M[kk]=v[kk]; pt[kk]=1
            for sg in (1,-1): xx=x*.6+sg*y*.8-.72; yy=-sg*x*.8+y*.6*sg*sg; v=ss(1.1,.9,(xx/.30)**2+((sg*y*.6-x*.8)/.13)**2); kk=v>M; M[kk]=v[kk]; pt[kk]=4
            kk=M>fm[L_]; fm[L_[kk]]=M[kk]; fp[L_[kk]]=pt[kk]
        fm*=1-np.clip(bare,0,1)
        return np.c_[line,np.clip(edge/.024,0,1),s.ph[idn],np.clip(seam/.10,0,1)],np.c_[r1,r2,fm,fp/5.]
