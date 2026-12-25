"""One coat for the whole animal. Hair, scales and feathers are the same thing here: they grow in one
direction field (nose to tail, down each leg) from one colour map, and one can shift into another."""
import numpy as np, math
from numba import njit, prange
from sdf import nrm
def lin(h): c=np.array([int(h[i:i+2],16) for i in (0,2,4)])/255.; return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def ss(a,b,x): t=np.clip((x-a)/(b-a+1e-9),0,1); return t*t*(3-2*t)
@njit(parallel=True,fastmath=True,cache=True)
def vn(P,f,seed):
    out=np.empty(P.shape[0])
    def h(i,j,k):
        n=(i*374761393+j*668265263+k*1274126177+seed*982451653)&0x7fffffff
        n=((n^(n>>13))*1274126177)&0x7fffffff; return ((n^(n>>16))&0xffff)/65535.
    for q in prange(P.shape[0]):
        x=P[q,0]*f+100;y=P[q,1]*f+100;z=P[q,2]*f+100
        i=int(np.floor(x));j=int(np.floor(y));k=int(np.floor(z));u=x-i;v=y-j;w=z-k
        u=u*u*(3-2*u);v=v*v*(3-2*v);w=w*w*(3-2*w); r=0.
        for a in (0,1):
            for b in (0,1):
                for c in (0,1): r+=h(i+a,j+b,k+c)*(u if a else 1-u)*(v if b else 1-v)*(w if c else 1-w)
        out[q]=r*2-1
    return out
def fbm(P,f,seed): return .6*vn(P,f,seed)+.28*vn(P,f*2.1,seed+7)+.12*vn(P,f*4.3,seed+13)

def analyse(c,V,Nr,seed=0):
    """per point: where on the animal am I, which way does the coat run, what colour am I"""
    b=c.b; g=c.g; f,h,ct,pa,pl=g['frame'],g['head'],g['coat'],g['pat'],g['pal']; x=g.get('extra',{})
    D,T,A=b.attrs(V); nt=len(b.tubes); hd=V-c.hc; Lx,Ly,Lz=(hd@c.hf)/c.hs,(hd@c.hr)/c.hs,(hd@c.hu)/c.hs
    k0=np.sqrt((Lx/h['sl'])**2+(Ly/h['sw'])**2+(Lz/h['sh'])**2); Dk=(np.abs(k0-1)*c.hs*.9).astype(np.float32); D=np.maximum(D,0)
    W=np.exp(-(np.c_[D,Dk]-np.minimum(D.min(1),Dk)[:,None])/.016); W/=W.sum(1,keepdims=True)
    o={}; s=np.zeros(len(V)); fint=np.zeros(len(V)); flow=np.zeros((len(V),3)); up=np.zeros(len(V)); leg=np.zeros(len(V)); legt=np.zeros(len(V)); ear=np.zeros(len(V)); eart=np.zeros(len(V)); fin=np.zeros(len(V)); ph=np.zeros(len(V))
    o['L']=(Lx,Ly,Lz); flow-=W[:,nt:nt+1]*c.hf; up+=W[:,nt]*np.clip(Lz+.35,-1,1)
    for j,t in enumerate(b.tubes):
        m=t['meta']; i=np.clip((T[:,j]*(len(t['Q'])-1)).round().astype(int),0,len(t['Q'])-1); tg=t['T'][i]
        w=W[:,j]
        if t['name']=='spine': sj=T[:,j]*c.spL; s+=w*T[:,j]; ph+=w*sj; flow+=w[:,None]*tg; up+=w*np.cos(A[:,j])
        elif m.get('leg'): s+=w*m['s0']; ph+=w*(m['s0']*c.spL+T[:,j]*t['L']*1.0+.02); flow+=w[:,None]*tg; leg+=w; legt+=w*T[:,j]; up+=w*0
        elif m.get('ear'): flow+=w[:,None]*tg; ear+=w; eart+=w*T[:,j]; up+=w*.6; o.setdefault('inner',np.zeros(len(V))); o['inner']+=ss(.55,.95,w)*ss(.15,.7,Nr@m['face'])*ss(.10,.30,T[:,j])
        elif m.get('neck'):
            Q_=c.sp['Q']; from scipy.spatial import cKDTree as _K; js=_K(Q_).query(V)[1]; sv=js/(len(Q_)-1); s+=w*sv; ph+=w*sv*c.spL; flow+=w[:,None]*c.sp['T'][js]; d_=V-Q_[js]; up+=w*np.clip((d_*c.sp['N'][js]).sum(1)/np.maximum(np.linalg.norm(d_,axis=1),1e-4),-1,1)
        elif t['name']=='ruff': flow+=w[:,None]*tg; up+=w*np.clip(Lz+.35,-1,1)
        elif m.get('head'): flow-=w[:,None]*tg; up+=w*np.clip(Lz+.35,-1,1)
        else: flow+=w[:,None]*tg*m.get('flow',1); fin+=w*m.get('fin',0); fint+=w*m.get('fin',0)*T[:,j]; up+=w*(.5+.45*(m.get('fin',0)>.9)); s+=w*m.get('s0',.5)
    o.update(s=s,up=up,leg=leg,legt=legt,ear=ear,eart=eart,fin=fin)
    r=np.sqrt(Lx**2+Ly**2+Lz**2); isH=ss(c.s_neck*1.15,c.s_neck*.75,s)*(1-leg)*(1-np.clip(fin,0,1)); isH=np.maximum(isH,ear); o['headw']=isH
    # face flow: away from the nose, past the eyes
    nf=nrm(V-c.nosep); fl=flow*(1-(isH*(1-ear))[:,None])+nf*(isH*(1-ear))[:,None]
    fl[:,2]-=.18*(1-isH)*(1-leg)*np.clip(1-up,0,1)
    fl=fl-(fl*Nr).sum(1,keepdims=True)*Nr; o['flow']=nrm(fl)
    de=np.min([np.linalg.norm(V-(e['c']+e['o']*e['r']*.6),axis=1)/e['r'] for e in c.eyes],0); o['de']=de
    dn=np.linalg.norm(V-c.nosep,axis=1)/c.hs; o['dn']=dn
    mp=np.concatenate(c.mouth); from scipy.spatial import cKDTree; dm=cKDTree(mp).query(V)[0]/c.hs; o['dm']=dm
    # ---------------- pattern: one field over the whole skin
    n1=fbm(V,3.2,seed); n2=fbm(V,9.,seed+3)
    phase=ph+.030*n1*2+.010*n2; F=pa['freq']
    # stripes thin out toward the belly and break up; legs and tail keep rings
    bel=ss(-.15,-.85,up)*(1-leg)
    st=np.cos(2*np.pi*phase*F+1.7*(1-np.abs(up))*(1-leg)*.8)
    st=st+.35*up*(1-leg)-1.1*bel+.35*n2*pa.get('rough',1)
    if x.get('zphoto'):                 # real stripes, read off the zebra photo; the tail keeps rings of the same width
        import photo; tr=photo.zebra_trunk(c,s,up+.10*n1*0); ac=np.zeros(len(V))
        for j,t in enumerate(b.tubes):
            if t['meta'].get('leg'): ac+=W[:,j]*np.sin(A[:,j])*np.where(np.cos(A[:,j])<2,1,1)
        lgf=photo.zebra_leg(legt/np.maximum(leg,1e-3),ac/np.maximum(leg,1e-3)); tl=ss(c.s_hip*1.02,c.s_hip*1.02+(1-c.s_hip)*.22,s)*(1-leg)
        st=1.5*(tr*(1-tl)+np.clip(st,-1,1)*tl)*(1-leg)+1.5*(lgf-x.get('legthin',.45))*leg
    # saddle diamonds down the back, tied to the same phase so the two patterns lock together
    da=np.arccos(np.clip(up,-1,1))/np.pi
    di=1.25*np.cos(2*np.pi*phase*F*.5)+1.0-da*3.6+.3*n2
    di=np.maximum(di,1.5*np.cos(2*np.pi*phase*F*.5+np.pi)-.9-6*np.abs(da-.55))
    sp=2.6*(vn(V,pa.get('spotf',16.),seed+21)-.18)-1.3*bel
    tot=pa['stripe']+pa['diamond']+pa['spot']+1e-6
    q=(st*pa['stripe']+di*pa['diamond']+sp*pa['spot'])/tot
    if x.get('patmode')=='lock':        # stripes whose middles swell into diamonds on the back
        q=np.maximum(st-.10, di*.9-.15)
    # head: bars radiating from the eyes and brow
    phi=np.arctan2(np.abs(Ly),Lz+.12+.45*np.clip(Lx-.5,0,9)); brid=np.cos(phi*x.get('headbars',10.5)+.5*n1)-.05
    chk=np.cos(2*np.pi*(1.55*np.hypot(Lx+.25,Lz-.35)+.10*n1)); kb=ss(1.0,.75,phi); hb=brid*kb+chk*(1-kb)+.25*n2-.9*ss(-.45,-.75,Lz)
    q=q*(1-isH)+hb*isH
    e=.55*(1-pa['edge'])+.10
    m=ss(-e,e,q-.05)*min(1,tot)
    m*=1-ss(.75,.35,dn)*(1-x.get('nosemark',0)); m*=1-.75*ss(1.75,1.25,de)
    m*=1-ear*.9
    o['mark']=m
    # ---------------- colours
    base,belly,mark,acc=map(lin,(pl['base'],pl['belly'],pl['mark'],pl['accent']))
    col=np.broadcast_to(base,V.shape)*(1+.10*n1[:,None])*(1+.08*n2[:,None])
    und=np.clip((ss(.05,-.75,up) if not x.get('snaketail') else ss(-.42,-.88,up+.10*n1+.05*n2)*(s>c.s_sh*.85)+ss(.05,-.75,up)*(s<=c.s_sh*.85))*(1-leg)*(1-isH)+isH*(ss(-.05,-.55,Lz)*.9+ss(.95,.45,dn)*.55)+leg*ss(.6,1.,legt)*x.get('sock',.2),0,1)
    und=np.maximum(und,.8*ss(1.75,1.3,de)*(1-ear)) if x.get('eyering',1) else und
    col=col*(1-und[:,None])+belly*und[:,None]
    back=ss(.55,.98,up)*(1-isH)*(1-leg)*pa['dorsal']; col=col*(1-back[:,None])+mark*back[:,None]
    col=col*(1-m[:,None])+mark*m[:,None]
    tip=np.clip(ss(c.s_hip+(1-c.s_hip)*.78,1.,s)*(1-leg)*(1-ear)+ear*ss(.55,.95,eart)+leg*ss(.80,.95,legt)*x.get('boots',.6)+ss(.25,.95,fint),0,1)*x.get('tips',.8)
    tc=lin(x['tipcol']) if 'tipcol' in x else mark; col=col*(1-tip[:,None])+tc*tip[:,None]
    fc_=x.get('face')
    if 'tailtip' in x and not x.get('snaketail'): tk=ss(c.s_hip+(1-c.s_hip)*.74,c.s_hip+(1-c.s_hip)*.84,s+.02*n2)*(1-leg)*(1-ear)*(1-np.clip(fin,0,1)); col=col*(1-tk[:,None])+lin(x['tailtip'])*tk[:,None]; o['tailtip']=tk
    if 'inner' in o:
        k=np.clip(o['inner']*ss(.98,.7,eart),0,1)*.85; ic=.40*lin(x.get('earin','a8705f'))+.60*belly; ic=np.broadcast_to(ic,V.shape)*(1-(.42*ss(.62,.05,eart))*(1 if fc_ else 0))[:,None]; col=col*(1-k[:,None])+ic*k[:,None]
    for fn in x.get('paint',[]): col=fn(c,V,o,col,n1,n2)
    acc_m=x.get('accmask')
    if acc_m: k=np.clip(acc_m(c,V,o,n1,n2),0,1)[:,None]; col=col*(1-k)+acc*k
    fc=x.get('face')
    if x.get('photo'):
        import photo; pc,pw=photo.project(x['photo'],c,V,Nr); k=(pw*(1-ear)*x.get('photok',1.))[:,None]; tn=x.get('phototint')
        tone=lambda q: np.clip((q*.72+q.mean(1,keepdims=True)*.28)*1.12,0,1)
        pc=tone(pc)
        if tn is not None:                    # keep the photo's light and dark, take the new animal's colour
            g_=pc.mean(1,keepdims=True); pc=np.clip(.80*g_*lin(tn)/lin(tn).mean()+.20*pc,0,1)
        if fc:                                # the coat under the photo starts from the photo's own average, so its edge can't show
            pm=tone(photo.mean(x['photo'])[None])[0]; kb=(isH*(1-ear)*.9)[:,None]; col=col*(1-kb)+(pm*(1+.10*n1[:,None]))*kb
            bw_=lin(fc.get('base',pl['base'])); mix=fc.get('tone',.25); pc=np.clip(pc*(1-mix)+pc*(bw_/np.maximum(pm,1e-3))*mix,0,1)
        col=col*(1-k)+pc*k; o['photow']=k[:,0]
    if fc and fc.get('fso'): import faces; col=faces.paint(c,V,Nr,o,col,n1,n2,isH,de,dn,W); m=m*(1-isH); o['mark']=m
    elif fc:
        # one pattern: the zebra's face stripes run on from the neck, between the eyes and over the cheeks
        zf,zw=photo.zebra_face(c,V,Nr); nk_=photo.zebra_trunk(c,np.maximum(s,c.s_neck*1.001),up); side=ss(.35,.80,np.abs(Ly))*ss(.55,-.05,Lx)
        rg=np.cos(2*np.pi*(1.75*np.hypot(Lx-.62,(Lz-.05)*.95)+.05*n1))+.25*n2-.10      # rings that carry the neck stripes round the cheek
        zz=(zf*zw+rg*.55*(1-zw))*(1-side)+rg*.75*side
        keep=np.clip(ss(1.05,1.55,de)*.75+.25,0,1)*(1-.95*ss(.42,.20,dn))*(1-.55*ss(-.30,-.62,Lz)*ss(.1,.5,Lx))
        mf=ss(-.18,.42,zz+fc.get('bias',0.))*keep*fc.get('stripe',.8)*(1-ear)*isH
        dk=mark*(1-fc.get('soft',.15))+col.mean(0)*fc.get('soft',.15); col=col*(1-mf[:,None])+dk*mf[:,None]
        m=m*(1-isH)+mf; o['mark']=m
        # ears: striped tips and green backs, so they belong to the same animal
        eb=ear*ss(.50,.80,eart)*(1-np.clip(o.get('inner',0*dn),0,1)); col=col*(1-.75*eb[:,None])+mark*.75*eb[:,None]
    # bare skin: nose, lips, lids
    nz=h['nose']; q_=(h['mwt']/.36)**.5; nx,ny,nzz=[(V-(c.nosep-c.hf*nz*c.hs*.35))@a_/c.hs/max(nz,.01) for a_ in (c.hf,c.hr,c.hu)]; ny=ny/q_
    nk=ss(1.24,1.06,np.minimum(np.sqrt((nx/.80)**2+ny**2+((nzz-.12)/.50)**2),np.sqrt((nx/.72)**2+(ny/.55)**2+((nzz+.30)/.58)**2)))*(nx>-.3) if nz>.04 else 0*dn
    nc=np.broadcast_to(lin(x.get('nosecol','3a2624')),V.shape)
    if fc and nz>.04:
        ho=np.minimum(np.hypot((np.abs(ny)-.50)/.27,(nzz+.02)/.20),np.hypot((np.abs(ny)-.80)/.20,(nzz-.02)/.09)); ln_=np.exp(-(ny/.075)**2)*ss(.05,-.15,nzz)
        nc=nc*(.72+.55*ss(-.55,.45,nzz))[:,None]*(1+.16*vn(V,95.,seed+31))[:,None]; hk=np.maximum(ss(1.25,.8,ho),.75*ln_)[:,None]; nc=nc*(1-hk)+lin('170c0a')*hk
    col=col*(1-nk[:,None])+nc*nk[:,None]
    lip=ss(h.get('lipr',.055)*1.55,h.get('lipr',.055)*.9,dm)*(1-ear); col=col*(1-.8*lip[:,None])+lin('2a1816')*.8*lip[:,None]
    er_=c.er; rq=np.full(len(V),9.)
    for e in c.eyes:
        w_=V-e['oc']; a_,b_,v_=(w_@e['o'])/er_,(w_@e['ob'])/(er_*1.02),(w_@e['ov'])/(er_*e['eo']*.92); rq=np.minimum(rq,np.sqrt((a_*.55)**2+b_**2+v_**2))
        w_=V-e['inn']; rq=np.minimum(rq,.55+.5*np.sqrt(((w_@e['iv'])/(er_*.30))**2+((w_@e['ov'])/(er_*.10))**2+((w_@e['o'])/(er_*.6))**2))
    rim=ss(x.get('rim',1.17),1.06,rq)*(np.minimum(de,9)<1.6); col=col*(1-rim[:,None])+lin('17110f')*rim[:,None]
    o['bare']=np.clip(nk+lip*.9+rim,0,1); o['col']=np.clip(col,.002,1)
    # ---------------- how long is the coat here, and is it hair, scale or feather
    top=ss(.80,.985,up)*(1-leg)*(1-ear)*(1-ss(.55,1.0,Lx)*isH)
    ce=c.s_sh*.35+(1-c.s_sh*.35)*ct['crestend']; cr=top*ss(-.02,.02,s)*ss(ce+.10,ce-.10,s)
    ruff=np.exp(-((s-(c.s_neck*.55+c.s_sh*.45))/.055)**2)*(1-leg)*(1-ear)
    cheek=isH*(1-ear)*np.exp(-((Lx+.15)/.45)**2)*ss(.30,.75,np.abs(Ly))*ss(.35,-.25,Lz)
    tuft=ss(1-ct['tuft']*.22-.02,1.,s)*(1-leg)*(ct['tuft']>.02)
    fur=ct['fur']*(1-.45*isH)*(1-.55*leg*ss(.4,.9,legt))*(1-.35*ear)
    L=fur+ct['ruff']*.16*ruff+ct['ruff']*.26*cheek+ct['crest']*cr*(1-.45*isH)+ct['tuft']*.16*tuft
    L=np.where((isH>.5)&(ear<.5)&(cheek<.25)&(ruff<.3),np.minimum(L,.024),L); L=np.maximum(L,.019*isH*(1-ear)*(ct['fur']>.006)); L=np.maximum(L,.012*(ct['fur']>.006)); L=L*(1-.5*np.clip(o.get('inner',0*dn),0,1))+.016*np.clip(o.get('inner',0*dn),0,1)*ss(.85,.15,eart)*(ct['fur']>.006); L*=.40+.60*ss(1.1,1.7,de); L*=.45+.55*ss(.12,.8,dn); L*=1-o['bare']
    if x.get('brush'): u_=(s-c.s_hip)/(1-c.s_hip); br=ss(.05,.62,u_)*ss(1.10,.86,u_)*(1-leg); L=np.maximum(L,x['brush']*br); o['brush']=br
    L*=1-np.clip(fin,0,1)
    for fn in x.get('grow',[]): L=fn(c,V,o,L,n1)
    o['len']=L*(1+.18*n2); o['crest']=cr
    # scales creep in from the tail tip, the feet and the flank; hair holds the face, chest and spine longest
    sm=ct['scale']; g0=.95*ss(c.s_sh*.9,min(1,c.s_hip*1.25),s)*(1-leg)+leg*(.18+.95*ss(.15,.75,legt))+.22*(1-np.abs(up))-x.get('ruffhold',.30)*ruff-.55*cr*(ct['crest']>.02)-.55*isH-.5*ear+.16*n1+.06*n2+x.get('scaleface',0)*isH*(1-ear)
    o['g0']=g0; rf=x.get('_g0ref'); order=(np.searchsorted(rf,g0)/len(rf) if rf is not None else np.argsort(np.argsort(g0))/len(g0)) if .02<sm<.98 else np.full(len(V),sm)
    o['scale']=(ss(1-sm-x.get('melt',.13),1-sm+x.get('melt',.13),order) if .02<sm<.98 else order)*(1-np.clip(o['bare'],0,1))*(1-ss(.25,.5,fin))
    if fc and not fc.get('fso'):
        ctr=np.exp(-(Ly/.42)**2)*ss(-.35,.1,Lx)                                       # the cat holds the middle of the face
        want=.95*ss(.25,-.45,Lx)+.85*ss(-.12,-.55,Lz)+.70*ss(.50,.92,np.abs(Ly))+.55*ss(.62,1.0,Lz)+fc.get('bridge',0.)*np.exp(-(Ly/.17)**2)*ss(.35,.7,Lx)*ss(-.5,-.05,Lz)
        want=np.clip(want-.75*ctr*(1-fc.get('bridge',0.))+.30*n1+.12*n2,0,1.3)*(1-ear*.55)
        hs_=ss(1-fc['scale']-.22,1-fc['scale']+.30,want)*isH*ss(1.15,1.7,de)*ss(.16,.34,dn)
        o['scale']=np.maximum(o['scale']*(1-isH),hs_)*(1-np.clip(o['bare'],0,1)); gw=(ss(.15,1.0,want)*isH*fc.get('green',.35)*(1-m))[:,None]
        import photo; g0_=photo.snake_color(np.full(len(V),.05))*np.array(x.get('snakegain',(1.,1.,1.))); lum=o['col'].mean(1,keepdims=True)/np.maximum(g0_.mean(1,keepdims=True),1e-3)
        o['col']=np.clip(o['col']*(1-gw)+g0_*np.clip(lum,.5,1.5)*gw,.002,1)
    if x.get('scalemask'): o['scale']=np.clip(x['scalemask'](c,V,o,n1,n2),0,1)*(1-o['bare'])
    fz=x.get('feathermask'); o['feather']=np.clip(fz(c,V,o,n1,n2),0,1)*(1-o['bare']) if fz else np.full(len(V),ct['feather'])*(1-o['bare'])
    if x.get('owl'):
        w=x['owl']; f1=ss(1.0,.55,np.abs(s-(c.s_sh*.80))/(c.s_sh*(.62+.25*w.get('mantle',.5)))+.22*n1)*(1-leg)*(1-ear); f2=leg*(1-ss(.18,.62,legt+.12*n1))*(s<(c.s_sh+c.s_hip)/2)
        dis=isH*(1-ear)*ss(w.get('disc',2.6)+.35,w.get('disc',2.6)-.25,de+.25*n2)*ss(1.10,1.45,de)*ss(.20,.40,dn); cheekf=isH*(1-ear)*ss(.35,-.35,Lx+.15*n1)*.9
        o['disc']=dis; fe=np.clip(np.maximum.reduce([f1*(1-isH*.6),f2*w.get('legs',.8),dis,cheekf,np.clip(fin,0,1)*1.]),0,1); fe*=1-.85*top*(1-isH)*w.get('spinefur',1.)
        o['feather']=fe*(1-o['bare']); o['scale']=o['scale']*(1-ss(.25,.75,fe))
    if fc and fc.get('fso'): faces.second(c,V,Nr,o,n1,n2,isH,de,dn,m); o['s_']=s; return o
    if x.get('scaletint') is not None:
        import photo; k=(o['scale']*x.get('scaletintk',.5)*(1-m))[:,None]; sc_=photo.snake_color(np.where(leg>.5,.15,up)); g_=sc_.mean(1,keepdims=True); sc_=np.clip((g_+(sc_-g_)*x.get('snakesat',1.))*np.array(x.get('snakegain',(1.,1.,1.))),.004,1); o['col']=np.clip(o['col']*(1-k)+sc_*k,.002,1)
    o['s_']=s
    return o

def sample(V,F,n,rng,wt=None):
    a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]]; ar=.5*np.linalg.norm(np.cross(b-a,c-a),axis=1)
    if wt is not None: ar=ar*wt[F].mean(1)
    i=rng.choice(len(F),n,p=ar/ar.sum()); r1=np.sqrt(rng.random(n)); r2=rng.random(n)
    bc=np.stack([1-r1,r1*(1-r2),r1*r2],1); return i,bc
def take(X,F,i,bc): return (X[F[i]]*(bc[...,None] if X.ndim>1 else bc)).sum(1)

def hairs(c,V,F,Nr,o,n,seed,only=None):
    rng=np.random.default_rng(seed); ln=o['len']*(1-ss(.35,.75,np.maximum(o['scale'],o['feather']))*(1-np.clip(o['crest']*2,0,1)*(c.g['coat']['crest']>.02)))
    if only is not None: ln=ln*only
    d=ln/(ln+.006)*(ln>.0015)*(1+0*o['headw']+3*np.clip(o['crest']*c.g['coat']['crest']*6,0,1.5)+2.0*(ln>.09)); i,bc=sample(V,F,n,rng,d+1e-9)
    P,N,Fl,C,L=take(V,F,i,bc),nrm(take(Nr,F,i,bc)),take(o['flow'],F,i,bc),take(o['col'],F,i,bc),take(ln,F,i,bc); cr=take(o['crest'],F,i,bc)*(c.g['coat']['crest']>.02)
    keep=L>.0015; P,N,Fl,C,L,cr=[q[keep] for q in (P,N,Fl,C,L,cr)]
    cl=np.stack([fbm(P,14.,seed+5),fbm(P,14.,seed+6),fbm(P,14.,seed+8)],1)
    j=rng.normal(size=P.shape)*.16
    lay=np.where(cr>.3,.95,.36)[:,None]
    d0=nrm(nrm(Fl)*(1-lay*.55)+N*lay+.45*cl+j)
    L=L*(.65+.5*rng.random(len(L))); k=5; t=np.linspace(0,1,k)[None,:,None]
    bend=nrm(Fl)*.55+np.array([0,0,-.30])*np.clip(L*7,0,1)[:,None]*(1-cr[:,None]*.6)
    pts=P[:,None]-N[:,None]*.004+L[:,None,None]*(d0[:,None]*t*(1-.35*t)+bend[:,None]*t*t*.8)
    pts[...,2]=np.maximum(pts[...,2],.004)
    C=C*(1+.16*rng.normal(size=(len(C),1)))*(1+.04*rng.normal(size=C.shape)); 
    return pts.astype(np.float32),np.clip(C,.002,1),L

def plates(c,V,F,Nr,o,size,seed,key='scale',shape='scale',thr=.42,n=90000):
    """overlapping scales / feathers laid like roof tiles along the same flow as the hair"""
    rng=np.random.default_rng(seed+11); a=o[key]; i,bc=sample(V,F,n,rng,(a>thr*.7)+1e-9)
    P,N,Fl,C,q=take(V,F,i,bc),nrm(take(Nr,F,i,bc)),nrm(take(o['flow'],F,i,bc)),take(o['col'],F,i,bc),take(a,F,i,bc)
    hw,lg,up,s_,le=[take(o[k],F,i,bc) for k in ('headw','leg','up','s_','legt')]
    sz=size*(1-.50*hw)*(1-.42*lg)*(1-.30*ss(c.s_hip,1,s_)*(1-lg))*(.55+.45*ss(thr,.85,q))*(1+.35*ss(.75,.97,up)*(1-hw)*(1-lg))
    ok=q>thr+.12*(rng.random(len(q))-.5); P,N,Fl,C,sz,q=[z[ok] for z in (P,N,Fl,C,sz,q)]
    from scipy.spatial import cKDTree
    tr=cKDTree(P); alive=np.ones(len(P),bool); nb=tr.query_ball_point(P,sz*(.55 if shape=='scale' else .62))      # even spacing
    for k in range(len(P)):
        if alive[k]:
            for m in nb[k]:
                if m>k: alive[m]=False
    P,N,Fl,C,sz,q=[z[alive] for z in (P,N,Fl,C,sz,q)]; n=len(P)
    B=np.cross(N,Fl)
    if shape=='scale': prof=[(-.52,.16,0),(-.25,.42,.02),(.12,.47,.07),(.48,.32,.10),(.82,.05,.08)]; ridge=.085; lift=.045
    else: prof=[(-.5,.10,0),(-.2,.40,.05),(.3,.50,.12),(.8,.42,.15),(1.15,.24,.13),(1.32,.05,.10)]; ridge=.05; lift=.14
    vs=[]; ks=[]
    for u,w,zz in prof:
        for sd in (-1,-.5,0,.5,1): vs.append((u,w*sd,zz+ridge*(1-abs(sd))-.10*sd*sd)); ks.append((u+.5,abs(sd)))
    vs=np.array(vs); ks=np.array(ks); m=len(prof); fs=[]
    for a_ in range(m-1):
        for b_ in range(4): p=a_*5+b_; fs.append((p,p+1,p+6,p+5))
    fs=np.array(fs); jit=1+.12*rng.normal(size=n); S=(sz*jit)[:,None,None]
    X=P[:,None]+S*(vs[None,:,0:1]*Fl[:,None]+vs[None,:,1:2]*B[:,None]+(vs[None,:,2:3]+lift*(vs[None,:,0:1]+.3))*N[:,None])
    shade=(1.10-.38*ks[:,1]**2+(.34*np.exp(-(ks[:,1]/.30)**2) if shape=='scale' else 0))*(.80+.30*np.clip(ks[:,0],0,1)); 
    Cc=C[:,None]*(1+.10*rng.normal(size=(n,1,1)))*shade[None,:,None]
    return X.reshape(-1,3).astype(np.float32),(fs[None]+np.arange(n)[:,None,None]*len(vs)).reshape(-1,4),np.clip(Cc.reshape(-1,3),.002,1),n
