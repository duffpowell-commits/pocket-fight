"""Signature features, translated so the body they land on owns them."""
import numpy as np, math
from sdf import nrm; from coat import ss,lin
def antlers(c,curl=1.,y=.34,out=.45,fwd=0.,size=1.):
    for sd in (1,-1):
        o=c.H(-.02+fwd,sd*y,.2); base=c.b.march(o,nrm(c.hu+sd*c.hr*out)); hs=c.hs*size
        P=lambda x,y,z: base+hs*(x*c.hf+sd*y*c.hr+z*c.hu)
        c.b.ell(base,(hs*.20,hs*.20,hs*.16),c.hf,c.hu,k=.05)
        c.hard.tube('antler',[P(0,-.05,-.15),P(-.18,.28,.55),P(-.45,.85,1.15),P(-.25,1.25,1.85),P(.25,1.25,2.45)],[hs*.13,hs*.115,hs*.10,hs*.075,hs*.012],[hs*.13,hs*.115,hs*.10,hs*.075,hs*.012],k=.02,n=26)
        for (a,b_,d) in (((-.16,.26,.5),(.35,.35,.95),(.75,.22,1.35)),((-.42,.80,1.10),(-.75,1.25,1.45),(-.70,1.45,1.95)),((-.33,1.15,1.62),(.05,.85,1.95),(.22,.62,2.35))):
            c.hard.tube('antler',[P(*a),P(*b_),P(*d)],[hs*.09,hs*.065,hs*.012],[hs*.09,hs*.065,hs*.012],k=.03,n=14)
def beak(c):
    hs=c.hs; p=c.nosep; 
    P=lambda x,z: p+hs*(x*c.hf+z*c.hu)
    c.hard.tube('beak',[P(-.22,.28),P(.06,.16),P(.17,-.10),P(.06,-.40)],[hs*.10,hs*.17,hs*.12,hs*.012],[hs*.10,hs*.13,hs*.11,hs*.012],lat=c.hr,k=.01,n=18)
def dorsal(c,size=1.,at=.62,lean=-.55,name='fin'):
    q=c.sp['Q']; i=int((c.s_sh+(c.s_hip-c.s_sh)*(1-at))*(len(q)-1)); p=q[i]+c.sp['N'][i]*c.sp['h'][i]*.72; z=size
    ts=np.linspace(0,1,6); pts=[p+np.array([lean*z*.42*t**1.5,0,z*.42*t]) for t in ts]
    c.b.tube(name,pts,[z*w for w in (.27,.185,.135,.095,.055,.014)],[.055,.032,.022,.016,.012,.006],lat=(1,0,0),k=.16,n=20,fin=1.,flow=1,s0=i/(len(q)-1))
def fluke(c,size=1.):
    q=c.sp['Q']; e=q[-6]; T=nrm(q[-1]-q[-12]); up=nrm(np.array([0,0,1.])-T*T[2]); z=size
    for sg,ln in ((1,1.),(-1,.62)):
        ts=np.linspace(0,1,6); pts=[e+T*z*.30*t**1.4+up*sg*z*.40*ln*t for t in ts]
        c.b.tube('fluke',pts,[z*w for w in (.085,.085,.07,.052,.034,.010)],[.036,.024,.017,.013,.010,.006],lat=T,k=.07,n=18,fin=1.,s0=.97)
def scutes(c,s0=.18,s1=.97,size=.075,rows=(0,)):
    """crocodile ridge: hard keels that rise out of the back and shrink to nothing at both ends"""
    q=c.sp['Q']; n=len(q); s=s0
    while s<s1:
        i=int(s*(n-1)); T=c.sp['T'][i]; N=c.sp['N'][i]; B=c.sp['B'][i]; env=math.sin(math.pi*min(1,(s-s0)/(s1-s0)))**.7; z=size*(.35+.65*env)
        for r in rows:
            a=r*.42; d=N*math.cos(a)+B*math.sin(a); p=q[i]+N*math.cos(a)*c.sp['h'][i]*.90+B*math.sin(a)*c.sp['w'][i]*.90
            c.b.tube('scute',[p-d*z*.2,p+d*z*.45+T*z*.18,p+d*z*.95+T*z*.75],[z*.62,z*.42,z*.05],[z*.20,z*.12,z*.03],lat=T,k=.022,n=9,fin=.75,s0=s)
        s+=z*1.05/c.spL
def antennae(c):
    hs=c.hs
    for sd in (1,-1):
        b=c.b.march(c.H(.3,sd*.2,.1),nrm(c.hu+c.hf*.5+sd*c.hr*.3)); P=lambda x,y,z:b+hs*(x*c.hf+sd*y*c.hr+z*c.hu)
        c.hard.tube('ant',[P(0,0,-.1),P(.2,.35,.95),P(.35,.5,1.2),P(1.0,.6,.95),P(1.6,.7,.75)],[hs*.06]*3+[hs*.05,hs*.06],[hs*.06]*3+[hs*.05,hs*.06],k=.01,n=30)
def gills(c,V,o,col,n1,n2):
    Lx,Ly,Lz=o['L']; s=o['s']; a=(s-c.s_sh*1.20)/(c.s_sh*.34)
    w=np.exp(-((np.abs(o['up']-.12))/.48)**4)*(1-o['ear'])*(a>.02)*(a<.98)
    g=ss(.80,.97,np.cos(2*np.pi*(a*4+.18*o['up'])))*w; o['gill']=g
    return col*(1-g[:,None])+lin('1b2530')*g[:,None]

def tongue(c):
    """forked, tasting the air"""
    hs=c.hs; p=c.H(c.tipx-.05,0,c.zt-c.g['head']['mht']*.52); P=lambda x,y,z:p+hs*(x*c.hf+y*c.hr+z*c.hu)
    c.hard.tube('tongue',[P(-.1,0,0),P(.25,0,-.04),P(.42,0,-.10)],[hs*.055,hs*.05,hs*.035],[hs*.022]*3,lat=c.hr,k=.004,n=12)
    for sd in (1,-1): c.hard.tube('tongue',[P(.40,0,-.095),P(.56,sd*.07,-.10),P(.70,sd*.15,-.04)],[hs*.032,hs*.022,hs*.006],[hs*.02,hs*.016,hs*.006],lat=c.hr,k=.012,n=10)

def wings(c,size=1.):
    """folded wings: feathered plates that lie along the ribs and grow out of the shoulder"""
    f=c.g['frame']; 
    for sd in (1,-1):
        y=f['cw']*1.02; P1,P0=c.P1,c.P0; q=lambda t,up,o: P1*(1-t)+P0*t+np.array([0,sd*(y*(1-.25*t)+o),up])
        pts=[q(-.10,f['ch']*.15,-.03),q(.12,f['ch']*.42,.018),q(.42,f['ch']*.40,.026),q(.78,f['ch']*.36,.024),q(1.10,f['ch']*.40,.020)]
        c.b.tube('wing',pts,[z*size for z in (.07,.115,.120,.080,.012)],[.040,.034,.028,.022,.010],lat=(0,0,1),k=.035,n=24,wing=True,flow=1,fin=.62,s0=c.s_sh*1.1,keepn=True)
