"""Third pass on the people (Duff, Dec 24: "more human", "more variations on players", "That's not our demographic"): young adults in clothes people wear now.
python3 people3.py KEY OUT [bust]. Life-sized heads: skull, brow, sockets, eyeballs behind real lids, cheekbones, jaw, ears. Everyone is made up: no photo, no real person, no logos."""
import sys,os,numpy as np, people as B, people2 as P2
from people import V3,H,lock,flat,nrm,Person,ss,vn,lin
B.HC[:]=(.012,0,1.612); B.SCALE=1.
EY=dict(y=.0320,z=.0040,x=.0620,r=.0150)                                                   # eyeball: where and how big
def eyeline(f): return .0146*f.get('ew',1.),.0060*f.get('open',1.),np.radians(f.get('tilt',5.))
def skull(P,skin,f):
    """f holds the face: jaw, chin, cheek, nose, lips, brow and eye numbers, 1 = average"""
    g=lambda k,d=1.: f.get(k,d)
    b=P.add('head','skin',skin,1,9000,.0021,face=f,fine=.0032); P.info['skin']=skin; jw=g('jaw'); ln=g('long')
    b.tube('neck',[V3(-.028,0,1.385),V3(-.020,0,1.450),H(-.030,0,-.060)],[.066*g('neck'),.053*g('neck'),.054*g('neck')],[.062*g('neck'),.054*g('neck'),.058*g('neck')],k=.03)
    for y in (1,-1): b.tube('cord',[V3(.022,y*.010,1.415),V3(.006,y*.038,1.480),H(-.030,y*.062,-.045)],[.008,.010,.009],[.008,.010,.009],k=.022)
    if g('adam',0)>0: b.ell(V3(.036,0,1.470),(.012,.010,.013),k=.016)
    b.ell(H(-.014,0,.034),(.094,.0725,.080),k=.02); b.ell(H(.022,0,.030),(.062,.062,.060),k=.03)                                                  # cranium and forehead
    b.ell(H(.030,0,-.026),(.050,.056*g('wide'),.066*ln),k=.03); b.ell(H(.050,0,-.066*ln),(.034,.036*jw,.040),k=.03)                              # the middle of the face, the muzzle of teeth
    for y in (1,-1):
        b.tube('jawl',[H(-.012,y*.0565*g('wide'),-.030),H(-.002,y*.0510*jw,-.062*ln),H(.030,y*.0345*jw,-.092*ln),H(.064,y*.0120*jw,-.108*ln)],[.013,.0135*g('angle'),.012,.011],[.013,.0125*g('angle'),.011,.011],k=.022,n=18)
        b.ell(H(.046,y*.0500*g('wide'),-.018),(.024,.0165*g('cheek'),.0130*g('cheek')),fwd=(1,y*-.55,.15),k=.020)
        b.tube('brow',[H(.0800,y*.008,.0215),H(.0800,y*.026,.0245),H(.0640,y*.0475,.0195)],[.0062*g('ridge'),.0066*g('ridge'),.0060],[.0070,.0076,.0060],k=.014,n=14)
        b.ell(H(.0905,y*EY['y'],EY['z']+.0005),(.0170,.0215,.0135),k=.012,op=-1); 
        b.ell(H(.036,y*(.040+.010*g('full')),-.050*ln),(.020,.0075*g('full'),.022),k=.03)
    b.ell(H(.070,0,-.104*ln),(.0165,.0195*g('chin'),.0125),k=.018)
    nl,nw=g('nose'),g('nosew'); tip=H(.099+.007*nl,0,-.0300-.002*nl)
    b.tube('nose',[H(.0775,0,.0200),H(.0870+.002*g('bridge'),0,.0020),H(.0945+.004*nl,0,-.0160),tip],[.0064*nw**.5,.0066*nw**.5,.0080*nw,.0094*nw],[.0070,.0078,.0092,.0092],k=.011,n=20)
    for y in (1,-1): b.ell(tip+V3(-.0135,y*.0120*nw,-.0035),(.0105,.0062,.0072),fwd=(1,y*-.30,0),k=.0055); b.ell(tip+V3(-.0070,y*.0058*nw,-.0100),(.0062,.0030*nw,.0032),fwd=(1,y*-.25,.1),k=.0022,op=-1)
    lp=g('lips'); mw=.0245*g('mouthw'); z0=-.0610*ln; P.info['mouth']=(mw,z0)
    b.ell(H(.066,0,z0),(.026,.0290,.0180),k=.014)
    b.tube('lipu',[H(.0720,-mw,z0+.0004),H(.0862,-mw*.45,z0+.0048*lp),H(.0905,0,z0+.0036*lp),H(.0862,mw*.45,z0+.0048*lp),H(.0720,mw,z0+.0004)],[.0016,.0042*lp,.0044*lp,.0042*lp,.0016],[.0016,.0046,.0050,.0046,.0016],lat=(0,0,1),k=.0036,n=28)
    b.tube('lipl',[H(.0720,-mw*.92,z0-.0016),H(.0865,-mw*.42,z0-.0068*lp),H(.0893,0,z0-.0074*lp),H(.0865,mw*.42,z0-.0068*lp),H(.0720,mw*.92,z0-.0016)],[.0016,.0052*lp,.0058*lp,.0052*lp,.0016],[.0016,.0050,.0056,.0050,.0016],lat=(0,0,1),k=.0036,n=28)
    b.ell(H(.0865,0,z0-.0185),(.0070,.0150,.0040),k=.008,op=-1)                                                                                 # the dip under the lower lip
    ew,eh,ti=eyeline(f)
    for y in (1,-1):                                                                                                                             # lids: a skin just over the eyeball, with an almond cut in it
        c=H(EY['x'],y*EY['y'],EY['z']); b.ell(c,(EY['r']+.0021,)*3,k=.0050); b.ell(c+V3(EY['r']+.0030,0,-.0004),(.0115,ew,eh),up=(0,-y*np.sin(ti),np.cos(ti)),k=.0010,op=-1)
        e=H(-.0100,y*.0735,-.0060); u=nrm(V3(-.16,0,1)); o=nrm(V3(-.42,y*1.,0)); fw=nrm(np.cross(u,o)); fw=fw if fw[0]>0 else -fw
        pt=lambda a,r1=.0150,r2=.0285: e+fw*np.cos(a)*r1+u*np.sin(a)*r2+o*(.0070+.0050*max(0,-np.cos(a)))
        b.ell(e+o*.002,(.0150,.0050,.0270),fwd=tuple(fw),up=tuple(u),k=.006); b.tube('helix',[pt(a) for a in np.linspace(np.radians(-20),np.radians(248),12)],[.0034]*12,[.0034]*12,k=.0032,n=34)
        b.ell(e+u*-.0265+fw*.0015+o*.0050,(.0072,.0040,.0085*g('lobe')),fwd=tuple(fw),up=tuple(u),k=.005); b.ell(e+fw*.0030+o*.0095+u*-.0010,(.0070,.0050,.0115),fwd=tuple(fw),up=tuple(u),k=.004,op=-1); b.ell(e+fw*.0125+u*-.0040+o*.0055,(.0036,.0034,.0062),fwd=tuple(fw),up=tuple(u),k=.004)
        P.info['ear%d'%y]=(e,u,o,fw)
    eb=P.add('eyes','eye','f0e6d6',1,900,.0018,quiet=1,face=f)
    for y in (1,-1): eb.ell(H(EY['x'],y*EY['y'],EY['z']),(EY['r'],)*3,k=.0005)
    return b
def eyes(k,q,N,c,E,L,S,G):
    f=k['face']; h=q-B.HC; sg=np.sign(h[:,1]+1e-9); d=h-np.c_[np.full(len(h),EY['x']),sg*EY['y'],np.full(len(h),EY['z'])]; u,v=d[:,1]-sg*0-f.get('gaze',0.)*.001,d[:,2]-.0004; fr=d[:,0]>.004; R=.0071*f.get('iris_r',1.); r=np.hypot(u,v)/R; a=np.arctan2(v,u); ic=lin(f['iris']); m=lambda c,h_,w: c*(1-w[:,None])+(lin(h_) if isinstance(h_,str) else h_)*w[:,None]
    c=m(c,'cdb8a6',ss(.0085,.0135,np.abs(u))*.75); k_=(r<1)&fr; st=np.abs(np.mod(a*4.5,1)-.5)*2; c=m(c,ic*1.5+.015,k_*1.); c=m(c,ic*.55,(k_&(r>.60+.20*st))*1.); c=m(c,ic*.50,(k_&(v>.0012))*.75); c=m(c,'0c090b',(k_&(r<.45))*1.); E[:]=0; L[:]=0; S[:]=0
    E=np.maximum(E,ss(.16,.05,np.abs(r-1))*fr*.95); E=np.maximum(E,(k_&(r<.45))*1.); hl=(np.hypot(u+.0024,v-.0027)<.00165)&fr; c=m(c,'fffaf0',hl*1.); E=np.where(hl,0,E); G=np.where(hl,.9,0)
    ew,eh,ti=eyeline(f); S=np.maximum(S,ss(.3,1.,v/eh)*.75); return c,E,L,S,G
B.eyes=eyes
def face(f,h,N,c,E,L,S,G,skin,P):
    """painted on the real form: lash line and crease along the lid's own edge, brow hairs, lip color, a light blush. Few lines, so skin stays skin"""
    x,y,z=h.T; ay=np.abs(y); fr=(x>.030)&(N[:,0]>-.15); m=lambda c,h_,w: c*(1-w[:,None])+(lin(h_) if isinstance(h_,str) else h_)*w[:,None]; rb=lambda d,w,a=.0005: ss(w+a,w-a*.3,np.abs(d)); g=lambda k,d=1.: f.get(k,d); ln=g('long')
    ew,eh,ti=eyeline(f); du,dv=ay-EY['y'],z-EY['z']+.0004; u=(du*np.cos(ti)+dv*np.sin(ti))/ew; v=(dv*np.cos(ti)-du*np.sin(ti))/eh; e=np.hypot(u,v); near=ss(3.4,2.2,e)*fr
    E*=1-.95*near; E*=1-.96*ss(.034,.026,ay)*fr*(z>-.098)*(z<.030); E*=1-.80*ss(.058,.064,ay)*(np.abs(x+.008)<.034)*(z>-.050); E*=1-.55*ss(.034,.040,ay)*(z<-.02)*(z>-.095)*(x>-.03); L*=0; S*=1-.6*near; bl=skin*np.array([1.28,.74,.70])
    c=m(c,bl,np.exp(-((ay-.044)/.018)**2-((z+.026)/.014)**2)*fr*.38*g('blush')); c=m(c,bl,np.exp(-(y/.011)**2-((z+.032)/.010)**2)*fr*.34*g('blush')); c=m(c,bl,ss(.050,.058,ay)*(x<.02)*(z>-.045)*(z<.035)*.25)
    c=m(c,skin*np.array([.72,.58,.58]),ss(2.1,1.1,e)*fr*(.30+.22*(v>0))*g('shadow')); sc=f.get('eyeshadow'); c=m(c,sc,ss(1.9,1.2,e)*(v>.1)*fr*.6) if sc else c
    up=v>-.05; w=(.0011+.0011*g('lash'))*(.55+.60*np.clip(u+.3,0,1)); de=(e-1.)*eh*(1+.9*np.abs(u)**2); E=np.maximum(E,ss(w+.0004,w-.0003,np.abs(de-w*.35))*up*fr*(e>.7)); wing=rb((dv-.0010)-.62*(du-ew*.92),.0009*g('lash'))*(du>ew*.82)*(du<ew*(1.05+.22*g('lash')))*fr; E=np.maximum(E,wing)
    E=np.maximum(E,rb(de-.0004,.00035)*(~up)*(u>-.5)*fr*.75); E=np.maximum(E,rb(v-(1.95+.25*g('hood',0.)-.55*u**2)*1.,.055,.04)*(np.abs(u)<.95)*(v>.6)*fr*.70*g('crease'))
    bz=EY['z']+.0205+g('browz',0.); t=(ay-.0115)/.0345; arch=bz+.0038*g('arch')*np.sin(np.clip(t,0,1)*np.pi*.80)*1.35-.0020*np.clip(t,0,1)**2; bw=.0030*g('browt')*ss(1.04,.55,t)*ss(-.06,.14,t)+.0002; k=ss(bw+.0008,bw-.0008,np.abs(z-arch))*(t>-.05)*(t<1.05)*fr
    if f.get('slit'): k*=1-ss(.055,.035,np.abs(t-.70+(z-arch)*18))*(y>0)
    c=m(c,f['brow'],k*.92); E=np.maximum(E,k*ss(.45,.60,np.abs(np.mod((ay*.8-(z-arch)*1.7)/.0030,1)-.5)*2)*.65)
    nl,nw=g('nose'),g('nosew'); E=np.maximum(E,ss(.0036,.0022,np.hypot((ay-.0062*nw)/1.35,(z+.0405+.002*nl)))*(x>.080)*(N[:,2]<.15)); L=np.maximum(L,rb(np.hypot((ay-.0100*nw)/1.05,(z+.0335))-.0078,.0006)*(ay>.0128*nw)*(z<-.0275)*(z>-.0400)*fr*.40)
    mw,z0=P.info['mouth']; lp=g('lips'); q=y/mw; sm=g('smile',.2); ml=z0+.0002+sm*.0038*q**2-.0009*np.exp(-(q/.22)**2); inx=np.sqrt(np.clip(1-np.abs(q)**2.2,0,1)); hiu=.0064*lp*inx*(1-.22*np.exp(-(q/.13)**2))*(1+.10*np.exp(-((np.abs(q)-.30)/.14)**2)); lo=-.0098*lp*inx**.9; k=((z<ml+hiu)&(z>ml+lo)&(np.abs(q)<1)&fr)*1.
    k=np.where(k>0,ss(0,.0008,np.minimum(ml+hiu-z,z-ml-lo)),0); lc=lin(f['mouth']); c=m(c,lc,k*.85); c=m(c,lc*.72,k*(z>ml)*.45); G=np.maximum(G,k*np.exp(-((z-ml+.0050*lp)/.0014)**2)*ss(.5,.2,np.abs(q))*.5*g('gloss')); S*=1-.7*k
    E=np.maximum(E*(1-.9*ss(1.25,1.05,np.abs(q))*(np.abs(z-ml)<.016)*fr),rb(z-ml,.00095*ss(1.08,.5,np.abs(q))+.0003)*(np.abs(q)<1.04)*fr); E=np.maximum(E,rb(np.hypot(y-np.sign(y)*mw*1.02,z-ml-.0002),.0009)*fr*.8); L=np.maximum(L,rb(z-ml-lo+.0014,.0007)*(np.abs(q)<.38)*fr*.6)
    if f.get('stubble'): j=ss(-.028,-.050,z-.10*(x<.02)*0)*ss(-.030,.0,x)*(1-k)*ss(-.135,-.115,z)*(1-ss(.60,.35,np.abs(q))*(z<z0-.012)*(z>z0-.020)); j*=1-ss(.020,.012,np.hypot(ay-.045,(z+.040)))*.9; c=m(c,f['brow'],j*f['stubble']*.55); E=np.maximum(E,ss(.42,.62,vn(h,420.,8))*j*f['stubble']*.8)
    if f.get('freckle'): d=vn(h*np.array([0,1,1])+7,330.,8); c=m(c,skin*np.array([.62,.42,.34]),ss(.40,.52,d)*ss(1.8,1.,np.hypot(ay/.050,(z+.020)/.016))*fr*.8)
    if f.get('mole'): my,mz=f['mole']; E=np.maximum(E,ss(.0015,.0009,np.hypot(y-my,z-mz))*fr*.9)
    if f.get('buzz'): d=scalp(h,f); t=.5+.5*vn(h,620.,9); c=m(c,lin(f['buzz'])*(.72+.50*t[:,None]),d*(.70+.22*t)); E=np.maximum(E,ss(.20,.42,vn(h*np.array([1.,1.,.55]),430.,19))*d*.46); S*=1-.6*d
    return c,E,L,S,G
B.face=face
def scalp(h,f):
    """where hair grows: a rounded hairline, corners at the temples, sideburns, round the ears, down to the nape"""
    x,y,z=h.T; ay=np.abs(y); n=.0022*vn(h,170.,12)-.02*ss(.0745,.0775,ay)*(z<.040)*(z>-.050); top=z-.0725-.0045*np.exp(-(y/.016)**2)*f.get('peak',0.); side=(.0245+.92*(z-.020))-x; front=np.minimum(np.maximum(top,side),z-.018); burn=np.minimum.reduce([.0225-x,x+.0040,z+.026,.030-z]); back=np.minimum.reduce([-.0275-x,z+.080+.25*(x+.03)]); over=np.minimum(z-.0215,-.0-x+.02)
    return ss(-.0022,.0030,np.maximum.reduce([np.minimum(front,.03),burn,back,over])+n)
def dome(x,y,g=0.): return H(x,y,.034+.080*np.sqrt(max(.03,1-((x+.014)/.094)**2-(y/.0745)**2))+g)
def lid_(b,g=.004,low=.052,front=.070):
    """a thin base of hair on the top of the skull, for locks to grow out of"""
    b.ell(H(-.014,0,.034),(.094+g,.0725+g,.080+g),k=.004); b.ell(H(.0,0,low-1.),(1.,1.,1.),k=.003,op=-1); b.ell(H(front+.062,0,low+.006),(.066,.110,.020),k=.008,op=-1)
def shell(b,g=.006,top=.0,k=.012):
    """a skin of hair over the skull, open at the face and ears"""
    b.ell(H(-.016,0,.036),(.094+g,.0745+g,.081+g+top),k=k); b.ell(H(-.040,0,-.010),(.066+g,.062+g,.066),k=.02); b.ell(H(.100,0,-.012),(.080,.090,.084),k=.010,op=-1)
    for y in (1,-1): b.ell(H(-.006,y*.085,-.022),(.024,.030,.036),k=.006,op=-1)
def on(az,el,r=1.,g=.004): a,e=np.radians(az),np.radians(el); return H(-.014,0,.034)+V3(np.cos(e)*np.cos(a)*(.094+g),np.cos(e)*np.sin(a)*(.0745+g),np.sin(e)*(.080+g))*r
# ---------------------------------------------------------------- clothes, seen as a bust first
def hoodie(P,j,c,cord='e9e2d2',loose=.020,in_=None):
    b=P2.torso(P,'hoodie',c,j,w=(.150,.128,.140,.146),d=(.112,.100,.110,.108),loose=loose,fine=.0050); P2.sleeves(b,j,(.066,.060,.056,.050),puff=.010); plain(b); b.ell((.030,0,1.482),(.088,.070,.078),k=.006,op=-1); h=P.add('hoodhang','cloth',c,0,2400,.0055,lining=in_ or c)
    h.tube('roll',[(.080,.000,1.392),(.052,.070,1.428),(-.020,.096,1.470),(-.085,.052,1.486),(-.100,0,1.486),(-.085,-.052,1.486),(-.020,-.096,1.470),(.052,-.070,1.428),(.080,.000,1.392)],[.018,.024,.030,.036,.038,.036,.030,.024,.018],[.014,.018,.024,.030,.032,.030,.024,.018,.014],lat=(0,0,1),k=.02,n=44); h.ell((-.120,0,1.420),(.045,.092,.070),k=.05)
    s=P.add('cords','flat',cord,0,420,.004)
    for y in (1,-1): s.tube('c',[(.098,y*.030,1.402),(.124,y*.036,1.345),(.134,y*.034+.004,1.262)],[.0042]*3,[.0042]*3,k=.002,n=16); s.ell((.134,y*.034+.004,1.256),(.006,.006,.010),k=.002)
    return b
def bomber(P,j,c,rib,tee,zipc='c9c2b4',loose=.024):
    t=P2.torso(P,'tee',tee,j,w=(.132,.108,.126,.130),d=(.098,.086,.098,.098),loose=.004); t.ell((.022,0,1.500),(.090,.066,.088),k=.006,op=-1); t.tube('neckband',[(.074,0,1.406),(.016,.066,1.436),(-.066,0,1.462),(.016,-.066,1.436),(.074,0,1.406)],[.008]*5,[.006]*5,lat=(0,0,1),k=.006,n=30)
    b=P2.torso(P,'jacket',c,j,w=(.146,.128,.140,.146),d=(.110,.100,.110,.108),loose=loose,neck=.066,fine=.0050); P2.sleeves(b,j,(.070,.066,.062,.048),puff=.016); plain(b); b.ell((.130,0,1.150),(.112,.056,.620),k=.008,op=-1); b.ell((.040,0,1.500),(.118,.080,.112),k=.012,op=-1)
    r=P.add('collar','rib',rib,0,900,.0045); r.tube('c',[(.082,-.052,1.392),(.040,-.076,1.432),(-.030,-.072,1.468),(-.080,0,1.482),(-.030,.072,1.468),(.040,.076,1.432),(.082,.052,1.392)],[.016,.020,.023,.024,.023,.020,.016],[.009]*7,lat=(0,0,1),k=.006,n=36)
    z=P.add('zip','flat',zipc,0,420,.004)
    for y in (1,-1): z.tube('z',[(.098,y*.054,1.385),(.124,y*.054,1.300),(.130,y*.055,1.200),(.122,y*.056,1.090)],[.0045]*4,[.004]*4,k=.002,n=20)
    return b
def cans(P,c1,c2,round_neck=True):
    """headphones: resting round the neck, or on the ears"""
    b=P.add('cans','flat',c1,1,1300,.0040); p=P.add('pads','flat',c2,1,700,.0040)
    if round_neck:
        b.tube('band',[(.030,.100,1.418),(-.030,.112,1.440),(-.085,.080,1.462),(-.108,0,1.470),(-.085,-.080,1.462),(-.030,-.112,1.440),(.030,-.100,1.418)],[.010]*7,[.006]*7,lat=(0,0,1),k=.004,n=36)
        for y in (1,-1): d=nrm(V3(.45,y*.75,-.25)); q=V3(.062,y*.082,1.398); b.ell(q,(.016,.034,.034),fwd=tuple(d),k=.004); p.ell(q-d*.014,(.010,.031,.031),fwd=tuple(d),k=.004)
    else:
        b.tube('band',[H(-.010,.096,.010),H(-.012,.098,.060),H(-.012,.060,.118),H(-.012,0,.136),H(-.012,-.060,.118),H(-.012,-.098,.060),H(-.010,-.096,.010)],[.013]*7,[.006]*7,lat=(1,0,0),k=.004,n=40)
        for y in (1,-1): b.ell(H(-.008,y*.102,-.008),(.030,.013,.036),k=.004); p.ell(H(-.008,y*.089,-.008),(.029,.011,.035),k=.004)
def plain(b):
    for t in b.tubes: t['meta']['folds']=[]
    return b
def tee(P,j,c,neck=.0): t=plain(P2.torso(P,'tee',c,j,w=(.132,.108,.126,.130),d=(.098,.086,.098,.098),loose=.004)); t.ell((.022,0,1.500),(.090,.066,.088+neck),k=.006,op=-1); t.tube('neckband',[(.074,0,1.406),(.016,.066,1.436),(-.066,0,1.462),(.016,-.066,1.436),(.074,0,1.406)],[.008]*5,[.006]*5,lat=(0,0,1),k=.006,n=30); return t
def denim(P,j,c,t,loose=.022,fur=None,btn='c9c2b4'):
    tee(P,j,t); b=plain(P2.torso(P,'jacket',c,j,w=(.144,.126,.138,.144),d=(.108,.098,.108,.106),loose=loose,neck=.066,mat='denim',fine=.0050)); P2.sleeves(b,j,(.067,.062,.058,.050),puff=.008); plain(b); b.ell((.130,0,1.150),(.112,.066,.620),k=.008,op=-1); b.ell((.040,0,1.500),(.118,.082,.112),k=.010,op=-1)
    l=P.add('lapel','cloth' if fur else 'denim',fur or c,0,1500,.0045)
    for y in (1,-1): l.tube('c',[(-.080,y*.020,1.488),(-.030,y*.082,1.468),(.045,y*.086,1.416),(.092,y*.078,1.345),(.112,y*.060,1.300)],[.030,.034,.036,.030,.006],[.012 if fur else .008]*5,lat=(0,0,1),k=.010,n=28)
    k=P.add('btn','flat',btn,0,260,.0035); [k.ell((.131,-.060,z),(.005,.007,.007),k=.001) for z in (1.27,1.19,1.11)]; [k.ell((.131,y*.100,1.262),(.005,.006,.006),k=.001) for y in (1,-1)]
    return b
def braid(h,pts,r,n=26,tip=.35,name='braid'):
    """a plait: a cord that swells and pinches along its length"""
    from scipy.interpolate import CubicSpline
    p=np.array(pts,float); u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; u/=u[-1]; t=np.linspace(0,1,n); q=CubicSpline(u,p,axis=0)(t); w=r*(1-(1-tip)*np.clip((t-.75)/.25,0,1)**2)*(1+.22*np.cos(np.arange(n)*np.pi)); h.tube(name,q,w,w,k=.0015,n=n*2,strand=1)
def curl(h,p0,p1,rad,turns,w,ph=0.,out=None,n=22):
    """one ringlet from a root to where it hangs"""
    p0,p1=np.array(p0),np.array(p1); T=nrm(p1-p0); a=nrm(np.cross(T,[.3,.8,.5])); b=np.cross(T,a); t=np.linspace(0,1,n); an=ph+turns*2*np.pi*t; rr=rad*np.clip(t*4,.15,1); arc=(out if out is not None else 0.)*np.sin(t*np.pi)[:,None]*np.array([0,0,1.]); q=p0+(p1-p0)*t[:,None]+rr[:,None]*(np.cos(an)[:,None]*a+np.sin(an)[:,None]*b)+arc; h.tube('lock',q,w*(1-.55*t**3),w*(1-.55*t**3),k=.0025,n=n*2,strand=1)
def fall(az,el0,L,out=1.06,wide=1.0,back=0.,root=None):
    """a path from a root on the scalp, over the skull, then straight down"""
    a=np.radians(az); s_=np.sign(np.sin(a)) or 1; q=[on(az if root is None else root,el0),on(az,max(8,el0*.45),1.02,.006),on(az,2,out,.006)]; e=q[-1]; q+=[e+V3(-back*.3,s_*.004*wide,-L*.45),e+V3(-back,s_*.002*wide,-L)]; return q
def beanie(P,c,c2,sl=.0):
    b=P.add('beanie','knit',c,1,2600,.0040); b.ell(H(-.018,0,.044),(.106,.084,.086),k=.02); b.ell(H(-.080,0,.082+sl),(.046,.050,.036),k=.05); b.ell(H(.02,0,.040-1.),(1.4,1.4,1.),k=.004,op=-1); r=P.add('cuff2','rib',c2,1,1500,.0040); r.ell(H(-.012,0,.054),(.112,.0885,.0225),fwd=(1,0,.10),k=.004); r.ell(H(-.012,0,.054),(.098,.076,.040),fwd=(1,0,.10),k=.002,op=-1)
def studs(P,f,c='cfd3d8'):
    b=P.add('metal','flat',c,1,900,.0013,quiet=1); n=0
    for w in f:
        if w[0]=='ear': e,u,o,fw=P.info['ear%d'%w[1]]; b.ell(e+u*-.0275+fw*.0015+o*.0095,(.0024,)*3,k=.0004)
        if w[0]=='helix': e,u,o,fw=P.info['ear%d'%w[1]]; b.ell(e+fw*-.012+u*.0165+o*.0135,(.0021,)*3,k=.0004)
        if w[0]=='hoop': e,u,o,fw=P.info['ear%d'%w[1]]; R=w[2]; b.tube('h',[e+u*(-.0290-R+R*np.cos(a))+fw*(.0015+R*np.sin(a))+o*.0075 for a in np.linspace(0,2*np.pi,15)],[.0013]*15,[.0013]*15,k=.0004,n=40)
        if w[0]=='nose': b.ell(H(.0945,w[1]*.0165,-.0330),(.0019,)*3,k=.0003)
        if w[0]=='septum': b.tube('h',[H(.1000+.0010*np.sin(a),.0052*np.cos(a),-.0430-.0050*np.sin(a)) for a in np.linspace(0,np.pi,9)],[.0010]*9,[.0010]*9,k=.0003,n=22)
        if w[0]=='brow': [b.ell(H(.0745,w[1]*.0425,zz),(.0018,)*3,k=.0003) for zz in (.0315,.0195)]
        if w[0]=='lip': b.ell(H(.0850,w[1]*.0125,-.0745),(.0018,)*3,k=.0003)
def people(key):
    P=Person(); add=P.add; R=np.random.default_rng(5)
    if key=='h1':                                                        # shaved head bleached, wide headphones, big hoodie. Androgynous
        sk='b07a54'; f=dict(mouthw=1.02,iris='4a3220',brow='3a2418',mouth='8f4b44',jaw=.94,chin=0.9,wide=0.99,cheek=1.12,nose=0.8,nosew=1.12,lips=1.18,open=.98,tilt=7,lash=1.1,browt=1.05,arch=.9,smile=0.55,buzz='d9b56a',slit=1,neck=.92,long=.99)
        j=P2.J(sh=.148,tw=.4); skull(P,sk,f); hoodie(P,j,'3d7a78',in_='2c5a5a'); studs(P,[('helix',1),('ear',-1),('septum',)])
    if key=='h2':                                                        # undercut with a heavy dark top, headphones round the neck, bomber jacket. Man
        sk='d9a77f'; f=dict(mouthw=1.0,iris='2e1f18',brow='17120f',mouth='a8655a',jaw=1.02,chin=1.06,angle=1.15,wide=1.03,cheek=1.05,nose=1.1,nosew=0.92,bridge=.4,lips=.98,open=.84,tilt=8,hood=1.,lash=.7,crease=.5,browt=1.35,arch=.5,smile=0.35,buzz='2a211d',neck=1.10,adam=1)
        j=P2.J(sh=.170,tw=.4); skull(P,sk,f); bomber(P,j,'2f3a34','c8762f','e8e0d0'); cans(P,'2b2b30','8b3a3a'); studs(P,[('ear',1),('ear',-1)])
        h=add('hair','hair','1d1719',1,6000,.0030); h.ell(H(-.016,0,.040),(.089,.066,.084),k=.004); h.ell(H(.0,0,.058-1.),(1.,1.,1.),k=.004,op=-1); h.ell(H(.110,0,.030),(.052,.110,.043),k=.010,op=-1)
        for i in range(30):                                              # the front row: roots on the hairline, up, then back and over
            y0=-.050+.100*(i+.5)/30; hl=.0735-.35*max(0,abs(y0)-.030); x0=.0665-.55*max(0,abs(y0)-.022); w=.0058+.002*R.random(); up=.034+.010*R.random()-.22*abs(y0+.010); s_=.012+.006*R.normal()
            lock(h,[H(x0-.004,y0,hl-.002),H(x0+.010,y0+s_*.3,hl+up*.62),H(x0-.008,y0+s_,hl+up*1.12),H(x0-.040,y0+s_*1.6,hl+up*1.10),H(x0-.066,y0+s_*1.9,hl+up*.86)],[w*.7,w*1.15,w*1.1,w*.9,.0012],[w*.55,w*.75,w*.7,w*.6,.0010],k=.0024)
        for i in range(54):                                              # the rest lies back
            x0=.040-.110*R.random(); y0=-.056+.112*R.random(); w=.0055+.002*R.random(); q=[dome(x0,y0,.0),dome(x0-.014,y0*1.03+.004,.010),dome(x0-.034,y0*1.05+.008,.010),dome(x0-.054,y0*1.02+.010,.002)]; lock(h,q,[w*.7,w*1.1,w,.0012],[w*.55,w*.7,w*.6,.0010],k=.0024)
    if key=='h3':                                                        # box braids with copper cuffs, hoops, denim jacket. Woman
        sk='6f452f'; f=dict(mouthw=1.08,iris='2c1a12',brow='140d0c',mouth='8a3a42',jaw=.92,chin=.90,wide=.97,cheek=1.14,nose=0.72,nosew=1.24,bridge=.4,lips=1.36,open=1.06,ew=1.06,tilt=7,lash=1.6,browt=1.0,arch=1.25,smile=0.8,neck=.77,gloss=1.4,eyeshadow='7a3f2a'); j=P2.J(sh=.138,tw=.4); skull(P,sk,f); denim(P,j,'5f7fa0','f0e4cf'); studs(P,[('hoop',1,.0165),('hoop',-1,.0165),('nose',1)],'e0b04a')
        h=add('hair','hair','1b1415',1,9000,.0032); h.ell(H(-.022,0,.038),(.090,.0745,.082),k=.004); h.ell(H(.102,0,.0),(.082,.080,.078),k=.006,op=-1); hc=add('hair2','hair','a5522c',1,2600,.0032); cu=add('cuffs3','flat','e0b04a',1,500,.0026); i=0
        for ring,(e0,n,L) in enumerate(((62,15,.250),(40,19,.235),(18,17,.215))):
            for k in range(n):
                az=-168+336*(k+.5)/n+4*R.normal(); 
                if abs(az)<(46 if ring==0 else 62 if ring==1 else 82): az=np.sign(az+.01)*((46 if ring==0 else 62 if ring==1 else 82)+R.random()*10)
                q=fall(az,e0+14*(ring==0),L*(1+.12*R.normal()),1.07+.05*(2-ring)+.02*R.random(),wide=2.); b_=hc if (i*7)%5==0 else h; braid(b_,q,.0056+.0006*R.random()); i+=1
                if i%6==0: m=q[3]*.6+q[4]*.4; cu.ell(m,(.0078,.0078,.0052),k=.001)
    if key=='h4':                                                        # locs, some tied up, short beard, wine colored bomber. Man
        sk='4f3123'; f=dict(mouthw=1.06,iris='24150f',brow='0f0a0a',mouth='6d3a38',jaw=1.04,chin=1.06,angle=1.1,wide=1.0,cheek=1.05,nose=0.9,nosew=1.36,bridge=.6,lips=1.26,open=.90,tilt=5,lash=.8,browt=1.35,arch=.7,smile=0.55,neck=1.08,adam=1,stubble=.95,gloss=.4); j=P2.J(sh=.172,tw=.4); skull(P,sk,f); bomber(P,j,'6d2436','2a2024','2c2b30','d9b25a'); studs(P,[('ear',1),('ear',-1),('helix',-1)],'e0b04a')
        h=add('hair','hair','1a1213',1,8600,.0034); h.ell(H(-.020,0,.038),(.090,.074,.082),k=.004); h.ell(H(.100,0,.0),(.082,.088,.078),k=.006,op=-1); h2=add('hair2','hair','7a4a26',1,1800,.0034)
        for k in range(26):                                              # pulled up to a knot
            az=-125+250*(k+.5)/26; q=[on(az,28 if abs(az)>55 else 50,1.0,.002),on(az*.92,62,1.03,.006),H(-.030+.006*R.normal(),.010*np.sin(k),.128)]; braid(h if k%5 else h2,q,.0072,n=14,tip=.9,name='lock')
        for k in range(17): a=k*2.4; q=[H(-.030,0,.126),H(-.030+.030*np.cos(a),.030*np.sin(a),.150+.012*R.random()),H(-.030+.056*np.cos(a),.058*np.sin(a),.128+.020*R.random()),H(-.034+.066*np.cos(a),.068*np.sin(a),.088+.020*R.random())]; braid(h if k%4 else h2,q,.0074,n=16,name='lock')
        for sd in (1,-1):
            for k in range(6): az=sd*(98+13*k); braid(h if k!=2 else h2,fall(az,30,.115+.03*R.random(),1.06),.0072,n=22,name='lock')
        t_=add('tie','flat','d9b25a',1,300,.003); t_.tube('t',[H(-.030+.021*np.cos(a),.021*np.sin(a),.1235) for a in np.linspace(0,2*np.pi,13)],[.0055]*13,[.0050]*13,k=.001,n=30)
    if key=='h5':                                                        # hot pink bob with a blunt fringe, freckles, choker, black jacket. Woman
        sk='e9bfa3'; f=dict(long=0.96,mouthw=0.88,iris='5b7f6a',brow='7a3a4a',mouth='b0344e',jaw=0.84,chin=.84,wide=.98,cheek=1.05,full=1.15,nose=0.6,nosew=0.8,bridge=1.,lips=1.10,open=1.12,ew=1.05,tilt=9,lash=1.8,browt=.75,arch=1.0,smile=0.45,neck=.74,freckle=1,blush=1.3,eyeshadow='8a4a7a',gloss=1.2); j=P2.J(sh=.134,tw=.4); skull(P,sk,f); denim(P,j,'2b2b33','d7d2e0',btn='c9ccd2'); studs(P,[('nose',-1),('hoop',1,.0075),('hoop',-1,.0075),('lip',1)])
        ch=add('choker','flat','17151a',0,500,.0035); ch.tube('c',[(-.020+.0555*np.cos(a),.0480*np.sin(a),1.458-.012*np.cos(a)) for a in np.linspace(0,2*np.pi,17)],[.0065]*17,[.0030]*17,lat=(0,0,1),k=.001,n=44)
        h=add('hair','hair','c23a78',1,8000,.0032); h.ell(H(-.018,0,.040),(.098,.082,.086),k=.004); h.ell(H(.104,0,-.034),(.084,.088,.080),k=.006,op=-1); h.ell(H(.02,0,-1.02),(1.,1.,.985),k=.004,op=-1)
        for k in range(64):
            az=-180+360*(k+.5)/64+2*R.normal(); 
            if abs(az)<52: continue
            q=[on(az*.6,84,1.02,.008),on(az,50,1.05,.010),on(az,12,1.13,.010)]; e=q[-1]; tuck=.92+.03*R.random(); q+=[V3(e[0],e[1]*.985,0)+V3(0,0,e[2]-.074),V3((e[0]-B.HC[0])*tuck+B.HC[0]+.020*(abs(az)<100),e[1]*tuck*.93,e[2]-.142-.016*R.random())]; w=.0098+.002*R.random(); lock(h,q,[w*.5,w,w*1.0,w*.95,.0012],[w*.45,w*.52,w*.50,w*.45,.0010],k=.0022)
        for k in range(19): az=-54+108*(k+.5)/19; w=.0072+.0012*R.random(); lock(h,[on(az*.55,82,1.02,.008),on(az*.95,56,1.05,.010),on(az,30,1.06,.008),on(az+3*R.normal(),4+5*R.random(),1.045,.006)],[w*.5,w,w*1.05,.0016],[w*.45,w*.55,w*.5,.0012],k=.0022)
    if key=='h6':                                                        # broad, beanie, trimmed beard, olive hoodie. Man
        sk='a8714c'; f=dict(iris='3a2517',brow='1a1110',mouth='91534a',jaw=1.12,chin=1.12,angle=1.1,wide=1.07,cheek=1.12,full=1.7,nose=1.08,nosew=1.26,lips=1.05,open=.90,tilt=2,lash=.7,browt=1.5,arch=.45,smile=0.7,neck=1.26,stubble=.5,gloss=.4,buzz='1c1413'); j=P2.J(sh=.184,tw=.4); skull(P,sk,f); hoodie(P,j,'77803f',cord='2a2622',loose=.036,in_='5d6632'); beanie(P,'d08a2e','c07a24',.010); studs(P,[('ear',1),('ear',-1)],'2a2a2e')
        h=add('beard','hair','1c1413',1,5200,.0028); ln=1.
        for y in (1,-1): h.tube('b',[H(.002,y*.0655,-.022),H(.006,y*.0610,-.060),H(.034,y*.0430,-.094),H(.070,y*.012,-.114)],[.0065,.0110,.0150,.0150],[.0060,.0085,.0110,.0120],k=.010,n=24)
        h.ell(H(.076,0,-.108),(.020,.026,.020),k=.012)
        for y in (1,-1): lock(h,[H(.100,y*.002,-.0475),H(.0985,y*.013,-.0495),H(.0895,y*.0255,-.0580),H(.0800,y*.0300,-.0740),H(.0760,y*.0280,-.0900)],[.0038,.0052,.0052,.0050,.0050],[.0030,.0036,.0036,.0036,.0040],k=.004)
        for k in range(34): a=-1+2*(k+.5)/34; y=.050*a; x0=.074-.052*a*a; w=.0046+.0014*R.random(); lock(h,[H(x0+.004,y*.95,-.088-.004*R.random()),H(x0+.012,y*1.02,-.106),H(x0+.010+.004*R.normal(),y*.94,-.124-.010*(1-a*a)-.006*R.random())],[w,w*1.1,.0010],[w*.6,w*.7,.0010],k=.0025)
    if key=='h7':                                                        # big loose curls, headphones on, mustard bomber. Woman
        sk='c98f66'; f=dict(mouthw=1.1,iris='6b4a22',brow='2a1812',mouth='a0423e',jaw=.93,chin=.92,wide=.99,cheek=1.10,nose=1.25,nosew=1.0,bridge=1.4,lips=1.20,open=1.02,ew=1.05,tilt=6,lash=1.5,browt=1.30,arch=1.15,smile=0.95,neck=.78,mole=(-.022,-.052),gloss=1.2); j=P2.J(sh=.140,tw=.4); skull(P,sk,f); bomber(P,j,'c99a2e','3a2c28','8f3b3b','efe2c4'); studs(P,[('ear',1),('ear',-1)],'e0b04a')
        h=add('hair','hair','3a211a',1,12000,.0032); h.ell(H(-.022,0,.042),(.096,.084,.088),k=.004); h.ell(H(.104,0,-.004),(.080,.082,.076),k=.006,op=-1); h2=add('hair2','hair','7d4527',1,3000,.0032)
        for k in range(112):
            z=1-1.32*(k+.5)/112; a=k*2.39996; d=np.degrees(np.arctan2(np.sin(a),np.cos(a))); el=np.degrees(np.arcsin(np.clip(z,-1,1)))
            if abs(d)<58 and el<46: d=np.sign(d+.01)*(60+30*R.random())
            p=on(d,max(el,2),1.0,.004); o=nrm(p-H(-.014,0,.034)); L=.070+.040*R.random()+.040*(el<30); e=p+o*(.040+.016*R.random())+V3(-.006,0,-L*(1.0 if el<50 else .55)); curl(h2 if k%6==0 else h,p,e,.0095+.003*R.random(),2.2+1.2*R.random(),.0052+.0012*R.random(),R.random()*6,out=.012)
        cans(P,'ece6da','2f6f74')
    if key=='h8':                                                        # one side shaved, long lavender hair on the other, brow studs, sherpa denim. Androgynous
        sk='dcae8c'; f=dict(long=1.03,mouthw=0.95,iris='4c5f7a',brow='4a3a4c',mouth='9c5560',jaw=.98,chin=.96,wide=.98,cheek=1.25,nose=1.0,nosew=0.84,bridge=1.1,lips=1.04,open=.92,tilt=8,lash=1.2,browt=1.05,arch=.8,smile=0.3,neck=.86,buzz='6d5a78',slit=0); j=P2.J(sh=.150,tw=.4); skull(P,sk,f); denim(P,j,'3d4f6e','26262b',fur='e6d8bd'); studs(P,[('brow',1),('hoop',1,.0085),('helix',1),('helix',-1),('ear',-1)])
        h=add('hair','hair','9a86c4',1,8600,.0032); h.ell(H(-.018,-.004,.040),(.096,.078,.086),k=.004); h.ell(H(.104,0,-.004),(.080,.084,.076),k=.006,op=-1); h.ell(H(-.01,1.030,.030),(1.,1.,1.),k=.004,op=-1)
        for k in range(58):                                              # everything falls away from the part, over to one side
            u=(k+.5)/58; x0=.060-.150*u; w=.0088+.0022*R.random(); az=-(40+138*u)+3*R.normal(); L=.150+.05*R.random(); r0=dome(x0*.95,.034-.020*abs(u-.4),.002); q=[r0,dome(x0*.95,-.004,.012+.004*R.random()),on(az,40,1.07,.010),on(az,8,1.13,.008)]; e=q[-1]; q+=[e+V3(.004,.002,-L*.5),e+V3(.010*R.normal(),.012,-L)]; lock(h,q,[w*.5,w,w*1.1,w,w*.9,.0012],[w*.45,w*.55,w*.55,w*.5,w*.45,.0010],k=.0025)
        for k in range(8): w=.0066+.001*R.random(); y0=.030-.007*k; lock(h,[dome(.050,y0,.003),H(.078,y0-.010,.104),H(.090,y0-.030,.076),H(.076-.004*k*.5,-.052-.002*k,.034),H(.050,-.071,-.004-.01*R.random())],[w*.6,w,w*1.1,w,.0012],[w*.5,w*.6,w*.55,w*.5,.0010],k=.0022)
    return P
B.people=people
if __name__=='__main__': k,o=sys.argv[1:3]; os.makedirs(o,exist_ok=True); B.build(k,o)
