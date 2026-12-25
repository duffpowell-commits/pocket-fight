"""Fourth pass on the people. Every head has its own skull, features and mood; three treatments of the same person: a natural, b graphic comic, c bold.
python3 people4.py KEY OUT, KEY = person + treatment, like ra or tc. Everyone is made up: no photo, no real person, no logos."""
import sys,os,numpy as np, people as B, people3 as P3
from people import V3,H,lock,nrm,Person,ss,vn,lin
B.HC[:]=(.012,0,1.570); B.SCALE=1.
mixc=lambda c,h_,w: c*(1-w[:,None])+(lin(h_) if isinstance(h_,str) else h_)*w[:,None]
rb=lambda d,w,a=.0005: ss(w+a,w-a*.3,np.abs(d))
def mouth(f,q):
    """q = -1..1 across. Returns the inner edge of the upper lip, the inner edge of the lower, and how thick each lip is there"""
    s=np.sign(q); o=np.clip(1-np.abs(q)**2.3,0,1); c=f['mz']+f['smile']*.0088*(np.abs(q)**1.7-.30)+f.get('smirk',0.)*.0070*np.clip(q,0,1)**1.6+f.get('mt',0.)*.0020*q
    up=c+f['mopen']*.30*o; lo=c-f['mopen']*.70*o; tu=.0068*f['lipu']*np.sqrt(o)*(1-.24*np.exp(-(q/.14)**2)+.10*np.exp(-((np.abs(q)-.32)/.15)**2)); tl=.0092*f['lipl']*o**.75; return up,lo,tu,tl
def fdef(**k):
    f=dict(iris='4a3220',brow='2a1812',lip='8f4b44',wd=1.,tall=1.,back=1.,fore=1.,ln=1.,cheekw=1.,cheekz=0.,cheekf=1.,jaww=1.,jawz=1.,jawr=1.,chinw=1.,chinx=0.,chinl=0.,soft=1.,nl=1.,nw=1.,hump=0.,tipup=0.,tipr=1.,nx=1.,eyey=.0318,eyez=.0040,eyer=.0148,ew=.0150,eh=.0054,tilt=5.,iris_r=.0070,gaze=0.,gazez=0.,squint=0.,lash=1.,crease=1.,hood=0.,browz=.0205,browt=1.,browl=1.,arch=1.,brow_l=0.,brow_r=0.,browin=0.,mz=-.061,mw=.0250,lipu=1.,lipl=1.,smile=.2,mopen=0.,neck=1.,ear=1.,blush=1.,ink=0.,kb=1.,hair='1a1214'); f.update(k); f['mz']*=f['ln']; return f
def skull(P,skin,f):
    F_=f; ln=f['ln']; kb=f['kb']; b=P.add('head','skin',skin,1,11000,.0021,face=f,fine=.0032); P.info['skin']=skin; wd=f['wd']; sm=max(0,f['smile'])
    nk=f['neck']; b.tube('neck',[V3(-.030,0,1.360),V3(-.024,0,1.420),H(-.032,0,-.075),H(-.030,0,-.040)],[.062*nk,.050*nk,.049*nk,.050*nk],[.058*nk,.050*nk,.054*nk,.055*nk],k=.03)
    for y in (1,-1): b.tube('cord',[V3(.020,y*.010,1.392),V3(.004,y*.034,1.440),H(-.034,y*.058*wd,-.045)],[.0075,.0095,.009],[.0075,.0095,.009],k=.020)
    b.ell(H(-.016*f['back'],0,.034*f['tall']),(.093*f['back'],.0715*wd,.079*f['tall']),k=.02); b.ell(H(.024,0,.032*f['tall']),(.060*f['fore'],.058*wd,.058*f['tall']),k=.03)
    b.ell(H(.030,0,-.026*ln),(.050,.053*wd,.066*ln),k=.03); b.ell(H(.050,0,-.066*ln),(.034,.034*f['jaww'],.040),k=.03)
    jz=-.062*ln*f['jawz']; cz=-.108*ln-f['chinl']
    for y in (1,-1):
        b.tube('jawl',[H(-.014,y*.0555*wd,-.026),H(-.004,y*.0510*f['jaww'],jz),H(.030,y*(.0350*f['jaww']+.004*(f['soft']-1)),.60*cz+.42*jz),H(.062+f['chinx'],y*.0125*f['chinw'],cz)],[.013,.0125*f['jawr'],.0115*f['jawr'],.011],[.013,.0120*f['jawr'],.0115*f['jawr'],.011],k=.020*kb,n=20)
        b.ell(H(.046,y*.0480*wd*f['cheekw'],-.018+f['cheekz']),(.024,.0165*f['cheekw'],.0130),fwd=(1,y*-.55,.15),k=.028*kb)
        b.ell(H(.022,y*.0455*wd,-.040*ln),(.036,.0125,.034*ln),k=.030)                       # the side of the face, so the cheekbone runs back to the ear without a step
        ck=f['cheekf']; b.ell(H(.052+.003*sm,y*(.031+.002*sm)*f['cheekw'],-.034+.005*sm+f['cheekz']*.5),(.022*ck,.017*ck,(.016+.003*sm)*ck),k=.026*kb)
        b.tube('brow',[H(.0800*.5+.0800*.5,y*.008,.0215),H(.0800,y*.026,.0245+.5*(f['brow_l'] if y>0 else f['brow_r'])),H(.0640,y*.0475*wd,.0195)],[.0062,.0066,.0060],[.0070,.0076,.0060],k=.014*kb,n=14)
        b.ell(H(.0905,y*f['eyey'],f['eyez']+.0005),(.0170,.0215*f['ew']/.0150,.0135*max(1,f['eh']/.0062)),k=.012*kb,op=-1)
    b.ell(H(.068+f['chinx'],0,cz+.004),(.0165,.0185*f['chinw'],.0125),k=.016*kb)
    nl,nw=f['nl'],f['nw']; nx=f['nx']; tz=-.0300*nl; tip=H(.0905+.0125*nx,0,tz+f['tipup']*.006)
    b.tube('nose',[H(.0775,0,.0200),H(.0870+.0050*f['hump'],0,.0020),H(.0900+.0075*nx*.6+.0055*f['hump'],0,tz*.55),tip],[.0062*nw**.4,.0064*nw**.4,.0074*nw**.8,.0088*f['tipr']],[.0070,.0078,.0092,.0088*f['tipr']],k=.010*kb,n=22)
    for y in (1,-1): b.ell(tip+V3(-.0135,y*.0120*nw,-.0030-f['tipup']*.002),(.0105,.0064*nw**.5,.0072),fwd=(1,y*-.30,0),k=.0055); b.ell(tip+V3(-.0070,y*.0060*nw,-.0095-f['tipup']*.001),(.0060,.0030*nw,.0030),fwd=(1,y*-.25,.1),k=.0020,op=-1)
    q=np.linspace(-1,1,13); up,lo,tu,tl=mouth(f,q); mw=f['mw']; cx=lambda q_: .0880-.0165*np.abs(q_)**1.8*(mw/.025)**1.2; P.info['mw']=mw
    b.ell(H(.066,0,f['mz']),(.026,.0290*max(1,mw/.027),.0180+.4*f['mopen']),k=.014)
    b.tube('lipu',[H(cx(a)+.0012,a*mw,u_+t_*.5) for a,u_,t_ in zip(q,up,tu)],np.maximum(tu*.52,.0013),np.maximum(.0030+tu*.28,.0014)*np.sqrt(np.clip(1.05-q**2,.05,1)),lat=(0,0,1),k=.0032,n=30)
    b.tube('lipl',[H(cx(a)+.0008,a*mw*.96,l_-t_*.5) for a,l_,t_ in zip(q,lo,tl)],np.maximum(tl*.54,.0013),np.maximum(.0032+tl*.30,.0014)*np.sqrt(np.clip(1.05-q**2,.05,1)),lat=(0,0,1),k=.0032,n=30)
    b.ell(H(.0865,0,lo[6]-tl[6]-.0075),(.0070,.0150,.0042),k=.008,op=-1)
    if f['mopen']>.003: b.ell(H(.090,0,(up[6]+lo[6])*.5),(.0100,mw*.70,f['mopen']*.42),k=.0020,op=-1)
    r=f['eyer']; ti=np.radians(f['tilt']); ex=.0768-r; P.info['ex']=ex
    for y in (1,-1):
        c=H(ex,y*f['eyey'],f['eyez']); b.ell(c,(r+.0020,)*3,k=.0050); b.ell(c+V3(r+.0030,0,.0016*f['squint']-.0002),(.0120,f['ew'],f['eh']),up=(0,-y*np.sin(ti),np.cos(ti)),k=.0010,op=-1)
        z=f['ear']; e=H(-.0110,y*(.0695*wd+.0005),-.0060*ln); u=nrm(V3(-.18,y*.10,1)); o=nrm(V3(-.26,y*1.,0)); fw=nrm(np.cross(u,o)); fw=fw if fw[0]>0 else -fw
        pt=lambda a,r1=.0135,r2=.0255: e+fw*np.cos(a)*r1*z+u*np.sin(a)*r2*z+o*(.0050+.0036*max(0,-np.cos(a)))
        b.ell(e+o*.001,(.0135*z,.0048,.0240*z),fwd=tuple(fw),up=tuple(u),k=.007); b.tube('helix',[pt(a) for a in np.linspace(np.radians(-20),np.radians(248),12)],[.0030]*12,[.0030]*12,k=.0032,n=34)
        b.ell(e+u*-.0235*z+fw*.0015+o*.0036,(.0066*z,.0036,.0078*z),fwd=tuple(fw),up=tuple(u),k=.005); b.ell(e+fw*.0030+o*.0080+u*-.0010,(.0062*z,.0046,.0105*z),fwd=tuple(fw),up=tuple(u),k=.004,op=-1)
        P.info['ear%d'%y]=(e+o*-.002,u*z,o,fw)
    eb=P.add('eyes','eye','f0e6d6',1,1000,.0018,quiet=1,face=f)
    for y in (1,-1): eb.ell(H(ex,y*f['eyey'],f['eyez']),(r,)*3,k=.0005)
def eyes(k,q,N,c,E,L,S,G):
    f=k['face']; h=q-B.HC; sg=np.sign(h[:,1]+1e-9); y,z=h[:,1]-sg*f['eyey'],h[:,2]-f['eyez']; fr=h[:,0]>.0768-f['eyer']+.003; R=f['iris_r']; u,v=y-f['gaze'],z-f['gazez']; r=np.hypot(u,v)/R; a=np.arctan2(v,u); ic=lin(f['iris']); m=mixc
    c=m(c,'cbb3a2',ss(.58,.95,np.abs(y)/f['ew'])*.75); k_=(r<1)&fr; st=np.abs(np.mod(a*4.5,1)-.5)*2; c=m(c,ic*1.7+.02,k_*1.); c=m(c,ic*.5,(k_&(r>.62+.20*st))*1.); c=m(c,ic*.42,(k_&(v>R*.12))*.85); c=m(c,'0c090b',(k_&(r<.46))*1.); E[:]=0; L[:]=0; S[:]=0
    E=np.maximum(E,ss(.15,.05,np.abs(r-1))*fr*.95); E=np.maximum(E,(k_&(r<.46))*1.); hl=(np.hypot(u+R*.34,v-R*.34)<R*.27)&fr; c=m(c,'fffaf0',hl*1.); E=np.where(hl,0,E); G=np.where(hl,.9,0); S=np.maximum(S,ss(.2,1.,z/f['eh'])*.85); return c,E,L,S,G
B.eyes=eyes
def face(f,h,N,c,E,L,S,G,skin,P):
    x,y,z=h.T; ay=np.abs(y); left=y>0; fr=(x>.028)&(N[:,0]>-.2); m=mixc; ink=f['ink']; ln=f['ln']; E*=.10; L*=0; bl=skin*np.array([1.30,.72,.70])
    ti=np.radians(f['tilt']); du,dv=ay-f['eyey'],z-f['eyez']-.0016*f['squint']+.0002; u=(du*np.cos(ti)+dv*np.sin(ti))/f['ew']; v=(dv*np.cos(ti)-du*np.sin(ti))/f['eh']; e=np.hypot(u,v); ue=dv*np.cos(ti)-du*np.sin(ti); up=v>-.05; S*=1-.6*ss(3.4,2.,e)*fr
    sm=max(0,f['smile']); cy=.040*f['cheekw']; c=m(c,bl,np.exp(-((ay-cy)/.017)**2-((z+.030-.006*sm)/.013)**2)*fr*.42*f['blush']); c=m(c,bl,np.exp(-(y/.011)**2-((z+.031*f['nl'])/.010)**2)*fr*.32*f['blush']); c=m(c,bl,ss(.054,.060,ay)*(x<.012)*(z>-.045)*(z<.035)*.25)
    c=m(c,skin*np.array([.66,.52,.54]),ss(1.9,1.05,e)*fr*(.22+.30*(v>0))); 
    if f.get('shadow'): c=m(c,f['shadow'],ss(1.0,.4,np.hypot(u*.80,(ue-f['eh']*.9)/(f['eh']*1.15)))*(v>.2)*fr*.75)
    lw=.00125*f['lash']*(1+.8*ink); w=lw*(.55+.75*np.clip(u+.35,0,1.1)); de=(e-1.)*f['eh']*(1+1.3*np.abs(u)**2); E=np.maximum(E,ss(w+.0004,w-.0003,np.abs(de-w*.40))*up*fr*(e>.7)); wn=rb(ue-.0008-.50*(du-f['ew']*.90),.0010*f['lash'])*(du>f['ew']*.80)*(du<f['ew']*(1.06+.20*f['lash']))*fr; E=np.maximum(E,wn)
    E=np.maximum(E,rb(de-.0004,.00038)*(~up)*(u>-.4)*fr*.7); cr=f['eh']*(1.75-.35*f['hood']-.45*u**2); E=np.maximum(E,rb(ue-cr,.00055*(1+ink))*(np.abs(u+.05)<.92)*(ue>0)*fr*.75*f['crease'])
    if sm>.6: E=np.maximum(E,rb(ue+f['eh']*(1.55-.35*u**2),.0005)*(np.abs(u)<.75)*fr*.45); [E.__setitem__(slice(None),np.maximum(E,rb((ue-o_*.0035)-s_*(du-f['ew']*1.25),.00045)*(du>f['ew']*1.28)*(du<f['ew']*1.62)*fr*.6)) for o_,s_ in ((-.6,-.35),(.5,.10))]
    lift=np.where(left,f['brow_l'],f['brow_r']); bz=f['eyez']+f['browz']+lift; t=(ay-.0105)/(.0350*f['browl']*f['eyey']/.0318); tt=np.clip(t,0,1); arch=bz+.0050*f['arch']*np.sin(tt*np.pi*.78)*1.2-.0030*tt**2+f['browin']*(1-tt)**2+lift*.5*np.sin(tt*np.pi*.8); bw=.0032*f['browt']*ss(1.05,.50,t)*ss(-.08,.10,t)+.0002
    k=ss(bw+.0007,bw-.0007,np.abs(z-arch))*(t>-.06)*(t<1.06)*fr; c=m(c,f['brow'],k*.95); E=np.maximum(E,k*(ss(.45,.60,np.abs(np.mod((ay*.8-(z-arch)*1.7)/.0032,1)-.5)*2)*.6 if ink<.5 else .9))
    nw=f['nw']; tz=-.0300*f['nl']+f['tipup']*.006; E=np.maximum(E,ss(.0034,.0021,np.hypot((ay-.0064*nw)/1.45,(z-tz+.0100+.001*f['tipup'])))*(x>.078)*(N[:,2]<.25)); a_=np.hypot((ay-.0105*nw),(z-tz+.0020)*1.05); E=np.maximum(E,rb(a_-.0078*nw**.5,.0006*(1+ink))*(ay>.0140*nw)*(z<tz+.0035)*(z>tz-.0095)*fr*f.get('wing',.55))
    E=np.maximum(E,rb(z-tz+.0118+.35*(ay/.006)**2*.0012,.0005*(1+ink))*(ay<.0042*nw)*fr*(x>.078)*.7)
    mw=f['mw']; q=y/mw; ui,lo,tu,tl=mouth(f,q); ins=(np.abs(q)<1)&fr&(z>-.12*ln); lipk=(((z>=ui)&(z<ui+tu))|((z<=lo)&(z>lo-tl)))&ins; op=(z<ui)&(z>lo)&ins
    c=m(c,f['lip'],lipk*.92); c=m(c,lin(f['lip'])*.70,(lipk&(z>=ui))*.55); G=np.maximum(G,(lipk&(z<lo))*np.exp(-((z-lo+tl*.42)/.0013)**2)*ss(.55,.2,np.abs(q))*.65); S=np.where(lipk|op,0,S)
    if f['mopen']>.002:
        th=.0098*(f['mopen']/.012)**.4; teeth=op&(z>ui-th*np.sqrt(np.clip(1.02-q**2,0,1))); tong=op&(z<lo+f['mopen']*.30)&(np.abs(q)<.62); c=m(c,'3a1216',op*1.); c=m(c,'b4525a',(tong&~teeth)*1.); c=m(c,'fffaf0',teeth*1.); c=m(c,'d9c4ae',(teeth&(np.abs(q)>.66))*.7); E=np.where(op,0,E); E=np.maximum(E,rb(z-ui,.0006)*op); E=np.maximum(E,teeth*0.); E=np.maximum(E,rb(z-(ui-th*np.sqrt(np.clip(1.02-q**2,0,1))),.0004)*op*.7)
        E=np.maximum(E,(op&~teeth&~tong)*.75)
    E=np.where(ins&(np.abs(q)<1.02),np.maximum(E*(1-lipk*.9),np.maximum(rb(z-ui,.0008*(1+.6*ink)*ss(1.1,.4,np.abs(q))+.0003),rb(z-lo,.0006)*(f['mopen']>.002))),E)
    qe=np.array([-1.,1.]); ue_=mouth(f,qe)[0]
    for s_,zc in zip(qe,ue_): d=np.hypot((y-s_*mw*1.03)*1.0,(z-zc-.0004)); E=np.maximum(E,ss(.0020,.0009,d)*fr); str_=ss(.45,.9,sm+(f.get('smirk',0.) if s_>0 else 0)); yy=y*s_; t_=np.clip((-.024-z)/(-.024-zc+.002),0,1.15); E=np.maximum(E,rb(yy-(.0205*nw+(mw*1.20-.0205*nw)*t_**.8+.004*np.sin(t_*np.pi)),.00085*(1+ink)*np.sin(np.clip(t_,.02,1.12)/1.15*np.pi))*(z<-.026)*(z>zc-.004)*fr*.85*str_*f.get('fold',.55))
    lz=mouth(f,np.zeros(1)); lz=float(lz[1][0]-lz[3][0]); E=np.maximum(E,rb(z-lz+.0034+.25*np.abs(y)*0,.0006*(1+ink))*(ay<.0085)*fr*.7)
    if ink>.5:                                                           # comic: two flat tones of skin with a hard edge between them, and a sharp light on the lit side
        ld=nrm(V3(.62,-.62,.52)); lit=N@ld+.10*vn(h,26.,3)*0; sh=ss(.30,.27,lit)*(1-lipk*.4)*(~op); c=np.where((ins&op)[:,None],c,c*(1-sh[:,None])+c*np.array([.50,.30,.46])*sh[:,None]*1.05); hi_=ss(.945,.955,lit)*(1-lipk)*(~op)*ss(1.6,2.2,e); c=mixc(c,np.minimum(skin*1.9+.05,.95),hi_*.75)
        nos=ss(.0,.0010,(ay-.0050*nw))*ss(.0125*nw,.0110*nw,ay+.25*(z-tz))*(z<.002)*(z>tz+.002)*(x>.070); E=np.maximum(E,(y>0)*fr*nos*.0)
    if f.get('stache'): k=ss(.0028,.0016,np.abs(z-(tz-.0175-.10*ay-.0022*np.abs(q)**2)))*(ay<mw*1.12)*(ay>.0012)*fr; c=m(c,f['brow'],k*.9); E=np.maximum(E,k*ss(.35,.6,np.abs(np.mod((ay*1.0+z*.6)/.0028,1)-.5)*2)*.8)
    if f.get('goatee'): k=ss(.0085,.0060,np.hypot(ay*1.0,(z-lz+.0125)*.75))*fr; c=m(c,f['brow'],k*.9); E=np.maximum(E,k*ss(.35,.6,np.abs(np.mod((ay*.4+z*1.)/.0030,1)-.5)*2)*.5)
    if f.get('freckle'): d=vn(h*np.array([0,1,1])+7,330.,8); c=m(c,skin*np.array([.58,.38,.32]),ss(.42,.52,d)*ss(1.8,1.,np.hypot(ay/.050,(z+.020)/.016))*fr*.85)
    if f.get('mole'): my,mz=f['mole']; E=np.maximum(E,ss(.0017,.0010,np.hypot(y-my,z-mz))*fr*.95)
    hz=(.0670+.004*np.cos(np.clip(ay/.045,0,1)*np.pi))*f['tall']; d=np.maximum.reduce([z-hz,np.minimum((.024+.80*(z-.020))-x,z-.018),np.minimum.reduce([.0215-x,x+.004,z+.018,.030-z]),np.minimum(-.0275-x,z+.080)])-.02*ss(.0725*f['wd'],.0755*f['wd'],ay)*(z<.040)*(z>-.050); k=ss(-.0015,.0045,d+.0025*vn(h,170.,12)); c=m(c,lin(f['hair']),k*f.get('scalp',1.)); E*=1-k*.9
    return c,E,L,S,G
B.face=face
# ---------------------------------------------------------------- shoulders with a body in them
def bodyprims(b,g,j,fat=1.,arm=.45,neckr=None,k=.035):
    sh=j['sh']; tr=j['trap']; dz=j['dz']; f_=fat
    b.tube('trunk',[(-.006,0,1.02),(.000,0,1.14),(-.002,0,1.25),(-.012,0,1.335),(-.022,0,1.392)],[.128*f_+g,.132*f_+g,.142*sh*(.5+.5*f_)+g,.118*sh+g,(neckr or .058)+g],[.098*f_+g,.104*f_+g,.110*(.4+.6*f_)+g,.080+g,(neckr or .056)+g],k=.03)
    for y in (1,-1):
        z=1.372+y*dz; A=V3(-.018,y*.158*sh,z); b.tube('trap',[V3(-.030,y*.026,1.440+tr*.5),V3(-.028,y*.078*sh,1.408+tr+y*dz*.5),A],[.026+g,.028+g,.030+g],[.024+g,.026+g,.030+g],lat=(1,0,0),k=k)
        b.ell(A+V3(.002,y*.006,-.014),(.046*(.6+.4*f_)+g,.040*(.6+.4*f_)+g,.050+g),k=k); E_=V3(-.020,y*(.196*sh+.012*(f_-1)),z-.255); b.tube('arm',[A+V3(0,y*.004,-.02),A*(1-arm*.5)+E_*arm*.5+V3(0,y*.004,0),A*(1-arm)+E_*arm],[.041*(.55+.45*f_)+g,.040*(.5+.5*f_)+g,.036*(.5+.5*f_)+g],[.043*(.55+.45*f_)+g,.042*(.5+.5*f_)+g,.038*(.5+.5*f_)+g],k=k)
        b.ell((.060,y*.062,1.215),(.058*(.5+.5*f_)+g,.066*(.5+.5*f_)+g,.062+g),k=.05)
def chest(P,skin,j,fat):
    b=P.add('chest','skin',skin,0,3600,.0050,fine=.005); bodyprims(b,0.,j,fat)
    for y in (1,-1): b.tube('clav',[V3(.034,y*.016,1.368),V3(.029,y*.050,1.372+y*j['dz']*.4),V3(.010,y*.078*j['sh'],1.378+y*j['dz'])],[.0070,.0062,.0066],[.0070,.0062,.0066],k=.012)
    b.ell((.048,0,1.380),(.014,.010,.012),k=.012,op=-1); return b
def chain(P,j,c,r,drop,w=.0022,pend=None):
    b=P.add('chain','flat',c,0,900,.0030); a=np.linspace(0,2*np.pi,27); b.tube('c',[V3(-.012+.078*np.cos(q)*(1 if np.cos(q)>0 else .75),r*np.sin(q),1.398+.030*(-np.cos(q))-drop*max(0,np.cos(q))**2) for q in a],[w]*27,[w]*27,k=.0008,n=90); 
    if pend: b.ell((.082,0,1.362-drop),pend,k=.002)
def POSE(P,V,hv):
    y,p,r=np.radians(P.info['pose']); z0=1.400; R=B.rot(y,p,r); piv=V3(-.020,0,z0); s=P.info.get('hs',1.); w=hv*ss(z0-.005,z0+.070,V[:,2]); Q=(V-piv)*np.array([s,s,s])@R.T+piv+V3(*P.info.get('hd',(0,0,0))); return V*(1-w[:,None])+Q*w[:,None]
def rot(y,p,r):
    c,s=np.cos(y),np.sin(y); A=np.array([[c,-s,0],[s,c,0],[0,0,1]]); c,s=np.cos(p),np.sin(p); Bm=np.array([[c,0,s],[0,1,0],[-s,0,c]]); c,s=np.cos(r),np.sin(r); C=np.array([[1,0,0],[0,c,-s],[0,s,c]]); return A@Bm@C
B.rot=rot; B.POSE=POSE
def on(f,az,el,r=1.,g=.004): a,e=np.radians(az),np.radians(el); return H(-.014*f['back'],0,.034*f['tall'])+V3(np.cos(e)*np.cos(a)*(.092*f['back']+g),np.cos(e)*np.sin(a)*(.0715*f['wd']+g),np.sin(e)*(.079*f['tall']+g))*r
def ribbon(h,q,w,fl=.42,tip=.0012,k=.0022): q=np.array(q); n=len(q); W=np.r_[w*.55,np.full(n-2,w),tip]; h.tube('lock',q,W,np.maximum(W*fl,.0010),k=k,n=max(16,4*n),strand=1)
def person(key):
    who,st=key[0],key[1]; P=Person(); add=P.add; R=np.random.default_rng(9); C=st=='c'; K=st=='b'
    if who=='r':                                                         # round and warm, mid laugh, chin up, head tipped to one side. Woman, about twenty
        sk='8a5638'; f=fdef(iris='3a2013',brow='1c0f0c',lip='b04450',hair='2a1613',wd=1.05,tall=.98,ln=.90,cheekw=1.05,cheekf=1.05,jaww=.93,jawz=.94,jawr=1.05,chinw=.90,soft=1.5,nl=.80,nw=1.22,tipr=1.12,nx=.72,tipup=.8,eyey=.0330,eyer=.0156,ew=.0168,eh=.0056,tilt=7,squint=.8,iris_r=.0078,lash=1.8,browz=.0230,browt=1.10,arch=1.4,mw=.0275,lipu=1.15,lipl=1.20,smile=1.15,mopen=.0115,neck=.74,ear=.88,blush=1.5,shadow='c8792e')
        P.info['pose']=(12,-3,8); j=dict(sh=.94,trap=.006,dz=.010); fat=1.18
        if K: f.update(fold=.9,wing=.9,ink=1.,kb=.55,cheekf=.95,eh=.0052,lash=2.4,browt=1.5,arch=1.8,mw=.0290,smile=1.35,mopen=.0135,blush=0.,crease=1.5)
        if C: f.update(fold=.12,wing=.25,kb=1.2,wd=1.05,ln=.86,cheekf=1.05,jaww=.80,jawr=.95,chinw=.80,eyey=.0360,eyez=-.0040,eyer=.0215,ew=.0232,eh=.0112,squint=.5,iris_r=.0128,tilt=8,lash=2.6,browt=1.5,browz=.0315,browl=1.05,arch=1.5,nl=.70,nw=.98,tipr=.98,nx=.70,tipup=1.2,mz=-.064,mw=.0265,smile=1.25,mopen=.0125,neck=.60,ear=.95,blush=2.0); P.info['hs']=1.22; j.update(sh=.80)
        skull(P,sk,f); chest(P,sk,j,fat); t=add('shirt','stripe','f0e2c4',0,3600,.0052,band='d8662f',fine=.0045); bodyprims(t,.0125,j,fat,arm=.62,neckr=.075); t.ell((.036,0,1.420),(.115,.088,.092),k=.008,op=-1); t.ell((-.01,0,1.420),(.080,.080,.060),k=.006,op=-1)
        chain(P,j,'e0b04a',.070,.012,pend=(.004,.008,.010)); P3.studs(P,[('hoop',1,.0135),('hoop',-1,.0135)],'e6b84c')
        h=add('hair','curl',f['hair'],1,7000,.0034); h.ell(H(-.014*f['back'],0,.034),(.0955,.0745*f['wd'],.0815*f['tall']),k=.004); h.ell(H(.0,0,.050-1.),(1.,1.,1.),k=.010,op=-1); h.ell(H(.112,0,.030),(.060,.110,.046),k=.012,op=-1); m_=40 if C else 58; rr=.0215 if C else .0180
        for y in (1,-1):                                                 # two big puffs, each a cloud of coils
            c0=H(-.022,y*.070*f['wd'],.112*f['tall']); 
            for i in range(m_): z=1-2*(i+.5)/m_; a=i*2.39996; s_=(1-z*z)**.5; h.ell(c0+V3(s_*np.cos(a),s_*np.sin(a),z)*(.034 if C else .040)*(1+.10*R.normal()),(rr*(.9+.25*R.random()),)*3,k=.007 if C else .0045)
        w=add('scarf','cloth','e8b530',1,1400,.0034); a=np.linspace(0,2*np.pi,25); w.tube('t',[H(-.014+.0965*np.cos(q),.0765*f['wd']*np.sin(q),.0640*f['tall']+.010*np.cos(q)) for q in a],[.0150]*25,[.0045]*25,lat=(0,0,1),k=.002,n=70); w.ell(H(.066,.030,.082),(.012,.013,.011),k=.004); w.tube('t',[H(.068,.034,.084),H(.070,.052,.102),H(.062,.066,.112)],[.006,.0125,.003],[.004,.005,.002],k=.003); w.tube('t',[H(.070,.028,.086),H(.076,.024,.108),H(.070,.012,.124)],[.006,.0125,.003],[.004,.005,.002],k=.003)
        for y in (1,-1):
            for i in range(3): lock(h,[on(f,y*(58+9*i),34,1.0,.004),on(f,y*(64+8*i),22,1.03,.006),on(f,y*(60+8*i),8,1.03,.004),on(f,y*(68+8*i),-2,1.02,.004)],[.0045,.0055,.0045,.0010],k=.002)
    if who=='t':                                                         # long and lean, hooked nose, one brow up, half a smile, looks down his nose. Man, late twenties
        sk='d3a27c'; f=fdef(iris='4f7a4a',brow='17110f',lip='b0705f',hair='1b151d',wd=.95,tall=1.01,ln=1.09,cheekw=1.0,cheekz=.003,cheekf=.78,jaww=1.0,jawz=1.03,jawr=1.05,chinw=1.12,chinx=.005,chinl=.002,nl=1.10,nw=.92,hump=.55,nx=1.05,tipr=.92,tipup=-.1,eyey=.0312,eyer=.0152,ew=.0160,eh=.0054,tilt=5,hood=.8,iris_r=.0074,lash=.95,browz=.0185,browt=1.45,arch=.7,brow_l=.0052,brow_r=-.0014,browin=-.0012,mw=.0250,lipu=.86,lipl=1.0,smile=.12,smirk=1.15,neck=.90,ear=.98,blush=.7,gaze=-.0008)
        P.info['pose']=(-13,2,-5); j=dict(sh=1.0,trap=.002,dz=-.012); fat=.88
        if K: f.update(fold=.9,wing=.9,ink=1.,kb=.45,cheekf=.62,cheekw=1.05,jawr=.95,eh=.0048,lash=1.5,browt=1.9,brow_l=.0070,browin=-.0022,smirk=1.5,blush=0.,crease=1.5)
        if C: f.update(fold=.2,wing=.25,kb=1.0,wd=.97,ln=1.02,cheekf=.80,jaww=.98,jawr=.95,chinw=.95,chinl=.006,chinx=.008,nl=1.0,nw=.84,nx=1.15,hump=.3,tipr=.88,eyey=.0350,eyez=-.0030,eyer=.0205,ew=.0222,eh=.0088,iris_r=.0114,tilt=9,hood=.5,lash=1.6,browt=2.3,browz=.0275,browl=1.06,brow_l=.0085,browin=-.0030,smirk=1.5,mz=-.066,mw=.0235,neck=.70,ear=1.0,blush=1.2); P.info['hs']=1.18; j.update(sh=.90)
        skull(P,sk,f); chest(P,sk,j,fat); t=add('tank','rib','2b2c33',0,2200,.0050); bodyprims(t,.004,j,fat,arm=.2); t.ell((.040,0,1.400),(.130,.078,.115),k=.008,op=-1); [t.ell((-.01,y*.200,1.380),(.20,.098,.150),k=.010,op=-1) for y in (1,-1)]
        s_=add('shirt','cloth','2f6f73',0,4200,.0050,fine=.0045); bodyprims(s_,.0135,j,fat,arm=.95,neckr=.066); s_.ell((.115,0,1.180),(.120,.052,.300),k=.008,op=-1); s_.ell((.030,0,1.440),(.105,.072,.082),k=.008,op=-1)
        cl=add('collar2','cloth','245a5e',0,1100,.0040); cl.tube('c',[(.050,-.078,1.372),(.010,-.084,1.400),(-.052,-.062,1.436),(-.082,0,1.446),(-.052,.062,1.436),(.010,.084,1.400),(.050,.078,1.372)],[.016,.021,.024,.025,.024,.021,.016],[.0060]*7,lat=(0,0,1),k=.006,n=34)
        P3.studs(P,[('hoop',1,.0070),('hoop',-1,.0070)],'cfd3d8')
        h=add('hair','hair',f['hair'],1,9000,.0032); h2=add('streak','hair','d8c49a',1,1600,.0032); T_=f['tall']; n=26 if C else 54; W=.0175 if C else .0105
        h.ell(H(-.018*f['back'],0,.036),(.0945,.0745*f['wd'],.0835*T_),k=.004); h.ell(H(.104,0,-.010),(.080,.084,.080),k=.010,op=-1); h.ell(H(.02,0,-1.03),(1.,1.,1.01),k=.006,op=-1)
        for sd,cnt in ((1,.46),(-1,.54)):                                # parted off center, swept back over the ears to the nape, a few strands loose in front
            for i in range(int(n*cnt)):
                u=(i+.5)/(n*cnt); lift=1.10-.05*u+.03*R.random(); az=26+92*u; rt=H(.060-.105*u,-.010+sd*.004,.034+.080*T_*(1-.55*max(0,.105*u-.04)/.09)**.5-.001); a1=sd*(az*.75+8); a2=sd*(az+22); a3=sd*(az+58 if az<100 else 168)
                q=[rt,on(f,a1,60,lift,.012),on(f,a2,34,lift+.03,.012),on(f,a3,10,lift+.01,.010),on(f,sd*min(176,az+84),-10,1.06,.008),on(f,sd*min(178,az+96),-26-16*R.random(),1.05+.10*R.random(),.012)]
                ribbon(h2 if (sd<0 and i in ((1,) if C else (2,3))) else h,q,W*(.85+.3*R.random()),.42)
        for i,(y1,L) in enumerate(((-.030,.050),(-.044,.078),(-.052,.040)) if not C else ((-.034,.060),(-.050,.085))): z0=.098*T_; ribbon(h2 if i==1 else h,[H(.054,-.014,z0),H(.084,y1*.55-.004,z0+.008),H(.0965,y1-.004,z0-.026),H(.090,y1-.016,z0-.026-L*.45),H(.084,y1-.014,z0-.026-L*.85),H(.088,y1-.022,z0-.030-L*1.15)],W*(.62-.06*i),.42)
        for i in range(2): ribbon(h,[H(.050,.004,.099*T_),H(.082,.020,.106*T_),H(.090,.042,.076*T_),H(.078,.056+.004*i,.044-.010*i),H(.074,.056,.020-.018*i)],W*(.58-.1*i),.42)
    return P
B.people=person
if __name__=='__main__': k,o=sys.argv[1:3]; os.makedirs(o,exist_ok=True); B.build(k,o)
