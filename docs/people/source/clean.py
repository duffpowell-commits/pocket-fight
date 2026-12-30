"""The people, streamlined (Duff, Dec 30 2026: "as streamlined as animo but with out art style applied", "jaws arent displaying correctly", "to polygonal").
python3 clean.py KEY OUT   writes pet.bin, pet.json and two color sheets for the game's tools/build_pet.gd.
The head is one smooth surface, sliced from chin to crown, so its jaw is a shape of its own standing over a separate slim neck: the ink outline draws it from
every side. Faces are drawn flat like cel animation. Hair is a few big rounded locks. Clothes are wear.py's and full.py's, without the folds."""
import os,sys,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy; from scipy.interpolate import PchipInterpolator as PC, CubicSpline as CS; from PIL import Image,ImageDraw,ImageFilter
import full as FU, wear as W, people as B, who; from people import V3,ss,nrm
from scipy.ndimage import distance_transform_edt
hx=lambda h: np.array([int(h[i:i+2],16) for i in (0,2,4)],float)/255
INK=hx('2a1c24')
mixc=lambda a,b,t: a*(1-t)+b*t
# ---------------------------------------------------------------- who they are
C=dict(
 ponytail=dict(s=.975,kx=.90,ky=.88,sex=0,skin='e2ab83',shade='c07a62',lip='c4645c',hair='6a332a',hair2='d9763f',iris='9c5a1c',iris2='e0963a',brow='47201c',eye=(1.05,1.00,.10),jaw=0.,neck=.0385,hoops=1,
   col=dict(shirt='2f8f94',sleeve='f3e4c6',rib='1d5964',tee='fbf0dc',zip='efb540')),
 locs=dict(s=1.045,kx=.98,ky=1.00,sex=1,skin='7d4a34',shade='56302a',lip='9a5148',hair='2a1d20',hair2='b0713a',iris='6b3b1c',iris2='b06a2c',brow='1d1315',eye=(.98,.86,.04),jaw=.75,neck=.0480,
   col=dict(shirt='eda62e',sleeve='eda62e',rib='f6e8c8',tee='2b2f3a',zip='d8dde2')),
 bob=dict(s=.965,kx=1.06,ky=1.05,sex=0,skin='eebba0',shade='c98374',lip='d4686a',hair='cf5a24',hair2='f29a48',iris='3f8a5c',iris2='8fd08a',brow='8a3a1c',eye=(1.08,1.08,-.02),jaw=.10,round=1.,neck=.0410,glasses='33242a',freckle=1,
   col=dict(shirt='c9434c',sleeve='f0cf94',rib='34486a',tee='fbf0dc',zip='fbf0dc')),
 waves=dict(s=1.03,kx=.92,ky=.95,sex=1,skin='d9a27a',shade='aa6d58',lip='b56a5a',hair='33262c',hair2='6b4a48',iris='51331f',iris2='94602f',brow='241a1e',eye=(.96,.80,.14),jaw=.55,long=.008,neck=.0455,stubble=1,
   col=dict(shirt='4d8a62',sleeve='4d8a62',rib='27463a',tee='f6ebd6',zip='efb540')))
# ---------------------------------------------------------------- the head: slices from chin (h=0) to crown
H=.236; HM=.146
class Head:
    def __init__(s,c):
        j=c.get('jaw',0.); r=c.get('round',0.); s.c=c; s.sex=c['sex']; s.z0=1.452-c.get('long',0.); s.x0=.010; L=c.get('long',0.); s.L=L
        wf=np.array([.0130,.0265,.0420,.0585,.0690,.0750,.0790,.0800]); wm=np.array([.0200,.0355,.0540,.0690,.0755,.0785,.0800,.0805]); wr=np.array([.0140,.0300,.0490,.0665,.0755,.0800,.0820,.0820])
        w=wf*(1-j)+wm*j; w=w*(1-r)+wr*r; hs=np.array([.0,.012,.030,.055,.078,.100,.125,HM])
        s.w=PC(hs,w); s.f=PC(hs,np.array([.0640,.0760,.0785,.0800,.0815,.0835,.0885,.0880])+np.array([.002,.003,.002,0,0,0,0,0])*j)
        s.b=PC(hs,[.0420,.0240,-.0040,-.0480,-.0800,-.0930,-.0995,-.1000]); s.m=PC(hs,[.0480,.0330,.0140,-.0060,-.0140,-.0140,-.0110,-.0100]); s.n=PC(hs,[2.0,2.0,2.02,2.10,2.22,2.30,2.30,2.2])
    def at(s,a,h,feat=True,off=0.):
        """a: way round, 0 = the front, + = their left. h: up from the chin"""
        a=np.asarray(a,float); h=np.asarray(h,float); lo=np.minimum(h,HM); k=np.clip((h-HM)/(H-HM),0,1); q=(1-k**2.15)**(1/2.15); m=s.m(lo); f=m+(s.f(lo)-m)*q; b=m+(s.b(lo)-m)*q; w=s.w(lo)*q; n=2/s.n(lo); c=np.cos(a); y=w*np.sign(np.sin(a))*np.abs(np.sin(a))**n; x=np.where(c>0,m+(f-m)*np.abs(c)**n,m+(b-m)*np.abs(c)**(2/2.1))
        if feat:
            fr=ss(-.1,.35,c); ay=np.abs(y); A=.0165+.0035*s.sex; up=np.clip((h-.0600)/(.112-.0600),0,1); nz=A*(1-up)**1.15*ss(.0465,.0600,h)*(1-.10*np.exp(-((h-.0580)/.004)**2))*np.exp(-(ay/(.0072+.0016*s.sex+.0030*np.exp(-((h-.060)/.008)**2)))**2)
            br=.0030*(1+s.sex*.6)*np.exp(-((h-.1290)/.010)**2)*np.exp(-(ay/.050)**4); so=-.0050*np.exp(-((ay-.0340)/.0190)**2-((h-.1060)/.0140)**2)-.0040*np.exp(-(ay/.014)**2-((h-.1080)/.0110)**2)
            li=.0034*np.exp(-(ay/.017)**2)*(np.exp(-((h-.0405)/.0045)**2)+.9*np.exp(-((h-.0300)/.0050)**2))-.0024*np.exp(-(ay/.018)**2-((h-.0225)/.0045)**2); ch=.0030*np.exp(-(ay/.020)**2-((h-.0110)/.0075)**2); x=x+fr*(nz+br+so+li+ch)
        p=np.stack([x+s.x0,y,h*(1+s.L/.10*np.clip(1-h/.12,0,1)*0)+s.z0+0*x],-1)
        if np.any(off): p=p+s.N(a,h,False)*np.asarray(off)[...,None]
        return p
    def N(s,a,h,feat=True,e=.0012):
        da=.012; h=np.asarray(h,float); hh=np.clip(h,.0008,H-.0012); t1=s.at(a+da,hh,feat)-s.at(a-da,hh,feat); t2=s.at(a,np.minimum(hh+e,H-.0002),feat)-s.at(a,np.maximum(hh-e,0),feat); n=nrm(np.cross(t1,t2)); c=np.stack([s.x0-.01+0*h,0*h,s.z0+.11+0*h],-1); return n*np.sign(((s.at(a,hh,feat)-c)*n).sum(-1))[...,None]
def ring_a(n):                                                      # more columns where the face is
    u=np.linspace(-1,1,n+1)[:-1]; g=np.linspace(-np.pi,np.pi,2000); d=1/(.55+2.2*np.exp(-(g/.42)**2)+.9*np.exp(-(g/1.1)**2)); q=np.r_[0,np.cumsum(1/d[1:])]; q/=q[-1]; return np.interp((u+1)/2,q,g)
def rows_h(n):
    g=np.linspace(0,H,3000); d=1.+1.6*np.exp(-((g-.060)/.022)**2)+1.2*np.exp(-((g-.105)/.020)**2)+3.2*np.exp(-((g-H)/.012)**2)+2.2*np.exp(-(g/.012)**2); q=np.r_[0,np.cumsum(d[1:])]; q/=q[-1]; return np.interp(np.linspace(0,1,n),q,g)
class Mesh:
    """pieces of the head sheet: points, normals, uv, how wide the ink line is, and which bone"""
    def __init__(s): s.V=[];s.N=[];s.U=[];s.A=[];s.F=[];s.T=[];s.n=0; s.names=[]
    def add(s,v,n,u,f,al=1.,tail=0.,name=''):
        k=len(v); s.V.append(v); s.N.append(nrm(n)); s.U.append(u); s.A.append(np.broadcast_to(np.asarray(al,float),(k,)).copy()); s.T.append(np.broadcast_to(np.asarray(tail,float),(k,)).copy()); fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); bad=(fn*n[f].mean(1)).sum(1).sum()<0; f=f[:,::-1] if bad else f; s.F.append(f+s.n); s.names.append((name,len(f))); s.n+=k
def quads(r,c,wrap=False):
    i=np.arange(r-1)[:,None]; m=c if wrap else c-1; j=np.arange(m)[None]; a=(i*c+j).ravel(); b=(i*c+(j+1)%c).ravel(); return np.concatenate([np.c_[a,b,b+c],np.c_[a,b+c,a+c]])
# ---------------------------------------------------------------- the head sheet: where things sit on it (u right, v down, 0..1)
TF=(.005,.005,.640,.560)           # the head, unrolled
TH=[(.655+.112*i,.005,.108,.560) for i in range(3)]       # three locks of hair: two plain, one with the second color
TC=(.005,.575,.640,.300)           # the hair on the scalp, unrolled from the parting down
SW=lambda i: (.02+.045*i,.94)      # flat colors
def tile(t,u,v): return np.stack([t[0]+.004+(t[2]-.008)*u,t[1]+.004+(t[3]-.008)*v],-1)
AW=2.05                            # the face sheet covers the front 2 x this many radians; the back of the head is under hair
def lock(M,pts,w,h,face,t=0,tail=0.,n=14,m=8,tip=1,root=.6,name='hair',al=1.,twist=0.,flat=2.0):
    """one big lock: a smooth lens-shaped strand along a curve, closed to a point. face: which way its broad side looks"""
    pts=np.asarray(pts,float); seg=np.linalg.norm(np.diff(pts,axis=0),axis=1); u=np.r_[0,np.cumsum(seg)]; u/=u[-1]; uu=1-(1-np.linspace(0,1,n))**1.35; P=CS(u,pts)(uu); T=nrm(CS(u,pts)(uu,1)); uw=np.linspace(0,1,len(w)); ww=PC(uw,w)(uu); hh=PC(np.linspace(0,1,len(h)),h)(uu) if np.ndim(h) else ww*h
    if tip: e=np.sqrt(np.clip(1-np.clip((uu-(1-tip*.30))/(tip*.30),0,1)**2,0,1)) if tip<1 else np.clip((1-uu)/.42,0,1)**.62; ww=ww*np.maximum(e,.02); hh=hh*np.maximum(e,.02)
    r=np.clip(root+(1-root)*uu/.16,0,1); ww=ww*r; hh=hh*r; face=np.asarray(face,float); face=np.broadcast_to(face,P.shape) if face.ndim<2 else CS(np.linspace(0,1,len(face)),face)(uu); Bn=nrm(np.cross(T,face)); Nn=nrm(np.cross(Bn,T)); a=np.linspace(0,2*np.pi,m+1); ca,sa=np.cos(a),np.sin(a); q=2/flat; cx=np.sign(ca)*np.abs(ca)**q; sx=np.sign(sa)*np.abs(sa)**q
    v=(P[:,None]+Bn[:,None]*(ww[:,None]*cx)[...,None]+Nn[:,None]*(hh[:,None]*sx)[...,None]); nn=Bn[:,None]*(hh[:,None]*ca)[...,None]+Nn[:,None]*(ww[:,None]*sa)[...,None]; sl=-np.gradient(ww,np.maximum(uu*seg.sum(),1e-9))[:,None,None]*T[:,None]*np.maximum(ww,1e-4)[:,None,None]*.6; nn=nn+sl
    U=np.stack([np.broadcast_to(.5+.5*ca*np.where(sa>=0,1,.999),(n,m+1)),np.broadcast_to(uu[:,None],(n,m+1))],-1); uv=tile(TH[t],U[...,0]*.96+.02,U[...,1]*.98+.01); tl=np.broadcast_to(np.asarray(tail(uu) if callable(tail) else tail+0*uu)[:,None],(n,m+1))
    f=quads(n,m+1); M.add(v.reshape(-1,3),nn.reshape(-1,3),uv.reshape(-1,2),f,al,tl.ravel(),name)
def blob(M,c,r,sw,fw=(1,0,0),up=(0,0,1),n=8,m=10,name='bit',al=1.,power=1.):
    f=nrm(np.array(fw,float)); b=nrm(np.cross(up,f)); u=np.cross(f,b); t=np.linspace(.0,np.pi,n)[:,None]; a=np.linspace(0,2*np.pi,m+1)[None]; d=np.stack([np.cos(t)+0*a,np.sin(t)*np.cos(a),np.sin(t)*np.sin(a)],-1); R=np.stack([f,b,u]); v=(d*np.array(r))@R+np.array(c); nn=(d/np.array(r))@R; uv=np.broadcast_to(np.array(SW(sw)),(n*(m+1),2)).copy(); M.add(v.reshape(-1,3),nn.reshape(-1,3),uv,quads(n,m+1),al,0.,name)
def wire(M,pts,r,sw,m=6,name='wire',al=.45,closed=False):
    P=np.asarray(pts,float); n=len(P); T=np.gradient(P,axis=0)
    if closed: T[0]=T[-1]=P[1]-P[-2]
    T=nrm(T); up=np.where(np.abs(T[:,2:3])>.9,np.array([[1.,0,0]]),np.array([[0,0,1.]])); b1=nrm(np.cross(T,up)); b2=np.cross(T,b1); a=np.linspace(0,2*np.pi,m+1); nn=b1[:,None]*np.cos(a)[None,:,None]+b2[:,None]*np.sin(a)[None,:,None]; v=P[:,None]+nn*r; uv=np.broadcast_to(np.array(SW(sw)),(n*(m+1),2)).copy(); M.add(v.reshape(-1,3),nn.reshape(-1,3),uv,quads(n,m+1),al,0.,name)
# ---------------------------------------------------------------- hair
HL=dict(ponytail=([0,25,48,66,80,98,120,150,180],[.186,.183,.168,.135,.112,.112,.078,.058,.052]),locs=([0,25,48,62,78,98,120,150,180],[.184,.184,.176,.140,.098,.110,.060,.040,.036]),bob=([0,25,48,66,80,98,120,150,180],[.186,.184,.170,.135,.090,.080,.070,.055,.050]),waves=([0,25,46,60,78,98,120,150,180],[.186,.187,.180,.142,.092,.110,.062,.042,.038]))
def hairline(key,a): d,h=HL[key]; return PC(d,h)(np.abs(np.degrees(np.mod(np.asarray(a)+np.pi,2*np.pi)-np.pi)))
def cap(M,hd,key,off,n=60,r=22,top=1.):
    a=np.r_[ring_a(n),np.pi]; hl=hairline(key,a); t=np.linspace(-.055,1,r)[:,None]; h=np.clip(hl[None]+(H-hl[None])*t,0,H-1e-4); cov=(h-hl[None]); o=np.where(cov<0,-.0030,off*ss(0,.030,cov)**.7+.0006); A=np.broadcast_to(a[None],h.shape); v=hd.at(A,h,False,o); g=hd.N(A,h,False); g[:,-1]=g[:,0]=(g[:,0]+g[:,-1])/2; uv=tile(TC,(A+np.pi)/(2*np.pi),np.clip(1-t,0,1)*np.ones_like(A)); M.add(v.reshape(-1,3),g.reshape(-1,3),uv.reshape(-1,2),quads(r,n+1),1.*(cov.ravel()>0),0.,'cap')
def on(hd,deg,h,o): return hd.at(np.radians(deg),np.array(h),False,np.array(o))
def path(hd,L): return [on(hd,*q) for q in L]
def out(hd,L): return np.array([hd.N(np.radians(q[0]),np.array(min(q[1],H-.004)),False) for q in L])
def hl_lock(M,hd,L,w,h,t=0,**k): L=[tuple(map(float,q)) for q in L]; lock(M,path(hd,L),w,h,out(hd,L),t,**k)
def h_ponytail(M,hd):
    cap(M,hd,'ponytail',.0100)
    T=on(hd,180,.196,.012)
    # a full tail: seven big locks that leave the tie together, swing out and end in points
    d=lambda a,b,c: T+V3(a,b,c)
    for i,(sx,w,L,t,fx) in enumerate(((0,.030,.40,0,-.010),(.020,.024,.36,0,.0),(-.020,.024,.35,1,.0),(.012,.021,.30,2,-.022),(-.013,.021,.31,0,-.024),(.030,.016,.27,1,.012),(-.030,.015,.25,2,.012))):
        lock(M,[d(.004,sx*.15,.0),d(-.034+fx*.5,sx*.6,.030),d(-.078+fx,sx,.012),d(-.098+fx,sx*1.35,-.060),d(-.094+fx,sx*1.5,-L*.52),d(-.072+fx*.6,sx*1.15,-L*.82),d(-.052,sx*.7,-L)],[w*.45,w*.85,w*1.05,w*1.05,w*.95,w*.70,w*.35],.62,(-1,0,.15),t,tail=lambda u: ss(.04,.45,u)*1.+.001,n=15,m=9,root=.9,name='tail')
    wire(M,[T+V3(-.013,0,.006)+.0170*(np.cos(q)*V3(0,1,0)+np.sin(q)*nrm(V3(.45,0,.9))) for q in np.linspace(0,2*np.pi,15)],.0062,1,8,'tie',.8,True)
    for s in (1,-1):                                               # the fringe: two swept locks a side, and a long one in front of each ear
        hl_lock(M,hd,[(s*8,.206,.004),(s*20,.200,.014),(s*38,.176,.015),(s*54,.145,.012),(s*64,.112,.010)],[.010,.017,.018,.014,.006],.34,0,n=12,root=.5)
        hl_lock(M,hd,[(s*5,.208,.004),(s*9,.200,.015),(s*22,.180,.017),(s*33,.158,.014),(s*40,.140,.011)],[.007,.011,.012,.009,.004],.36,2 if s>0 else 1,n=11,root=.5)
        hl_lock(M,hd,[(s*52,.180,.004),(s*66,.150,.013),(s*70,.110,.013),(s*69,.065,.016),(s*66,.020,.022),(s*63,-.0,.024)][:5]+[(s*64,.004,.026)],[.008,.012,.012,.011,.009,.004],.42,1,n=13,root=.5)
def h_locs(M,hd):
    cap(M,hd,'locs',.0050,44,16); R=np.random.default_rng(4); n=40
    for i in range(n):                                             # plump round locs from the crown, laid over each other from the outside in
        e=np.arcsin(.30+.70*(i+.5)/n); a=i*2.39996; dg=np.degrees(np.mod(a+np.pi,2*np.pi)-np.pi); lo=1-np.sin(e); h0=.158+.072*np.sin(e); fr=abs(dg)<50; r=.0100+.0010*R.random(); o=.016+.004*np.sin(e); dr=(.050+.030*lo+.014*R.random())*(.72 if fr else 1.); b=dg+R.normal()*5; hh=lambda q: min(q,H-.003)
        p=[on(hd,dg,hh(h0),.002),on(hd,dg,hh(h0+.004),o),on(hd,b,h0-dr*.30,o+.016),on(hd,b+R.normal()*3,h0-dr*.72,o+.015-.004*lo),on(hd,b+R.normal()*4,h0-dr*1.12,o+.009-.004*lo)]
        lock(M,p,[r,r*1.05,r*1.08,r*1.05,r],1.,hd.N(np.radians(dg),np.array(hh(h0)),False),2 if i%5==2 else i%2,n=13,m=8,tip=.40,root=.8,flat=2.,name='locs')
def h_bob(M,hd):
    cap(M,hd,'bob',.0130,72,18); pt=13
    side=[]
    for i,dg in enumerate(np.linspace(80,280,11)):                 # the body of it: broad locks that hang from the crown and turn under at the chin
        d=(dg+180)%360-180; w=.0275; e=.022+.006*np.cos(np.radians(d)); hl_lock(M,hd,[(d*.94,.216,.004),(d,.190,.017),(d,.140,.021),(d,.085,.027),(d,.045,.031),(d,e-.004,.020)] if abs(d)>95 else [(d*.90,.216,.004),(d*.98,.190,.016),(d,.140,.019),(d,.085,.023),(d*1.02,.045,.027),(d*1.04,e-.008,.028)],[.016,.026,w,w,w*.95,w*.62],.36,1 if i%4==2 else 0,n=18,m=10,tip=.55,root=.6,name='bob')
    for q,(L,w,t) in enumerate((([(pt,.216,.004),(pt-10,.207,.016),(-14,.186,.019),(-38,.158,.018),(-56,.122,.017),(-64,.086,.018)],.019,0),([(pt,.212,.004),(pt-8,.200,.018),(-6,.178,.020),(-24,.156,.018),(-38,.140,.016)],.014,2),([(pt,.216,.004),(pt+12,.206,.015),(38,.180,.018),(56,.140,.018),(65,.095,.020)],.018,0),([(pt,.212,.004),(pt+5,.200,.017),(28,.178,.019),(42,.156,.017)],.011,1))): hl_lock(M,hd,L,[w*.55,w,w*1.05,w*.9,w*.45],.36,t,n=12,m=9,root=.5,name='fringe')
def h_waves(M,hd):
    cap(M,hd,'waves',.0065,72,22)
    for i,(d,k,w,t,l) in enumerate(((-3,1.,.020,0,0),(-21,.97,.019,1,0),(15,1.0,.019,0,0),(-39,.86,.017,0,0),(33,.90,.017,2,0),(-12,1.0,.016,2,1),(6,1.02,.017,1,1),(-30,.94,.015,0,1),(24,.96,.015,0,1),(44,.80,.016,0,0),(-49,.78,.016,1,0))):     # combed up off the forehead and back, in one easy wave
        y=np.radians(d); X=lambda x,yy,z: V3(hd.x0+x,yy,hd.z0+z); s=np.sin(y); r=.072*s; u=.010*l; dn=.030*abs(s)+.012*(i%3)
        P=[on(hd,d*1.12,float(hairline('waves',np.radians(d*1.12)))+.004+.010*l+(.040 if abs(d)>28 else .010 if abs(d)>20 else 0),-.012 if abs(d)>20 else -.004),X((.088-.030*(abs(d)>28))*np.cos(y),r*1.12+.003,.210*k+(.030 if abs(d)>28 else .008)*(1-k)-.014*abs(s)+u*.5),X(.058*np.cos(y),r*1.20+.006,.240*k-.012*abs(s)+u),X(.008,r*1.25+.004,.2460*k-.018*abs(s)+u),X(-.048,r*1.26-.002,.234*k-.016*abs(s)+u),X(-.092,r*1.12,.188-dn*.5+u),X(-.110,r*.92,.140-dn+u*.6),X(-.106,r*.80,.104-dn)]
        lock(M,P,[w*.7,w*1.0,w*1.12,w*1.15,w*1.12,w*1.0,w*.8,w*.45],.42,np.array([[1,s*.5,.3],[.6,s*.6,1],[0,s*.6,1],[-.4,s*.6,1],[-1,s*.5,.3]]),t,n=22,m=10,root=.12,tip=.5,name='waves')
    for s in (1,-1):
        for j,(h0,t) in enumerate(((.190,0),(.166,1),(.140,0))): hl_lock(M,hd,[(s*(76+10*j),h0,-.004),(s*(90+7*j),h0-.012,.006),(s*(104+5*j),h0-.030,.010),(s*(134+4*j),h0-.052,.009),(s*158,h0-.066,.006)],[.006,.015,.017,.015,.008],.28,t,n=14,root=.2,tip=.6,name='waves')
HAIR=dict(ponytail=h_ponytail,locs=h_locs,bob=h_bob,waves=h_waves)
# ---------------------------------------------------------------- the face, drawn: a card seen from the front, y across and h up, many dots to the metre
PX=9000; CY,CH=.100,.240
class Card:
    def __init__(s,base): s.w,s.h=int(2*CY*PX),int(CH*PX); s.im=Image.new('RGB',(s.w,s.h),tuple(int(q*255) for q in base))
    def xy(s,p): p=np.asarray(p,float); return [((q[0]+CY)*PX,(CH-q[1])*PX) for q in p]
    def fill(s,p,c,a=1.,clip=None,blur=0.):
        m=Image.new('L',s.im.size,0); ImageDraw.Draw(m).polygon(s.xy(p),fill=255)
        if blur: m=m.filter(ImageFilter.GaussianBlur(blur*PX))
        s.put(m,c,a,clip)
    def put(s,m,c,a=1.,clip=None):
        k=np.asarray(m,float)/255*a
        if clip is not None: k=k*clip
        A=np.asarray(s.im,float)/255; col=np.asarray(c,float); s.im=Image.fromarray(np.uint8(np.clip(A*(1-k[...,None])+col*k[...,None],0,1)*255+.5))
    def mask(s,p): m=Image.new('L',s.im.size,0); ImageDraw.Draw(m).polygon(s.xy(p),fill=255); return np.asarray(m,float)/255
    def stroke(s,p,w,c,a=1.,clip=None,n=80):
        """a pen line: w is its half width along the way"""
        p=np.asarray(p,float); u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; u/=u[-1]; t=np.linspace(0,1,n); q=(CS(u,p) if len(p)>2 else (lambda t: p[0]+(p[1]-p[0])*t[:,None]))(t); d=nrm(np.gradient(q,axis=0)); o=np.c_[-d[:,1],d[:,0]]; k=PC(np.linspace(0,1,len(w)),w)(t)[:,None]; s.fill(np.r_[q+o*k,(q-o*k)[::-1]],c,a,clip)
def ell(cx,cy,rx,ry,n=60,p=2.): a=np.linspace(0,2*np.pi,n); c,s=np.cos(a),np.sin(a); return np.c_[cx+rx*np.sign(c)*np.abs(c)**(2/p),cy+ry*np.sign(s)*np.abs(s)**(2/p)]
def face(c):
    sk,sh=hx(c['skin']),hx(c['shade']); D=Card(sk); male=c['sex']; ew,eh,tl=c['eye']; W_=.0205*ew; HH=.0150*eh; EY,EH=.0355,.1010
    def sm(p,n=60): p=np.asarray(p,float); u=np.linspace(0,1,len(p)); return CS(u,p)(np.linspace(0,1,n))
    if c.get('stubble'): D.fill(ell(0,.0205,.0052,.0056),mixc(sk,hx(c['hair']),.62))
    for s in (1,-1):                                                   # blush: a few slanted pen strokes, like the dots and hatching on the animals
        for i in range(3): x=s*(.0480+.0052*i); D.stroke([(x-.0022,.0715-.0008*i),(x+.0016,.0790-.0008*i)],[.0003,.0009,.0003],mixc(sk,hx(c['lip']),.75),.8)
    if c.get('freckle'):
        R=np.random.default_rng(5)
        for i in range(26): y=R.uniform(-.052,.052); h=.0790+.0045*np.cos(y*40)+R.normal()*.0042; D.fill(ell(y,h,*(np.array([.0009,.0008])*R.uniform(.7,1.3)),12),mixc(sk,hx('a8502c'),.75),.9)
    for s in (1,-1):
        X=lambda p: np.array([(s*(EY+q[0]*W_),EH+q[1]*HH) for q in p])      # eye space: x -1 inner .. 1 outer
        up=X(sm([(-1.0,-.30),(-.72,.36),(-.18,.82),(.38,.86),(.80,.56+tl),(1.04,.10+tl*2)])); lo=X(sm([(1.04,.10+tl*2),(.78,-.55+tl),(.25,-.98),(-.35,-.92),(-.80,-.62),(-1.0,-.30)])); shape=np.r_[up,lo]; k=D.mask(shape); D.fill(shape,hx('fdf6ea'))
        D.fill(np.r_[up,(up-np.array([0,.0052*eh]))[::-1]],hx('b9a6b4'),1.,k)                                              # the lid's own shadow on the white
        ix=EY*s-s*.0006; iy=EH-.0004; rx,ry=.0110*ew**.5,.0142*(eh*.60+.40); D.fill(ell(ix,iy,rx,ry,p=2.15),INK,1.,k); D.fill(ell(ix,iy,rx*.86,ry*.89,p=2.15),hx(c['iris']),1.,k); D.fill(ell(ix,iy-ry*.36,rx*.66,ry*.46),hx(c['iris2']),1.,k)
        for q in np.linspace(-2.75,-.39,7): D.stroke([(ix+rx*.50*np.cos(q),iy+ry*.50*np.sin(q)),(ix+rx*.80*np.cos(q),iy+ry*.84*np.sin(q))],[.0002,.0005,.0002],hx(c['iris']),.8,k)
        D.fill(ell(ix,iy+ry*.02,rx*.42,ry*.45),INK,1.,k); D.fill(np.r_[up,(up-np.array([0,.0042*eh]))[::-1]],INK,.42,k)
        D.fill(ell(ix+rx*.36,iy+ry*.38,rx*.30,ry*.25),hx('fffdf6'),1.,k); D.fill(ell(ix-rx*.40,iy-ry*.46,rx*.14,ry*.12),hx('fffdf6'),1.,k)
        lw=.00185 if not male else .00155; D.stroke(up+np.array([0,.0004]),[.0003,lw*.8,lw*1.15,lw*1.2,lw*1.05],INK)
        e=up[-1]; D.stroke([e+np.array([-s*.0030,.0016]),e+np.array([s*.0016,.0008]),e+np.array([s*(.0056 if not male else .0026),.0034 if not male else -.0004])],[lw*1.0,lw*.9,.0001],INK)
        if not male: D.stroke([X([(.62,.80)])[0],X([(.62,.80)])[0]+np.array([s*.0050,.0046])],[lw*.8,.0001],INK)
        D.stroke(lo[6:34],[.0002,.0006,.0004,.0001],mixc(INK,sh,.15)); D.stroke(X(sm([(-.62,.98),(-.05,1.36),(.50,1.32),(.98,.78+tl)])),[.0001,.00045,.0005,.0001],mixc(sh,INK,.45))
        bz=.0262 if not male else .0222; bt=.0014 if not male else .0026; D.stroke([(s*(EY-.0195),EH+bz-.0022*(1+male)),(s*(EY-.002),EH+bz+.0032),(s*(EY+.0135),EH+bz+.0024+tl*.004),(s*(EY+.0245),EH+bz-.0040+tl*.012)],[bt*.75,bt*1.25,bt*.95,.0002],hx(c['brow']))
    # nose: a little shade under the tip and two small strokes. No bridge line
    D.fill(np.c_[np.array([-.0062,-.0025,0,.0025,.0062,.0030,0,-.0030])*(1+.35*male),np.array([.0575,.0562,.0566,.0562,.0575,.0540,.0532,.0540])],sh,.95)
    for s in (1,-1): D.stroke([(s*.0032*(1+.3*male),.0560),(s*.0060*(1+.35*male),.0572)],[.0002,.0007,.0002],mixc(INK,sh,.25))
    D.stroke([(.0048*(1+.2*male),.0655),(.0062*(1+.3*male),.0615)],[.0001,.0004,.0001],sh,.8)
    # mouth: one clean line that smiles a little more on one side, a tint on the lips and a shade under them
    li=hx(c['lip']); m=np.array([(-.0170,.0378),(-.0090,.0352),(0,.0348),(.0095,.0356),(.0185,.0392)]); mw=1.0 if male else .94; m[:,0]*=mw; q=CS(np.linspace(0,1,5),m)(np.linspace(0,1,60)); x=np.linspace(-1,1,60); ul=.0040 if not male else .0026; ll=.0056 if not male else .0040
    D.fill(np.r_[q+np.c_[0*x,ul*(1-np.abs(x)**2.2)*(1-.28*np.exp(-(x/.16)**2))],q[::-1]],mixc(sk,li,.85 if not male else .50)); D.fill(np.r_[q,(q-np.c_[0*x,ll*(1-np.abs(x)**2.6)])[::-1]],mixc(sk,li,.68 if not male else .38)); D.stroke(q,[.0003,.0009,.0008,.0009,.0004],mixc(INK,li,.12)); D.stroke([(.0185*mw,.0392),(.0203*mw,.0408)],[.0006,.0001],mixc(INK,li,.2)); D.stroke([(-.0062,.0268),(0,.0258),(.0062,.0268)],[.0001,.0007,.0001],sh,.9)
    return D.im
hl_=lambda c,a: hairline(c['key'],a)
def sheet1(c,hd,T=2048):
    im=np.zeros((T,T,3)); im[:]=hx(c['hair']); cd=np.asarray(face(c),float)/255; sk,sh,hr=hx(c['skin']),hx(c['shade']),hx(c['hair'])
    x0,y0,w,h=[int(round(q*T)) for q in TF]; u=(np.arange(w)+.5)/w; v=(np.arange(h)+.5)/h; A,Hh=np.meshgrid((u-.5)*2*AW,(1-v)*H); a_,h_=A.astype(float),np.clip(Hh,0,H-1e-4); P=hd.at(a_,h_,True); col=np.tile(sk,(h,w,1)); fr=ss(.030,.045,P[...,0]-hd.x0); ix=np.clip(((P[...,1]+CY)*PX).astype(int),0,cd.shape[1]-1); iy=np.clip(((CH-h_)*PX).astype(int),0,cd.shape[0]-1); f_=cd[iy,ix]; col=col*(1-fr[...,None])+f_*fr[...,None]
    if c.get('stubble'):
        dg=np.abs(np.degrees(a_)); top=PC([0,14,26,45,66,80,180],[.0300,.0310,.0370,.0480,.0660,.0980,.0980])(dg); e=ss(.0006,-.0006,h_-top)*(dg<84); y_=np.abs(P[...,1]); e=np.maximum(e,ss(.0006,-.0006,np.abs(h_-(.0465-.28*np.clip(y_-.008,0,1)))-.0030)*(y_<.0205)*(dg<60)); e=np.maximum(e,ss(.0005,-.0005,np.abs(y_-.0225)-.0022)*(h_<.0425)*(h_>.028)); col=mixc(col,mixc(sk,hr,.14),(e*(1-(h_>hl_(c,a_))))[...,None])
    und=ss(.0095,.0065,h_+.055*np.clip(P[...,0]-hd.x0-.050,-1,.02)*-1*0); hl=hairline(c['key'],a_); k=ss(-.0008,.0008,h_-hl); col=mixc(col,hr,k[...,None]); im[y0:y0+h,x0:x0+w]=col
    # three locks of hair: flat color, brush lines that run with the hair, and a few lighter strokes
    R=np.random.default_rng(3); S=3
    for i,t in enumerate(TH):
        x0,y0,w,h=[int(round(q*T)) for q in t]; base=[hr,mixc(hr,hx(c['hair2']),.16),hx(c['hair2'])][i]; I=Image.new('RGB',(w*S,h*S),tuple(int(q*255) for q in base)); d=ImageDraw.Draw(I)
        def st(x,a,b,wd,cl,bend=.02):
            q=np.linspace(0,1,40); yy=(a+(b-a)*q)*h*S; xx=(x+bend*np.sin(q*np.pi))*w*S; k=wd*w*S*np.sin(q*np.pi)**.7; d.polygon([(p,r) for p,r in zip(xx-k,yy)]+[(p,r) for p,r in zip((xx+k)[::-1],yy[::-1])],fill=tuple(int(z*255) for z in cl))
        dk=mixc(base,INK,.62); lt=mixc(base,hx(c['hair2']) if i<2 else hx('ffe2a0'),.55 if i<2 else .45)
        for x,a,b,wd in ((.30,.10,.42,.018),(.66,.48,.93,.022),(.44,.62,.97,.016)): st(x+.04*R.normal(),a,b,wd,dk,.03*R.normal())
        for x,a,b,wd in ((.52,.16,.40,.030),(.38,.20,.34,.018)): st(x,a,b,wd,lt)
        im[y0:y0+h,x0:x0+w]=np.asarray(I.resize((w,h),Image.LANCZOS),float)/255
    x0,y0,w,h=[int(round(q*T)) for q in TC]; I=Image.new('RGB',(w*2,h*2),tuple(int(q*255) for q in hr)); d=ImageDraw.Draw(I); dk=mixc(hr,INK,.62)
    for i in range(46):
        x=(i+.5+.3*R.normal())/46; a=R.uniform(.10,.45); b=a+R.uniform(.25,.5); q=np.linspace(0,1,30); yy=(a+(b-a)*q)*h*2; k=.0022*w*2*np.sin(q*np.pi)**.7; xx=np.full(30,x*w*2); d.polygon(list(zip(xx-k,yy))+list(zip((xx+k)[::-1],yy[::-1])),fill=tuple(int(z*255) for z in (dk if i%4 else mixc(hr,hx(c['hair2']),.5))))
    im[y0:y0+h,x0:x0+w]=np.asarray(I.resize((w,h),Image.LANCZOS),float)/255
    for i,q in enumerate((c.get('glasses','33242a'),'f0b53c',c['skin'],c['shade'],'fffdf6')): u,v=SW(i); r=int(.018*T); im[int(v*T)-r:int(v*T)+r,int(u*T)-r:int(u*T)+r]=hx(q)
    return Image.fromarray(np.uint8(np.clip(im,0,1)*255+.5))
def headmesh(key,c,hd):
    M=Mesh(); a=ring_a(74); a=np.r_[a,np.pi]; h=rows_h(50); A,Hh=np.meshgrid(a,h); v=hd.at(A,Hh,True); n=hd.N(A,np.clip(Hh,.001,H-.002),True); n0=hd.N(A,np.clip(Hh,.001,H-.002),False); y=np.abs(v[...,1]); fr=(np.cos(A)>.2); calm=.80*fr*np.exp(-((Hh-.085)/.05)**4); n=nrm(n*(1-calm[...,None])+n0*calm[...,None]); n[:,0]=n[:,-1]=nrm(n[:,0]+n[:,-1]); n[0]=nrm(n[0]*.55+V3(0,0,-.75))
    uv=np.stack([TF[0]+TF[2]*np.clip(.5+A/(2*AW),0.002,.998),TF[1]+TF[3]*(1-Hh/H)],-1); al=np.where(fr,1-ss(.0300,.0200,y)*ss(.012,.022,Hh)*ss(.150,.130,Hh),1.); f=quads(len(h),len(a)); vv=v.reshape(-1,3); hl=hairline(key,A).ravel(); hf=Hh.ravel(); keep=~((hf[f]>hl[f]+.016).all(1)); vv0=vv
    bot=np.where((f<len(a)).any(1))[0]; f=f[keep]; u,g=np.unique(f,return_inverse=True); M.add(vv[u],n.reshape(-1,3)[u],uv.reshape(-1,2)[u],g.reshape(-1,3),al.ravel()[u],0.,'face')
    ch=hd.at(a,0*a,True); cc=ch.mean(0)+V3(0,0,-.0022); q=np.r_[ch,cc[None]]; k=len(a); M.add(q,np.r_[n[0],[[0,0,-1.]]],np.r_[np.stack([TF[0]+TF[2]*np.clip(.5+a/(2*AW),.002,.998),0*a+TF[1]+TF[3]*.995],-1),[[TF[0]+TF[2]*.5,TF[1]+TF[3]*.995]]],np.c_[np.arange(k-1),np.arange(1,k),np.full(k-1,k)],1.,0.,'chin')
    if key!='bob':                                                     # ears: a flat cupped shape with its fold in shade
        for s in (1,-1):
            p=hd.at(np.radians(s*96),np.array(.088),False); o=nrm(V3(-.45,s*1.,0)); fw=nrm(V3(1,s*.42,0)); b=p+V3(-.004,s*.0035,0); blob(M,b,(.0165,.0062,.0275),2,fw,(-.18,0,1),9,12,'ear',.8); blob(M,b+nrm(np.cross(fw,(0,0,1)))*0+V3(.0025,s*.0050,.003),(.0098,.0030,.0180),3,fw,(-.18,0,1),7,10,'ear',0.)
            if c.get('hoops'): e=b+V3(.002,s*.0050,-.0300); wire(M,[e+V3(.0115*np.sin(q),0,-.0100+.0115*np.cos(q)) for q in np.linspace(0,2*np.pi,19)],.0017,1,6,'hoops',.5,True)
    HAIR[key](M,hd)
    if c.get('glasses'):
        R_=.0268
        for s in (1,-1):
            cy=s*.0355; pt=lambda q: hd.at(np.arctan2(1,1)*0+np.arcsin(np.clip((cy+R_*1.04*np.cos(q))/.078,-1,1))*1.,np.array(.1000+R_*.96*np.sin(q)),False)*np.array([0,0,1])+np.array([hd.x0+.0975-.0085*np.clip((s*np.cos(q)),0,1)**1.5,cy+R_*1.04*np.cos(q),0]); wire(M,[pt(q) for q in np.linspace(0,2*np.pi,33)],.0021,0,6,'glasses',.35,True)
            o=pt(0. if s>0 else np.pi); wire(M,[o,V3(hd.x0+.062,s*.0790,hd.z0+.102),V3(hd.x0+.010,s*.0840,hd.z0+.102)],.0019,0,6,'glasses',.35)
        wire(M,[V3(hd.x0+.0975,.0085,hd.z0+.104),V3(hd.x0+.1005,0,hd.z0+.1065),V3(hd.x0+.0975,-.0085,hd.z0+.104)],.0020,0,6,'glasses',.35)
    return M
# ---------------------------------------------------------------- clothes: wear.py and full.py without folds, one flat color a piece, patterns drawn straight
_arm=W.arm; W.arm=lambda sl,b,y,kx,ky,g=.0125,fat=1.,traps=True: _arm(sl,b,y,kx,ky,g*.80,fat*.90,traps)
SEX=[0]
def trunk(b,kx,ky,g=0.,k=.03):
    ry,rx=((.112,.102,.098,.108,.088,.056),(.092,.084,.082,.094,.074,.055)) if not SEX[0] else ((.116,.112,.112,.120,.100,.058),(.092,.090,.092,.100,.078,.056)); g=g*.85
    b.tube('trunk',[(-.006,0,.900),(-.006,0,1.00),(.002,0,1.12),(.002,0,1.24),(-.010,0,1.335),(-.024,0,1.402)],[(r+g)*ky for r in ry],[(r+g)*kx for r in rx],k=k); b.ell((0,0,.862-3.),(3.,3.,3.),k=.004,op=-1)
W.trunk=trunk; FU.CUFF=.94; FU.LEGK=(1.04,1.03,.88,.93,.84); FU.SHAFT=.80
for k_,v_ in dict(ponytail=.93,locs=1.04,bob=.99,waves=.95).items(): FU.LOOK[k_]['loose']=v_; FU.LOOK[k_]['top']=.112
ZW=PC([-.2,0,.10,.47,.86,1.10,1.36,2.],[-.2,0,.10,.508,.916,1.128,1.36,2.])          # longer legs, a shorter waist
def zw(p): q=np.array(p,float); q[...,2]=ZW(q[...,2]); return q
W.ridges=lambda *a,**k: None; W.none=lambda **k: None
TRI=dict(tee=420,neckband=360,jacket=2600,sleeves=2100,hoodie=4200,shirt=4000,bands=520,band2=260,collar=760,armholes=520,zip=180,strap=460,cuffs=420,hood=1300,cords=200,tips=80,buttons=120,trousers=2300,shoes=1200,soles=420,laces=300,hands=1700,hemcuffs=420,hem=520,bag=560,buckle=80,neck=700)
FU.THIN.update(TRI)
def garments(key,c):
    SEX[0]=c['sex']
    cfg=dict(who.WHO[key]); cfg.update(kx=c['kx'],ky=c['ky'],hair='none'); cfg.pop('hoops',0); cfg.pop('glasses',0); who.WHO[key]=cfg; S_=dict(skin=c['skin'],lip=c['lip'],hair=c['hair'],hair2=c['hair2'],iris=c['iris'],brow=c['brow'],shirt='2f7f86',sleeve='efe0c2',rib='1f4d57',tee='f3e9d8',zip='e3b24a'); S_.update(c['col']); z=np.random.default_rng(0).normal(size=(40,3)); P=W.dress(cfg,[],z,z,z,S_)
    if key=='waves':
        for p in P.p:
            if p.name=='neckband':
                for t in p.b.tubes: t['Q'][:,1]*=.86; t['Q'][:,2]-=.004; p.b._c=None
            if p.name=='tee':
                for t in p.b.tubes: t['w']*=.93; t['h']*=.93; p.b._c=None
    if key=='locs': P.p=[p for p in P.p if p.name not in('tee','neckband')]
    n=P.add('neck','skin',c['skin'],0,TRI['neck'],.0042); r=c['neck']; n.tube('neck',[(-.030,0,1.330),(-.026,0,1.400),(-.017,0,1.450),(-.008,0,1.520)],[r*1.40,r*1.06,r,r],[r*1.25,r*1.08,r*1.04,r*1.04],k=.03); n.ell((-.006,0,1.335),(.062,.092*c['ky'],.066),k=.045)
    for p in P.p: p.tris=TRI.get(p.name,p.tris)
    return P
def marks(P,pos,nn,g,c):
    """where the ink goes, and where the second color goes"""
    two=np.zeros(len(pos)); line=np.zeros(len(pos))
    for i,p in enumerate(P.p):
        m=g==i
        if not m.any(): continue
        q=pos[m]; b=p.b; a=np.zeros(len(q)); L=np.zeros(len(q)); D,T,An=b.attrs(q); D=D[:,:len(b.tubes)]; j=D.argmin(1); I=np.arange(len(q)); t=T[I,j]; an=An[I,j]; nm=np.array([k['name'] for k in b.tubes])[j]; Ln=np.array([k['L'] for k in b.tubes])[j]; arm=np.isin(nm,['arm','trap'])
        around=np.where(arm,an*.046,np.arctan2(q[:,1],q[:,0]+.006)*.105); along=np.where(arm,t*Ln,q[:,2])
        if p.mat=='check':
            s1=np.abs(np.mod(along/.046,1)-.5)<.25; s2=np.abs(np.mod(around/.046+.25,1)-.5)<.25; k=(s1*1.+s2*1.)/2; a=k*.80
        if p.mat=='stripe': a=(np.abs(np.mod(q[:,2]/.034,1)-.5)<.22)*1.
        if p.mat=='rib': w=around if p.name in('hem',) else np.where(np.abs(nn[m][:,2])<2,t*Ln if p.name in('collar','armholes') else an*.050,0); L=np.maximum(L,(np.abs(np.mod(w/.0085,1)-.5)<.10)*.38)
        if p.name=='neck':                                               # the jaw's shadow on the throat: one clean shape, which is what makes a jaw read
            e=q[:,2]-(1.4400-.10*np.clip(q[:,0]+.010,-.05,.05)-.012*np.cos(np.arctan2(q[:,1],q[:,0]+.02)*1.)); a=ss(-.0006,.0006,e)
        if p.name in('trousers',):
            for y in (1,-1): L=np.maximum(L,ss(.0016,.0008,np.abs(q[:,0]-.012+0*q[:,2]))*(q[:,1]*y>.05)*(q[:,2]<.86)*(q[:,2]>.14)*.45)       # the side seam
        if p.name=='hands': pass
        dm=np.full(len(q),.3)
        for u,o in enumerate(P.p):
            if u!=i and not o.k.get('quiet'): dd=B.dist(o.b,q); near=np.abs(dd)<.003; gr=np.zeros(len(q)); qq=q[near]; gn=nrm(np.stack([B.dist(o.b,qq+e_)-B.dist(o.b,qq-e_) for e_ in np.eye(3)*.0015],1)) if near.any() else np.zeros((0,3)); gr[near]=np.abs((gn*nn[m][near]).sum(1)); dm=np.minimum(dm,np.where(gr<.86,np.abs(dd),.3))          # a line only where one really comes out from under the other
        w=.0017 if p.name not in('laces','buttons','tips','cords','zip','buckle') else .0008; L=np.maximum(L,ss(w+.0005,w-.0005,dm)); two[m]=a; line[m]=L
    return np.clip(line,0,1),two
def paint(P,pos,nn,g,c):
    col=np.zeros((len(pos),3)); line=np.zeros(len(pos))
    for i,p in enumerate(P.p):
        m=g==i
        if not m.any(): continue
        q=pos[m]; b=p.b; a=np.tile(hx(p.col),(len(q),1)); L=np.zeros(len(q)); D,T,An=b.attrs(q); D=D[:,:len(b.tubes)]; j=D.argmin(1); I=np.arange(len(q)); t=T[I,j]; an=An[I,j]; nm=np.array([k['name'] for k in b.tubes])[j]; Ln=np.array([k['L'] for k in b.tubes])[j]; arm=np.isin(nm,['arm','trap'])
        around=np.where(arm,an*.046,np.arctan2(q[:,1],q[:,0]+.006)*.105); along=np.where(arm,t*Ln,q[:,2])
        if p.mat=='check':
            c2=hx(p.k.get('check','f0cf94')); s1=np.abs(np.mod(along/.046,1)-.5)<.25; s2=np.abs(np.mod(around/.046+.25,1)-.5)<.25; k=(s1*1.+s2*1.)/2; a=mixc(a,c2,(k*.80)[:,None])
        if p.mat=='stripe': a=mixc(a,hx(p.k.get('band','34486a')),(np.abs(np.mod(q[:,2]/.034,1)-.5)<.22)[:,None]*1.)
        if p.mat=='rib': w=around if p.name in('hem',) else np.where(np.abs(nn[m][:,2])<2,t*Ln if p.name in('collar','armholes') else an*.050,0); L=np.maximum(L,(np.abs(np.mod(w/.0085,1)-.5)<.10)*.38)
        if p.name=='neck':                                               # the jaw's shadow on the throat: one clean shape, which is what makes a jaw read
            e=q[:,2]-(1.4400-.10*np.clip(q[:,0]+.010,-.05,.05)-.012*np.cos(np.arctan2(q[:,1],q[:,0]+.02)*1.)); a=mixc(a,hx(c['shade']),ss(-.0006,.0006,e)[:,None])
        if p.name in('trousers',):
            for y in (1,-1): L=np.maximum(L,ss(.0016,.0008,np.abs(q[:,0]-.012+0*q[:,2]))*(q[:,1]*y>.05)*(q[:,2]<.86)*(q[:,2]>.14)*.45)       # the side seam
        if p.name=='hands': pass
        dm=np.full(len(q),.3)
        for u,o in enumerate(P.p):
            if u!=i and not o.k.get('quiet'): dd=B.dist(o.b,q); near=np.abs(dd)<.003; gr=np.zeros(len(q)); qq=q[near]; gn=nrm(np.stack([B.dist(o.b,qq+e_)-B.dist(o.b,qq-e_) for e_ in np.eye(3)*.0015],1)) if near.any() else np.zeros((0,3)); gr[near]=np.abs((gn*nn[m][near]).sum(1)); dm=np.minimum(dm,np.where(gr<.86,np.abs(dd),.3))          # a line only where one really comes out from under the other
        w=.0017 if p.name not in('laces','buttons','tips','cords','zip','buckle') else .0008; L=np.maximum(L,ss(w+.0005,w-.0005,dm)); col[m]=a; line[m]=L
    return mixc(col,INK,np.clip(line,0,1)[:,None])
def body(key,c,OUT,T=2048):
    P=garments(key,c); VV=[];FF=[];K=[];NN=[];o=0
    for i,p in enumerate(P.p):
        b=p.b; q=np.concatenate([np.r_[t['Q']-np.maximum(t['w'],t['h'])[:,None],t['Q']+np.maximum(t['w'],t['h'])[:,None]] for t in b.tubes]+[np.array([z['c']-z['r'].max(),z['c']+z['r'].max()]) for z in b.ells if z['op']>0]); vx=min(p.vox,.0042); v,g=b.mesh(q.min(0)-.02,q.max(0)+.02,vx); v,g=FU.BK.big(v,g)
        me=bpy.data.meshes.new('p'); me.from_pydata(v,[],g); ob=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(ob); [x.select_set(False) for x in bpy.context.scene.objects]; bpy.context.view_layer.objects.active=ob; ob.select_set(True); m=ob.modifiers.new('d','DECIMATE'); m.ratio=min(1,p.tris/len(g)); bpy.ops.object.modifier_apply(modifier='d'); v=FU.BK.co(ob).astype(float); g=np.array([q.vertices[:] for q in me.polygons]); bpy.data.objects.remove(ob)
        e=.0030; n=np.stack([B.dist(b,v+np.eye(3)[k]*e)-B.dist(b,v-np.eye(3)[k]*e) for k in range(3)],1); n=nrm(n); fn=np.cross(v[g[:,1]]-v[g[:,0]],v[g[:,2]]-v[g[:,0]]); g=g if (fn*n[g].mean(1)).sum()>0 else g[:,::-1]; VV.append(v); NN.append(n); FF.append(g+o); K.append(np.full(len(g),i)); o+=len(v)
    V=np.concatenate(VV); F=np.concatenate(FF); K=np.concatenate(K); N=np.concatenate(NN); vi,uv,g=B.unwrap(V,F); pid=-np.ones((T,T),np.int32); bc=np.zeros((T,T,3),np.float32); B.raster(uv.astype(float),g,T,pid,bc); yy,xx=np.where(pid>=0); fi=pid[yy,xx]; w=bc[yy,xx][...,None]; pos=(V[vi][g[fi]]*w).sum(1); nn=nrm((N[vi][g[fi]]*w).sum(1)); C_=paint(P,pos,nn,K[fi],c); ind=distance_transform_edt(pid<0,return_distances=False,return_indices=True); im=np.zeros((T,T,3)); im[yy,xx]=C_; im=im[ind[0],ind[1]]; Image.fromarray(np.uint8(np.clip(im,0,1)*255+.5)).save(f'{OUT}/pet_0_color.png')
    wt=np.zeros((len(vi),len(FU.BONES)))
    for i,p in enumerate(P.p): m=np.unique(g[K==i]); wt[m]=FU.weights(key,'skin' if p.name=='neck' else p.name,V[vi][m])
    V=zw(V)
    al=np.ones(len(vi)); cnt={P.p[i].name:int((K==i).sum()) for i in np.unique(K)}; return V[vi],N[vi],uv,al,wt,g,cnt
def main(key,OUT):
    c=dict(C[key],key=key); os.makedirs(OUT,exist_ok=True); hd=Head(c); M=headmesh(key,c,hd); sheet1(c,hd).save(f'{OUT}/pet_1_color.png'); b=body(key,c,OUT); I={n:i for i,n in enumerate(FU.BONES)}; V=np.concatenate(M.V); t=np.concatenate(M.T); w=np.zeros((len(V),len(FU.BONES))); far=t>0; w[:,I['head']]=1.; tl=np.where(far,t,0); w[far]=0; k=np.clip(tl[far]*2,0,1); k2=np.clip(tl[far]*2-1,0,1); w[far,I['head']]=1-k; w[far,I['tail0']]=k*(1-k2); w[far,I['tail1']]=k*k2
    parts=[('body',)+b[:6],('head',V,np.concatenate(M.N),np.concatenate(M.U),np.concatenate(M.A),w,np.concatenate(M.F))]; surf=[]; blob_=[]; S=c['s']
    for nm,v,n,uv,al,wt,f in parts:
        ix=np.argsort(-wt,1)[:,:4]; ww=np.take_along_axis(wt,ix,1); ww/=ww.sum(1,keepdims=True); k=len(v); surf.append(dict(name=nm,nv=k,nf=len(f))); blob_+=[(v*S).astype('<f4'),nrm(n).astype('<f4'),np.c_[np.tile([0,0,-1.],(k,1)),np.ones(k)].astype('<f4'),uv.astype('<f4'),np.c_[np.zeros((k,3)),al].astype('<f4'),ix.astype('<i4'),ww.astype('<f4'),f.astype('<i4')]
    J=[zw(q)*S for q in FU.rig(key)]; T=on(hd,180,.196,.012)*S
    if key=='ponytail': J[17]=T; J[18]=T+V3(-.095,0,-.06)*S
    open(f'{OUT}/pet.bin','wb').write(b''.join(np.ascontiguousarray(q).tobytes() for q in blob_)); json.dump(dict(bones=[dict(name=n,parent=p,pos=[float(q) for q in a]) for n,p,a in zip(FU.BONES,FU.PAR,J)],surfaces=surf,legs=[],feet={}),open(f'{OUT}/pet.json','w')); json.dump(dict(iris='ffffff',pw=.5,ph=.8,moth=False),open(f'{OUT}/look.json','w'))
    hn={}; [hn.__setitem__(a,hn.get(a,0)+q) for a,q in M.names]; print(key,'triangles',sum(s['nf'] for s in surf),b[6],hn)
if __name__=='__main__': main(sys.argv[1],sys.argv[2])
