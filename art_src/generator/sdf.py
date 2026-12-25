"""One smooth body from tubes + ellipsoids. Every limb, the neck, the tail and the ears grow out of
one field, so there is no join to hide."""
import numpy as np, numba as nb
from numba import njit, prange

@njit(fastmath=True, cache=True)
def _ell(bx, nx, tx, w, h, t):
    k0 = np.sqrt((bx/w)**2 + (nx/h)**2 + (tx/t)**2)
    k1 = np.sqrt((bx/(w*w))**2 + (nx/(h*h))**2 + (tx/(t*t))**2)
    if k1 < 1e-9: return -min(w, h)
    return k0*(k0-1.0)/k1

@njit(fastmath=True, cache=True)
def tube_d(px, py, pz, P, B, N, W, H, cup, i0, i1):
    best = 1e18; bi = i0; bt = 0.0
    for i in range(i0, i1-1):
        ax=P[i,0]; ay=P[i,1]; az=P[i,2]
        dx=P[i+1,0]-ax; dy=P[i+1,1]-ay; dz=P[i+1,2]-az
        L=dx*dx+dy*dy+dz*dz+1e-12
        t=((px-ax)*dx+(py-ay)*dy+(pz-az)*dz)/L
        if t<0: t=0.0
        elif t>1: t=1.0
        ex=px-ax-t*dx; ey=py-ay-t*dy; ez=pz-az-t*dz
        r2=ex*ex+ey*ey+ez*ez
        if r2<best: best=r2; bi=i; bt=t
    i=bi; t=bt
    ex=px-(P[i,0]*(1-t)+P[i+1,0]*t); ey=py-(P[i,1]*(1-t)+P[i+1,1]*t); ez=pz-(P[i,2]*(1-t)+P[i+1,2]*t)
    bx=B[i,0]*(1-t)+B[i+1,0]*t; by=B[i,1]*(1-t)+B[i+1,1]*t; bz=B[i,2]*(1-t)+B[i+1,2]*t
    nx=N[i,0]*(1-t)+N[i+1,0]*t; ny=N[i,1]*(1-t)+N[i+1,1]*t; nz=N[i,2]*(1-t)+N[i+1,2]*t
    w=W[i]*(1-t)+W[i+1]*t; h=H[i]*(1-t)+H[i+1]*t
    b=ex*bx+ey*by+ez*bz; n=ex*nx+ey*ny+ez*nz
    r2=ex*ex+ey*ey+ez*ez
    tt=np.sqrt(max(0.0, r2-b*b-n*n))
    n=n-cup*b*b
    return _ell(b, n, tt, w, h, min(w,h)), (i-i0+t)/(i1-i0-1), np.arctan2(b/w, n/h)

@njit(fastmath=True, cache=True)
def smin(a, b, k):
    if k <= 1e-6: return min(a,b)
    h = max(k-abs(a-b), 0.0)/k
    return min(a,b) - h*h*h*k/6.0

@njit(fastmath=True, cache=True)
def field(px,py,pz, P,B,N,W,H, off,cup,tk, bb, EC,ER,EM,Ek,Eop, use_sub):
    d = 1.0
    for j in range(off.shape[0]-1):
        dx=max(bb[j,0]-px,0.0,px-bb[j,3]); dy=max(bb[j,1]-py,0.0,py-bb[j,4]); dz=max(bb[j,2]-pz,0.0,pz-bb[j,5])
        if dx*dx+dy*dy+dz*dz > 0.03: continue
        dd,_,_ = tube_d(px,py,pz,P,B,N,W,H,cup[j],off[j],off[j+1])
        d = smin(d, dd, tk[j])
    for pas in range(2):
        if pas==1 and not use_sub: break
        for e in range(EC.shape[0]):
            if (Eop[e]<0) != (pas==1): continue
            x=px-EC[e,0]; y=py-EC[e,1]; z=pz-EC[e,2]
            a=EM[e,0,0]*x+EM[e,0,1]*y+EM[e,0,2]*z
            b=EM[e,1,0]*x+EM[e,1,1]*y+EM[e,1,2]*z
            c=EM[e,2,0]*x+EM[e,2,1]*y+EM[e,2,2]*z
            dd=_ell(b,c,a,ER[e,1],ER[e,2],ER[e,0])
            if Eop[e]>0: d=smin(d,dd,Ek[e])
            else: d=-smin(-d,dd,Ek[e])
    return d

@njit(parallel=True, fastmath=True, cache=True)
def grid(x0,y0,z0,vx,nx,ny,nz, P,B,N,W,H,off,cup,tk,bb,EC,ER,EM,Ek,Eop):
    out=np.empty((nx,ny,nz),np.float32)
    for i in prange(nx):
        for j in range(ny):
            for k in range(nz):
                out[i,j,k]=field(x0+i*vx,y0+j*vx,z0+k*vx,P,B,N,W,H,off,cup,tk,bb,EC,ER,EM,Ek,Eop,True)
    return out

@njit(parallel=True, fastmath=True, cache=True)
def attrs(V,P,B,N,W,H,off,cup):
    nt=off.shape[0]-1; n=V.shape[0]
    D=np.empty((n,nt),np.float32); T=np.empty((n,nt),np.float32); A=np.empty((n,nt),np.float32)
    for i in prange(n):
        for j in range(nt):
            d,t,a=tube_d(V[i,0],V[i,1],V[i,2],P,B,N,W,H,cup[j],off[j],off[j+1])
            D[i,j]=d;T[i,j]=t;A[i,j]=a
    return D,T,A

def nrm(v): v=np.asarray(v,float); return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)

class Body:
    def __init__(s): s.tubes=[]; s.ells=[]; s._c=None
    def tube(s,name,pts,w,h,lat=(0,1,0),k=0.08,cup=0.0,n=None,**meta):
        """pts control points; w,h half sizes at those points (smoothly interpolated)."""
        from scipy.interpolate import PchipInterpolator, CubicSpline
        pts=np.asarray(pts,float); seg=np.linalg.norm(np.diff(pts,axis=0),axis=1); u=np.r_[0,np.cumsum(seg)]; u/=u[-1]
        n=n or max(6,int(6*len(pts)))
        uu=np.linspace(0,1,n)
        Q=(CubicSpline(u,pts,axis=0) if len(pts)>2 else (lambda q: pts[0]+(pts[1]-pts[0])*q[:,None]))(uu) if not meta.get('linear') else np.stack([np.interp(uu,u,pts[:,i]) for i in range(3)],1)
        uw=np.linspace(0,1,len(w)) if len(w)!=len(pts) else u
        w=PchipInterpolator(uw,w)(uu); h=PchipInterpolator(uw,h)(uu)
        T=nrm(np.gradient(Q,axis=0)); lat=np.broadcast_to(np.asarray(lat,float),Q.shape)
        Bv=nrm(lat-(lat*T).sum(1,keepdims=True)*T); Nv=np.cross(T,Bv)
        Nv=np.where((Nv[:, 2:3].mean()<0) & (not meta.get('keepn',False)),-Nv,Nv)
        s.tubes.append(dict(name=name,Q=Q,T=T,B=Bv,N=Nv,w=np.maximum(w,.002),h=np.maximum(h,.002),k=k,cup=cup,meta=meta,L=seg.sum())); s._c=None
        return s.tubes[-1]
    def ell(s,c,r,fwd=(1,0,0),up=(0,0,1),k=0.05,op=1,name=''):
        f=nrm(fwd); b=nrm(np.cross(up,f)); u=np.cross(f,b)
        s.ells.append(dict(c=np.asarray(c,float),r=np.asarray(r,float),M=np.stack([f,b,u]),k=k,op=op,name=name)); s._c=None
    def pack(s):
        if s._c is None:
            off=np.r_[0,np.cumsum([len(t['Q']) for t in s.tubes])].astype(np.int64)
            cat=lambda key: np.concatenate([t[key] for t in s.tubes]).astype(np.float64)
            bb=np.array([np.r_[(t['Q']-np.maximum(t['w'],t['h'])[:,None]).min(0),(t['Q']+np.maximum(t['w'],t['h'])[:,None]).max(0)] for t in s.tubes])
            E=s.ells or [dict(c=np.array([0,0,-9.]),r=np.ones(3)*.01,M=np.eye(3),k=.01,op=1)]
            s._c=(cat('Q'),cat('B'),cat('N'),cat('w'),cat('h'),off,np.array([t['cup'] for t in s.tubes],float),np.array([t['k'] for t in s.tubes],float),bb,
                  np.array([e['c'] for e in E]),np.array([e['r'] for e in E]),np.array([e['M'] for e in E]),np.array([e['k'] for e in E],float),np.array([e['op'] for e in E],np.int64))
        return s._c
    def f(s,p,sub=True): return field(p[0],p[1],p[2],*s.pack(),sub)
    def march(s,o,d,start=0.0,step=.004,maxd=2.0,sub=False):
        """from inside point o walk along d until the skin; returns the skin point"""
        o=np.asarray(o,float); d=nrm(d); t=start
        while t<maxd and s.f(o+d*t,sub)<0: t+=step
        return o+d*t
    def mesh(s,lo,hi,vx):
        from skimage.measure import marching_cubes
        lo=np.asarray(lo,float); n=np.ceil((np.asarray(hi)-lo)/vx).astype(int)+1
        g=grid(lo[0],lo[1],lo[2],vx,n[0],n[1],n[2],*s.pack())
        v,f,_,_=marching_cubes(g,0.0,allow_degenerate=False)
        return v*vx+lo,f
    def attrs(s,V):
        c=s.pack(); return attrs(V.astype(np.float64),*c[:7])
