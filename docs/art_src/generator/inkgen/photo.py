"""Real photos as the source: line a photo's landmarks up with the model's, then read coat and iris colour from it.
Only CC0 / public domain photos go in here. Each one is listed in REFERENCES.md with its source and licence."""
import numpy as np
from scipy.ndimage import grey_opening, gaussian_filter, map_coordinates
from scipy.interpolate import RBFInterpolator
from PIL import Image
R='/home/user/wm/ref/'
lin=lambda c: np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
# landmarks in photo pixels. near = the side facing the camera
P=dict(cat=dict(file='cat_chelsea.png',gain=np.array([1.42,1.66,1.80]),near=(171,115.7),far=(318,136.7),nose=(266,239),lip=(257,268),brow=(262,60),cheek=(75,150),chin=(247,291),jaw=(120,205),
   eye=(171,115.7,31.5,29.),light=(95,125,215,195),dark=(212,10,290,62),white=(30,215,105,295)))
C={}
def load(n):
    if n not in C:
        d=P[n]; a=np.asarray(Image.open(R+d['file']).convert('RGB'),float)/255.
        b=np.stack([grey_opening(a[...,i],size=(5,5)) for i in range(3)],2); w=np.clip((a.mean(2)-b.mean(2)-.05)/.06,0,1)[...,None]; w=np.stack([gaussian_filter(w[...,0],.6)],2)
        a=a*(1-w)+b*w; C[n]=np.clip(lin(a)*d['gain'],.002,1)
    return C[n]
def patch(n,k): x0,y0,x1,y1=P[n][k]; return load(n)[y0:y1,x0:x1].reshape(-1,3)
def mean(n): return patch(n,'light').mean(0)
def hexof(c): c=np.clip(c,0,1); s=np.where(c<=.0031308,c*12.92,1.055*c**(1/2.4)-.055); return ''.join('%02x'%int(round(v*255)) for v in s)
def palette(n):
    L,D,W=patch(n,'light'),patch(n,'dark'),patch(n,'white'); l=D.mean(1); w=W.mean(1)
    return dict(base=hexof(np.median(L,0)),mark=hexof(D[l<np.quantile(l,.12)].mean(0)),belly=hexof(W[w>np.quantile(w,.6)].mean(0)))
def iris(n,k=24):
    im=load(n)/P[n]['gain']*np.array([1.75,1.9,1.7]); x,y,rx,ry=P[n]['eye']; out=[]
    for r in np.linspace(.0,1,k):
        rr=max(r,.42); t=np.linspace(0,2*np.pi,180); px,py=x+rx*rr*np.cos(t),y+ry*rr*np.sin(t); c=np.stack([map_coordinates(im[...,i],[py,px],order=1) for i in range(3)],1); g=c.mean(1); c=c[(g>np.quantile(g,.25))&(g<np.quantile(g,.85))]; out.append(np.median(c,0))
    return np.array(out)
def project(n,c,V,N,im=None):
    d=P[n]; im=load(n) if im is None else im; hs=c.hs; ns=-1                       # near side of the head is -hr for this camera
    loc=lambda p: np.stack([(p-c.hc)@a/hs for a in (c.hf,c.hr,c.hu)],-1)
    ey={e['sd']:e['c']+e['o']*e['r']*.8 for e in c.eyes}
    skin=lambda o,dr: c.b.march(c.H(*o),dr)
    L=dict(near=ey[-1],far=ey[1],nose=c.nosep,lip=c.mouth[0][0],brow=skin((0,0,0),c.hf*.75+c.hu*.95),cheek=skin((-.05,0,-.02),-c.hr-c.hf*.05),chin=skin((.35,0,-.35),c.hf*.6-c.hu*.8),jaw=skin((.15,0,-.3),-c.hr-c.hu*.15))
    X=np.array([loc(v) for v in L.values()]); U=np.array([d[k] for k in L],float); A=np.c_[X,np.ones(len(X))]; wt=np.array([4,2.5,4,2,1,1.5,1.5,1])[:,None]
    M=np.linalg.lstsq(np.r_[A*wt,.35*np.eye(4)[:3]],np.r_[U*wt,np.zeros((3,2))],rcond=None)[0]
    rb=RBFInterpolator(X,U-A@M,kernel='thin_plate_spline',smoothing=.002)
    Q=loc(V); y=Q[:,1]; mir=1/(1+np.exp(-(y-.10)/.035)); Qm=Q.copy(); Qm[:,1]=-np.abs(y); out=0
    nl=np.stack([N@a for a in (c.hf,c.hr,c.hu)],1); nlm=nl.copy(); nlm[:,1]*=np.where(y>0,-1,1); vd=np.cross(M[:3,0],M[:3,1]); vd/=np.linalg.norm(vd); vd*=np.sign(vd[0])
    sel=np.linalg.norm(Q,axis=1)<2.6; col=np.zeros((len(V),3)); w=np.zeros(len(V))
    def look(q,nn):
        uv=np.c_[q,np.ones(len(q))]@M+rb(q); h,wd=im.shape[:2]; m=np.minimum.reduce([uv[:,0]-4,wd-5-uv[:,0],uv[:,1]-4,h-5-uv[:,1]]); cc=np.stack([map_coordinates(im[...,i],[uv[:,1],uv[:,0]],order=1,mode='nearest') for i in range(3)],1)
        f=nn@vd; return cc,(lambda z:z*z*(3-2*z))(np.clip(m/60,0,1))*np.clip((f-.10)/.30,0,1)
    a,wa=look(Q[sel],nl[sel]); b,wb=look(Qm[sel],nlm[sel]); k=mir[sel]; wa=wa*(1-k)+1e-6; wb=wb*k+1e-6
    col[sel]=(a*wa[:,None]+b*wb[:,None])/(wa+wb)[:,None]; w[sel]=np.clip(wa+wb,0,1); return col,w

# ---------------------------------------------------------------- zebra: Grant's zebra, Gary Stolz / USFWS, public domain
# station on the spine -> (top of the back, bottom of the belly) in the photo. The model's own s goes with each.
Z_TOP=np.array([(484,160),(400,190),(318,248),(248,283),(150,302),(62,308),(3,314)],float)
Z_BOT=np.array([(512,362),(470,412),(446,478),(300,560),(165,612),(62,628),(3,628)],float)
Z_LEG=[(484,287,368),(540,290,366),(600,294,352),(660,297,347),(708,297,342)]     # y, left edge, right edge of the front leg
def _z():
    if 'zf' not in C:
        a=lin(np.asarray(Image.open(R+'zebra_grants_fws.png').convert('RGB'),float)/255.); g=a.mean(2); lo=gaussian_filter(g,18); d=np.clip((.5*lo+.09-g)/.11,-1,1)   # + dark stripe, - light coat
        C['zf']=gaussian_filter(d,1.1); C['zc']=a
    return C['zf']
def _at(im,x,y): return map_coordinates(im,[np.clip(y,1,im.shape[0]-2),np.clip(x,1,im.shape[1]-2)],order=1)
def zebra_trunk(c,s,up):
    """signed stripe field read off the photo's flank and neck; back to belly = top to bottom line"""
    from scipy.interpolate import PchipInterpolator as PI
    f=_z(); ks=np.array([c.s_neck,c.s_neck*.55+c.s_sh*.45,c.s_neck*.2+c.s_sh*.8,c.s_sh*1.06,(c.s_sh+c.s_hip)*.5,c.s_sh*.2+c.s_hip*.8,c.s_hip]); t=np.where(s>ks[-1],2*ks[-1]-s,s); t=np.clip(t,ks[0],ks[-1])
    tp=PI(ks,Z_TOP)(t); bt=PI(ks,Z_BOT)(t); d=np.clip(np.arccos(np.clip(up,-1,1))/np.pi*1.06+.035,0,1); q=(1-np.cos(d*np.pi))/2*.35+d*.65
    p=tp*(1-q)[:,None]+bt*q[:,None]; return _at(f,p[:,0],p[:,1])
def zebra_leg(legt,across):
    """the front leg's rings, folded back and forth to fill a whole leg"""
    f=_z(); L=np.array(Z_LEG,float); u=np.clip(legt,0,1)*1.15; u=1-np.abs(1-np.mod(u,2)); y=L[0,0]+(L[-1,0]-L[0,0])*u; l=np.interp(y,L[:,0],L[:,1]); r=np.interp(y,L[:,0],L[:,2]); k=.14+.72*np.clip(across*.5+.5,0,1); return _at(f,l*(1-k)+r*k,y)
def zebra_palette():
    _z(); a=C['zc'][300:600,20:300].reshape(-1,3); g=a.mean(1); return dict(light=hexof(np.median(a[g>np.quantile(g,.7)],0)),dark=hexof(np.median(a[g<np.quantile(g,.2)],0)))
def zebra_face(c,V,N):
    """the zebra photo's own face stripes, laid on this head: + stripe, - light coat, and how much of the photo is there"""
    if 'zface' not in C:
        a=lin(np.asarray(Image.open(R+'zebra_grants_fws.png').convert('RGB'),float)/255.); g=a.mean(2); lo=gaussian_filter(g,9); C['zface']=gaussian_filter(np.clip((.62*lo+.055-g)/.085,-1,1),.8)
    f=C['zface'][...,None]*np.ones(3); q,w=project('zebra',c,V,N,f); return q[:,0],w
P['zebra']=dict(file='zebra_grants_fws.png',gain=1.25,near=(531,252),far=(626,252),nose=(588,392),lip=(588,425),brow=(566,190),cheek=(522,262),chin=(588,436),jaw=(530,335),light=(556,200,610,330),dark=(560,380,610,430),white=(150,430,240,520))
# ---------------------------------------------------------------- snake: rough green snake, Mike Boylan / USFWS, public domain
S_LINE=[(529,353),(521,358),(513,363),(505,368),(497,374)]        # across the neck, back to belly
def snake_ramp():
    if 'sr' not in C:
        a=lin(np.asarray(Image.open(R+'snake_rough_green_fws.png').convert('RGB'),float)/255.); a=np.stack([gaussian_filter(a[...,i],3) for i in range(3)],2); C['sr']=np.array([a[y-3:y+4,x-3:x+4].reshape(-1,3).mean(0) for x,y in S_LINE])
    return C['sr']
def snake_color(up):
    r=snake_ramp(); t=np.clip(np.arccos(np.clip(up,-1,1))/np.pi,0,1)*(len(r)-1); i=np.minimum(t.astype(int),len(r)-2); f=(t-i)[:,None]; return np.clip((r[i]*(1-f)+r[i+1]*f)*1.45,0,1)
if __name__=='__main__': print(palette('cat'),zebra_palette(),[hexof(c) for c in snake_ramp()])
