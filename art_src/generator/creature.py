import numpy as np, math
from sdf import Body, nrm
R=lambda d: math.radians(d)
def rotz(a): c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1.]])
def roty(a): c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rotx(a): c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])

class Creature:
    """g = dict(frame, head, coat, pat, pal, extra). Builds one skin (body) plus hard bits (keratin) and eyes."""
    def __init__(s,g,yaw=-34,pitch=-4,step=1.0,seed=0):
        s.g=g; s.b=Body(); s.hard=Body(); s.eyes=[]; s.rng=np.random.default_rng(seed); s.yaw=yaw; s.pitch=pitch; s.step=step
        p=g.get('extra',{}); s.mu=1. if p.get('muscle') else 0.; g['frame']['hs']*=p.get('bighead',1.22); g['frame']['paw']*=p.get('bigpaw',1.2); g['frame']['nt']*=1.1
        s.frame(); s.head(); s.finish()
    # ------------------------------------------------ one spine, nose end to tail tip
    def frame(s):
        f=s.g['frame']; x=s.g.get('extra',{}); b=s.b
        legs=f['lg']>.12; s.legs=legs
        zs=f['lg']+f['ch']*.35 if legs else f['ch']*.98
        zh=f['lh']+f['rh']*.35 if legs else f['rh']*.98
        bl=f['bl']; sw=f['sway']
        P1=np.array([bl/2,0,zs]); P0=np.array([-bl/2,0,zh])
        mid=lambda t: P0*(1-t)+P1*t+np.array([0,sw*.55*math.sin(2*math.pi*t)*(1 if legs else 1.6),f['arch']*4*t*(1-t)])
        na=R(f['na']); nl=f['nl']
        dirn=rotz(R(s.yaw*.5))@np.array([math.cos(na),0,math.sin(na)])
        n1=P1+np.array([.10*nl+f['ch']*.35,0,f['ch']*.18])+nl*.30*dirn
        up2=rotz(R(s.yaw*.8))@np.array([math.cos(na*1.12),0,math.sin(na*1.12)])
        n2=n1+nl*.42*up2+np.array([-.03*nl,0,0])
        n3=n2+nl*.36*(rotz(R(s.yaw))@np.array([math.cos(na*.85),0,math.sin(na*.85)]))
        hs=f['hs']; s.hs=hs
        fw=rotz(R(s.yaw))@np.array([math.cos(R(s.pitch)),0,math.sin(R(s.pitch))]); s.hf=fw
        s.hr=nrm(np.cross((0,0,1),fw)); s.hu=np.cross(fw,s.hr)      # head frame: forward, right(+y side), up
        s.hc=n3+fw*hs*.35+s.hu*hs*.12
        # tail
        tl=f['tl']; a=R(f['ta']); n=9
        rump=P0+(np.array([-f['rh']*.55,0,f['rh']*.10]) if legs else np.array([-.12,sw*.3,0]))
        p=P0+(np.array([-f['rh']*1.05,0,f['rh']*.30]) if legs else np.array([-.24,sw*.5,0])); T=[p]
        for i in range(n):
            t=(i+.5)/n; ang=a+R(f['tc'])*(max(0,t-.15)/.85)**1.5 if 'tailang' not in x else R(np.interp(t,np.linspace(0,1,len(x['tailang'])),x['tailang']))
            side=sw*2.4*math.sin(2*math.pi*(t*1.15))*min(1,t*2)+x.get('tailside',.10)*t*t*tl+x.get('tailcurl',0.)*math.sin(2*math.pi*(t*1.05+.02))*min(1,t*2.2)
            d=np.array([-math.cos(ang),0,math.sin(ang)])*tl/n
            p=p+d; q=p.copy(); q[1]+=side
            if not legs: q[2]=max(f['tb']*(1-t)*.9+.012,P0[2]*(1-t*3))
            q[2]=max(q[2],f['tt']+.01); T.append(q)
        cw,ch=f['cw'],f['ch']; nt=f['nt']
        spine=[s.hc-fw*hs*.25, n3, n2, n1, P1, mid(.72), mid(.45), mid(.2), P0, rump]+T
        nb=lambda t: (T,)
        W=[hs*.55, nt*.78, nt*.80, (nt*(.55-.20*s.mu)+cw*(.5+.24*s.mu)), cw*.98, cw*1.02, f['ww']*1.02, (f['ww']+f['rw'])/2, f['rw'], (f['rw']*.78 if legs else f['rw']*.97),
           f['tb']*1.25+(0 if legs else f['rw']*.0)]+[f['tb']*(1-t)+f['tm']*t if (t:=i/ (n*.5))<1 else f['tm']*(2-t)+f['tt']*(t-1) for i in range(1,n+1)]
        H=[hs*.55, nt*.95, nt*1.0, (nt*(.6-.2*s.mu)+ch*(.52+.18*s.mu)), ch, ch*1.03, f['wh'], (f['wh']+f['rh'])/2, f['rh'], (f['rh']*.76 if legs else f['rh']*.97),
           f['tb']*1.35]+W[11:]
        k0=len(W)-n-1; r0=(W[k0-1],H[k0-1])
        for i,a_ in ((0,.62),(1,.30),(2,.10)): W[k0+i]=W[k0+i]*(1-a_)+r0[0]*a_; H[k0+i]=H[k0+i]*(1-a_)+r0[1]*a_
        if x.get('taper'): W[len(W)-n-2]=max(W[len(W)-n-2],f['rw']*.86); H[len(H)-n-2]=max(H[len(H)-n-2],f['rh']*.86)
        if x.get('tailflat'):   # a fluke: flat sideways, tall upright
            for i in range(len(W)-5,len(W)): W[i]*=.6
        s.sp=b.tube('spine',spine,W,H,n=120,k=.05)
        q=s.sp['Q']; cum=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]; s.spL=cum[-1]
        near=lambda p: np.argmin(np.linalg.norm(q-p,axis=1))/(len(q)-1)
        s.s_sh=near(P1); s.s_hip=near(P0); s.s_neck=near(n3); s.P0,s.P1=P0,P1
        # chest keel and shoulder / haunch masses so the trunk has anatomy, not a sausage
        if legs:
            b.ell(P1+np.array([.03,0,-ch*.55]),(ch*.75,cw*.70,ch*.62),k=.12)
            for sd in (1,-1):
                b.ell(P1+np.array([-.02,sd*cw*.62,ch*.02]),(ch*.62,cw*.46,ch*.92),fwd=(1,0,.35),k=.09)
                b.ell(P0+np.array([.02,sd*f['rw']*.58,-f['rh']*.18]),(f['rh']*.95,f['rw']*.55,f['rh']*1.0),fwd=(1,0,-.45),k=.10)
            if x.get('muscle'):                      # joins spread over whole muscles: neck into shoulders and chest, tail into hips
                m_=x['muscle']; rl=f['rh']; rw=f['rw']
                b.ell(mid(.74)+np.array([0,0,-ch*.22]),(bl*.30,cw*1.06,ch*1.02),k=.10)                                   # rib cage, deepest behind the elbow
                b.ell(P1+np.array([-.045,0,ch*.62]),(ch*1.0,cw*.36,ch*.34),k=.10)                                        # withers
                for sd in (1,-1):
                    b.ell(P1+np.array([-.035,sd*cw*.64,ch*.10]),(ch*.80*m_,cw*.36,ch*.42),fwd=(-.42,0,1),k=.075)          # shoulder blade
                    b.ell(P1+np.array([-.045,sd*cw*.78,-ch*.52]),(ch*.72*m_,cw*.40,ch*.42),fwd=(.45,0,1),k=.05)           # upper arm
                    b.ell(P0+np.array([.035,sd*rw*.62,-rl*.28]),(rl*1.12*m_,rw*.47,rl*.62),fwd=(.55,0,-1),k=.07)          # thigh
                    b.ell(P0+np.array([.03,sd*rw*.46,rl*.50]),(rl*.72,rw*.36,rl*.36),fwd=(1,0,-.25),k=.07)                # hip
                    a0=s.H(-.42,sd*.40,-.30) if hasattr(s,'hc') else n3
                    b.tube('nk',[a0,n2*.55+n1*.45+np.array([.02,sd*f['nt']*.55,-.01]),P1+np.array([ch*.35,sd*cw*.46,ch*.05])],[f['nt']*.30,f['nt']*.36,cw*.28],[f['nt']*.34,f['nt']*.44,ch*.38],k=.06,neck=True)
                for sd in (1,-1): b.ell(P1+np.array([-.075,sd*cw*.60,ch*.66]),(ch*.62,cw*.34,ch*.30),fwd=(1,0,.12),k=.06)      # the wing's own shoulder: a third pair, behind the leg's
                b.tube('nape',[s.H(-.62,0,.30),n3*.5+n2*.5+np.array([-.02,0,f['nt']*.45]),n1+np.array([-.05,0,ch*.42]),P1+np.array([-.10,0,ch*.80])],[hs*.36,f['nt']*.42,f['nt']*.50,cw*.32],[hs*.28,f['nt']*.36,f['nt']*.42,ch*.28],k=.07,neck=True)
                b.tube('throat',[s.H(-.05,0,-.40),n3*.35+n2*.65+np.array([.055,0,-f['nt']*.55]),n1+np.array([.075,0,-ch*.16]),P1+np.array([ch*.50,0,-ch*.30])],[hs*.62,f['nt']*.98,cw*.70,cw*.62],[hs*.40,f['nt']*.66,ch*.52,ch*.60],k=.07,neck=True)
                b.tube('croup',[mid(.18)+np.array([0,0,rl*.45]),P0+np.array([-rl*.30,0,rl*.38]),T[0],T[1]],[rw*.50,rw*.58,rw*.44,f['tb']*1.15],[rl*.45,rl*.48,rl*.42,f['tb']*1.2],k=.08,neck=True)
            st=s.step*.10*min(f['lg'],.9)
            s.leg('FL', P1+np.array([.01, cw*.62,-ch*.25]), .9*st+.02,f)
            s.leg('FR', P1+np.array([.01,-cw*.62,-ch*.25]),-1.2*st,f)
            s.leg('HL', P0+np.array([-.01, f['rw']*.62,-f['rh']*.2]),-1.3*st,f)
            s.leg('HR', P0+np.array([-.01,-f['rw']*.62,-f['rh']*.2]), 1.0*st,f)
    def leg(s,name,J,off,f):
        b=s.b; H=J[2]; u=f['ungul']; th=f['legt']; hind=name[0]=='H'; L=lambda a,c:a*(1-u)+c*u
        sy=np.sign(J[1]); pw=f['paw']; ch=f['rh'] if hind else f['ch']; cw=f['rw'] if hind else f['cw']
        lift=0.0
        gx=J[0]+off; foot=np.array([gx+(.02 if hind else .035)*H,J[1]*.96,0])
        if not hind:
            if s.mu:                                  # canid foreleg: elbow back against the ribs, long forearm, knuckled wrist, sloping pastern
                pts=[J,(J[0]-.150*H+off*.15,J[1]*1.05,.575*H),(J[0]-.075*H+off*.32,J[1]*1.04,.42*H),(J[0]+.004*H+off*.62,J[1]*1.0,.235*H),(J[0]+.028*H+off*.72,J[1]*1.0,.165*H),(foot[0]-.012,foot[1],.055)]
                w=[.50*cw,.40*cw*th,.315*cw*th,.215*cw*th,.262*cw*th,.215*cw*th]; h=[.62*ch,.44*ch*th,.285*ch*th,.170*ch*th,.205*ch*th,.150*ch*th]
            else:
                pts=[J,(J[0]-L(.10,.05)*H+off*.15,J[1]*1.06,L(.57,.62)*H),(J[0]+.01*H+off*.65,J[1]*1.0,L(.20,.36)*H),(foot[0]-.015,foot[1],L(.055,.10))]
                w=[.50*cw,.36*cw*th,L(.25,.21)*cw*th,L(.27,.17)*cw*th]; h=[.62*ch,.34*ch*th,L(.20,.19)*ch*th,L(.20,.155)*ch*th]
        else:
            if s.mu:                                  # stifle forward, thin shin, a hock with a point on it, upright metatarsus
                fx=foot[0]-.06*H-.01
                pts=[J,(J[0]+.150*H+off*.2,J[1]*1.10,.60*H),(J[0]-.055*H+off*.40,J[1]*1.04,.42*H),(J[0]-.215*H+off*.55,J[1]*1.0,.285*H),(J[0]-.175*H+off*.72,J[1]*1.0,.17*H),(fx,foot[1],.06)]
                foot=np.array([pts[-1][0]+.025,foot[1],0])
                w=[.50*cw,.47*cw*th,.300*cw*th,.205*cw*th,.185*cw*th,.220*cw*th]; h=[.90*ch,.64*ch*th,.300*ch*th,.205*ch*th,.165*ch*th,.150*ch*th]
            else:
                pts=[J,(J[0]+L(.13,.10)*H+off*.2,J[1]*1.10,L(.58,.64)*H),(J[0]-L(.20,.17)*H+off*.55,J[1]*1.0,L(.28,.44)*H),(foot[0]-L(.06,.03)*H-.01,foot[1],L(.06,.10))]
                foot=np.array([pts[-1][0]+.025,foot[1],0])
                w=[.50*cw,.46*cw*th,L(.21,.20)*cw*th,L(.25,.17)*cw*th]; h=[.90*ch,.56*ch*th,L(.22,.22)*ch*th,L(.19,.155)*ch*th]
        pts=np.array([np.asarray(p,float) for p in pts])
        u_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; u_=u_/u_[-1]; cuts=None if not s.mu else ([0,u_[1],u_[3],.965] if hind else [0,u_[1],u_[3]*.5+u_[4]*.5,.965])
        s.b.tube('leg'+name,pts,w,h,k=.055 if s.mu else .07,n=34 if s.mu else 26,leg=True,hind=hind,cuts=cuts,s0=s.s_hip if hind else s.s_sh)
        if s.mu:
            q=pts[1] if not hind else pts[3]
            b.ell(q+np.array([-(.30 if not hind else .17)*ch,0,(.10 if not hind else .06)*ch]),(ch*(.17 if not hind else .15),cw*.16,ch*(.20 if not hind else .17)),k=.035)
        r=.062*pw*(cw/.14)**.6
        if u<.62:
            hw=1+u*1.1
            b.ell(foot+np.array([.012,0,r*.62]),(r*1.12,r*.92,r*.66),k=.035)
            for i,a in enumerate((-1.5,-.5,.5,1.5)):
                c=foot+np.array([r*(.98-.12*abs(a)),a*r*.46,r*.42]); b.ell(c,(r*.50,r*.29,r*.40),k=.012)
                d=nrm(np.array([1.0,a*.10,-.42]))
                q=c+d*r*.36+np.array([0,0,r*.10])
                l=r*(.42+.55*u); rr=r*(.105+.26*u)
                s.hard.tube('claw',[q,q+d*l*.6+np.array([0,0,.0]),q+d*l+np.array([0,0,-r*.10])],[rr,rr*.85,rr*(.18+.6*u)],[rr*1.15,rr*.95,rr*(.2+.5*u)],k=.001,n=8)
        else:
            q=foot+np.array([-.012,0,.115]); 
            s.hard.tube('hoof',[q,foot+np.array([.012,0,.055]),foot+np.array([.03,0,.012])],[r*.62,r*.80,r*.95],[r*.72,r*.95,r*1.2],k=.001,n=12)
            b.ell(q+np.array([0,0,.012]),(r*.85,r*.72,r*.45),k=.03)
    # ------------------------------------------------ head
    def H(s,x,y,z): return s.hc+s.hs*(x*s.hf+y*s.hr+z*s.hu)
    def Hd(s,az,el,sd):
        a,e=R(az),R(el); return nrm(math.cos(e)*math.cos(a)*s.hf+sd*math.cos(e)*math.sin(a)*s.hr+math.sin(e)*s.hu)
    def head(s):
        h=s.g['head']; b=s.b; hs=s.hs; x=s.g.get('extra',{}); ml=h['ml']; lat=s.hr
        b.ell(s.hc,(hs*h['sl'],hs*h['sw'],hs*h['sh']),s.hf,s.hu,k=.05)
        zt=-.20-h['mdrop']
        tipx=.66+ml
        s.muz=b.tube('muzzle',[s.H(.15,0,-.12),s.H(.55+ml*.35,0,-.18-h['mdrop']*.4),s.H(tipx,0,zt)],
             [hs*h['mwb']*1.05,hs*(h['mwb']*.45+h['mwt']*.55),hs*h['mwt']*.86],[hs*h['mhb'],hs*(h['mhb']*.5+h['mht']*.5),hs*h['mht']*.92],lat=lat,k=.045,head=True)
        s.jaw=b.tube('jaw',[s.H(.0,0,-.42*h['sh']-.08),s.H(.45+ml*.35,0,-.40-h['mdrop']*.6),s.H(tipx-.16,0,zt-h['mht']*.92)],
             [hs*h['mwb']*1.0,hs*h['mwt']*.95,hs*h['mwt']*.62],[hs*.26,hs*.17,hs*.12],lat=lat,k=.03,head=True)
        for sd in (1,-1):
            b.ell(s.H(.16,sd*h['sw']*.62,-.34*h['sh']),(hs*.50,hs*(.20+.20*h['cheek']),hs*(.26+.24*h['cheek'])),s.hf,s.hu,k=.05)
            if h['mwt']>.2 and ml<1.0: b.ell(s.H(tipx-.08,sd*h['mwt']*.46,zt-.04),(hs*.24,hs*h['mwt']*.50,hs*h['mht']*.72),s.hf,s.hu,k=.02)  # whisker pads
        rf=h.get('ruffs',0.)                       # cheek ruffs: the fox's fur and the owl's disc edge are one shape
        if rf>0:
            for sd in (1,-1):
                q0=s.H(.02,sd*h['sw']*.55,-.20); q1=s.H(-.16,sd*(h['sw']*.80+.22*rf),-.44); q2=s.H(-.40,sd*(h['sw']*.86+.42*rf),-.78)
                b.tube('ruff',[q0,q1,q2],[hs*.40,hs*.30,hs*.03],[hs*.42,hs*.24,hs*.03],lat=s.hf,k=.07,head=True,n=16)
        # eyes sit where the skin really is
        er=hs*h['er']; s.er=er; eyes=[]
        for sd in (1,-1):
            d=s.Hd(h['eaz'],h['eel'],sd); p=b.march(s.H(.15,sd*.12,.02),d); c=p-d*er*h.get('sink',.66)
            eyes.append((c,d,sd))
        for c,d,sd in eyes:
            b.ell(c,(er*1.13,er*1.17,er*1.11),d,s.hu,k=.045)
            b.ell(c+d*er*.22+s.hu*er*.80,(er*.62,er*.95,er*(.22+.25*h['brow'])),nrm(d+s.hu*.1),nrm(s.hu+sd*s.hr*.25),k=.05)
            bw=h.get('browridge',0.)
            if bw>0: b.ell(c+d*er*h.get('browfwd',.52)+s.hu*er*h.get('browup',.96)-sd*s.hr*er*.12,(er*.72,er*h.get('browlen',1.25),er*.36*bw),nrm(d*.9+s.hf*.4),nrm(s.hu-sd*s.hr*h.get('browtilt',-.34)),k=h.get('browk',.030))
        s.nosep=b.march(s.H(.4,0,-.12),nrm(s.H(tipx+.05,0,zt+h['mht']*.35)-s.H(.4,0,-.12)))
        nz=h['nose']*hs
        if h['nose']>.02:
            q=(h['mwt']/.36)**.5
            b.ell(s.nosep-s.hf*nz*.35+s.hu*nz*.12,(nz*.72,nz*1.0*q,nz*.46),s.hf,s.hu,k=.012)
            b.ell(s.nosep-s.hf*nz*.32-s.hu*nz*.30,(nz*.62,nz*.50*q,nz*.52),s.hf,s.hu,k=.014)
        # ears
        s.ears=[]
        if h['earl']>.08:
            for sd in (1,-1):
                up=nrm(s.hu*math.cos(R(h['eara']))+sd*s.hr*math.sin(R(h['eara']))-s.hf*.10)
                base=b.march(s.H(-.10,sd*h['sw']*.30,.1),nrm(s.hu*1.0+sd*s.hr*h.get('eary',.62)-s.hf*.12)); el=hs*h['earl']; ew=hs*h['earw']
                face=nrm(s.hf*.80+sd*s.hr*.52); la=nrm(np.cross(up,face)); 
                pr=lambda t: ((1-t)**(.35+.75*h['earp']))*(1+.55*t*(1-h['earp']*.6))*(1 if 'earroot' not in h else h['earroot']+(1-h['earroot'])*min(1,t/.28))
                ts=np.array([0,.2,.45,.7,.88,1.]) if 'earroot' not in h else np.array([0,.14,.28,.45,.7,.88,1.]); bend=x.get('earbend',-.06)
                pts=[base-up*el*.12+up*el*1.12*t+ (-s.hf)*el*(-bend)*t*t for t in ts]
                b.tube('ear',pts,[ew*max(.05,pr(t)) for t in ts],[hs*(.115-.075*t) for t in ts],lat=la,k=h.get('eark',.028),cup=-1.15/ew*.42*h.get('earcup',1.),keepn=True,ear=True,sd=sd,n=20,face=face)
                s.ears.append((base,up,face,la,el,ew))
        # holes last. Both eyes share ONE gaze and ONE upright, so the pair always lines up
        cam=np.array([math.cos(R(-52)),math.sin(R(-52)),.10]); gz=nrm(s.hf*.62+nrm(cam)*.38+s.hu*.02) if abs(s.yaw)>8 else nrm(s.hf+s.hu*.03)
        for c,d,sd in eyes:
            til=R(h['etilt'])*sd; right=nrm(np.cross(s.hu,d)); upv=nrm(np.cross(d,right)); upv=nrm(upv*math.cos(til)-right*math.sin(til))
            inn=nrm(np.cross(upv,d)); inn=inn if (inn@s.hr)*sd<0 else -inn
            b.ell(c+d*er*.95-upv*er*((1-h['eo'])*.30+h.get('lid',0.)),(er*1.0,er*1.02,er*h['eo']*.92),d,upv,k=.010,op=-1)
            b.ell(c+d*er*.62+inn*er*.92-upv*er*.26,(er*.50,er*.22,er*.07),nrm(d+inn*.5),upv,k=.008,op=-1)
            a=math.degrees(math.acos(np.clip(gz@d,-1,1))); lim=h.get('gazelim',17.); g=gz if a<lim else nrm(d*(1-lim/a)+gz*(lim/a))
            s.eyes.append(dict(c=c,d=g,up=nrm(s.hu-(s.hu@g)*g),r=er*1.03,sd=sd,o=d,oc=c+d*er*.95-upv*er*((1-h['eo'])*.30+h.get('lid',0.)),ov=upv,ob=np.cross(d,upv),eo=h['eo'],inn=c+d*er*.62+inn*er*.92-upv*er*.26,iv=inn))
        for sd in (1,-1):
            p=s.nosep+sd*s.hr*nz*.46-s.hu*nz*.05
            b.ell(p+s.hf*nz*.10,(nz*.46,nz*h.get('nostril',.20),nz*h.get('nostril',.20)*.86),nrm(s.hf*.6+sd*s.hr*.7),s.hu,k=.006,op=-1)
        if h['nose']>.02 and h['ml']<1.2:
            for i in range(9):
                o=s.H(.4,0,-.12)*(1-0); t=i/8; z=(s.nosep-s.hc)@s.hu/hs-h['nose']*(.75)-t*.17
                p=b.march(s.H(.4,0,z),s.hf); b.ell(p,(hs*.030,hs*.016,hs*.030),s.hf,s.hu,k=.010,op=-1)
        # mouth: a groove found on the real surface
        xs=np.linspace(tipx+h['mwt']*.4, h.get('mouthc',.56+.1*ml), 26); s.mouth=[]
        for sd in (1,-1):
            pr=[]
            for i,xx in enumerate(xs):
                t=i/(len(xs)-1); zz=zt-h['mht']*.52+ (.10*math.sin(t*math.pi)*0-.02) + t*(.02+h['mdrop']*.35)*h.get('mrise',1.)+ .16*t**4*x.get('smile',1.)
                o=s.H(xx,0,zz)
                if b.f(o,False)>0: continue
                p=b.march(o,sd*s.hr); pr.append(p)
            front=b.march(s.H(.4,0,zt-h['mht']*.5),s.hf)
            pr=[front]+pr
            for p in pr: b.ell(p,(hs*h.get('lipr',.055),hs*h.get('lipr',.055),hs*h.get('lipr',.055)*.62),s.hf,s.hu,k=.006,op=-1)
            for a,bb in zip(pr[:-1],pr[1:]):
                for q in ((.33,.66) if 'lipr' not in h else (.2,.4,.6,.8)): b.ell(a*(1-q)+bb*q,(hs*h.get('lipr',.055),hs*h.get('lipr',.055),hs*h.get('lipr',.055)*.62),s.hf,s.hu,k=.006,op=-1)
            s.mouth.append(np.array(pr))
        s.tipx=tipx; s.zt=zt
    def finish(s): 
        ex=s.g.get('extra',{}).get('build')
        for fn in (ex or []): fn(s)
    # ------------------------------------------------ meshes: body coarse, head fine, same field
    def meshes(s,vb=.0085,vh=.0042):
        b=s.b; hc,hs=s.hc,s.hs; h=s.g['head']
        allp=np.concatenate([np.r_[t['Q']-np.maximum(t['w'],t['h'])[:,None],t['Q']+np.maximum(t['w'],t['h'])[:,None]] for t in b.tubes]+[np.array([e['c']-e['r'].max(),e['c']+e['r'].max()]) for e in b.ells])
        lo,hi=allp.min(0)-.05,allp.max(0)+.05
        V,F=b.mesh(lo,hi,vb)
        # head box: everything on the head tubes
        hp=np.concatenate([np.r_[t['Q']-t['w'].max(),t['Q']+t['w'].max()] for t in b.tubes if t['meta'].get('head') or t['meta'].get('ear')]+[np.array([hc-hs*1.25,hc+hs*1.25])])
        hl,hh=hp.min(0)-.02,hp.max(0)+.02
        V2,F2=b.mesh(hl,hh,vh)
        ins=lambda P,m: np.all((P>hl+m)&(P<hh-m),axis=1)
        keep=~ins(V[F].reshape(-1,3),.012).reshape(-1,3).all(1); F=F[keep]
        used=np.unique(F); mp=-np.ones(len(V),int); mp[used]=np.arange(len(used)); V=V[used]; F=mp[F]
        V=smooth(V,F,14)
        # drop open skirt of the fine box
        return np.concatenate([V,V2]),np.concatenate([F,F2+len(V)])

def smooth(V,F,it,lam=.5):
    import scipy.sparse as sp
    n=len(V); i=np.r_[F[:,0],F[:,1],F[:,2]]; j=np.r_[F[:,1],F[:,2],F[:,0]]
    A=sp.coo_matrix((np.ones(len(i)),(i,j)),(n,n)).tocsr(); A=((A+A.T)>0).astype(float); d=np.asarray(A.sum(1)).ravel()
    bd=np.zeros(n,bool); e=np.sort(np.stack([i,j],1),1); u,c=np.unique(e,axis=0,return_counts=True); bd[u[c==1].ravel()]=True
    M=sp.diags(1/np.maximum(d,1))@A
    for k in range(it):
        for l in (lam,-lam*1.04):
            W=V+l*(M@V-V); W[bd]=V[bd]; V=W
    return V
