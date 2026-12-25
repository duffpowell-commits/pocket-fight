"""Owl wings as a part of their own. Each feather is a small opaque blade; the fold is worked out feather by feather, so
nothing shears. Three shapes with the same points in the same order: folded, half, open. The arm hangs on its own shoulder joint."""
import numpy as np, json
from sdf import nrm
from PIL import Image
from coat import ss, vn
BLADE=np.array([0,.10,.28,.50,.72,.88,1.]); WID=np.array([.34,.72,1.,1.,.86,.55,.10]); SB=np.array([0,.40,.80,1.]); SW=np.array([.45,1.,.80,.14])          # along, half width
def lerp(a,b,t): return a*(1-t)+b*t
def slerp(a,b,t):
    a,b=nrm(a),nrm(b); w=np.arccos(np.clip(a@b,-1,1)); return a if w<1e-4 else (np.sin((1-t)*w)*a+np.sin(t*w)*b)/np.sin(w)
def arm(c,sd,t):
    f=c.g['frame']; S=c.P1+np.array([-.055,sd*f['cw']*.70,f['ch']*.50]); v=lambda x,y,z: np.array([x,sd*y,z])
    F=[v(-.135,.036,-.022),v(.150,.018,-.032),v(-.17,.004,.026)]; O=[v(-.045,.115,.115),v(.035,.165,.135),v(-.050,.120,.120)]
    hi=c.g['extra'].get('foldhigh')
    if hi: F=[v(-.125,.034,-.004),v(.075,.004,.092),v(-.095,-.030,-.012)]; O=[v(-.045,.105,.125),v(.045,.165,.125),v(-.040,.130,.105)]
    P=[S]; Z=c.g['extra'].get('wingsize',1.32)
    for a,b in zip(F,O): P.append(P[-1]+slerp(a,b,t)*lerp(np.linalg.norm(a),np.linalg.norm(b),t)*Z)
    return P                                                       # shoulder, elbow, wrist, fingertip
def feathers(c,sd,t):
    """one list of blades for this fold: root, direction, face normal, length, half width, strip, lift"""
    S,E,W,H=arm(c,sd,t); v=lambda x,y,z: nrm(np.array([x,sd*y,z])); out=[]
    if c.g['extra'].get('foldhigh'): return feathers_high(c,sd,t,S,E,W,H,v)
    nf=v(-.02,1,.34); no=nrm(np.cross(nrm(W-E),v(-1,.05,-.05))); no=no if no@np.array([0,-sd*.25,1.])>0 else -no; no=no if no@v(.3,-.3,.8)>0 else -no; no=nrm(no*1.0); n=slerp(nf,no,t)
    N1=10
    for i in range(N1):                                            # primaries, innermost first; the outermost lies underneath
        q=i/(N1-1); r=lerp(W,H,.10+.90*q); d=slerp(v(-1,-.02-.03*q,.085+.05*q),slerp(v(-.96,.20,-.18),v(-.18,.72,.66),q**.9),t); L=.33+.16*np.sin(np.pi*min(1,.25+.62*q)); out.append((r,d,n,L*1.22,.080,0,-.0040-.0022*i))
    N2=10
    for i in range(N2):                                            # secondaries along the forearm
        q=i/(N2-1); r=lerp(E,W,q); d=slerp(v(-1,.0,-.115+.12*q),v(-.98,.06+.13*q,-.24+.04*q),t); out.append((r,d,n,.330+.060*q,.058,1,.0010+.0018*(N2-i)))
    for row in range(4):                                           # scapulars: rows of body-sized feathers from the back out over the joint, so there is no bare root
        for i in range(7):
            q=(i+.5*(row%2))/6.5; bk=np.array([-.085*row+.045,-sd*(.055-.012*row),.030-.004*row]); r=lerp(S,E,q)*(1-.35*(1-q))+(S+bk)*.35*(1-q)+np.array([.030-.045*row-.045*t*(1-q)*row,0,.014-.010*t]); a=slerp(v(-1,-.06,-.10-.05*q),v(-.95,.06+.10*q,-.16),t)
            out.append((r,a,slerp(v(0,.72,.70),slerp(v(-.1,.10,1),n,.35+.5*q),t),.115+.030*q,.036,2,lerp(.013,.030,t)-.0025*row+.0012*(i%3)))
    for i in range(6):                                             # tertials: the long inner feathers that lie over the flank
        q=i/5; r=lerp(lerp(S,E,.15+.85*q)+np.array([-.02,0,.004]),lerp(S+np.array([-.15,-sd*.012,-.012]),E+np.array([-.01,0,-.004]),q),t); d=slerp(v(-1,-.06,-.09-.07*q),v(-.93,.10+.16*q,.02+.10*q),t); out.append((r,d,slerp(v(0,.75,.66),n,.35+.4*t),.24+.05*q+.05*t,lerp(.046,.062,t),1,lerp(-.006,.012,t)+.0012*i))
    for row,(Lk,wk,lift,st) in enumerate(((.200,.036,lerp(.030,.014,t),2),(.135,.032,lerp(.042,.022,t),2))):          # greater and median coverts
        for i in range(17):
            q=i/16; r=lerp(E,W,q/.56) if q<.56 else lerp(W,H,(q-.56)/.44*.85); a=slerp(v(-1,.0,-.17+.06*q),v(-.97,.08+.10*q,-.20),t) if q<.56 else slerp(v(-1,.02,-.06),slerp(v(-.92,.24,-.16),v(-.42,.70,.42),(q-.56)/.44),t)
            out.append((r+np.array([.006+.010*row,0,.004+.006*row]),a,n,Lk*(1-.25*q),wk,st,lift+.0012*(i%3)))
    for row in range(3):                                           # small scale-like feathers over the arm
        for i in range(15):
            q=(i+.5*(row%2))/15; P=lerp(S,E,q/.30) if q<.30 else (lerp(E,W,(q-.30)/.40) if q<.70 else lerp(W,H,(q-.70)/.30*.9)); a=slerp(v(-1,.0,-.20),v(-.93,.20+.25*q,-.05+.25*q),t)
            out.append((P+np.array([.026-.022*row,0,.022-.013*row]),a,n,lerp(.115,.085,t),lerp(.040,.027,t),3,lerp(.046,.031,t)-.004*row))
    for i in range(8):                                             # over the front of the fold, where shoulder and wrist meet
        q=i/7; r=lerp(lerp(S,W,q),lerp(S,E,q),t)+np.array([.040-.006*(i%2),0,.004]); out.append((r,slerp(v(-1,.0,-.14),v(-.93,.20,-.05),t),n,lerp(.120,.080,t),lerp(.040,.026,t),3,lerp(.050,.031,t)+.0012*(i%3)))
    out+=flank(c,sd,out if t==0 else None)
    return out
def feathers_high(c,sd,t,S,E,W,H,v):
    """a wing carried proud of the body, as on a perched owl or a griffin: wrist above the shoulder, long flight feathers swept past the hips"""
    out=[]; Z=c.g['extra'].get('wingsize',1.32)/1.32; nf=v(-.04,1,.34); no=nrm(np.cross(nrm(W-E),v(-1,.05,-.05))); no=no if no@v(.3,-.3,.8)>0 else -no; n=slerp(nf,no,t)
    for i in range(10):                                            # primaries: innermost first, outermost underneath
        q=i/9; r=lerp(W,H,.05+.95*q); d=slerp(v(-1,-.10+.03*q,-.40+.30*q),slerp(v(-.96,.20,-.18),v(-.18,.72,.66),q**.9),t); L=lerp(.44+.20*q,.40+.20*np.sin(np.pi*min(1,.25+.62*q)),t); out.append((r,d,n,L*1.16,lerp(.052,.098,t),0,lerp(-.004-.0030*i,-.0050-.0025*i,t)))
    for i in range(10):                                            # secondaries along the forearm
        q=i/9; r=lerp(E,W,q); d=slerp(v(-1,-.03,-.52+.12*q),v(-.98,.06+.13*q,-.24+.04*q),t); out.append((r,d,n,lerp(.27+.17*q,.40+.07*q,t),lerp(.044,.070,t),1,.0015+.0026*(9-i)*lerp(.6,1,t)))
    for row in range(4):                                           # scapulars, placed on the shoulder muscle in build()
        for i in range(7): out.append((S,v(-1,0,0),v(0,.7,.7),.13,.04,2,.01))
    for i in range(6):                                             # tertials: from the elbow back over the flank
        q=i/5; r=lerp(lerp(S,E,.45+.55*q),lerp(S+np.array([-.10,0,-.005]),E,q),t); d=slerp(v(-1,-.04,-.42+.02*q),v(-.93,.10+.16*q,.02+.10*q),t); out.append((r,d,slerp(nf,n,.5+.4*t),.25+.03*q+.07*t,lerp(.046,.066,t),1,.010+.0015*i))
    for row,(L0,L1,w0,w1,l0,l1) in enumerate(((.185,.215,.036,.044,.018,.018),(.120,.150,.032,.038,.027,.027))):          # greater, median coverts
        for i in range(17):
            q=i/16; r=lerp(E,W,q/.56) if q<.56 else lerp(W,H,(q-.56)/.44*.95); a=slerp(v(-1,-.02,-.55+.25*q),v(-.97,.08+.10*q,-.20),t) if q<.56 else slerp(v(-1,-.06,-.40+.32*(q-.56)/.44),slerp(v(-.92,.24,-.16),v(-.42,.70,.42),(q-.56)/.44),t)
            out.append((r+np.array([.008+.012*row,0,.004+.007*row]),a,n,lerp(L0,L1,t)*(1-.18*q),lerp(w0,w1,t),2,lerp(l0,l1,t)+.0014*(i%3)))
    for row in range(6):                                           # small feathers over the arm and the wrist
        for i in range(15):
            q=(i+.5*(row%2))/15; P=lerp(S,E,q/.24) if q<.24 else (lerp(E,W,(q-.24)/.46) if q<.70 else lerp(W,H,(q-.70)/.30*.95)); a=slerp(v(-1,.0,-.45),v(-.93,.20+.25*q,-.05+.25*q),t)
            out.append((P+np.array([.026-.013*row,0,.020-.008*row]),a,n,.082,.030,3,.046-.0028*row))
    for i in range(8):
        q=i/7; r=lerp(lerp(E,W,.35+.65*q),lerp(S,E,q),t)+np.array([.030-.006*(i%2),0,.006]); out.append((r,slerp(v(-.9,.0,-.45),v(-.93,.20,-.05),t),n,.095,.034,3,.045+.0012*(i%3)))
    return out
_FL={}
def flank(c,sd,fold):
    """side plumage: body feathers that lie over the lower edge of the folded wing, as on a real owl. They belong to the body, so they stay put when the wing opens"""
    key=(id(c),sd)
    if key not in _FL:
        fold=fold if fold is not None else feathers(c,sd,0.)[:-34]
        P=np.array([r+d*L*u-np.array([0,0,1.])*hw*.9 for r,d,n,L,hw,st,l in fold if st<=2 for u in (.2,.4,.6,.8,.95)]); x0,x1=c.P1[0]+.02,c.P1[0]-.34; o=[]
        for row in range(2):
            for i in range(17):
                x=x0+(x1-x0)*(i+.5*row)/16.5; near=np.abs(P[:,0]-x)<.035; z=P[near,2].min() if near.any() else c.P1[2]; g=ss(0,.35,(i+.5*row)/16.5)
                r=np.array([x+.03,sd*c.g['frame']['cw']*.85,z-.004-.020*row+.012*g]); o.append((r,nrm(np.array([-1,0.,.30-.12*g])),nrm(np.array([-.02,sd,.10])),.095-.012*row,.030,3,.030-.012*row))
        _FL[key]=o
    return _FL[key]
NF_=NF=34                                                             # the last feathers in the list: they belong to the coat and run round the rim of the folded wing
X0,LW=.045,.615                                                   # the folded wing runs from just ahead of the shoulder to beside the tail root
def _pc(u,xs,ys):
    from scipy.interpolate import PchipInterpolator
    return PchipInterpolator(xs,ys)(np.clip(u,0,1))
def outline(c,u):
    """the folded wing from the side: blunt and deep at the shoulder, drawn to a point beside the tail. Heights are measured from the shoulder joint"""
    k=c.g['frame']['ch']/.18; mid=_pc(u,[0,.12,.45,.8,1],[.088,.084,.092,.112,.122]); half=_pc(u,[0,.03,.09,.22,.45,.70,.88,1],[.010,.060,.096,.114,.100,.074,.046,.012]); return c.P1[2]+(mid-half)*k,c.P1[2]+(mid+half)*k
def swell(u,q):
    """how far the folded wing stands off the body: a full, rounded shoulder that thins toward the tips and closes on the skin all round its rim"""
    pr=np.clip(1-np.abs(2*q-1)**2.2,0,1)**.62; return (_pc(u,[0,.04,.13,.30,.60,.85,1],[0,.012,.034,.054,.045,.030,.018]))*pr
def grad(b,P,e=.004):
    G=np.stack([np.array([b.f(p+d)-b.f(p-d) for p in P]) for d in np.eye(3)*e],1); return nrm(G)
def onskin(b,P,it=5):
    P=P.copy()
    for _ in range(it): P=P-grad(b,P)*np.array([b.f(p) for p in P])[:,None]*.95
    return P
def lay_on(c,sd,x,z,h):
    """the point on the coat beside (x,z), lifted h along the skin's own normal"""
    P=np.c_[x,np.full(len(x),sd*c.g['frame']['cw']*1.25),z]; P=onskin(c.b,P); g=grad(c.b,P); return P+g*h[:,None],P,g
def root(c,sd,t):
    """the muscle that carries the wing: a broad oval on the side of the back that narrows to the elbow"""
    S,E,W,H=arm(c,sd,t); C0=S+np.array([-.060,-sd*.040,-.060]); pts=[C0,S,lerp(S,E,.35),lerp(S,E,.70),E,lerp(E,W,.5),W,H]
    rx=np.array([.125,.105,.076,.052,.034,.014,.009,.005]); rn=np.array([.064,.055,.045,.035,.024,.011,.008,.004]); out=[]; hi=c.g['extra'].get('foldhigh')
    if hi: rx=np.array([.120,.105,.082,.064,.054,.046,.036,.014]); rn=np.array([.060,.055,.048,.040,.033,.028,.022,.010])
    for i,p in enumerate(pts):
        a=nrm(pts[min(i+1,7)]-pts[max(i-1,0)]); rf=np.array([1.,0,0]) if not hi else nrm(np.array([t+.001,0,1-t])); ex=nrm(rf-(rf@a)*a); en=np.cross(a,ex); out.append((p,a,ex,en,rx[i],rn[i]))
    return out
def on_root(R,u,th):
    """a point on that muscle, u from the back (0) to the elbow (1), th round it from the front edge"""
    x=np.clip(u,0,1)*3+1; i=min(int(x),3); f=x-i; p,a,ex,en,rx,rn=[lerp(R[i][k],R[i+1][k],f) for k in range(6)]; n=nrm(ex*np.cos(th)/rx+en*np.sin(th)/rn); return p+ex*rx*np.cos(th)+en*rn*np.sin(th),n,nrm(a)
HX0,HLW=.055,.93                                                # the proud fold runs from ahead of the shoulder to past the hips
def outline_high(c,u):
    k=c.g['frame']['ch']/.18*c.g['extra'].get('foldsize',1.); tp=c.g['extra'].get('foldtaper',0.); lo=_pc(u,[0,.10,.30,.55,.80,1],[.045,-.080,-.100,-.060+.030*tp,.020+.052*tp,.100+.004*tp]); hi=_pc(u,[0,.05,.16,.40,.70,1],[.120,.205,.232,.190,.165-.016*tp,.128-.012*tp]); return c.P1[2]+lo*k,c.P1[2]+hi*k
def surf_high(c,sd,u,q,h):
    """the closed wing as a shell of its own: it rests on the ribs, rounds over the wrist in front and leans in over the back"""
    key=('ysk',id(c))
    if key not in _FL:
        us=np.linspace(0,1,24); l_,h_=outline_high(c,us); x=c.P1[0]+HX0-HLW*us; ys=[]
        for a in (0.,.12,.25): p,_,_=lay_on(c,1,x,np.minimum(l_+(h_-l_)*a,c.P1[2]+.10),np.zeros(24)); ys.append(p[:,1])
        y=np.max(ys,0); y=np.maximum(y,.045); y=np.convolve(np.r_[y[:1],y[:1],y,y[-1:],y[-1:]],np.ones(5)/5,'valid'); _FL[key]=(us,y)
    us,y=_FL[key]; Y=np.interp(u,us,y)+.012; l_,h_=outline_high(c,u); f=np.sqrt(np.clip(1-(1-np.clip(u/.11,0,1))**2,0,1)); f=.50+.50*f
    def at(u,q):
        Y=np.interp(u,us,y)+.012; l_,h_=outline_high(c,u); f=.45+.55*np.sqrt(np.clip(1-(1-np.clip(u/.13,0,1))**2,0,1)); qc=np.clip(q,0,1.1); yy=(Y*np.cos(np.minimum(qc**1.25*1.57,1.571))+c.g['extra'].get('foldbulge',.050)*np.sin(np.pi*np.clip(qc,0,1))*(1-.5*u))*f
        P=np.c_[c.P1[0]+HX0-HLW*u,sd*yy,l_+(h_-l_)*q]
        yk=.040+.060*np.clip(1-q,0,1)+.9*Y*np.clip(1-q,0,1)**.6; T=P.copy(); T[:,1]=sd*yk; T=onskin(c.b,T,4); T[:,1]=sd*np.maximum(T[:,1]*sd,.030); g_=grad(c.b,T); T=T+g_*(.004+.030*np.clip(1-np.abs(2*q-1)**2.2,0,1)**.6*(1-.65*u))[:,None]; k=ss(.12,.50,u)[:,None]          # behind the shoulder the wing settles on the ribs and the hip, with the fox's own back showing between the two
        return P*(1-k)+T*k
    e=.012; P=at(u,q); a=at(np.clip(u+e,0,1),q)-at(np.clip(u-e,0,1),q); b_=at(u,q+e)-at(u,q-e); n=nrm(np.cross(a,b_)); n*=np.sign((n*np.array([.0,sd,.45])).sum(1))[:,None]
    return P+n*h[:,None],P,n
def rimpath(c,s):
    """round the rim: from the top of the shoulder, over the front, and back along the lower edge"""
    if s<.30: q=1-s/.30; u=.13*(2*q-1)**2*1.; u=max(u,.0); lo,hi=outline(c,u); return u,(hi if q>.5 else lo),q>.5
    u=.13+(s-.30)/.70*.47; return u,outline(c,u)[0],False
def build(c,sd,t):
    hi=c.g['extra'].get('foldhigh'); NF=0 if hi else NF_; b=c.b; fs=feathers(c,sd,t); nm=len(fs)-NF; n0=20; sc_=range(n0,n0+28); sm0=n0+28+6+34; NS=6 if hi else 3; fold=range(sm0+15*NS,sm0+15*NS+8); mus={}
    if t>0:                                                        # feathers that clothe the muscle, on every side of it
        R=root(c,sd,t); back=np.array([-1.,0,0]); ang=lambda deg: np.radians(deg)*sd
        for k in sc_: row,i=divmod(k-n0,7); mus[k]=((i+.5*(row%2))/6.6,ang((25,70,115,160)[row]),.125,.040)
        for row in range(3):
            for i in range(5): mus[sm0+15*row+i]=((i+.5*(row%2))/4.9,ang((-30,-80,-130)[row]),.120,.042)
        for j,k in enumerate(fold): mus[k]=((j//2+.4)/4.2,ang((-5,-155)[j%2]),.115,.040)
    V=[];UV=[];F=[];lays=[];NB=[];ax=[]; al=[]
    for k,(r,d,n,L,hw,st,lift) in enumerate(fs):
        if k in mus: u_,th,L,hw=mus[k]; r,n,a=on_root(R,u_,th); d=lerp(back,a,.18+.42*u_); d=nrm(d-(d@n)*n); lift=.006+.002*(k%3)
        lat=nrm(np.cross(n,d)); n2=nrm(np.cross(d,lat)); o=len(V); B_,W_=(BLADE,WID) if st<2 else (SB,SW); m=len(B_); lays+=[lift]*(3*m)
        for i,(u,w) in enumerate(zip(B_,W_)):
            droop=-(.035*L*4)*u*u*.5; p=r+d*L*u+n2*(lift+droop*.5)
            for j,x in enumerate((-1,0,1)): V.append(p+lat*hw*w*x+n2*(.10*hw*(1-abs(x))-.05*hw*abs(x))); UV.append(((st+.5+.46*x*w)/4,.02+.96*u)); NB.append(n2+lat*x*.42); ax.append(x); al.append(u)
        for i in range(m-1):
            for j in range(2): a=o+i*3+j; F+=[(a,a+1,a+3),(a+1,a+4,a+3)]
    V=np.array(V); UV=np.array(UV); F=np.array(F); N=nrm(np.array(NB)); lay=np.array(lays); ax=np.array(ax); al=np.array(al); o=len(V); mv=o-NF*3*len(SB); own=np.repeat(np.arange(len(fs)),[3*(len(BLADE) if f[5]<2 else len(SB)) for f in fs]); info=dict(own=own,al=al)
    if t<=0:
        # the closed wing, laid out as rows on its own outline: flight feathers first, then coverts, then the small feathers of the shoulder, each row over the next
        U=np.zeros(o); Q=np.zeros(o); H=np.zeros(o); ol=outline_high if hi else outline; hs_=1.9 if hi else 1.; hu=lambda u: np.ptp(np.array(ol(c,np.atleast_1d(u))),0)
        def put(k,u0,q0,u1,q1,hw,ly,tip=.005):
            i=np.where(own==k)[0]; jt=np.random.default_rng(k*7+3).normal(size=3); arc=.045*(4*((q0+q1)/2)*(1-(q0+q1)/2)-.6)*(k>=20); u0=max(0,u0+arc+.007*jt[0]); u1=u1+arc+.012*jt[1]; q1=q1+.018*jt[2];  w=np.array([WID,SW][int(fs[k][5]>=2)]).repeat(3); a_=al[i]; uu=u0+(u1-u0)*a_; U[i]=np.clip(uu,0,1); Q[i]=np.clip(q0+(q1-q0)*a_**1.2+ax[i]*sd*hw*hs_*w/np.maximum(hu(np.clip(uu,0,1)),.03),0,1); H[i]=ly+tip*a_-.0030*np.abs(ax[i])
        for i in range(10): f=i/9; put(i,.40,.18+.50*f,.86+.14*f,.22+.36*f,.026,.0016*i)                         # long flight feathers: the tips that reach the tail
        for i in range(10): f=i/9; put(10+i,.24,.06+.80*f,.66+.20*f,.10+.74*f,.023,.010+.0016*i)                    # inner flight feathers, the upper ones over the lower
        for k in sc_: row,i=divmod(k-n0,7); put(k,.03+.085*i+.02*(row%2),.98-.085*row,.21+.085*i,.96-.09*row,.026,.034-.0022*row-.0010*i)
        for i in range(6): put(48+i,.20+.02*i,.92-.05*i,.70-.03*i,.94-.08*i,.024,.027-.0012*i)
        for row in range(2):
            for i in range(17): f=i/16; put(54+17*row+i,(.21,.13)[row],.03+.93*f,(.455,.33)[row]+.05*f,.04+.92*f,(.017,.0155)[row],(.0275,.0315)[row]+.0011*(i%2))
        for row in range(NS if hi else 0):                         # the shoulder: many small feathers, so no bare plate shows from the front
            for i in range(15): f=(i+.5*(row%2))/14.5; put(sm0+15*row+i,.0+.034*row,.02+.95*f,.072+.036*row,.02+.95*f,.0135,.0425-.0022*row+.0010*(i%2),.008)
        for row in range(0 if hi else 3):
            for i in range(15): f=(i+.5*(row%2))/14.5; put(sm0+15*row+i,.012+.062*row,.03+.94*f,.135+.062*row,.03+.94*f,.0185,.0385-.0026*row+.0010*(i%2))
        for j,k in enumerate(fold): put(k,.0,.12+.76*j/7,.085 if not hi else .05,.08+.84*j/7,.021 if not hi else .015,(.0405 if not hi else .0440)+.0010*(j%2))
        zl,zh=outline(c,U); X=c.P1[0]+X0-LW*U; Z=zl+(zh-zl)*Q; sw_=swell(U,Q); H=sw_+(H-.012)*np.clip(sw_/.020,.12,1)+.003
        if hi: V,foot,g=surf_high(c,sd,U,Q,H*1.15); Ns=g
        for j in range(NF):                                        # coat feathers round the rim, half on the body and half on the wing
            row=j%2; s=(j//2+.5*row)/16.6; ur,zr,top=rimpath(c,s); s2=min(1,s+.02); u2,z2,_=rimpath(c,s2); tx,tz=-LW*(u2-ur),z2-zr; ln=np.hypot(tx,tz)+1e-6; nx,nz=(tz/ln,-tx/ln); nx,nz=(nx,nz) if (nz<0 or s<.30) else (-nx,-nz)
            zl_,zh_=outline(c,ur); cz=(zl_+zh_)/2; ox,oz=(X0*0+(c.P1[0]+X0-LW*ur)-(c.P1[0]-.06),zr-cz); on=np.hypot(ox,oz)+1e-6; ox,oz=ox/on,oz/on                # outward, away from the wing's middle
            off=(.020,.040)[row] if s<.34 else (.002,.014)[row]; rx_=c.P1[0]+X0-LW*ur+ox*off+.018; rz_=zr+oz*off; dx,dz=-1.,(.02+.16*(s>.30)-.35*top*(s<.15)); dn=np.hypot(dx,dz); dx,dz=dx/dn,dz/dn; i0=mv+j*3*len(SB)
            for i,(a_,w_) in enumerate(zip(SB,SW)):
                for l,xl in enumerate((-1,0,1)): vi=i0+i*3+l; xs=-sd*xl; X[vi]=rx_+dx*.088*a_-dz*.030*w_*xs; Z[vi]=rz_+dz*.088*a_+dx*.030*w_*xs
            sl=slice(i0,i0+3*len(SB)); uu=np.clip((c.P1[0]+X0-X[sl])/LW,0,1); l_,h_=outline(c,uu); qq=np.clip((Z[sl]-l_)/(h_-l_),0,1); ins=(X[sl]<c.P1[0]+X0); U[sl]=uu; Q[sl]=qq
            ft=1. if s<.34 else .35; H[sl]=swell(uu,qq)*ins+.002+.003*ft+(.012*ft+.030*ins)*al[sl]**1.3-.003*np.abs(ax[sl])
        def surf(X,Z): u=np.clip((c.P1[0]+X0-X)/LW,0,1); l,h=outline(c,u); q=np.clip((Z-l)/(h-l),0,1); return lay_on(c,sd,X,Z,swell(u,q)*(X<c.P1[0]+X0))[0]
        if not hi: V,foot,g=lay_on(c,sd,X,Z,H); d_=.006; A=surf(X+d_,Z)-surf(X-d_,Z); B=surf(X,Z+d_)-surf(X,Z-d_); Ns=nrm(np.cross(A,B)); Ns*=np.sign((Ns*g).sum(1))[:,None]
        lt=np.zeros_like(V); I=np.arange(o)-(np.array([[0,1,2]]*(o//3)).ravel()); lt=nrm(V[I+2]-V[I]); lt*=np.sign((lt*np.r_[[V[1]-V[0]]]).sum(1)+1e-9)[:,None]*0+1; N=nrm(Ns+lt*ax[:,None]*.40); info.update(u=U,q=Q,foot=foot,g=g)
    else:
        nn=np.array([-.02,sd,.6]); nn/=np.linalg.norm(nn)
        for _ in range(8):
            dd=np.array([b.f(p) for p in V]); need=np.maximum(0,.020+np.clip(lay,-.01,.02)-dd)*(dd<.06); V=V+nn*need[:,None]*.8
        if NF: V[mv:]-=np.array([0,sd*.105,0])                              # the coat's rim feathers slip back under the coat as the wing lifts
    # the muscle itself: under the feathers, never bare. Folded, it is inside the body
    A=[];AN=[];AU=[];AF=[]; K=10; R=root(c,sd,max(t,.5)); cen=onskin(b,np.array([arm(c,sd,0.)[0]]))[0]-np.array([.05,sd*.045,0])
    for ri,(p,a,ex,en,rx,rn) in enumerate(R):
        for j in range(K):
            th=2*np.pi*j/K; r_=ex*rx*np.cos(th)+en*rn*np.sin(th); A.append(p+r_ if t>0 else cen+r_*.12); AN.append(nrm(ex*np.cos(th)/rx+en*np.sin(th)/rn)); AU.append((3.5/4+.10*np.cos(th),.10+.8*((ri*.37)%1.)))
    for i in range(len(R)-1):
        for j in range(K): p,q_=i*K+j,i*K+(j+1)%K; AF+=[(o+p,o+p+K,o+q_),(o+q_,o+p+K,o+q_+K)]
    V=np.r_[V,A]; UV=np.r_[UV,AU]; F=np.r_[F,np.array(AF)]; N=np.r_[N,AN]; c._winfo=info
    return V,N,UV,F,True
def texture(path,n=1024):
    """four strips, root at the top: flight feather, inner flight feather, covert, small feather. Colours are the owl photo's own."""
    import faces; from faces import owl_pal,fox_pal,look,front
    op,fp=owl_pal(),fox_pal(); im=np.zeros((n,n,3)); yy,xx=np.mgrid[:n,:n]; u=(yy+.5)/n; st=(xx*4//n); w=((xx+.5)/n*4-st-.5)*2; P=np.c_[(st*3.1+w*.5).ravel(),(u*2).ravel(),0*u.ravel()]
    n1=vn(P,6.,3).reshape(n,n); n2=vn(P,22.,4).reshape(n,n); barb=np.sin(150*(np.abs(w)*.55+u*1.0)); pale=np.array([.66,.43,.235]); dark=np.array([.055,.034,.024]); mid=np.array([.29,.125,.050]); fox=np.array([.45,.155,.035])
    k=(ss(-.10,.35,np.sin(2*np.pi*(u*np.choose(st,[7.5,6.5,4.2,2.2])+.10*np.abs(w)+.05*n1))+.35*n2))[...,None]; body=np.where((st<=1)[...,None],mid*.62,mid); col=pale*(1-k)+body*k
    e=ss(.45,1.,np.abs(w)+.2*n1)[...,None]; col=np.where((st>=2)[...,None],col*(1-.55*e)+fox*.55*e,col*(1-.35*e)+dark*.35*e)
    tip=ss(.86,1.,u+.03*n2)[...,None]; col=np.where((st<=1)[...,None],col*(1-.7*tip)+dark*.7*tip,col*(1-.75*tip)+dark*.75*tip)
    fl=(st<=1)[...,None]; col=np.where(fl,col*np.array([.62,.58,.56]),col*np.array([1.12,.92,.74])); edge=ss(.80,.97,np.abs(w))[...,None]*ss(.12,.3,u)[...,None]; col=np.where(fl,col*(1-.55*edge)+pale*.55*edge,col*(1-.45*edge)+dark*.45*edge)
    a=front('owl'); g=look(a.mean(2),640+520*np.abs((w*.5+.5)),870+320*(u*2%1)); g=np.clip(g/np.median(g),.45,1.9)**.35
    col=col*(1+.10*barb+.10*n2)[...,None]*g[...,None]; sh=np.exp(-(w/.055)**2)[...,None]; col=col*(1-.75*sh)+np.array([.50,.36,.22])*.75*sh; root=ss(.30,0,u)[...,None]; col=col*(1-.45*root)
    lum=col.mean(2,keepdims=True); sm=(st>=2)[...,None]; lv=(lum/np.quantile(lum[st>=2],.90))**.80; s3=(st==3)[...,None]; lv=np.where(s3,.45*lv+.55*(1.02-.62*ss(.60,1.,u+.12*np.abs(w))[...,None]),lv); col=np.where(sm,np.clip(lv,.10,1.)*np.ones(3),np.clip(col/FLS,0,1))      # the small shoulder feathers are plain with a dark edge; bars belong to the big ones
    Image.fromarray((np.clip(np.where(col<=.0031308,col*12.92,1.055*np.clip(col,1e-6,1)**(1/2.4)-.055),0,1)*255).astype('uint8')).save(path)
FLS=.30                                                          # flight feathers are stored bright in the sheet and brought down here, so they can also be lifted toward the coat at the rim
def tint(c,sd,seed):
    """one colour a point: every feather starts as the coat it grows from and turns owl toward the middle and the tips, so the wing has no edge of its own"""
    from coat import analyse,lin
    if c.g['extra'].get('foldhigh'):
        fs=feathers(c,sd,0.); V=build(c,sd,0.)[0]; inf=c._winfo; o=len(inf['own']); j=inf['own']; al=inf['al']; B=lin(c.g['pal']['base'])*np.array([1.02,.96,.90]); T_=np.array([.34,.150,.055]) if c.g['extra'].get('wingowl') else np.array([.40,.200,.085]); P_=np.array([.66,.47,.27])
        r=np.random.default_rng(seed+sd); jt=(1+.10*r.normal(size=len(fs)))[j][:,None]; fr=ss(.0,.20,inf['u'])[:,None]; kt=np.where(j<48,.42,np.where(j<54,.65,np.where(j<71,.90,np.where(j<88,.70,.26))))[:,None]; kt=np.maximum(kt,c.g['extra'].get('wingowl',0.)); col=B*(1-kt)+T_*kt
        tp=(ss(.45,.95,al)*np.where((j>=54)&(j<71),.80,np.where((j>=71)&(j<88),.62,.22)))[:,None]; col=col*(1-tp)+P_*tp; dk=(np.where(j>=88,.30,.16)*ss(.70,1.,al)*(np.arange(o)%3!=1))[:,None]; col=col*(1-dk); col=col*(.80+.26*ss(0,.7,al))[:,None]*jt; sp=((r.random(len(fs))[j]<.45)&(j>=88)&(al>.75))[:,None]*.35; col=col*(1-sp)+P_*sp; lw=(1-ss(.02,.30,inf['q']))[:,None]; fk=np.maximum((1-fr)*.62*(j>=71)[:,None],lw*.80); col=col*(1-fk)+B*(.80+.26*ss(0,.7,al))[:,None]*jt*fk
        fl=(j<20)|((j>=48)&(j<54)); fc=FLS*np.array([1.32,.96,.66])*jt*(.74+.26*ss(0,.45,al))[:,None]; lw_=(1-ss(.0,.30,inf['q']))[:,None]*.70; fc=fc*(1-lw_)+B*np.array([1.15,1.0,.9])*lw_; col=np.where(fl[:,None],fc,col); col=np.clip(np.r_[col,np.repeat((B*.8)[None],len(V)-o,0)],0,1)
        return np.where(col<=.0031308,col*12.92,1.055*np.clip(col,1e-6,1)**(1/2.4)-.055)
    fs=feathers(c,sd,0.); V=build(c,sd,0.)[0]; inf=c._winfo; o=len(inf['own']); st=np.array([f[5] for f in fs])[inf['own']]; j=inf['own']; al=inf['al']; u,q=inf['u'],inf['q']; mv=o-NF*3*len(SB)
    skin=analyse(c,inf['foot'],inf['g'],seed)['col']; base=lin(c.g['pal']['base']); mean=np.array([skin[j==k].mean(0) for k in range(len(fs))])[j]; skin=np.clip(.6*mean+.4*skin,0,1); wk=np.clip(ss(.0,.22,u)*ss(.02,.35,np.minimum(2*q,2*(1-q))),0,1)[:,None]; wk[mv:]=0; skin=skin*(1-.55*wk)+base*.80*.55*wk          # the coat's own russet, not its pale cape, runs over the wing
    fur=bool(c.g['extra'].get('furry')); tan=np.array([.40,.185,.070]) if fur else np.array([.40,.200,.085])                    # the owl's barring on the fox's russet
    rim=1-ss(.0,.55,np.minimum(np.minimum(2*q,2.6*(1-q)),u/.20)); rim[mv:]=1
    owl=np.where(j<48,.25,np.where(j<54,.55,np.where(j<71,.80,np.where(j<88,.62,.34))))*ss(.02,.34,u)
    k=(owl*(1-rim))[:,None]; col=np.clip((skin*(1-k)+tan*k)*(1.10-.22*rim[:,None]*(np.arange(o)<mv)[:,None]),0,1)
    fl=(st<2); w=((1-ss(.0,.75,al))*.45)[:,None]; fc=FLS*((1-w)+w*np.array([1.,.66,.46]))*np.array([.98,.66,.46]); e=((1-ss(0,.30,q))*.45+(1-ss(0,.22,1-q))*.25)[:,None]; fc=fc*(1-e)+np.clip(skin*1.3,0,1)*e; col=np.where(fl[:,None],fc,col)
    col[:mv]*=(.74+.30*ss(.0,.55,q[:mv]))[:,None]; col[mv:]*=(.72+.28*ss(0.,.6,al[mv:]))[:,None]
    base_=np.clip(np.repeat(skin[(u<.3)&(j<48)&(j>=20)].mean(0)[None],len(V)-o,0)*.95,0,1); col=np.clip(np.r_[col,base_],0,1)
    return np.where(col<=.0031308,col*12.92,1.055*np.clip(col,1e-6,1)**(1/2.4)-.055)
def export(c,OUT,seed=22):
    blob=[]; info=[]
    for sd,nm in ((1,'L'),(-1,'R')):
        sh=[build(c,sd,t) for t in (0.,.5,1.)]; V,N,UV,F,flip=sh[0]; F=F[:,::-1] if flip else F; info.append(dict(name='wing'+nm,nv=len(V),nf=len(F),shapes=['half','open'],color=1))
        blob+=[(V-c.P1).astype('<f4'),N.astype('<f4'),UV.astype('<f4'),F.astype('<i4')]
        blob+=[np.c_[tint(c,sd,seed),np.ones(len(V))].astype('<f4')]
        for s in sh[1:]: blob+=[(s[0]-c.P1).astype('<f4'),s[1].astype('<f4')]
    with open(f'{OUT}/wings.bin','wb') as fh: [fh.write(np.ascontiguousarray(a).tobytes()) for a in blob]
    json.dump(dict(bone='chest',parts=info),open(f'{OUT}/wings.json','w')); texture(f'{OUT}/wings_color.png'); print('wings',info,flush=True)
