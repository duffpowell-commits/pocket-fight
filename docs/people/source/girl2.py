"""The girl again, from the clean MakeHuman head (CC0). Every change slides skin ALONG the face, never out of it: a smooth copy of the face is fitted first, and
details (lids, nose, lips) ride on that. One area per function, so each can be looked at alone."""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from lib import *; import girl as G1
ball=G1.ball; ss=G1.ss
F0=dict(eye=1.50,eyeout=.0026,eyeup=.0004,tilt=.0009,open=.22,nose=.95,tip=.0014,nshort=.0022,jaw=.105,chinup=.0060,chinw=.10,smile=1.45,lips=.0,neck=.10,cheek=1.)
def hump(d): return np.clip(1-d*d,0,1)**2
def plate(d,a,b): return ss(b,a,d)                       # 1 inside a, 0 outside b, smooth between
C=np.array([0,-.022,1.285]); R0=.098
def toP(v): d=v-C; r=np.linalg.norm(d,axis=1); return np.c_[np.arctan2(d[:,0],-d[:,1])*R0,np.arcsin(np.clip(d[:,2]/r,-1,1))*R0,r]          # across, up, out: metres on a head-sized ball
def frP(p): a,e=p[:,0]/R0,p[:,1]/R0; return C+p[:,2:3]*np.c_[np.sin(a)*np.cos(e),-np.cos(a)*np.cos(e),np.sin(e)]
L=lambda *q: toP(np.array([q],float))[0]
class Base:
    """the face with its features ironed out: how far the skin is from the middle of the head, in every direction"""
    def terms(s,u,w): a,e=u/R0,w/R0; n=np.c_[np.sin(a)*np.cos(e),-np.cos(a)*np.cos(e),np.sin(e)]; return np.stack([n[:,0]**(2*i)*n[:,1]**j*n[:,2]**k for i in range(4) for j in range(2) for k in range(7) if 2*i+j+k<=7],1)
    def __init__(s,v,N):
        p=toP(v); n=(v-C)/p[:,2:3]; m=(v[:,2]>1.195)&(np.abs(p[:,0])<.150)&((N*n).sum(1)>.25)&(p[:,2]>.075); u,w=np.abs(p[:,0]),p[:,1]; e=L(.027,-.118,1.308); mo=L(0,-.129,1.2485); no=L(0,-.137,1.279)
        m&=~((np.hypot((u-e[0])/1.35,w-e[1])<.0135)|((u<.021)&(np.abs(w-mo[1])<.0165))|((u<.020)&(w>no[1]-.012)&(w<no[1]+.040))|(np.hypot(v[:,1]+.022,(v[:,2]-1.29)*.7)<.030)&(np.abs(v[:,0])>.060)); A=s.terms(p[m,0],p[m,1]); y=p[m,2]
        k=np.ones(len(y),bool)
        for it in range(12): s.c=np.linalg.solve(A[k].T@A[k]+1e-9*k.sum()*np.eye(A.shape[1]),A[k].T@y[k]); e_=y-A@s.c; k=(e_>-max(.0022,.008-.001*it))&(e_<max(.0030,.010-.001*it))          # points inside the mouth and nostrils fall out by themselves
        print('base fit error mm %.2f, kept %.2f'%(1e3*np.abs(e_[k]).mean(),k.mean()))
    def __call__(s,u,w): return s.terms(u,w)@s.c
def slide(p,B,u,w,s=1.): return np.c_[u,w,B(u,w)+(p[:,2]-B(p[:,0],p[:,1]))*s]                         # what stood out from the skin still stands out as much, times s
def on_part(p,m,fn): o=p.copy(); o[m]=fn(p[m]); return o
def eyes(p,B,E,f):
    E2=[]; front=p[:,2]>.055
    for c,r in E:
        q=toP(c[None])[0]; sx=np.sign(c[0]); d=np.hypot(p[:,0]-q[0],p[:,1]-q[1]); m=(d<.056)&front&(p[:,0]*sx>-.006)
        def fn(P):
            u,w=(P[:,0]-q[0])*sx,P[:,1]-q[1]; d=np.hypot(u,w); k=plate(d,.0165,.054)*ss(-.0285,-.0125,u); s=1+(f['eye']-1)*k; nu=q[0]+sx*(u*s+f['eyeout']*k); nw=q[1]+w*s*(1+f['open']*plate(d,.012,.024))+f['eyeup']*k+f['tilt']*k*np.clip(u/.012,-1,1.4); return slide(P,B,nu,nw,1+(f['eye']-1)*plate(d,.0165,.034))
        p=on_part(p,m,fn); n=np.array([[q[0]+sx*f['eyeout'],q[1]+f['eyeup'],0]]); n[0,2]=B(n[:,0],n[:,1])[0]+(q[2]-B(q[:1],q[1:2])[0])*f['eye']; E2.append((frP(n)[0],r*f['eye']))
    return p,E2
def nose(p,B,f):
    b=L(0,-.130,1.2790); t=L(0,-.137,1.2775); m=(np.abs(p[:,0])<.036)&(np.abs(p[:,1]-b[1])<.045)&(p[:,2]>.08)
    def fn(P):
        k=plate(np.hypot(P[:,0]/.020,(P[:,1]-b[1])/.018),.7,2.0); s=1+(f['nose']-1)*k; o=slide(P,B,P[:,0]*s,b[1]+(P[:,1]-b[1])*s+f['nshort']*k,s); o[:,1]+=f['tip']*hump(np.hypot(P[:,0]/.013,(P[:,1]-t[1])/.013))*ss(.110,.118,P[:,2]); return o
    return on_part(p,m,fn)
def mouth(p,B,f):
    """a smile: the corners slide out and up round the teeth and the cheeks lift"""
    q=f['smile']; c0=L(.0245,-.113,1.2485); k0=L(.040,-.103,1.2745); m=(p[:,2]>.07)&(np.abs(p[:,0])<.085)&(p[:,1]>-.080)&(p[:,1]<.03)
    def fn(P):
        ax=np.abs(P[:,0]); s=np.sign(P[:,0]); c=hump(np.hypot((ax-c0[0]-.002)/.034,(P[:,1]-c0[1])/.030)); k=hump(np.hypot((ax-k0[0])/.030,(P[:,1]-k0[1])/.027)); o=slide(P,B,P[:,0]+s*q*(.0040*c+.0006*k),P[:,1]+q*(.0038*c+.0034*k)); o[:,2]+=q*(.0004*k-.0002*c); return o
    return on_part(p,m,fn)
def lower(v,f):
    """jaw and chin: one smooth taper from the cheekbones down, and nose-to-chin a little shorter. The neck follows"""
    z=v[:,2]; o=v.copy(); o[:,0]*=1-f['jaw']*ss(1.300,1.222,z)*ss(1.135,1.185,z)*ss(.020,-.035,v[:,1])-f['chinw']*ss(1.250,1.222,z)*ss(1.185,1.205,z)*ss(-.075,-.100,v[:,1]); o[:,0]*=1-f['neck']*ss(1.215,1.185,z)*ss(1.120,1.160,z); o[:,2]+=f['chinup']*ss(1.262,1.212,z); return o
def shape(v,N,E,f=F0,only=None):
    B=Base(v,N); on=lambda n: only is None or n in only; p=toP(v); p0=p.copy()
    if on('mouth'): p=mouth(p,B,f)
    if on('nose'): p=nose(p,B,f)
    if on('eyes'): p,E=eyes(p,B,E,f)
    mv=np.abs(p-p0).max(1)>1e-9; v=v.copy(); v[mv]=frP(p[mv])
    if on('lower'): v=lower(v,f); E=[(lower(c[None],f)[0],r) for c,r in E]
    return v,E
def norm(o):
    me=o.data; n=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('normal',n); return n.reshape(-1,3).astype(float)
def head(f=F0,only=None):
    z={k:0. for k in G1.F0}; z['ball']=1.; o,E=G1.head(f=z); v,E=shape(co(o),norm(o),E,f,only); setco(o,v); return o,E
