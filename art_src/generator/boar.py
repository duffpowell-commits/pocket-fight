"""A wild boar: all wedge, high narrow shoulders falling to a light rump, a long straight head, thin black legs on split
hooves, a ridge of bristles, a thin tail with a tassel, and a grizzled coat. Shape by hand; no photo yet."""
import numpy as np
from animals import A,VOICE
from coat import ss,lin,vn
from sdf import Body,nrm
A['boar']=dict(
 frame=dict(bl=.68,lg=.635,lh=.655,ch=.285,cw=.172,wh=.262,ww=.172,rh=.205,rw=.138,arch=.030,nl=.17,nt=.205,na=-4,tl=.44,tb=.030,tm=.017,tt=.013,ta=-55,tc=-10,sway=0.,ungul=1.,legt=.80,paw=.92,hs=.205),
 head=dict(sl=1.16,sw=.70,sh=.92,ml=1.62,mwb=.66,mwt=.33,mhb=.82,mht=.33,mdrop=.34,cheek=.60,brow=.75,er=.098,eaz=54,eel=30,eo=.72,etilt=16,pw=.9,ph=.9,earl=.84,earw=.50,earp=.62,eara=26,nose=.16,whisk=0.),
 coat=dict(fur=.050,ruff=.35,crest=.20,crestend=.50,tuft=.0,scale=0.,feather=0.,gloss=.1),
 pat=dict(stripe=0.,freq=10.,diamond=0.,spot=0.,edge=.3,dorsal=.70),
 pal=dict(base='5c4a37',belly='7d6950',mark='1d1713',accent='5a4838',eye='b06a22'))
VOICE['boar']=[]
def tusks(c):
    hs=c.hs; c.tusk=Body()
    for sd in (1,-1):
        o=c.H(c.tipx-.52,0,c.zt-c.g['head']['mht']*.62); p=c.b.march(o,sd*c.hr); P=lambda x,y,z:p+hs*(x*c.hf+sd*y*c.hr+z*c.hu)
        c.tusk.tube('tusk',[P(-.10,-.12,-.08),P(.02,.10,.02),P(.12,.27,.24),P(.06,.30,.56),P(-.12,.22,.82)],[hs*.105,hs*.105,hs*.090,hs*.062,hs*.010],[hs*.115,hs*.115,hs*.098,hs*.066,hs*.010],k=.004,n=26)
        o=c.H(c.tipx-.66,0,c.zt+.02); p=c.b.march(o,sd*c.hr)
        c.tusk.tube('tusk',[P(-.05,-.10,-.02),P(.0,.08,.05),P(.02,.16,.24),P(-.06,.16,.38)],[hs*.075,hs*.075,hs*.055,hs*.010],[hs*.08,hs*.08,hs*.06,hs*.010],k=.004,n=16)
def snout(c):                                   # a flat disc of gristle on the end of the wedge, wider than what carries it
    hs=c.hs; p=c.H(c.tipx+.10,0,c.zt-.02); c.disc=p; f=nrm(c.hf+.22*c.hu)
    c.b.ell(p,(hs*.10,hs*.315,hs*.290),f,c.hu,k=.012)
    for sd in (1,-1): c.b.ell(p+f*hs*.10+sd*c.hr*hs*.125,(hs*.10,hs*.062,hs*.085),f,c.hu,k=.006,op=-1)
def jowl(c):                                    # heavy cheeks and a throat that runs into the chest
    for sd in (1,-1): c.b.ell(c.H(-.12,sd*.46,-.42),(c.hs*.62,c.hs*.30,c.hs*.50),c.hf,c.hu,k=.05)
def hooves(c):                                  # two toes, and the two little ones that never touch the ground
    r=.062*c.g['frame']['paw']*(c.g['frame']['cw']/.14)**.6
    for t in c.b.tubes:
        if t['meta'].get('leg'):
            q=t['Q'][-1]; f=np.array([q[0]+.02,q[1],0]); c.hard.ell(f+np.array([.045,0,.03]),(r*1.25,r*.17,.10),k=.004,op=-1)
            for sd in (1,-1): c.hard.tube('dew',[f+np.array([-.050,sd*r*.42,.128]),f+np.array([-.074,sd*r*.55,.098])],[r*.26,r*.10],[r*.30,r*.12],k=.003,n=6)
def leg(s,name,J,off,f):                         # a pig's leg: short thigh, a real heel joint, then straight down onto the toes
    b=s.b; H=J[2]; th=f['legt']; hind=name[0]=='H'; ch=f['rh'] if hind else f['ch']; cw=f['rw'] if hind else f['cw']
    if hind: P=[J,(J[0]+.085*H,J[1]*1.10,.63*H),(J[0]-.115*H,J[1]*1.02,.36*H),(J[0]-.070*H,J[1],.105)]; w=[.52*cw,.50*cw*th,.235*cw*th,.215*cw*th]; h=[.92*ch,.62*ch*th,.225*ch*th,.170*ch*th]
    else: P=[J,(J[0]-.055*H,J[1]*1.06,.62*H),(J[0]+.005*H,J[1],.34*H),(J[0]+.010*H,J[1],.105)]; w=[.52*cw,.40*cw*th,.215*cw*th,.185*cw*th]; h=[.64*ch,.38*ch*th,.170*ch*th,.125*ch*th]
    P=np.array([np.asarray(p,float) for p in P]); foot=np.array([P[-1][0]+.024,P[-1][1],0])
    b.tube('leg'+name,P,w,h,k=.06,n=34,leg=True,hind=hind,s0=s.s_hip if hind else s.s_sh)
    if hind: b.ell(P[2]+np.array([-.10*ch,0,.02]),(ch*.13,cw*.15,ch*.17),k=.03)                      # the point of the heel
    r=.062*f['paw']*(f['cw']/.14)**.6; q=foot+np.array([-.012,0,.115])
    s.hard.tube('hoof',[q,foot+np.array([.012,0,.055]),foot+np.array([.030,0,.012])],[r*.62,r*.78,r*.90],[r*.72,r*.92,r*1.15],k=.001,n=12)
    b.ell(q+np.array([0,0,.012]),(r*.82,r*.70,r*.45),k=.03)
import creature as _C; _leg=_C.Creature.leg
_C.Creature.leg=lambda s,n,J,o,f: (leg if s.g['extra'].get('pigleg') else _leg)(s,n,J,o,f)
def coat(c,V,o,col,n1,n2):
    L=o['L']; dark,pale,tip=lin('17110e'),lin('9c8a6e'),lin('b7a586'); isH,leg,ear=o['headw'],o['leg'],o['ear']
    fl=o['flow']; a=V*np.array([.14,1,1])                                            # streaks run with the hair
    g=.6*vn(a,70.,61)+.5*vn(a,150.,62); k=ss(.0,.80,g+.12*n1)*(1-leg)*(1-ear)*(.62-.34*isH); col=col*(1-k[:,None])+tip*k[:,None]
    k=ss(-.05,-.70,g)*(1-leg)*.55; col=col*(1-k[:,None])+dark*k[:,None]
    k=leg*ss(.10,.62,o['legt']+.05*n1)*.90; col=col*(1-k[:,None])+dark*k[:,None]                      # black stockings
    k=isH*(1-ear)*ss(.55,1.35,L[0]+.12*n1)*.72; col=col*(1-k[:,None])+dark*k[:,None]                  # a dark muzzle
    k=isH*(1-ear)*np.exp(-((L[0]-.10)/.42)**2)*np.exp(-((L[2]+.42)/.26)**2)*ss(.25,.6,np.abs(L[1]))*.55; col=col*(1-k[:,None])+pale*k[:,None]   # grey cheeks
    k=ss(c.s_hip+(1-c.s_hip)*.30,c.s_hip+(1-c.s_hip)*.62,o['s'])*(1-leg)*(1-ear)*.9*(1-isH); col=col*(1-k[:,None])+dark*k[:,None]
    d=np.linalg.norm((V-c.disc),axis=1)/c.hs; k=ss(.38,.30,d)*(((V-c.disc)@c.hf)/c.hs>-.03); c.discw=None; col=col*(1-k[:,None])+lin('4a3532')*(1+.25*n2[:,None])*k[:,None]; o['disk']=k
    return col
def grow(c,V,o,L,n1):                           # short on the tail until the tassel, none on the snout
    u=np.clip((o['s']-c.s_hip)/(1-c.s_hip),0,1)*(1-o['leg'])*(1-o['ear'])*(1-o['headw']); L=L*(1-.88*ss(.10,.30,u))+.055*ss(.80,.94,u)
    return L*(1-np.clip(o['disk'],0,1))
MIX=(['boar'],dict(lead='boar',seed=31,over=dict(extra=dict(pigleg=1,build=[jowl,snout,hooves,tusks],paint=[coat],grow=[grow],tailang=[-30,-62,-78,-84,-84,-80,-74],claw='1c1512',nosecol='4a3532',boots=.0,tips=.75,sock=0.,eyering=0,bighead=1.18,bigpaw=1.05,rim=1.12,nosemark=0,headbars=0,smile=.6,earin='6a5344'))))
