"""Ink sheets: each animal's own marks, drawn where that animal is on the body, along the way its coat runs.
pet_N_ink.png   r line, how strongly it is wanted (255 always drawn, lower only in shadow)   g pane edge (0 on the lead, 255 deep inside)   b pane id   a distance from the join between two animals
pet_N_ink2.png  r pen line: folds, toes, lids, mouth, whisker spots   g a comb along the body, to feather the edge of solid blacks   b shade where one lock, scale or feather slides under the next   a the light streak down its middle"""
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
        s.c=c; rng=np.random.default_rng(seed+77); hd=ov['headw']; i,bc=sample(V,F,160000,rng,1+3*hd); T=lambda k: take(k,F,i,bc); s.P=T(V); s.N=nrm(T(N)); s.fl=nrm(T(ov['flow'])); s.V=V; cre=np.clip(1-np.array([c.b.f(p) for p in V+N*.013])/.013,0,1); s.o={k:T(ov[k]) for k in ('scale','feather','headw','leg','ear','s_','up','len','mark','de','dn','legt','dm')}; s.o['cre']=T(cre); s.o['inner']=T(ov['inner']) if 'inner' in ov else np.zeros(len(s.P)); s.tr=cKDTree(s.P)
        ix=s.tr.query(s.P,k=40,workers=4)[1]; sc=s.o['scale'][ix].mean(1); fe=s.o['feather'][ix].mean(1); s.kind=np.where(fe>.38,2,np.where(sc>.36,1,0))                       # 0 fur 1 scale 2 feather, islands smoothed away
        for _ in range(3): k=s.kind[ix]; s.kind=np.stack([(k==j).sum(1) for j in range(3)],1).argmax(1)
        s.trees=[cKDTree(s.P[s.kind==j]) if (s.kind==j).sum()>400 else None for j in range(3)]; an=c.g['extra'].get('animal'); s.beast=an(c,s.P,s.o) if an else s.kind; s.bt={j:cKDTree(s.P[s.beast==j]) for j in np.unique(s.beast) if (s.beast==j).sum()>60}; print('ink kinds',np.bincount(s.kind,minlength=3)/len(s.kind),flush=True)
        o=s.o; hw=o['headw']; lg=o['leg']; small=(1-.45*hw)*(1-.25*lg)*(1-.35*o['ear'])
        def seeds(r,mask=None): q=np.where(mask)[0] if mask is not None else np.arange(len(s.P)); return q[poisson(s.P[q],r[q],rng)]
        reg=np.clip(.40+.60*o['len']/.034,.46,1.65); s.lk=seeds(.041*small*reg); s.lz=.112*(small*reg)[s.lk]*(1+.22*rng.normal(size=len(s.lk))); s.lt=cKDTree(s.P[s.lk]); s.lr=rng.random(len(s.lk)); s.lb=rng.normal(size=len(s.lk))*.22      # fur locks
        s.sk=seeds(.043*(1-.40*hw)*(1-.38*lg)*(1-.62*ss(c.s_hip,1,o['s_'])*(1-lg)),s.kind==1) if (s.kind==1).sum()>400 else None
        s.fz=(1-.50*hw)*(1-.2*lg)*(.72+.45*ss(c.s_neck,c.s_sh*1.4,o['s_'])); s.fk=seeds(.042*s.fz,s.kind==2) if (s.kind==2).sum()>400 else None
        # panes: mirrored left to right, so the pattern looks designed
        h=np.where(s.P[:,1]>.0)[0]; r=.060*(1-.42*hw)*(1-.30*lg)*(1-.3*o['ear']); q=h[poisson(s.P[h],r[h],rng)]; q=q[(np.abs(s.P[q,1])>.018)]; Pm=s.P[q]*np.array([1,-1,1]); d,j=s.tr.query(Pm); mid=np.where(np.abs(s.P[:,1])<.004)[0]; md=mid[poisson(s.P[mid],r[mid]*1.05,rng)]
        s.pk=np.r_[q,j,md]; s.pid=np.r_[np.arange(len(q)),np.arange(len(q)),len(q)+np.arange(len(md))]; s.pt=cKDTree(s.P[s.pk]); s.ph=rng.random(s.pid.max()+1)
        h_=c.g['head']; s.wd=[]
        if h_['whisk']>.05 or h_['ml']<1.2:                              # the little dark spots the whiskers grow from
            for sd in (1,-1):
                for a in range(3):
                    for b_ in range(4): s.wd.append(c.b.march(c.H(c.tipx-.14-.085*b_-.03*a,0,c.zt+.07-.075*a),sd*c.hr))
        s.wt=cKDTree(np.array(s.wd)) if s.wd else None
    def local(s,pos,fl,B,ix,seeds):
        r=pos[:,None]-s.P[seeds[ix]]; return np.einsum('ijk,ik->ij',r,fl),np.einsum('ijk,ik->ij',r,B)
    def roof(s,U,W,wd,lo,hi,pw=2.):
        """tiles: the one furthest up the coat lies on top. Returns along (0..1), across (-1..1) and which"""
        t=(U-lo)/(hi-lo); w=wd*np.clip(1-np.abs(2*np.clip(t,0,1)**.8-1)**pw,0,1)**.5; ins=(t>0)&(t<1)&(np.abs(W)<w); a=np.where(ins,t,-9); b=a.argmax(1); R=np.arange(len(b)); return t[R,b],W[R,b]/np.maximum(w[R,b],1e-4),ins[R,b],b,w[R,b]
    def draw(s,pos,nn,fl):
        n=len(pos); B=np.cross(nn,fl); d,ix=s.tr.query(pos,k=6,workers=4); wt=1/(d+1e-4); wt/=wt.sum(1,keepdims=True); G={k:(v[ix]*wt).sum(1) for k,v in s.o.items()}; kd=np.stack([((s.kind[ix]==j)*wt).sum(1) for j in range(3)],1); kind=kd.argmax(1)
        seam=np.full(n,.2); js=list(s.bt); bs=np.stack([((s.beast[ix]==j)*wt).sum(1) for j in js],1); bi=bs.argmax(1); s.who=np.c_[bs[:,js.index(0)] if 0 in js else np.zeros(n),np.array(js)[bi],G['s_']]
        for a_,j in enumerate(js): m=bi!=a_; dd=s.bt[j].query(pos[m],workers=4)[0]; seam[m]=np.minimum(seam[m],dd)
        bb=s.c.g['extra'].get('baldbeast'); bald=ss(.35,.65,bs[:,js.index(bb)]) if bb in js else np.zeros(n)          # skin with no hair on it: no locks drawn
        ks=np.full(n,.2)
        for j in range(3):
            if s.trees[j] is not None: m=kind!=j; ks[m]=np.minimum(ks[m],s.trees[j].query(pos[m],workers=4)[0])
        shd=np.zeros(n); hil=np.zeros(n); line=np.zeros(n); up=lambda m,v: line.__setitem__(m,np.maximum(line[m],v)); rb=lambda x,w,a=.0009: ss(w+a,w-a*.3,np.abs(x))                                 # a line of half width w metres
        bare=np.clip(ss(1.35,1.05,G['de'])+ss(.26,.18,G['dn']),0,1)
        # FUR: pointed locks laid like tiles, only their tips and undersides drawn, with a few hairs inside each
        m=(kind==0); 
        if m.any():
            _,q=s.lt.query(pos[m],k=12,workers=4); U,W=s.local(pos[m],fl[m],B[m],q,s.lk); z=s.lz[q]; W=W-s.lb[q]*z*(U/z)**2; t,w,ok,b,wm=s.roof(U/z,W/z,.27,-.42,.98,1.25); R=np.arange(len(b)); zz=z[R,b]; rr=s.lr[q[R,b]]; e=(1-np.abs(w))*wm*zz                       # metres in from the lock's edge
            tip=ss(.38,.85,t); v=rb(e,.0019+.0019*tip)*ok*(.52+.46*tip)*(.78+.22*(rr>.30)); hair=np.zeros(len(b))
            for k,(o_,L0) in enumerate(((-.36,.45),(.10,.30),(.46,.52))): hair=np.maximum(hair,rb((w-o_*(1-.55*t))*wm*zz,.0009*ss(L0,L0+.3,t)+.0002)*ss(L0,L0+.12,t)*ss(.97,.86,t)*(.18+.26*np.mod(rr*7.3+k*.37,1)))
            shd[m]=ss(.62,.22,t)*.9; hil[m]=ss(.34,.08,np.abs(w+.12))*ss(.46,.66,t)*ss(.98,.84,t)*(rr>.45)*ok
            up(m,np.clip(np.maximum(v,hair*ok),0,1)*(1-bare[m])*(1-.72*G['headw'][m]*(1-G['ear'][m])*ss(1.25,.85,G['dn'][m])*ss(3.6,2.6,G['de'][m]))*(1-.5*G['ear'][m])*(1-bald[m])*(1-s.c.g['extra'].get('calm',0.)*G['headw'][m]*(1-G['ear'][m])*ss(1.55,.95,G['dn'][m])))
        # SCALES: a full diamond each, heavier at the back edge, with a keel line
        m=(kind==1)
        if m.any() and s.sk is not None:
            _,q=cKDTree(s.P[s.sk]).query(pos[m],k=8,workers=4); U,W=s.local(pos[m],fl[m],B[m],q,s.sk); r=s.P[s.sk]; dn_=cKDTree(r).query(r,k=4)[0][:,1:].mean(1); z=dn_[q]*.98; g=np.sqrt((U/1.25)**2+(W/.95)**2)+.22*(np.abs(U)/1.25+np.abs(W)); a=np.sort(g,1); near=g.argmin(1); R=np.arange(len(near)); e=(a[:,1]-a[:,0])*.5; u=U[R,near]/z[R,near]; w=W[R,near]/z[R,near]
            v=rb(e,.0022+.0016*ss(-.2,.5,u)); keel=rb(w*z[R,near],.0010)*ss(-.38,-.2,u)*ss(.34,.1,u)*.62; sh=ss(.012,.002,e)*ss(.0,.45,u)*.50; sct=ss(-.50,-.60,G['up'][m])*(1-ss(.1,.3,G['leg'][m])); pz=.034*(1-.60*ss(s.c.s_hip,1,G['s_'][m])); fr=np.mod(G['s_'][m]*s.c.spL/pz,1.); sv=rb(np.minimum(fr,1-fr)*pz,.0024); lk_=np.maximum.reduce([v*.98,keel,sh]); up(m,(lk_*(1-sct)+sv*sct)*(1-bare[m])); shd[m]=(ss(.10,.62,u)*.75)*(1-sct)+ss(.7,1.,fr)*.6*sct; hil[m]=(np.exp(-(w/.13)**2-((u+.12)/.24)**2))*(1-sct)+ss(.12,.3,fr)*ss(.6,.4,fr)*.5*sct
        # FEATHERS: rounded blades with a shaft and barbs
        m=(kind==2)
        if m.any() and s.fk is not None:
            _,q=cKDTree(s.P[s.fk]).query(pos[m],k=12,workers=4); U,W=s.local(pos[m],fl[m],B[m],q,s.fk); z=(.100*s.fz[s.fk])[q]; t,w,ok,b,wm=s.roof(U/z,W/z,.36,-.45,.85,3.2); zz=z[np.arange(len(b)),b]; e=(1-np.abs(w))*wm*zz; v=rb(e,.0021)*ok*.95; sh=rb(w*wm*zz,.0013)*ss(.12,.3,t)*ss(.96,.85,t)*.85; barb=rb(((t*13+np.abs(w)*2.6)%1-.5)*zz/13,.0008)*ss(.15,.35,np.abs(w))*ss(.95,.7,np.abs(w))*.42
            up(m,np.maximum.reduce([v,sh*ok,barb*ok])*(1-bare[m])); shd[m]=ss(.60,.25,t)*.9; hil[m]=ss(.30,.10,np.abs(w-.40))*ss(.50,.7,t)*ss(.98,.86,t)*ok
        # PANES
        _,q=s.pt.query(pos,k=10,workers=4); U,W=s.local(pos,fl,B,q,s.pk); kd_=kind[:,None]; ra=np.where(kd_==2,2.1,np.where(kd_==1,1.0,1.75)); g=np.sqrt((U/ra)**2+W**2)+np.where(kd_==1,.35*(np.abs(U)+np.abs(W)),0); sk=s.kind[s.pk][q]; g=g+(sk!=kd_)*.030; od=np.argsort(g,1)[:,:2]; R=np.arange(n); a,b_=g[R,od[:,0]],g[R,od[:,1]]; edge=(b_-a)*.5; idn=s.pid[q[R,od[:,0]]]; edge=np.where(s.pid[q[R,od[:,1]]]==idn,.03,edge); edge=np.minimum(edge,ks*.9)
        # PEN: folds in the body, toes, eyelids, the mouth, ear rims, whisker spots
        r=pos-s.c.hc; hs=s.c.hs; pen=ss(.42,.72,G['cre'])*.95; hd=G['headw']*(1-G['ear']); pen*=1-hd*ss(1.5,1.2,G['de'])
        pen=np.maximum(pen,hd*ss(.050,.028,G['dm'])); ev=np.array([e['c'] for e in s.c.eyes]); eu=np.array([e['ov'] for e in s.c.eyes]); w_=np.linalg.norm(pos[:,None]-ev[None],axis=2).argmin(1); hi=((pos-ev[w_])*eu[w_]).sum(1)/s.c.er
        pen=np.maximum(pen,hd*np.exp(-((G['de']-1.46-.10*hi)/.055)**2)*ss(.25,.60,hi)*.85); pen=np.maximum(pen,G['ear']*np.exp(-((G['inner']-.50)/.20)**2)*.0)
        if s.wt is not None: d,_=s.wt.query(pos,workers=4); pen=np.maximum(pen,hd*ss(.0040,.0022,d))
        ang=G['up']; comb=np.abs(np.mod((G['s_']*s.c.spL*(1-G['leg'])+pos[:,2]*G['leg'])/.012+.4*vn(pos,14.,5),1)-.5)*2; fb=1-np.clip(bare,0,1)
        return np.c_[line,np.clip(edge/.024,0,1),s.ph[idn],np.clip(seam/.10,0,1)],np.c_[np.clip(pen,0,1),comb,np.clip(shd*fb,0,1),np.clip(hil*fb,0,1)]
