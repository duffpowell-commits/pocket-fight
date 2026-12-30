"""Everything a player can put on, for the player maker (Duff, Dec 30 2026: "There a way to add the customizable player?" "Yes, start it").
python3 wardrobe.py OUT [part ...]     parts: heads hair bits eyes tops:vest tops:hoodie tops:flannel tops:jacket base pants shoes
Each part is made once and then fitted to the four heads or the four builds, and to every body size, point for point, so any mix sits on the same shapes the locked four do.
No colors are baked: a sheet only says where ink goes (red) and where the second color goes (green), and every point says which two colors are its own."""
import os,sys,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import clean as C_; from clean import *
WHO=['ponytail','locs','bob','waves']; CFG=[dict(C[k],key=k) for k in WHO]
def save(OUT,name,V,N,uv,F,A,B_,al,wt=None,uv2=None,cols=(),more=()):
    """V: one array of points for each head or build. more: for each size, how far every point moves from there, and its new normal"""
    V=[np.asarray(v) for v in V]; n=len(V[0]); d=dict(uv=uv.astype('<f4'),n=nrm(N).astype('<f4'),f=np.asarray(F).astype('<i4'),c=np.c_[A,B_,np.zeros(n),al].astype('<f4'))
    for i,v in enumerate(V): assert v.shape==(n,3); d[f'v{i}']=v.astype('<f4')
    if uv2 is not None: d['uv2']=uv2.astype('<f4')
    for i,(m,q) in enumerate(more): assert m.shape==(n,3); d[f'm{i}']=m.astype('<f4'); d[f'q{i}']=nrm(q).astype('<f4')
    if wt is None: wt=np.zeros((n,len(FU.BONES))); wt[:,4]=1.
    ix=np.argsort(-wt,1)[:,:4]; ww=np.take_along_axis(wt,ix,1); ww/=ww.sum(1,keepdims=True); d['b']=ix.astype('<i4'); d['w']=ww.astype('<f4'); at={}; raw=b''
    for k,a in d.items(): at[k]=[len(raw),a.size]; raw+=np.ascontiguousarray(a).tobytes()
    open(f'{OUT}/{name}.bin','wb').write(raw); json.dump(dict(nv=n,nf=len(F),fits=len(V),sizes=len(more),at=at,cols=list(cols)),open(f'{OUT}/{name}.json','w')); print(name,'triangles',len(F),flush=True)
def sheet(OUT,name,a): Image.fromarray(np.uint8(np.clip(a,0,1)*255+.5)).save(f'{OUT}/{name}.png')
def cat(M): return np.concatenate(M.V),np.concatenate(M.N),np.concatenate(M.U),np.concatenate(M.A),np.concatenate(M.F),np.concatenate(M.T)
def headwt(t):
    I={n:i for i,n in enumerate(FU.BONES)}; w=np.zeros((len(t),len(FU.BONES))); k=np.clip(t*2,0,1); k2=np.clip(t*2-1,0,1); w[:,I['head']]=1-k; w[:,I['tail0']]=k*(1-k2); w[:,I['tail1']]=k*k2; return w
# ---------------------------------------------------------------- heads
def heads(OUT):
    top=lambda a: np.max([hairline(k,a) for k in HL],0); a=np.r_[ring_a(74),np.pi]; h=rows_h(50); A,Hh=np.meshgrid(a,h); f=quads(len(h),len(a)); hf=Hh.ravel(); keep=~((hf[f]>top(A).ravel()[f]+.016).all(1)); f=f[keep]; Vs=[]
    for c in CFG:
        hd=Head(c); v=hd.at(A,Hh,True); n=hd.N(A,np.clip(Hh,.001,H-.002),True); n0=hd.N(A,np.clip(Hh,.001,H-.002),False); y=np.abs(v[...,1]); fr=(np.cos(A)>.2); calm=.80*fr*np.exp(-((Hh-.085)/.05)**4); n=nrm(n*(1-calm[...,None])+n0*calm[...,None]); n[:,0]=n[:,-1]=nrm(n[:,0]+n[:,-1]); n[0]=nrm(n[0]*.55+V3(0,0,-.75)); al=np.where(fr,1-ss(.0300,.0200,y)*ss(.012,.022,Hh)*ss(.150,.130,Hh),1.)
        k=len(a); cc=v[0].mean(0)+V3(0,0,-.0022); V=np.r_[v.reshape(-1,3),v[0],cc[None]]; N=np.r_[n.reshape(-1,3),n[0],[[0,0,-1.]]]; m=len(h)*k; F=np.r_[f,np.c_[m+np.arange(k-1),m+np.arange(1,k),np.full(k-1,m+k)]]; uv=np.stack([A/(2*np.pi)+.5,Hh/H],-1).reshape(-1,2); uv=np.r_[uv,uv[:k],[[.5,0.]]]; card=np.stack([.5+v[...,1]/(2*CY),1-Hh/CH],-1).reshape(-1,2); card=np.r_[card,card[:k],[[.5,1.]]]; AL=np.r_[al.ravel(),np.ones(k+1)]
        fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); flip=(fn*N[F].mean(1)).sum(1)<0; F=np.where(flip[:,None],F[:,::-1],F); u,g=np.unique(F,return_inverse=True); Vs.append((V[u],N[u],uv[u],card[u],AL[u],g.reshape(-1,3),u))
    assert all(np.array_equal(Vs[0][6],q[6]) for q in Vs)
    for i,q in enumerate(Vs):
        def fuller(v,uv,f,wide):                                   # cheeks and jaw, and what's under the chin; nothing up where the hair, the ears and the glasses sit
            A=(uv[:,0]-.5)*2*np.pi; h=uv[:,1]*H; s_=np.sin(np.abs(A)); fr=ss(2.3,1.5,np.abs(A)); d=f*ss(.112,.056,h)*(.30+.70*s_**2)*fr+wide*ss(.075,.045,h)*ss(.55,1.0,s_)*fr; out=nrm(np.c_[np.cos(A)*.6,np.sin(A),0*A]); return v+out*d[:,None]+np.c_[0*d,0*d,-.7*f*ss(.022,.0,h)*fr]
        more=[]
        for k in SIZES:
            f,w=SIZE[k]['face']; g=q[5]; v2=fuller(q[0],q[2],f,w); fa=lambda v: (lambda n: np.stack([np.bincount(g.ravel(),np.repeat(n[:,j],3),len(v)) for j in range(3)],1))(np.cross(v[g[:,1]]-v[g[:,0]],v[g[:,2]]-v[g[:,0]])); more.append((v2-q[0],q[1]+.7*(nrm(fa(v2))-nrm(fa(q[0])))))
        save(OUT,f'head_{WHO[i]}',[q[0]],q[1],q[2],q[5],0*q[4],0*q[4],q[4],None,q[3],more=more)
    json.dump({k:[float(q) for q in np.maximum(hairline(k,np.linspace(-np.pi,np.pi,65)),0)] for k in HL},open(f'{OUT}/hairlines.json','w'))
# ---------------------------------------------------------------- the face, as weights: how much of each color a spot takes. Colors come later, from the player
class Weights(Card):
    def __init__(s,names): s.w,s.h=int(2*CY*PX),int(CH*PX); s.im=Image.new('L',(8,8)); s.names=names; s.L={n:np.zeros((s.h,s.w),np.float32) for n in names}; s.size=(s.w,s.h)
    def mask(s,p): m=Image.new('L',s.size,0); ImageDraw.Draw(m).polygon(s.xy(p),fill=255); return np.asarray(m,np.float32)/255
    def fill(s,p,c,a=1.,clip=None,blur=0.): s.put(s.mask(p)*255,c,a,clip)
    def put(s,m,c,a=1.,clip=None):
        k=np.asarray(m,np.float32)/255*a; k=k*clip if clip is not None else k
        for n in s.names: s.L[n]*=1-k
        for n,q in c.items(): s.L[n]+=k*q
def eyes_weights(c):
    D=Weights(['ink','white','iris','iris2','brow','lid','shade']); eye_marks(D,c); return D.L
def eye_marks(D,c):
    male=c['sex']; ew,eh,tl=c['eye']; W_=.0205*ew; HH=.0150*eh; EY,EH=.0355,.1010; I_=dict(ink=1.); wh=dict(white=1.)
    def sm(p,n=60): p=np.asarray(p,float); u=np.linspace(0,1,len(p)); return CS(u,p)(np.linspace(0,1,n))
    for s in (1,-1):
        X=lambda p: np.array([(s*(EY+q[0]*W_),EH+q[1]*HH) for q in p]); up=X(sm([(-1.0,-.30),(-.72,.36),(-.18,.82),(.38,.86),(.80,.56+tl),(1.04,.10+tl*2)])); lo=X(sm([(1.04,.10+tl*2),(.78,-.55+tl),(.25,-.98),(-.35,-.92),(-.80,-.62),(-1.0,-.30)])); shape=np.r_[up,lo]; k=D.mask(shape); D.fill(shape,wh); D.fill(np.r_[up,(up-np.array([0,.0052*eh]))[::-1]],dict(lid=1.),1.,k)
        ix=EY*s-s*.0006; iy=EH-.0004; rx,ry=.0110*ew**.5,.0142*(eh*.60+.40); D.fill(ell(ix,iy,rx,ry,p=2.15),I_,1.,k); D.fill(ell(ix,iy,rx*.86,ry*.89,p=2.15),dict(iris=1.),1.,k); D.fill(ell(ix,iy-ry*.36,rx*.66,ry*.46),dict(iris2=1.),1.,k)
        for q in np.linspace(-2.75,-.39,7): D.stroke([(ix+rx*.50*np.cos(q),iy+ry*.50*np.sin(q)),(ix+rx*.80*np.cos(q),iy+ry*.84*np.sin(q))],[.0002,.0005,.0002],dict(iris=1.),.8,k)
        D.fill(ell(ix,iy+ry*.02,rx*.42,ry*.45),I_,1.,k); D.fill(np.r_[up,(up-np.array([0,.0042*eh]))[::-1]],I_,.42,k); D.fill(ell(ix+rx*.36,iy+ry*.38,rx*.30,ry*.25),wh,1.,k); D.fill(ell(ix-rx*.40,iy-ry*.46,rx*.14,ry*.12),wh,1.,k)
        lw=.00185 if not male else .00155; D.stroke(up+np.array([0,.0004]),[.0003,lw*.8,lw*1.15,lw*1.2,lw*1.05],I_); e=up[-1]; D.stroke([e+np.array([-s*.0030,.0016]),e+np.array([s*.0016,.0008]),e+np.array([s*(.0056 if not male else .0026),.0034 if not male else -.0004])],[lw*1.0,lw*.9,.0001],I_)
        if not male: D.stroke([X([(.62,.80)])[0],X([(.62,.80)])[0]+np.array([s*.0050,.0046])],[lw*.8,.0001],I_)
        D.stroke(lo[6:34],[.0002,.0006,.0004,.0001],dict(ink=.85,shade=.15)); D.stroke(X(sm([(-.62,.98),(-.05,1.36),(.50,1.32),(.98,.78+tl)])),[.0001,.00045,.0005,.0001],dict(shade=.55,ink=.45))
        bz=.0262 if not male else .0222; bt=.0014 if not male else .0026; bz=c.get('bz',bz); bt=c.get('bt',bt); D.stroke([(s*(EY-.0195),EH+bz-.0022*(1+male)),(s*(EY-.002),EH+bz+.0032),(s*(EY+.0135),EH+bz+.0024+tl*.004),(s*(EY+.0245),EH+bz-.0040+tl*.012)],[bt*.75,bt*1.25,bt*.95,.0002],dict(brow=1.))
def nose_mouth(c):
    D=Weights(['ink','shade','lip']); male=c['sex']
    for s in (1,-1):
        for i in range(3): x=s*(.0480+.0052*i); D.stroke([(x-.0022,.0715-.0008*i),(x+.0016,.0790-.0008*i)],[.0003,.0009,.0003],dict(lip=.75),.8)
    sh=dict(shade=1.); D.fill(np.c_[np.array([-.0062,-.0025,0,.0025,.0062,.0030,0,-.0030])*(1+.35*male),np.array([.0575,.0562,.0566,.0562,.0575,.0540,.0532,.0540])],sh,.95)
    for s in (1,-1): D.stroke([(s*.0032*(1+.3*male),.0560),(s*.0060*(1+.35*male),.0572)],[.0002,.0007,.0002],dict(ink=.75,shade=.25))
    D.stroke([(.0048*(1+.2*male),.0655),(.0062*(1+.3*male),.0615)],[.0001,.0004,.0001],sh,.8); m=np.array([(-.0170,.0378),(-.0090,.0352),(0,.0348),(.0095,.0356),(.0185,.0392)]); mw=1.0 if male else .94; m[:,0]*=mw; q=CS(np.linspace(0,1,5),m)(np.linspace(0,1,60)); x=np.linspace(-1,1,60); ul=.0040 if not male else .0026; ll=.0056 if not male else .0040
    D.fill(np.r_[q+np.c_[0*x,ul*(1-np.abs(x)**2.2)*(1-.28*np.exp(-(x/.16)**2))],q[::-1]],dict(lip=.85 if not male else .50)); D.fill(np.r_[q,(q-np.c_[0*x,ll*(1-np.abs(x)**2.6)])[::-1]],dict(lip=.68 if not male else .38)); D.stroke(q,[.0003,.0009,.0008,.0009,.0004],dict(ink=.88,lip=.12)); D.stroke([(.0185*mw,.0392),(.0203*mw,.0408)],[.0006,.0001],dict(ink=.8,lip=.2)); D.stroke([(-.0062,.0268),(0,.0258),(.0062,.0268)],[.0001,.0007,.0001],sh,.9); return D.L
CARD=(-.0750,.0750,.0120,.1470)                                   # the part of the card that has anything on it: y from, to, h from, to
def crop(L,names,T=1024):
    x0,x1=[int((q+CY)*PX) for q in CARD[:2]]; y0,y1=[int((CH-q)*PX) for q in (CARD[3],CARD[2])]; return np.stack([np.asarray(Image.fromarray(np.uint8(np.clip(L[n][y0:y1,x0:x1],0,1)*255+.5)).resize((T,T),Image.LANCZOS),float)/255 if n else np.zeros((T,T)) for n in names],-1)
EYES=dict(ponytail=CFG[0],locs=CFG[1],bob=CFG[2],waves=CFG[3],sleepy=dict(sex=0,eye=(1.04,.78,.02),bz=.0236),sharp=dict(sex=0,eye=(1.06,.84,.22),bz=.0240,bt=.0018))
def eyes(OUT):
    for k,c in EYES.items(): L=eyes_weights(c); sheet(OUT,f'eyes_{k}_a',crop(L,['ink','white','iris','iris2'])); sheet(OUT,f'eyes_{k}_b',crop(L,['brow','lid','shade']))
    for k,c in zip(WHO,CFG): L=nose_mouth(c); sheet(OUT,f'mouth_{k}',crop(L,['ink','shade','lip']))
    R=np.random.default_rng(5); D=Weights(['freckle','hair'])
    for i in range(26): y=R.uniform(-.052,.052); h=.0790+.0045*np.cos(y*40)+R.normal()*.0042; D.fill(ell(y,h,*(np.array([.0009,.0008])*R.uniform(.7,1.3)),12),dict(freckle=.75),.9)
    E=Weights(['hair']); E.fill(ell(0,.0205,.0052,.0056),dict(hair=.62)); T=512; u=(np.arange(T)+.5)/T; dg,h_=np.meshgrid(np.abs(u-.5)*360,u*H); hd=Head(CFG[3]); y_=np.abs(hd.at(np.radians(dg),h_,True)[...,1]); top=PC([0,14,26,45,66,80,180],[.0300,.0310,.0370,.0480,.0660,.0980,.0980])(dg); e=ss(.0006,-.0006,h_-top)*(dg<84); e=np.maximum(e,ss(.0006,-.0006,np.abs(h_-(.0465-.28*np.clip(y_-.008,0,1)))-.0030)*(y_<.0205)*(dg<60)); e=np.maximum(e,ss(.0005,-.0005,np.abs(y_-.0225)-.0022)*(h_<.0425)*(h_>.028))
    sheet(OUT,'marks',crop(dict(f=D.L['freckle'],g=E.L['hair']),['f','g',None])); sheet(OUT,'stubble',np.stack([e*.14]*3,-1))
# ---------------------------------------------------------------- hair: the locked four, and four more made of the same locks
HL['crop']=([0,25,48,62,78,98,120,150,180],[.186,.185,.176,.140,.094,.110,.062,.042,.038]); HL['bun']=([0,25,48,66,80,98,120,150,180],[.186,.183,.168,.135,.108,.112,.074,.054,.048]); HL['afro']=HL['locs']; HL['long']=HL['bob']
def h_crop(M,hd):
    cap(M,hd,'crop',.0060,60,18); R=np.random.default_rng(8)
    for ring,(h0,n,o,w) in enumerate(((.231,6,.016,.021),(.214,10,.018,.022),(.192,12,.015,.020))):    # short tousled tufts, all leaning forward a little
        for i in range(n):
            d=(360*(i+.5*(ring%2))/n+180)%360-180
            if ring==2 and abs(d)>150: continue
            f=np.cos(np.radians(d)); hh=h0-(.006 if abs(d)<60 else 0); hl_lock(M,hd,[(d*1.0,min(hh+.010,H-.003),.000),(d*.98+R.normal()*3,hh-.002,o),(d*.95+R.normal()*4,hh-.026,o*1.05),(d*.92+R.normal()*5,hh-.048-.004*f,o*.62)],[w*.6,w*1.05,w,w*.55],.42,i%2 if i%5 else 2,n=9,m=8,root=.4,tip=.7,name='crop')
def h_bun(M,hd):
    cap(M,hd,'bun',.0100); T=on(hd,180,.226,.012)+V3(-.004,0,.012)
    for i in range(7): q=2*np.pi*i/7; e=V3(np.cos(q)*.030,np.sin(q)*.034,0); lock(M,[T+e*.35+V3(0,0,-.010),T+e*1.10+V3(0,0,.006),T+e*1.05+V3(0,0,.030),T+e*.35+V3(0,0,.044),T-e*.3+V3(0,0,.040)],[.010,.017,.018,.014,.006],.62,e/.03+V3(0,0,.4),2 if i==3 else i%2,n=11,m=8,root=.8,tip=.6,name='bun')
    wire(M,[T+V3(np.cos(q)*.024,np.sin(q)*.027,-.004) for q in np.linspace(0,2*np.pi,17)],.0050,1,8,'tie',.8,True)
    for s in (1,-1):
        hl_lock(M,hd,[(s*7,.206,.004),(s*16,.199,.013),(s*34,.176,.014),(s*50,.146,.012),(s*60,.116,.011)],[.009,.015,.016,.012,.005],.34,0,n=12,root=.5); hl_lock(M,hd,[(s*60,.176,.004),(s*70,.148,.011),(s*73,.110,.012),(s*71,.070,.014),(s*69,.040,.017)],[.006,.009,.009,.008,.003],.42,1,n=12,root=.5)
def h_afro(M,hd):
    cap(M,hd,'afro',.0080,40,12); g=(np.sqrt(5)-1)/2; n=46; c=V3(hd.x0-.014,0,hd.z0+.158)
    for i in range(n):                                             # a round cloud of soft puffs, clear of the face and the ears
        z=1-(i+.5)/n*1.62; q=2*np.pi*i*g; r=np.sqrt(max(0,1-z*z)); d=V3(r*np.cos(q),r*np.sin(q),z)
        if d[2]<.18 and d[0]>.30: continue
        if d[2]<-.15 and abs(d[1])>.55 and d[0]>-.35: continue
        p=c+d*V3(.104,.112,.104); blob(M,p,(.030,.034,.034),0,d,(0,.3,1) if abs(d[2])<.9 else (1,0,0),6,9,'afro')
def h_long(M,hd):
    cap(M,hd,'long',.0120,72,18)
    for i,dg in enumerate(np.linspace(88,272,9)):                  # straight down the back, over the collar
        d=(dg+180)%360-180; w=.0290; b=1. if abs(d)>120 else .0; tl=lambda u,b=b: ss(.42,1.,u)*.9+1e-4; p=[on(hd,d*.92,.214,.004),on(hd,d,.188,.016),on(hd,d,.140,.020),on(hd,d,.085,.024)]; e=p[-1]; back=V3(-.030-.020*abs(np.cos(np.radians(d))),0,0); p+=[e+back*.55+V3(0,0,-.050),e+back*1.05+V3(0,-.010*np.sign(d)*(abs(d)<150),-.115),e+back*1.15+V3(0,-.020*np.sign(d)*(abs(d)<150),-.185),e+back*.95+V3(0,-.026*np.sign(d)*(abs(d)<150),-.235-.010*(i%2))]
        lock(M,p,[.015,.025,w,w,w,w*.95,w*.80,w*.45],.34,np.array([hd.N(np.radians(d),np.array(.15),False)]*4),1 if i%4==2 else 2 if i==6 else 0,tail=tl,n=18,m=9,tip=.45,root=.6,name='long')
    for s in (1,-1): hl_lock(M,hd,[(s*4,.212,.004),(s*14,.202,.015),(s*34,.178,.017),(s*52,.146,.016),(s*63,.108,.017),(s*66,.070,.019),(s*68,.040,.022)],[.010,.018,.019,.018,.016,.013,.006],.36,0 if s>0 else 2,n=16,m=9,root=.5,name='fringe')
HAIR.update(crop=h_crop,bun=h_bun,afro=h_afro,long=h_long); HOME=dict(ponytail=0,locs=1,bob=2,waves=3,crop=3,bun=0,afro=1,long=0)
def hairs(OUT):
    for k,fn in HAIR.items():
        V=[]; q=None
        for i,c in enumerate(CFG):
            M=Mesh(); fn(M,Head(c)); a=cat(M); V.append(a[0]); q=a if i==HOME[k] else q
        nm=[]; h_=HAIR[k]; M=Mesh(); fn(M,Head(CFG[HOME[k]])); part=np.concatenate([np.full(len(v),i) for i,v in enumerate(M.V)]); names=[n for n,_ in M.names]; tie=np.isin(part,[i for i,n in enumerate(names) if n=='tie']); puff=np.isin(part,[i for i,n in enumerate(names) if n=='afro']); uv=q[2].copy(); uv[tie]=(.98,.98); uv[puff]=(.98,.98); save(OUT,f'hair_{k}',V,q[1],uv,q[4],np.where(tie,2,0),np.where(tie,2,1),q[3],headwt(q[5]))
    # the one sheet all hair shares: ink strokes (red) and how much of the second color (green)
    T=1024; R=np.random.default_rng(3); S=3; im=np.zeros((T,T,3))
    for i,t in enumerate(TH):
        x0,y0,w,h=[int(round(q*T)) for q in t]; I=Image.new('L',(w*S,h*S),0); G=Image.new('L',(w*S,h*S),(0,41,255)[i]); d=ImageDraw.Draw(I); d2=ImageDraw.Draw(G)
        def st(D,x,a,b,wd,v,bend=.02): q=np.linspace(0,1,40); yy=(a+(b-a)*q)*h*S; xx=(x+bend*np.sin(q*np.pi))*w*S; k=wd*w*S*np.sin(q*np.pi)**.7; D.polygon([(p,r) for p,r in zip(xx-k,yy)]+[(p,r) for p,r in zip((xx+k)[::-1],yy[::-1])],fill=v)
        for x,a,b,wd in ((.30,.10,.42,.018),(.66,.48,.93,.022),(.44,.62,.97,.016)): st(d,x+.04*R.normal(),a,b,wd,158,.03*R.normal())
        for x,a,b,wd in ((.52,.16,.40,.030),(.38,.20,.34,.018)): st(d2,x,a,b,wd,140 if i<2 else 150)
        im[y0:y0+h,x0:x0+w,0]=np.asarray(I.resize((w,h),Image.LANCZOS),float)/255; im[y0:y0+h,x0:x0+w,1]=np.asarray(G.resize((w,h),Image.LANCZOS),float)/255
        if x0+w<T-8: im[y0:y0+h,x0+w:x0+w+4,1]=im[y0:y0+h,x0+w-1:x0+w,1]
    x0,y0,w,h=[int(round(q*T)) for q in TC]; I=Image.new('RGB',(w*2,h*2)); d=ImageDraw.Draw(I)
    for i in range(46): x=(i+.5+.3*R.normal())/46; a=R.uniform(.10,.45); b=a+R.uniform(.25,.5); q=np.linspace(0,1,30); yy=(a+(b-a)*q)*h*2; k=.0022*w*2*np.sin(q*np.pi)**.7; xx=np.full(30,x*w*2); d.polygon(list(zip(xx-k,yy))+list(zip((xx+k)[::-1],yy[::-1])),fill=(158,0,0) if i%4 else (0,128,0))
    im[y0:y0+h,x0:x0+w]=np.asarray(I.resize((w,h),Image.LANCZOS),float)/255; sheet(OUT,'hair',im)
# ---------------------------------------------------------------- small things on a head
def bits(OUT):
    def every(name,fn,cols):
        A=[]
        for c in CFG: M=Mesh(); fn(M,Head(c),c); A.append((cat(M),M))
        q,M=A[0]; col=np.concatenate([np.full(len(v),0 if n!='shade' else 1) for v,(n,_) in zip(M.V,M.names)]); save(OUT,name,[a[0][0] for a in A],q[1],np.full((len(col),2),.98),q[4],col,col,q[3],None,cols=cols)
    def ear(hd,s): p=hd.at(np.radians(s*96),np.array(.088),False); return p+V3(-.004,s*.0035,0),nrm(V3(1,s*.42,0))
    def ears(M,hd,c):
        for s in (1,-1): b,fw=ear(hd,s); blob(M,b,(.0165,.0062,.0275),2,fw,(-.18,0,1),9,12,'ear',.8); blob(M,b+V3(.0025,s*.0050,.003),(.0098,.0030,.0180),3,fw,(-.18,0,1),7,10,'shade',0.)
    def hoops(M,hd,c):
        for s in (1,-1): e=ear(hd,s)[0]+V3(.002,s*.0050,-.0300); wire(M,[e+V3(.0115*np.sin(q),0,-.0100+.0115*np.cos(q)) for q in np.linspace(0,2*np.pi,19)],.0017,1,6,'hoops',.5,True)
    def studs(M,hd,c):
        for s in (1,-1): e=ear(hd,s)[0]+V3(.003,s*.0062,-.0215); blob(M,e,(.0034,.0034,.0034),1,(0,s,0),(0,0,1),6,8,'studs',.5)
    def specs(p,rx,rz):
        def fn(M,hd,c):
            for s in (1,-1):
                cy=s*.0355; pt=lambda q: (lambda u,v: V3(hd.x0+.0975-.0085*np.clip(s*u,0,1)**1.5,cy+rx*u,hd.z0+.1000+rz*v))(np.sign(np.cos(q))*abs(np.cos(q))**(2/p),np.sign(np.sin(q))*abs(np.sin(q))**(2/p)); wire(M,[pt(q) for q in np.linspace(0,2*np.pi,41)],.0021,0,6,'glasses',.35,True); o=pt(0. if s>0 else np.pi); wh=float(hd.w(.102)); wire(M,[o,V3(hd.x0+.062,s*(wh+.003),hd.z0+.102),V3(hd.x0+.010,s*(wh+.0055),hd.z0+.102)],.0019,0,6,'glasses',.35)
            y=.0355-rx+.0008; wire(M,[V3(hd.x0+.0975,y,hd.z0+.104),V3(hd.x0+.1005,0,hd.z0+.1065),V3(hd.x0+.0975,-y,hd.z0+.104)],.0020,0,6,'glasses',.35)
        return fn
    every('ears',ears,['skin','shade']); every('hoops',hoops,['gold']); every('studs',studs,['gold']); every('glasses_round',specs(2.,.0268*1.04,.0268*.96),['frame']); every('glasses_square',specs(5.,.0285,.0205),['frame'])
# ---------------------------------------------------------------- fitting clothes to the four builds
RY=((.112,.102,.098,.108,.088,.056),(.116,.112,.112,.120,.100,.058)); RX=((.092,.084,.082,.094,.074,.055),(.092,.090,.092,.100,.078,.056)); RZ=[.900,1.00,1.12,1.24,1.335,1.402]; EASE=.0125*.85
def armaxis(ky,z): P=[W.armline(1,ky)[i] for i in (1,2,3)]; zz=[p[2] for p in P][::-1]; return np.stack([np.interp(z,zz,[p[i] for p in P][::-1]) for i in (0,1)],-1)
def fit_top(v,a,b,wa):
    """from build a to build b: the trunk by its own girth, the arms moved whole"""
    x,y,z=v.T; r=lambda T,c,k: np.interp(z,RZ,[(q+EASE)*c[k] for q in T[c['sex']]]); cx=np.interp(z,[.9,1.12,1.24,1.335,1.402],[-.006,.002,.002,-.010,-.024]); t=np.c_[cx+(x-cx)*r(RX,b,'kx')/r(RX,a,'kx'),y*r(RY,b,'ky')/r(RY,a,'ky'),z]; s=np.sign(y); d=armaxis(b['ky'],z)-armaxis(a['ky'],z); m=np.c_[x+d[:,0],y+s*d[:,1],z]; return t*(1-wa[:,None])+m*wa[:,None]
LOOSE=dict(ponytail=.93,locs=1.04,bob=.99,waves=.95)
def legaxis(ky,z): P=FU.LEG(1,ky); zz=[p[2] for p in P][::-1]; return np.interp(z,zz,[p[0] for p in P][::-1]),np.interp(z,zz,[p[1] for p in P][::-1])
def fit_leg(v,a,b,grow=1.):
    x,y,z=v.T; s=np.tanh(y/.006); ax,ay=legaxis(a['ky'],z); bx,by=legaxis(b['ky'],z); kb=((b['kx']*b['ky'])/(a['kx']*a['ky']))**.5; lo=LOOSE[b['key']]/LOOSE[a['key']]; g=np.interp(z,[.085,.47,.66,.85],[lo,lo,lo*kb,kb]); g=1+(g-1)*grow; u=np.abs(y); L=np.c_[bx+(x-ax)*g,s*np.maximum(by+(u-ay)*g,0),z]; S=np.c_[-.010+(x+.010)*b['kx']/a['kx'],y*b['ky']/a['ky'],z]; k=ss(.80,.93,z)[:,None]; return L*(1-k)+S*k
# ---------------------------------------------------------------- body sizes (Duff, Dec 30 2026: "Yes, add body sizes")
# One field moves everything on a body: skin, shirt, coat, waistband. It moves a point outward by the same amount however many layers lie under it,
# so nothing that was inside ends up outside. How far out: trunk (sides, belly and chest, back) by height, arms and legs by how far along. Metres.
SIZES=['average','curvy','broad','heavy']
ZT=[.78,.86,.95,1.03,1.12,1.22,1.30,1.36,1.41,1.47,1.54]; ZA=[1.36,1.24,1.112,1.00,.922]; ZL=[.85,.66,.47,.30,.085]
SIZE=dict(
 average=dict(side=[.018,.020,.018,.016,.014,.014,.012,.008,.004,.002,0],front=[.010,.016,.022,.022,.018,.016,.010,.004,.002,0,0],back=[.014,.014,.010,.010,.012,.012,.010,.006,.003,.001,0],
  shoulder=.010,arm=[.006,.007,.004,.004,.002],hand=1.01,hip=[.007,.005,.003],leg=[.008,.010,.006,.008,.003],face=(.0020,0)),
 curvy=dict(side=[.036,.040,.026,.008,.004,.012,.010,.006,.002,0,0],front=[.014,.016,.012,.008,.012,.032,.018,.004,0,0,0],back=[.036,.032,.014,.004,.006,.008,.006,.004,0,0,0],
  shoulder=.006,arm=[.008,.009,.005,.004,.001],hand=1.0,hip=[.012,.006,.002],leg=[.018,.024,.010,.010,.003],face=(.0022,0)),
 broad=dict(side=[.012,.012,.012,.016,.026,.040,.040,.028,.014,.008,.003],front=[.008,.010,.012,.014,.018,.028,.022,.010,.005,.003,0],back=[.010,.010,.010,.012,.020,.028,.026,.016,.008,.004,0],
  shoulder=.036,arm=[.016,.020,.010,.013,.006],hand=1.07,hip=[.006,.006,.008],leg=[.008,.014,.008,.012,.005],face=(.0010,.0030)),
 heavy=dict(side=[.045,.052,.058,.060,.052,.044,.034,.022,.012,.008,.004],front=[.030,.060,.088,.092,.074,.056,.034,.016,.008,.006,0],back=[.034,.036,.030,.028,.032,.036,.030,.020,.012,.008,.002],
  shoulder=.030,arm=[.020,.024,.014,.014,.006],hand=1.05,hip=[.020,.014,.010],leg=[.026,.034,.020,.024,.008],face=(.0088,.0010)))
for k,g in dict(average=1.5,curvy=1.40,broad=1.30,heavy=1.36).items():             # drawn first, then pushed until each reads as its own shape from across the meadow
    for q in ('side','front','back','arm','hip','leg'): SIZE[k][q]=[round(v*g,4) for v in SIZE[k][q]]
    SIZE[k]['shoulder']*=g; SIZE[k]['face']=tuple(v*g for v in SIZE[k]['face'])
def bigger(v,c,k,wa,leg,rigid):                                    # rigid: 1 = a bag, moved whole; 3 = its strap; 2 = the T-shirt, which stays well inside the coat where nobody sees it
    z=SIZE[k]; x,y,h=v.T; at=lambda Z,T,q=h: PC(Z if Z[0]<Z[-1] else Z[::-1],T if Z[0]<Z[-1] else T[::-1])(np.clip(q,min(Z),max(Z))); s=np.tanh(y/.006)
    R=lambda T,q: np.interp(h,RZ,[a*c[q] for a in T[c['sex']]]); cx=np.interp(h,[.9,1.12,1.24,1.335,1.402],[-.006,.002,.002,-.010,-.024]); u,w=x-cx,y; r=np.hypot(u,w)+1e-9; k_=np.minimum(np.hypot(u/R(RX,'kx'),w/R(RY,'ky')),1.); sn=w/r; cs=u/r; d=at(ZT,z['side'])*sn**2+np.where(cs>0,at(ZT,z['front']),at(ZT,z['back']))*cs**2; d=d*.90-.0015*ss(.80,.90,h) if leg else d; d=np.where(rigid==2,d*(1-.75*ss(.50,.80,np.abs(sn))*ss(1.10,1.20,h)*ss(1.40,1.36,h))-.0020*ss(.35,.6,np.abs(sn)),d); t=np.c_[x+cs*d*k_,y+sn*d*k_,h]
    A=armaxis(c['ky'],h); u,w=x-A[:,0],np.abs(y)-A[:,1]; r=np.hypot(u,w)+1e-9; d=at(ZA,z['arm'])*np.minimum(r/.040,1); W_=W.armline(1,c['ky'])[3]; hk=ss(W_[2]+.012,W_[2]-.020,h); g=1+(z['hand']-1)*hk; d=d*(1-hk); a=np.c_[A[:,0]+u*g+u/r*d,np.sign(y)*(A[:,1]+w*g+w/r*d+z['shoulder']),W_[2]+(h-W_[2])*np.where(h<W_[2],g,1)]
    o=t*(1-wa[:,None])+a*wa[:,None]
    if leg:
        ax,ay=legaxis(c['ky'],h); u,w=x-ax,np.abs(y)-ay; r=np.hypot(u,w)+1e-9; d=at(ZL,z['leg'])*np.minimum(r/.050,1); l=np.c_[x+u/r*d,s*np.maximum(np.abs(y)+w/r*d+at([.085,.47,.85],z['hip'][::-1]),0),h]; q=ss(.80,.93,h)[:,None]; o=l*(1-q)+t*q
    if (rigid==3).any(): m=rigid==3; q=ss(1.045,.975,h[m])[:,None]*(y[m]>0)[:,None]; o[m]=o[m]*(1-q)+(v[m]+V3(0,PC(ZT,z['side'])(.93),0))*q    # a strap ends where the bag is
    if (rigid==1).any(): o[rigid==1]=v[rigid==1]+V3(0,PC(ZT,z['side'])(.93),0)
    return o
def sized(v,n,c,wa,leg=False,rigid=None):
    out=[]; rigid=np.zeros(len(v),int) if rigid is None else rigid; e=.0008
    for k in SIZES: f=lambda q: bigger(q,c,k,wa,leg,rigid); J=np.stack([(f(v+np.eye(3)[i]*e)-f(v-np.eye(3)[i]*e))/(2*e) for i in range(3)],2); J=J+np.eye(3)*1e-4; out.append((zw(f(v))-zw(v),nrm(np.linalg.solve(J.transpose(0,2,1),n[...,None])[...,0])))
    return out
def stitch(P,c,OUT,name,cols,T,fit,wname=lambda n:n,TRIS={},leg=False):
    """mesh, unwrap and draw one group of pieces. cols: piece name -> (its color, its second color)"""
    VV=[];FF=[];K=[];NN=[];o=0
    for i,p in enumerate(P.p):
        p.tris=TRIS.get(p.name,p.tris); b=p.b; q=np.concatenate([np.r_[t['Q']-np.maximum(t['w'],t['h'])[:,None],t['Q']+np.maximum(t['w'],t['h'])[:,None]] for t in b.tubes]+[np.array([z['c']-z['r'].max(),z['c']+z['r'].max()]) for z in b.ells if z['op']>0]); v,g=b.mesh(q.min(0)-.02,q.max(0)+.02,min(p.vox,.0042)); v,g=FU.BK.big(v,g)
        me=bpy.data.meshes.new('p'); me.from_pydata(v,[],g); ob=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(ob); [x.select_set(False) for x in bpy.context.scene.objects]; bpy.context.view_layer.objects.active=ob; ob.select_set(True); m=ob.modifiers.new('d','DECIMATE'); m.ratio=min(1,p.tris/len(g)); bpy.ops.object.modifier_apply(modifier='d'); v=FU.BK.co(ob).astype(float); g=np.array([q.vertices[:] for q in me.polygons]); bpy.data.objects.remove(ob)
        e=.0030; n=nrm(np.stack([B.dist(b,v+np.eye(3)[k]*e)-B.dist(b,v-np.eye(3)[k]*e) for k in range(3)],1)); fn=np.cross(v[g[:,1]]-v[g[:,0]],v[g[:,2]]-v[g[:,0]]); g=g if (fn*n[g].mean(1)).sum()>0 else g[:,::-1]; VV.append(v); NN.append(n); FF.append(g+o); K.append(np.full(len(g),i)); o+=len(v)
    V=np.concatenate(VV); F=np.concatenate(FF); K=np.concatenate(K); N=np.concatenate(NN); vi,uv,g=B.unwrap(V,F); pid=-np.ones((T,T),np.int32); bc=np.zeros((T,T,3),np.float32); B.raster(uv.astype(float),g,T,pid,bc); yy,xx=np.where(pid>=0); fi=pid[yy,xx]; w=bc[yy,xx][...,None]; pos=(V[vi][g[fi]]*w).sum(1); nn=nrm((N[vi][g[fi]]*w).sum(1)); L,G=C_.marks(P,pos,nn,K[fi],c); ind=distance_transform_edt(pid<0,return_distances=False,return_indices=True); im=np.zeros((T,T,3)); im[yy,xx,0]=L; im[yy,xx,1]=G; sheet(OUT,name,im[ind[0],ind[1]])
    n=len(vi); wt=np.zeros((n,len(FU.BONES))); A=np.zeros(n); B_=np.zeros(n); pal=[]; rigid=np.zeros(n,int)
    def slot(q):
        if q not in pal: pal.append(q)
        return pal.index(q)
    for i,p in enumerate(P.p):
        m=np.unique(g[K==i]); wt[m]=FU.weights(c['key'],wname(p.name),V[vi][m]); a,b=cols(p.name); A[m]=slot(a); B_[m]=slot(b); rigid[m]=1 if p.name in('bag','buckle') else 2 if p.name=='tee' else 3 if p.name=='strap' else 0
    arm=wt[:,5:11].sum(1); v=V[vi]; X=[zw(v if q is c else fit(v,c,q,arm)) for q in CFG]; save(OUT,name,X,N[vi],uv,g,A,B_,np.ones(n),wt,cols=pal,more=sized(v,N[vi],c,0*arm if leg else arm,leg,rigid))
def only(P,names): Q=type(P)(); Q.p=[p for p in P.p if p.name in names]; Q.info=P.info; return Q
LEGS={'trousers','shoes','soles','laces'}; SKIN={'neck','hands'}
TOPS=dict(vest=(0,dict(tee='tee',neckband='trim',jacket='main',sleeves='cream',bands='main',band2='gold',collar='dark',armholes='dark',zip='gold',strap='leather',bag='leather',buckle='gold',hemcuffs='dark')),
 hoodie=(1,dict(hoodie='main',hood='main',cords='cream',tips='steel',hemcuffs='cream',hem='cream',cuffs='cream')),
 flannel=(2,dict(tee='tee',neckband='navy',shirt='main',collar='main',buttons='tee',hemcuffs='dark')),
 jacket=(3,dict(tee='tee',neckband='trim',jacket='main',collar='dark',zip='gold',hemcuffs='dark',hem='dark')))
SECOND=dict(tee='navy',shirt='light')
def tops(OUT,k):
    i,m=TOPS[k]; c=CFG[i]; P=only(garments(WHO[i],c),set(m)); stitch(P,c,OUT,'top_'+k,lambda n:(m[n],SECOND.get(n,m[n])),2048,fit_top)
def base(OUT):
    c=CFG[1]; P=only(garments('locs',c),SKIN)
    def fit(v,a,b,wa): z=v[:,2]; t=fit_top(v,a,b,wa); k=b['neck']/a['neck']; cx=np.interp(z,[1.40,1.45,1.52],[-.026,-.017,-.008]); n=np.c_[cx+(v[:,0]-cx)*k,v[:,1]*k,z]; q=(ss(1.385,1.425,z)*(wa<.5))[:,None]; return t*(1-q)+n*q
    stitch(P,c,OUT,'base',lambda n:('skin','shade'),1024,fit,lambda n:'skin' if n=='neck' else n)
def legpiece(kind):
    """trousers in four cuts, on the second man's build"""
    c=CFG[1]; ky,kx=c['ky'],c['kx']; P=garments('locs',c)
    if kind=='jeans': return only(P,{'trousers'}),{'trousers':2300}
    Q=type(P)(); t=Q.add('trousers','flat','4a4f45',0,2300,.0050); kb=(kx*ky)**.5; t.tube('seat',[(-.006,0,.965),(-.008,0,.900),(-.012,0,.830)],[.098*ky,.107*ky,.104*ky],[.080*kx,.089*kx,.088*kx],k=.03)
    for y in (1,-1):
        H_,K_,A_=FU.LEG(y,ky); p=[H_+V3(0,-y*.010,-.010),H_*.5+K_*.5+V3(.012,0,0),K_,K_*.5+A_*.5+V3(-.016,0,0),A_+V3(0,0,.045)]
        if kind=='wide': r=[.080,.078,.070,.070,.074]; t.tube('arm',[*p[:4],A_+V3(0,0,.010)],[q*.96*(kb if i<2 else 1) for i,q in enumerate(r)],[q*(kb if i<2 else 1) for i,q in enumerate(r)],k=.03,n=40)
        elif kind=='joggers': r=[.079,.076,.061,.056,.044]; t.tube('arm',[*p[:4],A_+V3(0,0,.085)],[q*.95*(kb if i<2 else 1) for i,q in enumerate(r)],[q*(kb if i<2 else 1) for i,q in enumerate(r)],k=.03,n=40)
        else: r=[.082,.080,.080]; t.tube('arm',[p[0],p[1],K_+V3(.004,0,.050)],[q*.96*kb for q in r],[q*kb for q in r],k=.03,n=30)
    T_=dict(wide=2200,joggers=1900,shorts=1300)
    if kind=='joggers':
        f=Q.add('ribs','rib','4a4f45',0,320,.0042)
        for y in (1,-1): A_=FU.LEG(y,ky)[2]; f.tube('c',[A_+V3(0,0,.090),A_+V3(0,0,.044)],[.0410,.0385],[.0430,.0405],k=.004)
    if kind=='wide': t.ell((0,0,.098-3.),(3.,3.,3.),k=.003,op=-1)
    if kind=='shorts':
        t.ell((0,0,.500-3.),(3.,3.,3.),k=.003,op=-1); s=Q.add('shins','skin','7d4a34',0,1300,.0042)
        for y in (1,-1): H_,K_,A_=FU.LEG(y,ky); s.tube('leg',[H_*.35+K_*.65,K_+V3(.004,0,0),K_*.62+A_*.38+V3(-.012,0,0),K_*.25+A_*.75+V3(-.006,0,0),A_+V3(0,0,.010)],[.054,.046,.048,.034,.030],[.058,.050,.053,.038,.034],k=.02,n=36)
    return Q,dict(trousers=T_[kind],ribs=320,shins=1300)
def pants(OUT):
    for k in ('jeans','wide','joggers','shorts'): P,t=legpiece(k); stitch(P,CFG[1],OUT,'pants_'+k,lambda n:(dict(trousers='main',ribs='dark',shins='skin')[n],dict(trousers='main',ribs='dark',shins='skin')[n]),1024,lambda v,a,b,w:fit_leg(v,a,b,1. if k in('jeans',) else .5),lambda n:'trousers',t,leg=True)
def shoes(OUT):
    ky=1.; at=lambda v,a,b,w: np.c_[v[:,0],v[:,1]+np.sign(v[:,1])*(legaxis(b['ky'],np.array([.085]))[1]-legaxis(a['ky'],np.array([.085]))[1]),v[:,2]]; CO=dict(shoes='main',soles='sole',laces='lace',toe='sole',strap='lace')
    P=only(garments('locs',CFG[1]),{'shoes','soles','laces'}); stitch(P,CFG[1],OUT,'shoes_sneakers',lambda n:(CO[n],CO[n]),512,at,lambda n:'shoes',leg=True)
    for kind in ('boots','slipons'):
        Q=type(P)(); s=Q.add('shoes','flat','000000',0,1200,.0042); so=Q.add('soles','flat','000001',0,460,.0042); lc=Q.add('laces','flat','000002',0,320,.0030); up=.150 if kind=='boots' else .088
        for y in (1,-1):
            A_=FU.LEG(y,ky)[2]; q=lambda x,o,z: V3(A_[0]+x,A_[1]+y*o,z); f=1.08 if kind=='boots' else .98
            s.tube('shaft',[q(.002,0,up),q(.004,0,.085),q(.016,0,.055)],[.0355*f,.036*f,.040],[.0385*f,.039*f,.048],k=.02); s.tube('foot',[q(-.040,0,.046),q(.040,.002,.050),q(.100,.006,.044),q(.140,.008,.036)],[.036*f,.040*f,.045*f,.036*f],[.036,.038,.033*f,.024*f],lat=(0,1,0),k=.025); s.ell(q(.004,0,up+.060),(.031,.028,.072),k=.006,op=-1); s.ell((A_[0]+.05,A_[1],-.5+.018),(.5,.5,.5),k=.002,op=-1)
            th=.018 if kind=='boots' else .012; so.tube('s',[q(-.052,0,th),q(.040,.002,th),q(.105,.006,th),q(.152,.008,th+.002)],[.038,.045,.049,.036],[th+.001]*4,lat=(0,1,0),k=.004); so.ell((A_[0]+.05,A_[1],-.5),(.5,.5,.5),k=.002,op=-1)
            if kind=='boots':
                for i in range(5): x=.046+.010*i-(.020 if i<2 else 0)+(.006*max(0,i-2)); z=.128-.0165*i; lc.tube('l',[q(x-.004,-.020,z-.003),q(x+.0005,.002,z+.0040),q(x-.004,.022,z-.003)],[.0036]*3,[.0034]*3,k=.001,n=8)
            else: lc.tube('l',[q(.036,-.034,.074),q(.052,0,.0885),q(.036,.036,.074)],[.012,.013,.012],[.0040]*3,lat=(1,0,-.4),k=.002,n=14)
        stitch(Q,CFG[1],OUT,'shoes_'+kind,lambda n:(CO[n],CO[n]),512,at,lambda n:'shoes',leg=True)
def bones(OUT):
    out=[]
    for k,c in zip(WHO,CFG): J=[zw(q) for q in FU.rig(k)]; hd=Head(c); T=on(hd,180,.196,.012); J[17]=T; J[18]=T+V3(-.095,0,-.06); out.append(dict(pos=[[float(q) for q in p] for p in J],scale=c['s']))
    sz=[]
    for k in SIZES:
        q=SIZE[k]; m=np.zeros((len(FU.BONES),3))
        for i,n in enumerate(FU.BONES): g=1 if 'L' in n else -1; m[i,1]=g*q['shoulder'] if n[:3]=='arm' else g*q['hip'][int(n[-1])] if n[:3]=='leg' else 0
        sz.append(m.tolist())
    json.dump(dict(names=FU.BONES,parents=FU.PAR,builds=out,who=WHO,sizes=SIZES,moves=sz),open(f'{OUT}/bones.json','w'))
if __name__=='__main__':
    OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True); todo=sys.argv[2:]
    for k,c in zip(WHO,C.values()): who.WHO[k].update(kx=c['kx'],ky=c['ky'])
    for t in todo:
        n,_,a=t.partition(':'); dict(heads=heads,hair=hairs,bits=bits,eyes=eyes,tops=tops,base=base,pants=pants,shoes=shoes,bones=bones)[n](*([OUT,a] if a else [OUT]))
