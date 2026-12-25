import sys; from render import *; from animals import blend; import signs as S; from functools import partial
from t3 import V3,N
from coat import ss,lin,vn
def owl_f(c,V,o,n1,n2):                       # feathers: head, mantle, chest, thinning into the deer's coat
    return ss(c.s_sh*1.55,c.s_sh*.75,o['s']+.05*n1)*(1-ss(.10,.5,o['legt'])*o['leg'])*(1-o['ear'])*ss(1.25,1.6,o['de'])
def facedisc(c,V,o,col,n1,n2):
    d=o['de']; hw=o['headw']*(1-o['ear']); bel=lin(c.g['pal']['belly']); mk=lin(c.g['pal']['mark'])
    k=hw*ss(2.35,2.0,d)*.85; col=col*(1-k[:,None])+bel*(1-.18*np.cos(d*14))[:,None]*k[:,None]
    k=hw*np.exp(-((d-2.45)/.18)**2)*.8; return col*(1-k[:,None])+mk*k[:,None]
def bone(c0,c1): return lambda v,t: lin(c0)*(1-t[:,None])+lin(c1)*t[:,None]
M={}
for k,v in V3.items(): M[k]=(N,v)
V3['B']['over']['extra'].update(build=[S.tongue],hardcol=dict(tongue=bone('3a1a22','a03a4a')))
V3['C']['over']['coat'].update(scale=.40); V3['C']['over']['head'].update(ml=.80,sh=.72,brow=.1,er=.25,eaz=50)
V3['C']['over']['extra'].update(scaleface=.85,scaletint='7f9a55',scaletintk=.75,build=[S.tongue],hardcol=dict(tongue=bone('3a1a22','a03a4a')))
V3['C']['over']['extra']['tailang']=[-20,-52,-58,-35,5,45,75,70]; V3['C']['over']['frame'].update(tl=1.35,sway=.05)
V3['A']['over']['extra'].update(scaletint='8a8f4c',scaletintk=.42,melt=.24); V3['A']['over'].setdefault('pal',{}).update(mark='1f2a1c')
import photo; _p=photo.palette('cat'); _i=photo.iris('cat')
V3['A']['over']['pal'].update(base='b48f68',belly='efdfc6',mark='2c2016',iris=_i); V3['A']['over']['extra'].update(photo='cat',nosecol='9c4a36',eyering=0,scaletint='8d8650',scaletintk=.35)
V3['B']['over'].setdefault('pal',{}).update(eye='c98f1f'); V3['B']['over']['extra'].update(photo='cat',phototint='8f9c58',photok=.85,nosecol='6e3a30',eyering=0)
V3['C']['over'].setdefault('pal',{}).update(iris=_i); V3['C']['over']['head'].update(eaz=40,er=.22,pw=.36,ph=.80,eo=.80)
_z=photo.zebra_palette()
for _k in 'ABC': V3[_k]['over']['extra'].update(zphoto=1,scaletint=1)
V3['A']['over']['extra'].update(scaletintk=.85,tips=.25,boots=.3); V3['A']['over']['coat'].update(scale=.36); V3['A']['over'].setdefault('pat',{}).update(stripe=1.,diamond=0.,edge=.80); V3['A']['over']['pal'].update(mark='2a1d15')
V3['B']['over']['extra'].update(scaletintk=.80,phototint='6f9a4c'); V3['B']['over'].setdefault('pat',{}).update(stripe=.75,diamond=.25,edge=.85); V3['B']['over']['pal'].update(mark='1f2a18')
V3['C']['over']['extra'].update(scaletintk=.80,photo='zebra',photok=.92,eyering=0,nosecol='2a2220'); V3['C']['over'].setdefault('pat',{}).update(stripe=1.,diamond=0.,edge=.92); V3['C']['over']['pal'].update(base='e9e0d0',belly='f2ebde',mark=_z['dark'])
M['D']=(['owl','croc','deer'],dict(lead='deer',face='owl',eyes='owl',ears='owl',tail='croc',seed=4,yaw=-40,pitch=-8,over=dict(
   frame=dict(tl=1.15,sway=.10,ungul=.80,nl=.40,nt=.125,na=52),coat=dict(scale=.42,crest=0,ruff=.35,feather=0,fur=.022),pat=dict(stripe=0,spot=1.,diamond=0,edge=.85,dorsal=.55),
   pal=dict(base='8f6a43',belly='efe2c6',mark='38301f',eye='f2a81d'),
   extra=dict(scalesize=.032,feathersize=.060,tailang=[-15,-35,-35,-15,10,35,55],nosemark=0,headbars=0,tips=.35,claw='4a3a2a',clawtip='2a2018',feathermask=owl_f,paint=[facedisc],
     hardcol=dict(antler=bone('5d4730','eadcb8'),beak=bone('6b5230','2a2018')),build=[S.antlers,S.beak,partial(S.scutes,s0=.27,s1=.97,size=.085)]))))
def furend(c,V,o,L,n1):  return L*np.clip(ss(c.s_sh*2.1,c.s_sh*.80,o['s']+.09*n1)**1.4*(1-ss(.0,.62,o['legt']+.10*n1)*o['leg'])+.10*o['headw'],0,1)*(1-.9*o.get('gill',0))
M['E']=(['shark','rabbit','wolf'],dict(lead='wolf',face='wolf',eyes='wolf',ears='rabbit',tail='shark',seed=6,yaw=-38,pitch=-6,over=dict(
   frame=dict(tl=.85,ta=5,tc=20,sway=.05,rh=.235,rw=.165,lh=.72,tt=.03),head=dict(eaz=27,er=.20,pw=.42,ph=.42,iris=.92,earl=1.75,earw=.42,earp=.62,eara=20),coat=dict(scale=0.,fur=.05,ruff=.75,crest=0.,tuft=0.),pat=dict(stripe=0,spot=0,diamond=0,dorsal=.9),
   pal=dict(base='6d8294',belly='f1f3f0',mark='2f3f50',accent='f1f3f0',eye='f2b53a'),
   extra=dict(paint=[S.gills],grow=[furend],tips=.6,sock=.5,claw='20262c',earbend=-.22,build=[partial(S.dorsal,size=.95),partial(S.fluke,size=1.35)]))))
import faces as _F
_fx=dict(frame=dict(bl=.72,lg=.60,lh=.62,ch=.180,cw=.126,wh=.142,ww=.112,rh=.160,rw=.116,arch=.012,nl=.25,nt=.106,na=41,tl=1.14,sway=.03,paw=.84,hs=.166,tb=.066,tm=.108,tt=.014,legt=1.06),
   head=dict(sl=1.02,sw=.90,sh=.80,ml=.98,mwb=.44,mwt=.185,mhb=.38,mht=.175,mdrop=.13,cheek=.95,brow=.08,er=.200,eaz=26,eel=9,eo=.76,etilt=15,pw=.70,ph=.50,sink=.90,lid=.16,browridge=.0,browtilt=.36,browlen=1.55,browk=.10,ruffs=0.,seated=1,
     nose=.125,nostril=.25,whisk=.8,earl=.80,earw=.49,earp=.34,eara=27,eark=.06,earroot=.86,eary=.74,earcup=1.0,lipr=.036,mouthc=.66,mrise=.7),
   coat=dict(scale=0.,crest=0.,ruff=.60,tuft=.6,fur=.032,feather=0.),pat=dict(stripe=0.,diamond=0.,spot=0.,edge=.45,freq=9.5,dorsal=.30),
   pal=dict(base='b9651f',belly='efe6d8',mark='2a1a14',eye='e0a11c',iris=_F.owl_iris()),
   extra=dict(muscle=1.,spine=.35,rump0=.40,snakehue=.07,snakesat=1.30,snakegain=(.92,1.28,.70),scaletintk=.94,leg0=.40,scalesize=.054,feathersize=.080,brush=.15,tailtip='f3ead9',tailang=[-30,-34,-28,-14,4,22,34],boots=0.,tips=0.,nosecol='14100f',eyering=0,claw='b9a888',smile=.2,ruffhold=-.05,rim=1.13,
     face=dict(fso=1,photo=1.),owl=dict(bars=.82,hind=0.,crown=.85,cheek=.45,disc=2.30,rimw=.22,rima=.10,mantle=.60,legs=1.,disck=.62,wedge=.34,warm=.50,gain=1.55,rimk=.95)))
def _v(**k):
    import copy; d=copy.deepcopy(_fx)
    for s_,q in k.items():
        for a_,b_ in q.items():
            if isinstance(b_,dict): d.setdefault(s_,{}).setdefault(a_,{}).update(b_)
            else: d.setdefault(s_,{})[a_]=b_
    return d
FSO=['fox','snake','owl']; _p=dict(lead='fox',face='fox',eyes='owl',ears='fox',tail='fox')
M['1']=(FSO,dict(_p,seed=21,over=_v()))                                                                    # fox first: owl eyes, a soft disc
M['2']=(FSO,dict(_p,seed=22,over=_v(head=dict(ml=.76,er=.214,eaz=23,sw=1.0,sh=.86,cheek=1.05,etilt=12,mwt=.18,browridge=.0),extra=dict(owl=dict(disc=2.45,rimw=.26,disck=.95,wedge=.80,crown=1.,warm=.46,gain=1.50,mantle=.66,cheek=.5),spine=.60))))   # more owl: big disc, short nose
M['3']=(FSO,dict(_p,seed=23,over=_v(head=dict(er=.200,eo=.66,etilt=20,pw=.20,ph=.88,sh=.76,browridge=.0),extra=dict(snakehue=.13,face=dict(scale=1.,green=.75),owl=dict(disc=2.0,disck=.35,wedge=.0,rimk=.55,mantle=.45),spine=.9,rump0=.36))))   # more snake: slit eyes, scaled bridge and spine
def rattle(c):
    """the rattlesnake's own signature: dry, hollow rings that shrink toward the tip"""
    q=c.sp['Q']; e=q[-1]; T=S.nrm(q[-1]-q[-5]); lat=S.nrm(np.cross(T,(0,0,1.)) if abs(T[2])<.95 else np.array([0,1.,0])); w=c.g['frame']['tt']; p=e-T*w*.35
    for i in range(7):
        r=w*(1.22-.115*i); ln=r*.98; a=p+T*ln*.5; c.hard.tube('rattle',[a-T*ln*.62,a-T*ln*.30,a,a+T*ln*.34,a+T*ln*.60],[r*.60,r*1.0,r*.92,r*.99,r*.50],[r*.50,r*.80,r*.74,r*.79,r*.42],lat=lat,k=.001,n=14); p=p+T*ln*.92
M['6']=(FSO,dict(_p,seed=21,over=_v(frame=dict(tl=1.66,tb=.090,tm=.074,tt=.030),
   extra=dict(snaketail=1,scalesize=.046,brush=0.,tailang=[-34,-46,-26,14,32,16,34,86],tailcurl=.17,build=[rattle],hardcol=dict(rattle=('6b4a2a','d8b27a')),foldhigh=1,wingsize=1.95))))
def _antlers(c): S.antlers(c,y=.17,out=.0,fwd=.20,size=.62)          # in front of the ears, never through them
M['5']=(['fox','snake','owl','deer','shark'],dict(_p,seed=22,over=_v(frame=dict(ungul=.72,lg=.62,lh=.66),head=dict(ml=.72,er=.232,eaz=23,sw=1.0,sh=.86,cheek=1.05,etilt=12,mwt=.18,browridge=.0),
   extra=dict(five=1,brush=.0,tailtip='5f7688',owl=dict(disc=2.45,rimw=.26,disck=.95,wedge=.92,crown=1.,warm=.22,gain=1.45,mantle=.60,cheek=.5),spine=.45,tailang=[-10,-14,-8,4,14,20,24],
     hardcol=dict(antler=('5d4730','eadcb8')),build=[_antlers,partial(S.dorsal,size=.62),partial(S.fluke,size=.95)]))))
# ---- Dec 24: pretty, and a spirit animal. One body, one real pair of wings from a photo, one more part. Colours are taken from the wings
def _L(c,a): return np.array([lin(c)])*0+lin(a)
def _mx(col,h,k): return col*(1-k[:,None])+lin(h)*k[:,None]
def _cells(V,f,seed):
    """round spots with even gaps: distance to the nearest of a scattered set of points"""
    from scipy.spatial import cKDTree; r=np.random.default_rng(seed); g_=np.stack(np.meshgrid(*[np.arange(-1.6,1.6,1/f)]*3,indexing='ij'),-1).reshape(-1,3); g_=g_+r.uniform(-.30,.30,g_.shape)/f; d,i=cKDTree(g_).query(V,k=2,workers=4); return d[:,0]*f,i[:,0],(d[:,1]-d[:,0])*f
def _stag(c,V,o,col,n1,n2):
    leg,ear,hd,up,s=o['leg'],o['ear'],o['headw'],o['up'],o['s']; Lx,Ly,Lz=o['L']; bd=(1-leg)*(1-ear)*(1-hd)
    col=_mx(col,'6fae93',ss(-.10,.95,up+.18*n1)*bd*.75); col=_mx(col,'4c3560',ss(.35,.95,o['legt'])*leg*.92); d,_,_=_cells(V,15.,3); sp=ss(.40,.26,d)*ss(.0,.35,up)*bd*ss(c.s_sh*.7,c.s_sh*1.0,s); col=_mx(col,'fdfbe6',sp*.95)
    col=_mx(col,'6b4a7e',hd*(1-ear)*np.exp(-(Ly/.24)**2)*ss(-.1,.25,Lx)*ss(-.25,.1,Lz)*.65); col=_mx(col,'fbf7ea',hd*(1-ear)*ss(2.0,1.35,o['de'])*.75); return _mx(col,'4c3560',ear*ss(.60,.95,o['eart'])*.9)
def _ember(c,V,o,col,n1,n2):
    s,leg,ear,hd=o['s'],o['leg'],o['ear'],o['headw']; tl=ss(c.s_hip+(1-c.s_hip)*.16,c.s_hip+(1-c.s_hip)*.24,s)*(1-leg)*(1-ear); u=(s-c.s_hip)/(1-c.s_hip); rg=ss(-.15,.25,np.sin(2*np.pi*(u*5.2+.02*n1)))*tl
    col=_mx(col,'f2c987',tl*.85); col=_mx(col,'5a1712',rg*.95); col=_mx(col,'3a1220',ss(.25,.85,o['legt'])*leg*.95)
    Lx,Ly,Lz=o['L']; de=o['de']; h=hd*(1-ear); a=np.abs(Ly); col=_mx(col,'fbe9c8',h*ss(.55,.80,a)*ss(.30,-.05,Lz)*ss(-.75,-.35,Lz)*.9); col=_mx(col,'fbe9c8',h*np.exp(-((a-.40)/.17)**2-((Lz-.52)/.13)**2)*ss(.0,.3,Lx)*.95)
    return _mx(col,'5a1712',h*np.exp(-((a-.62+.10*Lz)/.11)**2)*ss(-.05,-.22,Lz)*ss(-.80,-.55,Lz)*ss(-.1,.25,Lx)*.85)          # red panda's face: pale brows and cheeks, a dark line down from each eye
def _night(c,V,o,col,n1,n2):
    leg,ear,hd,up=o['leg'],o['ear'],o['headw'],o['up']; d,i,e=_cells(V+.012*np.c_[n1,n2,n1],8.2,5); r=np.random.default_rng(8).random(200000)[i%200000]; ang=vn(V,42.,9); ring=ss(.13,.20,d)*ss(.40,.32,d+.05*ang)*ss(-.55,-.30,ang+.2); core=ss(.13,.07,d)*(r>.45); k=np.clip(ring+core,0,1)*(1-ear)*(1-hd)*(1-.55*leg)*ss(-.75,-.25,up)
    d2,_,_=_cells(V,24.,6); k2=ss(.36,.24,d2)*np.maximum(leg*.9,hd*ss(1.7,2.2,o['de'])*ss(.55,.95,o['dn']))*(1-ear)
    col=_mx(col,'3d95ff',np.clip(k*1.25,0,1)); col=_mx(col,'4fa2ff',k2*.9); Lx,Ly,Lz=o['L']; h=hd*(1-ear)
    col=_mx(col,'a9c8ff',h*ss(.95,.55,o['dn'])*ss(.02,-.12,Lz)*.8); return _mx(col,'9fe8ff',h*ss(1.9,1.35,o['de'])*.55)
def _antlers2(c): S.antlers(c,y=.17,out=.0,fwd=.16,size=.80)
_pr=dict(muscle=1.,eyering=0,smile=.35,bigfur=0)
M['7']=(['deer'],dict(lead='deer',seed=31,over=dict(frame=dict(tl=.66,tb=.060,tm=.115,tt=.040,ta=20,lg=.70,lh=.73,nl=.42,nt=.110),head=dict(seated=1,sink=.88,lid=.10,lipr=.030,mrise=.7,nostril=.25,eark=.06,earroot=.86,eary=.74,mouthc=.80,er=.270,eaz=38,ml=.74,mwt=.225,sw=.86,cheek=.55,earl=1.05,earw=.40,eara=58,etilt=12,eo=.88,pw=.74,ph=.86,mdrop=.18,nose=.14,browridge=.0,brow=.08),
   coat=dict(fur=.030,ruff=.85,tuft=1.,scale=0.),pat=dict(spot=0.,stripe=0.,dorsal=0.),pal=dict(base='a9cdb6',belly='fbf8ea',mark='fdfbe6',accent='fbf8ea',eye='5b2f7a'),
   extra=dict(_pr,hardvox=.0125,photowing=dict(name='luna',size=.92,sweep=.05,flare=30),brush=.16,tailtip='fdfbe6',tailang=[-22,-18,0,24,48,62,74],nosecol='5a3f66',earin='d99bb0',claw='4c3560',tips=0.,boots=0.,paint=[_stag],build=[_antlers2],hardcol=dict(antler=('5a3a66','f4ecc6'))))))
M['8']=(['fox'],dict(lead='fox',seed=32,over=dict(frame=dict(tl=1.02,tb=.062,tm=.098,tt=.045),head=dict(seated=1,sink=.88,lid=.10,lipr=.030,mrise=.7,nostril=.25,eark=.06,earroot=.86,eary=.74,mouthc=.70,er=.250,eaz=27,ml=.74,sw=.96,sh=.84,cheek=.95,etilt=14,eo=.86,pw=.62,ph=.82,earl=1.02,earw=.50,earp=.38,eara=27,mwt=.20,mhb=.38,mht=.18,browridge=.0,brow=.08),
   coat=dict(fur=.040,ruff=.9),pat=dict(dorsal=0.),pal=dict(base='c8431f',belly='f8e3bd',mark='3a1220',accent='f8e3bd',eye='ffb52e'),
   extra=dict(_pr,photowing=dict(name='atlas',size=.86),brush=.17,tailang=[-30,-30,-14,10,34,52,64],nosecol='1c1012',earin='f0b48a',tips=.9,boots=0.,tipcol='3a1220',paint=[_ember]))))
M['9']=(['cat'],dict(lead='cat',seed=33,over=dict(frame=dict(bl=.78,lg=.52,lh=.55,ch=.195,cw=.145,nt=.130,tl=1.05,tb=.052,tm=.050,tt=.044,legt=1.12,paw=1.18),head=dict(seated=1,sink=.88,lid=.10,lipr=.030,mrise=.7,nostril=.25,eark=.06,earroot=.86,eary=.74,mouthc=.60,er=.250,eaz=25,ml=.44,sw=.98,sh=.88,cheek=.85,mwt=.38,etilt=14,eo=.84,pw=.52,ph=.88,earl=.60,earw=.44,earp=.28,eara=36,browridge=.0,brow=.12),
   coat=dict(fur=.022,ruff=.2,tuft=.2),pat=dict(dorsal=0.,stripe=0.,spot=0.),pal=dict(base='1a2550',belly='4a63a6',mark='0c1122',accent='8fb8ff',eye='7dfcff'),
   extra=dict(_pr,photowing=dict(name='morpho',size=.90),tailang=[-34,-46,-30,8,40,62,80],nosecol='141826',earin='5a78c8',claw='c9d8ff',tips=.7,boots=0.,tipcol='2f7dff',paint=[_night]))))
def _spikes(c,which):
    """locks that stand off the outline: cheeks, chest, elbows, hocks, and the underside of a bushy tail"""
    f=c.g['frame']; hs=c.hs; b=c.b; Q=c.sp['Q']; n=len(Q)-1
    def lock(p,d,L,w,lat,**m): d=nrm_(d); b.tube('lock',[p-d*L*.35,p+d*L*.25,p+d*L*.68+np.array([0,0,-L*.05]),p+d*L+np.array([0,0,-L*.02])],[w,w*.80,w*.42,w*.05],[w*.55,w*.45,w*.25,w*.05],lat=lat,k=.018,n=9,**m)
    if 'cheek' in which:
        for sd in (1,-1):
            for (x,y,z,L,a) in ((.02,.80,-.30,.50,-.10),(-.10,.78,-.52,.56,-.45),(-.02,.60,-.72,.46,-.85)):
                p=b.march(c.H(0,0,z*.6),nrm_(sd*c.hr*y+c.hu*z*.6+c.hf*x)); lock(p,sd*c.hr*.75-c.hf*.62+c.hu*a,hs*L,hs*.17,c.hu,head=True)
    if 'chest' in which:
        for i,(y,z,L) in enumerate(((.42,.10,.10),(-.42,.10,.10),(0,-.12,.115),(.40,-.40,.10),(-.40,-.40,.10),(0,-.58,.105))):
            o=c.P1+np.array([.0,y*f['cw']*.8,f['ch']*(z+.15)]); p=b.march(o,nrm_(np.array([1.,y*.5,-.05]))); lock(p-np.array([.012,0,0]),np.array([.20,y*.30,-.95]),L,.058,(0,1,0),neck=True)
    if 'back' in which:
        for sd in (1,-1):
            for x,z,L in ((c.P1[0]-.10,-.62,.07),(c.P0[0]-.05,-.35,.075)):
                o=np.array([x,sd*f['cw']*.35,c.P1[2]+f['ch']*z]); p=b.march(o,nrm_(np.array([-.35,sd*1.,-.1]))); lock(p,np.array([-1,sd*.18,-.30]),L,.034,(0,0,1),neck=True)
    if 'tail' in which:
        for k,u in enumerate(np.linspace(c.s_hip+(1-c.s_hip)*.30,c.s_hip+(1-c.s_hip)*.88,8)):
            i=int(u*n); T,N_,B=c.sp['T'][i],c.sp['N'][i],c.sp['B'][i]; w=c.sp['h'][i]
            for a in (180,110,-110,60,-60): r_=N_*np.cos(np.radians(a))+B*np.sin(np.radians(a)); lock(Q[i]+r_*w*.80,T*1.0+r_*.50,.105*(.7+.3*np.sin(k*2.1+a)),.034,np.cross(T,r_),neck=True)
def nrm_(v): v=np.asarray(v,float); return v/np.linalg.norm(v)
def _tl(c,s): return (s-c.s_hip)/(1-c.s_hip)
def _snk(c,V,o,n1,n2):
    """the snake: the whole tail from just behind the hips, and a tongue of scales that runs up the spine to the shoulders"""
    u=_tl(c,o['s']); b=(1-o['leg'])*(1-o['ear']); sp=ss(.80,.93,o['up']-.05*np.sin(o['s']*c.spL*70))*ss(c.s_sh*1.05,c.s_sh*1.45,o['s']); return np.maximum(ss(.03,.11,u+.03*n2),sp)*b
def _owl(c,V,o,n1,n2):
    """the owl: a cape from the nape over the shoulders that ends in points on the chest and the upper arm, and the disc round the eyes"""
    s=o['s']; b=(1-o['ear'])*(1-ss(.10,.34,o['legt'])*o['leg'])*(1-ss(.35,.65,o['headw'])); return ss(c.s_sh*1.55,c.s_sh*1.25,s+.012*n1)*b*(1-.0*o['up'])*ss(-.80,-.45,o['up']+.12*n1)*(1-_snk(c,V,o,n1,n2))
def _fso2(c,V,o,col,n1,n2):
    leg,ear,hd,up,s,de=o['leg'],o['ear'],o['headw'],o['up'],o['s'],o['de']; Lx,Ly,Lz=o['L']; a=np.abs(Ly); h=hd*(1-ear)
    ow=_owl(c,V,o,n1,n2); col=_mx(col,'9a6a3e',ow*.95); col=_mx(col,'e9c48a',ow*ss(.10,.75,np.sin(s*c.spL*62+2.2*a))*.55); col=_mx(col,'f6e6c4',ow*ss(.10,-.55,up)*.9)
    sn=_snk(c,V,o,n1,n2); u=_tl(c,s); col=_mx(col,'3f7a52',sn); da=np.arccos(np.clip(up,-1,1))/np.pi; ph=s*c.spL/(.135*(1-.35*np.clip(u,0,1))); dm=np.abs((ph%1)-.5)*2; k=.46-da*1.25; dia=ss(-.03,.03,k-dm*.42+.02)*(sn>.3); rim=ss(-.03,.03,k-dm*.42+.13)*(sn>.3)
    col=_mx(col,'f0c65a',rim*sn*.95); col=_mx(col,'16382f',dia*sn); col=_mx(col,'f3e3a6',sn*ss(-.42,-.62,up)*(1-leg)*ss(0,.06,u)*.95)
    col=_mx(col,'35150f',ss(.40,.86,o['legt'])*leg*.95)
    dc=h*ss(2.75,2.55,de)*ss(1.0,1.3,de)*ss(.20,.34,o['dn']); col=_mx(col,'fbeccb',dc*.95); col=_mx(col,'4a1c10',h*np.exp(-((de-2.72)/.13)**2)*ss(-.35,-.05,Lx)*.95); col=_mx(col,'fbeccb',h*ss(-.10,-.32,Lz)*.95); col=_mx(col,'fbeccb',h*ss(.62,.42,o['dn'])*.9)
    return _mx(col,'2a0f0c',ear*ss(.45,.80,o['eart'])*.95)
M['S']=(['fox'],dict(lead='fox',seed=41,over=dict(frame=dict(bl=.70,lg=.58,lh=.60,ch=.195,cw=.138,wh=.128,ww=.104,rh=.172,rw=.128,arch=.022,nl=.26,nt=.118,na=44,legt=1.04,paw=1.02,hs=.172,tl=1.60,tb=.092,tm=.076,tt=.030),
   head=dict(seated=1,sink=.88,lid=.10,lipr=.030,mrise=.7,nostril=.25,eark=.06,earroot=.86,eary=.74,mouthc=.70,er=.270,eaz=25,ml=.70,sw=1.0,sh=.85,cheek=.95,etilt=15,eo=.86,pw=.66,ph=.82,earl=1.10,earw=.52,earp=.42,eara=26,mwt=.20,mhb=.38,mht=.18,brow=.10,browridge=.0),
   coat=dict(fur=.035,ruff=.9,scale=0.),pat=dict(dorsal=0.,stripe=0.,spot=0.,diamond=0.),pal=dict(base='dd5a1e',belly='fbeccb',mark='35150f',accent='fbeccb',eye='ffb21f'),
   extra=dict(_pr,snaketail=1,scalemask=_snk,feathermask=_owl,tailang=[-34,-46,-26,14,32,16,34,86],tailcurl=.17,nosecol='1c1012',earin='f0b48a',tips=0.,boots=0.,claw='2a1a14',foldhigh=1,wingsize=1.95,wingowl=.80,foldsize=.74,foldtaper=1.,foldbulge=.016,paint=[_fso2],build=[rattle,lambda c:_spikes(c,('cheek','chest','back'))],hardcol=dict(rattle=('6b4a2a','f0c65a'))))))
M['8'][1]['over']['frame'].update(tt=.014,tm=.104); M['8'][1]['over']['extra'].update(build=[lambda c:_spikes(c,('cheek','chest','back','tail'))])
import boar as _B; M['boar']=_B.MIX; M['boar'][1]['over']['extra'].update(animal=lambda c,P,o: np.where((o['legt']>.42)&(o['leg']>.5),2,np.where((o['up']>.80)&(o['headw']<.5)&(o['leg']<.3)&(o['s_']<c.s_hip),1,0)))
import otter as _O; M['otter']=_O.MIX
import bat as _T; M['bat']=_T.MIX
import moss as _S; M['moss']=_S.MIX
def _wr(c,P,R=.050,L=.125): t=c.P1+np.array([-.115,0,c.g['frame']['ch']*.80]); return ((P[:,0]-t[0])/L)**2+(P[:,1]/R)**2+((P[:,2]-t[2])/.10)**2<1
def _an8(c,P,o): return np.where(_wr(c,P),3,np.where((_tl(c,o['s_'])>.19)&(o['leg']<.4)&(o['ear']<.4)&(o['headw']<.4),1,0))
def _an7(c,P,o): return np.where(_wr(c,P),3,np.where((_tl(c,o['s_'])>.10)&(o['leg']<.4)&(o['ear']<.4)&(o['headw']<.4),1,np.where((o['legt']>.80)&(o['leg']>.5),2,0)))
def _an9(c,P,o): return np.where(_wr(c,P),3,np.where((_tl(c,o['s_'])>.80)&(o['leg']<.4)&(o['ear']<.4)&(o['headw']<.4),1,0))
M['8'][1]['over']['extra']['animal']=_an8; M['7'][1]['over']['extra']['animal']=_an7; M['9'][1]['over']['extra']['animal']=_an9
M['7'][1]['over']['extra']['build']+=[lambda c:_spikes(c,('cheek','chest'))]; M['9'][1]['over']['extra'].update(build=[lambda c:_spikes(c,('cheek',))])
M['F']=(['ant','horse'],dict(lead='horse',face='ant',eyes='ant',seed=2,yaw=-36,over=dict(coat=dict(fur=.006,ruff=0),frame=dict(hs=.17),extra=dict(build=[S.antennae],claw='1a0f0c',bigpaw=1.,bigfur=0))))
M['Z']=(N,dict(lead='cat',share=.34,loud=.34,seed=3))
def go(k,out,res=640,spp=20,hairn=240000,head=False,**kw):
    names,q=M[k]; q=dict(q); sd=q.pop('seed'); cam={i:q.pop(i) for i in ('yaw','pitch') if i in q}; g=blend(names,**q)
    c,V=build(g,seed=sd,hairn=hairn,**cam); shoot(V,out,res=res,spp=spp,**kw)
    if kw.pop('mask',0) or res>800:
        sc=bpy.context.scene; [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.name.split('.')[0]=='g']
        sc.cycles.samples=6; sc.cycles.max_bounces=0; sc.cycles.use_denoising=False; sc.render.filepath=out.replace('.png','_m.png'); bpy.ops.render.render(write_still=True)
    if head:
        hv=V[np.linalg.norm(V-c.hc,axis=1)<c.hs*1.8]; [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type in('CAMERA','LIGHT') or o.name.startswith('g')]
        shoot(hv,out.replace('x_','h_').replace('final/','final/h_'),res=700,spp=spp)
if __name__=='__main__':
    for k in sys.argv[1]:
        if 'final' in sys.argv[2:]: go(k,f'/home/user/wm/final/{k}.png',res=900,spp=28,hairn=260000,head='h' in sys.argv[2:])
        else: go(k,f'/home/user/wm/x_{k}.png',head='h' in sys.argv[2:])
