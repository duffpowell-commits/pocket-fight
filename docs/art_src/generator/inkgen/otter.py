"""A river otter: a long supple back, a thick tail that is half the animal, short legs on wide webbed feet, a flat broad
head with tiny round ears and big whisker pads, wet dark fur over a cream throat. Shape by hand; no photo used."""
import numpy as np
from animals import A,VOICE
from coat import ss,lin,vn
from sdf import nrm
A['otter']=dict(
 frame=dict(bl=1.02,lg=.34,lh=.35,ch=.158,cw=.135,wh=.145,ww=.122,rh=.165,rw=.140,arch=.060,nl=.25,nt=.150,na=30,tl=1.12,tb=.118,tm=.092,tt=.020,ta=-20,tc=26,sway=0.,ungul=0.,legt=1.02,paw=1.28,hs=.160),
 head=dict(sl=1.10,sw=1.10,sh=.72,ml=.48,mwb=.76,mwt=.54,mhb=.44,mht=.31,mdrop=.17,cheek=.62,brow=.20,er=.182,eaz=33,eel=17,eo=.78,etilt=10,pw=.86,ph=.86,earl=.27,earw=.32,earp=.05,eara=66,nose=.200,whisk=1.),
 coat=dict(fur=.034,ruff=.20,crest=.0,crestend=.0,tuft=.0,scale=0.,feather=0.,gloss=.5),
 pat=dict(stripe=0.,freq=10.,diamond=0.,spot=0.,edge=.3,dorsal=.65),
 pal=dict(base='4b3229',belly='ecd6b0',mark='2c1a15',accent='f3e3c4',eye='d08a2c'))
VOICE['otter']=[]
def webs(c):
    """skin between the toes: a flat fan under the front of each foot"""
    r=.062*c.g['frame']['paw']*(c.g['frame']['cw']/.14)**.6
    for t in c.b.tubes:
        if t['meta'].get('leg'):
            q=t['Q'][-1]; hind=t['meta'].get('hind'); c.b.ell(np.array([q[0]+(.075 if hind else .060),q[1],.016]),(r*(1.75 if hind else 1.45),r*(1.45 if hind else 1.25),.014),k=.018)
def pads(c):                                    # the fat whisker pads and a chin under them
    for sd in (1,-1): c.b.ell(c.H(c.tipx-.13,sd*.22,c.zt-.13),(c.hs*.24,c.hs*.22,c.hs*.17),c.hf,c.hu,k=.03)
    c.b.ell(c.H(c.tipx-.30,0,c.zt-.36),(c.hs*.24,c.hs*.24,c.hs*.12),c.hf,c.hu,k=.04)
def throat(c,o,L):
    """how cream a spot is: chin, throat and chest, fading along the belly"""
    s=o['s'] if 's' in o else o['s_']; hw=o['headw']; up=o['up']
    k=(1-hw)*(1-o['leg'])*ss(.05,-.45,up)*ss(c.s_hip*1.0,c.s_sh*1.05,s); return k
def coat(c,V,o,col,n1,n2):
    L=o['L']; dark,cream,tip=lin('21161a'),lin('f0dcb6'),lin('8a5f45'); hw,leg,ear=o['headw'],o['leg'],o['ear']
    edge=.09*vn(V,26.,71)+.05*n2
    k=hw*(1-ear)*ss(.10,-.12,L[2]+.10+.25*ss(.2,-.6,L[0])*0+edge*1.2)*ss(-.95,-.55,L[0]); k=np.maximum(k,throat(c,o,L)*1.0); k=ss(.35,.62,k+edge); o['cream']=k
    g=.6*vn(V*np.array([.18,1,1]),60.,61)+.4*vn(V,120.,62); w=ss(.05,.7,g)*(1-k)*(1-leg*.6)*.45; col=col*(1-w[:,None])+tip*w[:,None]      # wet highlights along the back
    d=np.maximum(leg*ss(.35,.75,o['legt']+.05*n1)*.88,ss(c.s_hip+(1-c.s_hip)*.45,c.s_hip+(1-c.s_hip)*.95,o['s'])*(1-leg)*(1-ear)*(1-hw)*.85); col=col*(1-d[:,None])+dark*d[:,None]
    m=hw*(1-ear)*np.exp(-((L[0]-.42)/.34)**2)*np.exp(-((np.abs(L[1])-.52)/.20)**2)*np.exp(-((L[2]-.16)/.20)**2)*.75*(1-k); col=col*(1-m[:,None])+dark*m[:,None]                              # a dark smudge round the eye
    return col*(1-k[:,None])+cream*k[:,None]
def beast(c,P,o):                               # gold runs where the dark coat meets the cream, and at the dark socks
    return np.where((o['legt']>.52)&(o['leg']>.5),2,np.where((o['up']<-.32)&(o['headw']<.4)&(o['leg']<.3)&(o['s_']<c.s_sh*1.15),1,0))
MIX=(['otter'],dict(lead='otter',seed=41,over=dict(extra=dict(calm=.85,build=[pads,webs],paint=[coat],animal=beast,claw='1c1512',nosecol='2a1b1c',boots=.0,tips=.4,sock=0.,eyering=0,bighead=1.20,bigpaw=1.10,rim=1.10,nosemark=0,headbars=0,smile=1.1,earin='8a5a42'))))
