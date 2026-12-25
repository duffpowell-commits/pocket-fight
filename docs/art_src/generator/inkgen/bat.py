"""A big forest bat on all fours: a barrel of thick fur with a gold collar, huge ribbed ears, a short pushed-up snout with
two fangs, stubby legs, and skin wings on long finger bones. Shape and wings drawn by hand; no photo used."""
import numpy as np, cv2
from scipy.ndimage import distance_transform_edt, gaussian_filter
from animals import A,VOICE
from coat import ss,lin,vn
from sdf import Body,nrm
import photowing as PW
A['bat']=dict(
 frame=dict(bl=.46,lg=.38,lh=.36,ch=.190,cw=.168,wh=.160,ww=.150,rh=.165,rw=.145,arch=.045,nl=.10,nt=.150,na=34,tl=.17,tb=.045,tm=.035,tt=.012,ta=-28,tc=0,sway=0.,ungul=0.,legt=.72,paw=.92,hs=.185),
 head=dict(sl=.98,sw=1.02,sh=.88,ml=.36,mwb=.52,mwt=.34,mhb=.42,mht=.30,mdrop=.06,cheek=.62,brow=.45,er=.225,eaz=32,eel=10,eo=.76,etilt=15,pw=.62,ph=.86,earl=1.62,earw=.98,earp=.62,eara=30,nose=.06,whisk=0.),
 coat=dict(fur=.055,ruff=1.5,crest=.0,crestend=.30,tuft=.3,scale=0.,feather=0.,gloss=.15),
 pat=dict(stripe=0.,freq=10.,diamond=0.,spot=0.,edge=.3,dorsal=.45),
 pal=dict(base='483552',belly='c98a5a',mark='251a2c',accent='e8b070',eye='f0a430'))
VOICE['bat']=[]
def fangs(c):
    hs=c.hs; c.tusk=Body()
    for sd in (1,-1):
        p=c.H(c.tipx+.02,sd*.165,c.zt-.20); c.tusk.tube('tusk',[p+c.hu*hs*.06-c.hf*hs*.04,p-c.hu*hs*.12,p-c.hu*hs*.32-c.hf*hs*.03],[hs*.062,hs*.052,hs*.008],[hs*.066,hs*.054,hs*.008],k=.003,n=16)
def snout(c):                                   # a turned-up nose with a leaf standing on it
    hs=c.hs; p=c.H(c.tipx+.05,0,c.zt+.06); c.b.ell(p,(hs*.13,hs*.20,hs*.17),nrm(c.hf+.5*c.hu),c.hu,k=.02); c.b.ell(p+c.hu*hs*.26-c.hf*hs*.05,(hs*.050,hs*.125,hs*.25),nrm(c.hf+.30*c.hu),c.hu,k=.012); [c.b.ell(p+c.hf*hs*.12+c.hu*hs*.03+sd*c.hr*hs*.085,(hs*.07,hs*.040,hs*.058),nrm(c.hf+.5*c.hu),c.hu,k=.005,op=-1) for sd in (1,-1)]
    for sd in (1,-1): c.b.ell(c.H(c.tipx-.20,sd*.20,c.zt-.10),(hs*.20,hs*.17,hs*.17),c.hf,c.hu,k=.03)
def coat(c,V,o,col,n1,n2):
    L=o['L']; dark,gold,tip=lin('241a2b'),lin('e2a055'),lin('75597f'); hw,leg,ear=o['headw'],o['leg'],o['ear']; e=.07*vn(V,24.,71)+.05*n2
    k=(1-leg)*(1-ear)*(1-hw)*ss(c.s_sh*1.10,c.s_sh*.55,o['s']+.25*e)*ss(.95,.45,o['up']+e*2); k=np.maximum(k,(1-leg)*(1-hw)*(1-ear)*ss(-.35,-.70,o['up']+e)*.9); k=ss(.32,.62,k+e); o['gold']=k
    g=.6*vn(V*np.array([.2,1,1]),60.,61)+.4*vn(V,120.,62); w=ss(.05,.7,g)*(1-k)*(1-leg)*.55*(1-ear); col=col*(1-w[:,None])+tip*w[:,None]
    d=np.maximum(leg*ss(.30,.70,o['legt'])*.9,ear*ss(.5,.95,o['eart'])*.8); col=col*(1-d[:,None])+dark*d[:,None]
    m=hw*(1-ear)*ss(.42,.72,L[0])*ss(.62,.2,np.abs(L[1]))*.55; col=col*(1-m[:,None])+lin('7d4a50')*m[:,None]                                                                            # a bare pink-brown snout
    return col*(1-k[:,None])+gold*(1+.18*n1[:,None])*k[:,None]
def beast(c,P,o): return np.where((o['headw']<.45)&(o['leg']<.4)&(o['ear']<.3)&(o['s_']<c.s_sh*.98)&(o['up']<.80),1,0)
# ---------------------------------------------------------------- the wing, in its own frame: outward x, backward y
SH=(0,0);EL=(.24,.10);WR=(.40,-.34); TIPS=[(.66,-.60),(1.06,-.34),(1.08,.18),(.80,.50),(.44,.66)]
def _curve(a,b,bow,n=24):
    a,b=np.array(a,float),np.array(b,float); t=np.linspace(0,1,n)[:,None]; d=b-a; nn=np.array([d[1],-d[0]]); return a+(b-a)*t+nn*bow*4*t*(1-t)
BONES=[(_curve(SH,EL,-.05),.020),(_curve(EL,WR,.03),.017)]+[(_curve(WR,t,b),.0095) for t,b in zip(TIPS,(.05,.10,.08,.02,-.04))]
def _edge():
    lead=[_curve((-.02,-.05),(.16,-.02),.0,6),_curve((.16,-.02),(.38,-.38),.05,8),_curve((.38,-.38),TIPS[0],.02,8)]; sc=[_curve(TIPS[i],TIPS[i+1],-b) for i,b in enumerate((.05,.13,.14,.13))]; return np.concatenate(lead+sc+[_curve(TIPS[-1],(-.02,.52),-.12)])
_cut,_veins=PW.cut,PW.veins; PW.WIN['bat']=1.32
def draw(part,N):
    Z=PW.WIN['bat']; X,Y=np.meshgrid((np.arange(N)+.5)/N*Z-.12,(np.arange(N)+.5)/N*Z-(.80 if part==0 else .15)); m=np.zeros((N,N),np.uint8); px=lambda P: np.c_[(P[:,0]+.12)/Z*N,(P[:,1]+(.80 if part==0 else .15))/Z*N].astype(np.int32)
    E=_edge() if part==0 else np.concatenate([_curve((-.02,.22),(.30,.40),-.05),_curve((.30,.40),(.22,.86),-.10),_curve((.22,.86),(-.02,.74),-.16)]); cv2.fillPoly(m,[px(E)],1); return X,Y,m
def field(part,X,Y):
    Q=BONES if part==0 else [(_curve((-.02,.24),(.26,.62),-.02),.010)]; d=np.full(X.shape,9.); k=np.zeros(X.shape,int); a=np.full(X.shape,9.)
    for i,(P,w) in enumerate(Q):
        for p,q in zip(P[:-1],P[1:]): e=q-p; t=np.clip(((X-p[0])*e[0]+(Y-p[1])*e[1])/(e@e),0,1); r=np.hypot(X-p[0]-t*e[0],Y-p[1]-t*e[1]); n=r<a; a[n]=r[n]; d=np.minimum(d,r-w)
    return np.maximum(d,0)
def cut(name,N=512):
    if name!='bat': return _cut(name,N)
    out=[]
    for part in (0,1):
        X,Y,m=draw(part,N); d=field(part,X,Y); r=np.hypot(X,Y); P=np.stack([X,Y,0*X],-1).reshape(-1,3); n=vn(P,9.,3).reshape(X.shape); dc=distance_transform_edt(m)/N*PW.WIN['bat']
        c0,c1,c2,bone=[np.array([int(h[i:i+2],16) for i in (0,2,4)],float) for h in ('8a3f5e','c9693f','5a3560','2a1c2e')]; t=ss(.15,.95,r+.12*n)[...,None]; col=c1*(1-t)+c0*t; t=ss(.10,.0,dc)[...,None]*.8; col=col*(1-t)+c2*t; k=ss(.004,.0,d)[...,None]; col=col*(1-k)+bone*k
        out.append((np.clip(col,0,255).astype(np.uint8),cv2.GaussianBlur(m*255,(0,0),1.2),X,Y))
    return out
def veins(name,N=512):
    if name!='bat': return _veins(name,N)
    out=[]
    for part in (0,1):
        X,Y,m=draw(part,N); d=field(part,X,Y); dc=distance_transform_edt(m)/N*PW.WIN['bat']; w=np.array(WR); ph=np.arctan2(Y-w[1],X-w[0]); r=np.hypot(X-w[0],Y-w[1]); lb=cv2.connectedComponents(((d>.004)&(m>0)).astype(np.uint8),connectivity=4)[1]
        P=np.stack([X,Y,0*X],-1).reshape(-1,3); n=vn(P,7.,5).reshape(X.shape); q=r*3.6+.10*np.sin(ph*9); band=np.floor(q).astype(int); u=np.abs(np.mod(q,1)-.5); cross=(.5-u)/3.6                    # stretch lines across each skin panel split it into panes
        dd=np.minimum(np.minimum(d,dc),cross*1.0+.006); fl=np.abs(np.mod(ph*8.5+.25*n,1)-.5)/8.5*r; fine=ss(.0042,.0012,fl)*ss(.12,.25,r)*.62*ss(-.35,.1,n); rnd=np.random.default_rng(5).random(4000)[(lb*37+band*7)%4000]; out.append(np.stack([fine*(d>.012),np.clip(dd/.040,0,1),rnd,m*1.],-1))
    return (np.clip(np.concatenate(out,1),0,1)*255).astype('uint8')
PW.cut,PW.veins=cut,veins
MIX=(['bat'],dict(lead='bat',seed=51,over=dict(extra=dict(calm=.8,build=[snout,fangs],paint=[coat],animal=beast,photowing=dict(name='bat',size=1.02,sweep=.34,dx=.03),claw='1c1216',nosecol='6a3c44',boots=.0,tips=.3,sock=0.,eyering=0,bighead=1.22,bigpaw=1.0,rim=1.12,nosemark=0,headbars=0,smile=.8,earin='b06a62'))))
