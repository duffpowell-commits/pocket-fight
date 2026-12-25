"""Old Moss, the Forest's ruler: a bear's bulk and coat, an elk's rack hung with moss, a toad's warty skin on the front legs,
belly and throat, a wide toad mouth and high gold eyes. Somebody's pet once. Shape by hand; no photo used."""
import numpy as np
from animals import A,VOICE
from coat import ss,lin,vn
from sdf import Body,nrm
A['moss']=dict(
 frame=dict(bl=.78,lg=.56,lh=.52,ch=.325,cw=.245,wh=.318,ww=.258,rh=.290,rw=.236,arch=.050,nl=.17,nt=.215,na=10,tl=.13,tb=.060,tm=.050,tt=.030,ta=-40,tc=0,sway=0.,ungul=0.,legt=1.12,paw=1.24,hs=.228),
 head=dict(sl=1.06,sw=1.08,sh=.86,ml=.60,mwb=.80,mwt=.66,mhb=.52,mht=.35,mdrop=.16,cheek=.72,brow=.45,er=.165,eaz=36,eel=30,eo=.80,etilt=8,pw=.95,ph=.46,earl=.44,earw=.46,earp=.10,eara=50,nose=.205,whisk=0.),
 coat=dict(fur=.060,ruff=.9,crest=.05,crestend=.5,tuft=.4,scale=0.,feather=0.,gloss=.15),
 pat=dict(stripe=0.,freq=10.,diamond=0.,spot=0.,edge=.3,dorsal=.35),
 pal=dict(base='4a3527',belly='a9713f',mark='1f1612',accent='c98f4e',eye='e2a62c'))
VOICE['moss']=[]
def antlers(c):
    """the elk's rack: a long beam swept up and back with five points a side, and moss hanging off it. A surface of its own, so it can break off"""
    c.tusk=Body(); hs=c.hs; R=np.random.default_rng(7); c.moss=[]
    for sd in (1,-1):
        o=c.H(.00,sd*.26,.2); base=c.b.march(o,nrm(c.hu+sd*c.hr*.30)); P=lambda x,y,z: base+hs*(x*c.hf+sd*y*c.hr+z*c.hu); c.b.ell(base,(hs*.19,hs*.19,hs*.13),c.hf,c.hu,k=.04)
        beam=[P(.02,-.04,-.14),P(-.10,.32,.42),P(-.42,.92,.92),P(-.62,1.34,1.62),P(-.36,1.44,2.36),P(.04,1.30,2.86)]; c.tusk.tube('antler',beam,[hs*w for w in (.150,.130,.112,.092,.066,.014)],[hs*w for w in (.150,.130,.112,.092,.066,.014)],k=.02,n=34)
        tines=[((-.02,.18,.24),(.52,.26,.52),(.92,.10,1.00)),((-.14,.40,.52),(.30,.72,.80),(.62,.66,1.34)),((-.44,.96,.98),(.06,1.26,1.26),(.24,1.10,1.86)),((-.62,1.32,1.58),(-1.02,1.62,1.92),(-1.10,1.60,2.44)),((-.50,1.42,2.10),(-.10,1.76,2.40),(.06,1.78,2.90))]
        for a,b_,d in tines: c.tusk.tube('antler',[P(*a),P(*b_),P(*d)],[hs*.092,hs*.068,hs*.012],[hs*.092,hs*.068,hs*.012],k=.03,n=16)
        for i,(a,L) in enumerate([((-.24,.60,.62),.62),((-.44,.98,.98),.95),((-.58,1.24,1.44),.70),((.22,.64,.74),.50),((-.02,1.22,1.24),.72),((-.86,1.52,1.80),.85),((-.30,1.46,2.38),.55),((.40,.25,.46),.36)]):
            p=P(*a)
            for k_ in range(5):                                          # a tuft of strands of different lengths, not one lump
                l=L*hs*(.55+.55*R.random())*1.15; f=.045*np.array([R.normal(),R.normal(),0]); g=f+.030*np.array([R.normal(),R.normal(),0]); w=.0125+.005*R.random()
                c.tusk.tube('moss',[p+f*.35+np.array([0,0,.012]),p+f+np.array([0,0,-l*.45]),p+g+np.array([0,0,-l])],[w*1.25,w,w*.35],[w*1.1,w*.85,w*.35],k=.004,n=12)
def hump(c):                                    # a bear carries its shoulders high
    b=c.b; q=c.P1; f=c.g['frame']; b.ell(q+np.array([-.05,0,f['ch']*.52]),(.26,.17,.17),k=.12)
def toad(c):
    """the throat that swells, glands behind the eyes, and warts over the shoulders, brow and forelegs"""
    hs=c.hs; b=c.b; b.ell(c.H(.30,0,-.74),(hs*.62,hs*.60,hs*.46),nrm(c.hf-.25*c.hu),c.hu,k=.06); R=np.random.default_rng(11); c.warts=[]
    for sd in (1,-1):
        b.ell(c.H(c.tipx-.34,sd*.30,c.zt-.26),(hs*.34,hs*.22,hs*.12),nrm(c.hf+.1*sd*c.hr),c.hu,k=.04)                                    # the corners of a mouth that goes most of the way round
        b.ell(c.H(-.52,sd*.78,.10),(hs*.46,hs*.17,hs*.20),nrm(c.hf+.25*c.hu),c.hu,k=.03)
    def wart(p,r): b.ell(p,(r,r,r),k=.010); c.warts.append((p,r))
    for sd in (1,-1):
        for a,e,r in ((62,24,.055),(74,6,.070),(84,26,.05),(96,4,.06),(50,46,.045),(28,52,.042),(104,24,.045),(68,-12,.05)): wart(b.march(c.hc,c.Hd(a,e,sd)),hs*r*1.25)
    for t in b.tubes:
        if t['meta'].get('leg') and not t['meta'].get('hind'):
            Q=t['Q']; 
            for i in range(17):
                u=.08+.80*R.random(); a=R.uniform(-2.0,2.0); k=int(u*(len(Q)-1)); sd=np.sign(Q[k][1]); d=nrm(np.array([np.cos(a),sd*(.55+.45*R.random()),.05*R.normal()])); wart(b.march(Q[k],d),.0125+.013*R.random())
def sk(c,V,o):                                  # how much a spot is toad: throat, chest, belly and forelegs
    fr=o['leg']*(V[:,0]>.0); L3=((V-c.hc)@c.hu)/c.hs; L1=((V-c.hc)@c.hf)/c.hs; s=o['s'] if 's' in o else o['s_']
    k=np.maximum(fr*ss(.02,.16,o['legt']),(1-o['leg'])*(1-o['headw'])*ss(-.18,-.42,o['up'])*ss(c.s_hip*1.01,c.s_hip*.90,s)); k=np.maximum(k,o['headw']*(1-o['ear'])*ss(-.60,-.76,L3)); return k
def coat(c,V,o,col,n1,n2):
    L=o['L']; hw,leg,ear=o['headw'],o['leg'],o['ear']; e=.08*vn(V,20.,71)+.05*n2; k=ss(.38,.60,sk(c,V,o)+e*.8); o['toad']=k
    umber,amber,pale,tan,mo,ml_=lin('2a1d17'),lin('96603a'),lin('d9a56c'),lin('9a6a3e'),lin('5f7a35'),lin('9db455')
    g=.6*vn(V*np.array([.22,1,1]),55.,61)+.4*vn(V,120.,62); w=ss(.05,.7,g)*(1-k)*.40*(1-ear); col=col*(1-w[:,None])+lin('7a5a3e')*w[:,None]
    m=hw*(1-ear)*(1-k)*ss(.35,.80,L[0])*ss(.30,-.05,L[2])*.85; col=col*(1-m[:,None])+tan*m[:,None]                                               # a bear's lighter muzzle
    d=np.maximum(leg*(1-k)*ss(.45,.85,o['legt'])*.8,0); col=col*(1-d[:,None])+umber*d[:,None]
    v=vn(V,34.,81)+.5*vn(V,70.,82); t=amber*(1+.20*v[:,None]); low=ss(.2,.9,-o['up']*(1-leg)*(1-hw)+hw*ss(-.45,-.95,L[2]))[:,None]; t=t*(1-low)+pale*low; sp=ss(.30,.55,vn(V,17.,83)+.3*vn(V,40.,84))[:,None]*.70*(1-low*.6); t=t*(1-sp)+lin('5a3524')*sp
    from scipy.spatial import cKDTree
    q=np.array([p for p,_ in c.warts]); r=np.array([z for _,z in c.warts]); dd,ix=cKDTree(q).query(V); wt=ss(1.25,.75,dd/r[ix])[:,None]; t=t*(1-wt)+pale*1.05*wt; dk=(wt[:,0]*(1-k)); col=col*(1-k[:,None])+t*k[:,None]; col=col*(1-.8*dk[:,None])+tan*.8*dk[:,None]
    up=(1-leg)*(1-hw)*ss(.10,.62,o['up']+.45*vn(V,9.,91)+.20*vn(V,28.,92)); hm=hw*(1-ear)*ss(.38,.60,L[2]+.16*vn(V,22.,93))*ss(.35,-.1,L[0]); mm=np.clip(np.maximum(up,hm)*(1-k),0,1)*.95; mv=ss(-.4,.6,vn(V,48.,94)+.4*n2)[:,None]
    return col*(1-mm[:,None])+(mo*(1-mv)+ml_*mv)*mm[:,None]
def beast(c,P,o): return np.where(sk(c,P,o)>.5,1,0)
MIX=(['moss'],dict(lead='moss',seed=61,over=dict(extra=dict(calm=.8,baldbeast=1,build=[hump,toad,antlers],offtris=7600,offvox=.0100,paint=[coat],animal=beast,offname='antlers',offcol=dict(antler=('6b4c33','f0dcae'),moss=('4f6a2f','a9c05e')),claw='1b1512',nosecol='241a1a',boots=.0,tips=.3,sock=0.,eyering=0,bighead=1.16,bigpaw=1.05,rim=1.14,nosemark=0,headbars=0,smile=2.2,earin='7a5638'))))
