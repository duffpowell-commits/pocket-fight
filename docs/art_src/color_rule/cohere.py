"""One animal, one palette: python3 cohere.py BAKE OUT [mode]
The animal that leads owns the colours. Every other animal keeps its shapes, its marks and its own light and dark, and its hues move onto the leader's own
ramp from dark to light, read off the leader's own skin. Nothing is painted by hand, so it works for any mix.
modes: now, full, accent (the other animal's darkest marks keep a little of their own colour), fade (its own colour comes back toward the tail tip)"""
import sys,json,shutil,numpy as np
from PIL import Image
M1=np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]]); M2=np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.7827717662,-.8086757660]])
def lab(c): c=np.asarray(c,float); l=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); return np.cbrt(l@M1.T)@M2.T
def rgb(L): l=(L@np.linalg.inv(M2).T)**3@np.linalg.inv(M1).T; l=np.clip(l,0,1); return np.where(l<=.0031308,l*12.92,1.055*l**(1/2.4)-.055)
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a+1e-9),0,1))
def ramp(P,n=24):
    """the leader's colour at every lightness, from its own skin. Hue and strength are read apart, so two hues never average to grey.
    rows: lightness, hue x, hue y (a unit direction), strength; and the lightness of the leader's main coat"""
    q=np.quantile(P[:,0],[.02,.98]); g=np.linspace(q[0],q[1],n); C=np.hypot(P[:,1],P[:,2])+1e-6; h=np.arctan2(P[:,2],P[:,1]); A=[]
    nb=72; B=-np.pi+2*np.pi*np.arange(nb)/nb; ang=lambda x: np.abs(np.angle(np.exp(1j*x))); K=np.exp(-(ang(B[:,None]-B[None])/.22)**2); bi=np.floor((h+np.pi)/(2*np.pi)*nb+.5).astype(int)%nb
    main=B[(K@np.bincount(bi,C,nb)).argmax()]; m=ang(h-main)<.6; coat=float(np.median(P[m,0])); deep=float(np.quantile(C[m],.60)); pull=1+1.5*np.exp(-(ang(B-main)/.35)**2)      # main = the hue the leader wears most
    for v in g:
        w=np.exp(-((P[:,0]-v)/.035)**2)+1e-9; top=B[((K@np.bincount(bi,w*C,nb))*pull).argmax()]; k=ang(h-top)<.45; x=np.angle((w*k*C*np.exp(1j*h)).sum()); o=np.argsort(C[k]); cs=np.cumsum(w[k][o]); A.append((v,np.cos(x),np.sin(x),C[k][o][min(np.searchsorted(cs,.65*cs[-1]),len(o)-1)]))
    A=np.array(A); A[:,3]=np.maximum(A[:,3],.80*deep*np.interp(g,[g[0],coat-.12,coat+.10,g[-1]],[.35,1,1,.12]))        # the coat's strength of colour holds through the middle
    return A,coat
def move(L,R,own,k):
    """own = darkest, lightest and middle of the animal being moved. Its pattern stays; a part darker than the coat is lifted to it, a pale part stays pale"""
    A,coat=R; g=A[:,0]; mid=own[2]; to=mid+LIFT*max(0.,coat-mid); gain=np.clip((g[-1]-g[0])/(own[1]-own[0]+1e-6),1.,1.35); l=np.clip(to+(L[:,0]-mid)*gain,g[0],g[-1])
    i=lambda j: np.interp(l,g,A[:,j]); x,y=i(1),i(2); r=np.hypot(x,y)+1e-6; c=i(3); return L*(1-k[:,None])+np.c_[l,c*x/r,c*y/r]*k[:,None]
LIFT=.75
def accent(L,own):
    """how much of its own colour a spot keeps: only the darkest fifth of an animal's skin, and only if that colour is quiet. A loud one is not an accent"""
    return .85*ss(own[4],own[3],L[:,0])*ss(.085,.055,np.hypot(L[:,1],L[:,2]))
def gap(L,R): A,_=R; g=A[:,0]; return np.hypot(L[:,1]-np.interp(L[:,0],g,A[:,1]*A[:,3]),L[:,2]-np.interp(L[:,0],g,A[:,2]*A[:,3]))
def vivid(L): return np.median(L[:,0]),np.quantile(np.hypot(L[:,1],L[:,2]),[.5,.75]),L[:,0].std()
def cohere(src,out,mode='full'):
    S=[]
    for s in (0,1): d=np.load(f'{src}/who_{s}.npz'); im=np.asarray(Image.open(f'{src}/pet_{s}_color.png').convert('RGB'))/255.; S.append((d,im,lab(im[d['yy'],d['xx']])))
    lead=np.concatenate([L[d['who'][:,0]>.95][::7] for d,_,L in S]); R=ramp(lead); hip=float(S[0][0]['hip']); own={}
    for a in np.unique(np.concatenate([d['who'][:,1] for d,_,_ in S])):
        P=np.concatenate([L[(d['who'][:,1]==a)][::5] for d,_,L in S]); own[a]=np.quantile(P[:,0],[.03,.97,.5,.14,.24]); print('animal',int(a),'share %.2f'%(len(P)*5/sum(len(L) for _,_,L in S)),'hue gap to the leader %.3f'%np.median(gap(P,R)))
    for s,(d,im,L) in enumerate(S):
        w=d['who']; k=1-ss(.25,.75,w[:,0]); u=(w[:,2]-hip)/(1-hip); N=L.copy()
        for a in own:
            if a==0: continue
            m=w[:,1]==a
            if not m.any(): continue
            kk=k[m].copy()
            if mode=='accent': kk*=1-accent(L[m],own[a])
            if mode=='fade': kk*=1-.90*ss(.25,.95,u[m])
            N[m]=move(L[m],R,own[a],kk) if mode!='now' else L[m]
        c=np.zeros_like(im); c[d['yy'],d['xx']]=rgb(N); c=c[d['ind'][0],d['ind'][1]]; Image.fromarray((np.clip(c,0,1)*255).astype('uint8')).save(f'{out}/pet_{s}_color.png')
    f=lambda P: 'light %.2f strength %.3f spread %.3f'%(np.median(P[:,0]),np.quantile(np.hypot(P[:,1],P[:,2]),.6),P[:,0].std()); print('leader',f(lead),'coat',round(R[1],2))
    return R
def used(bake,shape):
    """the texels the wings really show: colour is smeared past them so edges don't bleed, and that smear must not be counted"""
    from PIL import ImageDraw
    I=json.load(open(f'{bake}/wings.json')); B=open(f'{bake}/wings.bin','rb').read(); o=0; h,w=shape; m=Image.new('L',(w,h)); D=ImageDraw.Draw(m)
    for p in I['parts']:
        n,f=p['nv'],p['nf']; o+=n*24; uv=np.frombuffer(B,'<f4',n*2,o).reshape(-1,2)*[w,h]; o+=n*8; F=np.frombuffer(B,'<i4',f*3,o).reshape(-1,3); o+=f*12+(n*16 if p.get('color') else 0)+n*24*len(p['shapes'])
        [D.polygon([tuple(q) for q in uv[t]],fill=1) for t in F]
    return np.asarray(m)>0
def wings(R,bake,out):
    """moth and butterfly wings, a sheet of their own"""
    im=np.asarray(Image.open(f'{bake}/wings_color.png').convert('RGB'))/255.; L=lab(im).reshape(-1,3); m=used(bake,im.shape[:2]).ravel(); own=np.quantile(L[m,0],[.03,.97,.5,.14,.24]); N=move(L,R,own,np.ones(len(L)))
    Image.fromarray((np.clip(rgb(N),0,1)*255).astype('uint8').reshape(im.shape)).save(f'{out}/wings_color.png'); f=lambda P: 'light %.2f strength %.3f spread %.3f'%(np.median(P[:,0]),np.quantile(np.hypot(P[:,1],P[:,2]),.6),P[:,0].std()); print('wings',f(L[m]),'->',f(N[m]))
if __name__=='__main__': cohere(*sys.argv[1:4])
