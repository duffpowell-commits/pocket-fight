"""Hair and clothes. Hair points are given on the first woman's head and carried to each person's own skull by mp()"""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, people as B; from people import V3,Person,ss,vn,lin,nrm; from scipy.interpolate import CubicSpline; from scipy.spatial import cKDTree
DX,DZ=-.022,.238; TO=lambda p: np.c_[-p[:,1]+DX,p[:,0],p[:,2]+DZ]; SK=np.array([0,-.030,1.318]); TIE=np.array([0,.0345,1.3825])
def dress(W,E,v,v2,vc,S_):
    P=Person(); R=np.random.default_rng(W.get('seed',3)); tr=cKDTree(vc); D=v-vc
    def mp(p): d,i=tr.query(np.asarray(p,float),k=12); w=1/(d+.004); return np.asarray(p,float)+(D[i]*w[:,None]).sum(0)/w.sum()
    q=lambda *a: TO(mp(a)[None])[0]
    def lk(p,*a_,tip=.30,**k_):                                            # a lock that ends in a point
        n0=len(p.tubes); B.lock(p,*a_,**k_)
        for t_ in p.tubes[n0:]: u_=np.linspace(0,1,len(t_['w'])); e_=np.clip((1-u_)/tip,0,1)**.75; t_['w']=np.maximum(t_['w']*e_,.0014); t_['h']=np.maximum(t_['h']*e_,.0014); p._c=None
    c=dict(P=P,R=R,q=q,lk=lk,E=E,V=v,S_=S_,W=W,mp=mp,add=lambda *a,**k: P.add(*a,**{'seam':.20,**k}),kx=W.get('kx',1.),ky=W.get('ky',1.)); globals()[W.get('wear','vest')](**c); globals()[W.get('hair','ponytail')](**c)
    P.p=[p for p in P.p if p.b.tubes or p.b.ells]
    if W.get('hoops'): hoops(**c)
    if W.get('glasses'): glasses(**c)
    return P
# ---------------------------------------------------------------- body
def trunk(b,kx,ky,g=0.,k=.03): b.tube('trunk',[(-.006,0,1.00),(.002,0,1.12),(.002,0,1.24),(-.010,0,1.335),(-.024,0,1.402)],[(r+g)*ky for r in (.112,.109,.113,.091,.058)],[(r+g)*kx for r in (.090,.090,.099,.076,.057)],k=k)
def tee(add,kx,ky,S_,band='e2d3bb',**k):
    t=add('tee',k.get('mat','flat'),S_['tee'],0,2600,.0050,fine=.004,band=k.get('stripe','2f3b52')); trunk(t,kx,ky,-.001); t.ell((.020,0,1.462),(.095,.064+.05*(ky-1),.082+.03*(ky-1)),k=.006,op=-1)
    n=add('neckband','flat',band,0,900,.0034,fine=.003); a=1+.35*(ky-1); n.tube('n',[(.066,0,1.372),(.040,.046*a,1.386),(-.008,.066*a,1.410),(-.064,0,1.438),(-.008,-.066*a,1.410),(.040,-.046*a,1.386),(.066,0,1.372)],[.0080]*7,[.0048]*7,lat=(0,0,1),k=.004,n=44); return t
def armline(y,ky,dz=.010,out=0.): z=1.362+y*dz; A=V3(-.018,y*(.119*ky+.004*(ky>1)),z); S1=A+V3(0,y*.010,-.004); El=V3(-.030,y*(.182*ky+out),z-.255); Wr=V3(.026,y*(.170*ky+out),z-.44); return A,S1,El,Wr,[S1+V3(0,-y*.012,.004),S1+V3(0,y*.010,-.030),S1*.55+El*.45+V3(0,y*.010,0),El,Wr]
def arm(sl,b,y,kx,ky,g=.0125,fat=1.,traps=True):
    A,S1,El,Wr,ap=armline(y,ky)
    if traps: b.tube('trap',[V3(-.032,y*.030,1.440),V3(-.030,y*.070*ky**.5,1.410+y*.005),A+V3(0,-y*.016,.002)],[.026+g,.027+g,.032*fat+g],[.024+g,.026+g,.033*fat+g],lat=(1,0,0),k=.045)
    rx=[.028*fat+g,.037*fat+g,.036*fat+g,.034*fat+g,.030+g]; ry=[.022*fat+g,.031*fat+g,.033*fat+g,.032*fat+g,.029+g]; sl.tube('arm',ap,ry,rx,k=.03,n=36,folds=[(.17,.4),(.31,-.5)]); return ap,rx,ry
def ridges(body,P0,Rx,Ry,sd,L):
    """folds: soft cords laid round a sleeve. Each: where along it, how far it climbs, from which angle to which (0 = front, 90 = outside, -90 = armpit), how thick"""
    P0=np.array(P0); u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P0,axis=0),axis=1))]; u/=u[-1]; ax_=CubicSpline(u,P0); rx=CubicSpline(u,Rx); ry=CubicSpline(u,Ry)
    for t0,rise,a0,a1,w in L:
        a=np.radians(np.linspace(a0,a1,9)); s=np.sin(np.linspace(0,1,9)*np.pi)**1.2; t=t0-rise*np.sin(np.linspace(0,1,9)*np.pi/2); sink=.0012+.05*w+.60*w*(1-s); p=[]
        for t_,a_,k_ in zip(t,a,sink): T_=nrm(ax_(t_,1)); o=nrm(np.cross(T_,[1.,0,0])); o=o if o[1]*sd>0 else -o; f_=nrm(np.cross(o,T_)); f_=f_ if f_[0]>0 else -f_; p.append(ax_(t_)+f_*np.cos(a_)*(float(rx(t_))-k_)+o*np.sin(a_)*(float(ry(t_))-k_))
        e=np.maximum(s,.10); body.tube('fold',p,w*1.35*e,w*.95*e,k=.0080,n=26)
FOLDS=[(.150,.070,-95,30,.0100),(.215,.085,-92,52,.0120),(.285,.075,-90,20,.0110),(.345,.060,-85,66,.0115),(.420,.040,-70,30,.0100),(.500,.025,-75,75,.0115),(.560,.000,-80,50,.0105),(.620,-.030,-70,80,.0100)]
def ring(br,ap,rx,ry,t,h=.0060,out=.0010,th=.0030,rise=0.):
    """a band laid round the arm at t"""
    P0=np.array(ap); u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P0,axis=0),axis=1))]; u/=u[-1]; c_=CubicSpline(u,P0); X,Y=CubicSpline(u,rx),CubicSpline(u,ry); T_=nrm(c_(t,1)); o_=nrm(np.cross(T_,[1.,0,0])); f_=np.cross(o_,T_); br.tube('b',[c_(t)+f_*np.cos(a)*(float(X(t))+out)+o_*np.sin(a)*(float(Y(t))+out) for a in np.linspace(0,2*np.pi,25)],[h]*25,[th]*25,lat=tuple(T_),k=.002,n=60)
def strap(add,kx,ky,S_):
    st=add('strap','leather','7a4a2e',0,1500,.0040,fine=.004); st.tube('s',[(-.106*kx,.040,1.200),(-.108*kx,-.020,1.300),(-.092,-.070*ky,1.385),(-.052,-.096*ky,1.424),(.022,-.098*ky,1.402),(.082*kx,-.074*ky,1.335),(.121*kx,-.022,1.255),(.127*kx,.040,1.165),(.112*kx,.096*ky,1.075),(.085*kx,.125*ky,1.010)],[.0125]*10,[.0045]*10,lat=(0,.62,.78),k=.003,n=60)
# ---------------------------------------------------------------- clothes
def vest(P,add,S_,kx,ky,**_):
    g=.0125; tee(add,kx,ky,S_); b=add('jacket','flat',S_['shirt'],0,3400,.0050,fine=.0045); trunk(b,kx,ky,g+.004); sl=add('sleeves','flat',S_['sleeve'],0,8000,.0038,fine=.0060,inkfold=1); br=add('bands','flat',S_['shirt'],0,2200,.0032,fine=.003); b2=add('band2','flat',S_['zip'],0,1100,.0032,fine=.003)
    for y in (1,-1):
        ap,rx,ry=arm(sl,b,y,kx,ky,g); ridges(sl,ap,rx,ry,y,FOLDS)
        for t_ in (.232,.292): ring(br,ap,rx,ry,t_,.0075)
        ring(b2,ap,rx,ry,.262,.0040)
    for y in (1,-1): b.ell((0,y*(1.+.119*ky),1.250),(1.,1.,1.),k=.003,op=-1)               # the vest ends at the armhole, the sleeve starts there
    b.ell((.130*kx,0,1.150),(.112,.056*ky,.620),k=.007,op=-1); b.ell((.030,0,1.470),(.112,.086,.104),k=.008,op=-1); b.ell((.085,0,1.350),(.050,.064,.060),k=.010,op=-1)
    r_=add('collar','rib',S_['rib'],0,2200,.0036,fine=.004); r_.tube('c',[(.090,-.057,1.318),(.070,-.074,1.362),(.026,-.086,1.402),(-.034,-.074,1.434),(-.078,0,1.446),(-.034,.074,1.434),(.026,.086,1.402),(.070,.074,1.362),(.090,.057,1.318)],[.004,.013,.018,.021,.022,.021,.018,.013,.004],[.0075]*9,lat=(0,0,1),k=.005,n=52)
    ah=add('armholes','rib',S_['rib'],0,2000,.0034,fine=.004)              # ribbed edge round each armhole
    for y in (1,-1): A,S1,El,Wr,ap=armline(y,ky); c=V3(-.018,y*(.119*ky),1.337); ah.tube('c',[c+V3(.0545*np.cos(a),y*(.0035-.010*np.cos(a)**2+.004*np.sin(a)),.0560*np.sin(a)-.004) for a in np.linspace(0,2*np.pi,21)],[.0065]*21,[.0052]*21,lat=(0,1,0),k=.002,n=56)
    zp=add('zip','flat',S_['zip'],0,700,.0034)
    for y in (1,-1): zp.tube('z',[(.089*kx,y*.0565*ky,1.318),(.103*kx,y*.0555*ky,1.270),(.113*kx,y*.0555*ky,1.200),(.108*kx,y*.0560*ky,1.080)],[.0034]*4,[.0042]*4,k=.001,n=34)
    strap(add,kx,ky,S_)
def hoodie(P,add,S_,kx,ky,**_):
    """a thick pullover hoodie, headphones round the neck"""
    g=.017; tee(add,kx,ky,S_,band=S_['tee']); b=add('hoodie','flat',S_['shirt'],0,9000,.0040,fine=.0060,inkfold=1); trunk(b,kx,ky,g+.002)
    cf=add('cuffs','rib',S_['rib'],0,900,.004)
    for y in (1,-1): ap,rx,ry=arm(b,b,y,kx,ky,g,fat=1.12); ridges(b,ap,rx,ry,y,FOLDS)
    b.ell((.045,0,1.475),(.080,.062+.03*(ky-1),.094),k=.010,op=-1)
    a=1+.45*(ky-1); h=add('hood','flat',S_['shirt'],0,4200,.0042,fine=.006); h.tube('h',[(.094,-.010,1.338),(.080,-.052*a,1.366),(.026,-.088*a,1.402),(-.048,-.078*a,1.434),(-.094,0,1.436),(-.048,.078*a,1.434),(.026,.088*a,1.402),(.080,.052*a,1.366),(.094,.010,1.338)],[.012,.020,.028,.034,.040,.034,.028,.020,.012],[.013,.016,.020,.024,.030,.024,.020,.016,.013],lat=(0,0,1),k=.012,n=56); h.ell((-.108,0,1.372),(.046,.078*a,.062),k=.030)
    cd=add('cords','flat',S_['rib'],0,900,.0028,fine=.003); tp=add('tips','flat',S_['zip'],0,300,.0026)
    for y in (1,-1): e=(.121*kx,y*(.036+.004*y),1.232+.012*y); cd.tube('c',[(.098,y*.017,1.342),(.114*kx,y*.027,1.310),(.119*kx,y*.033,1.270),e],[.0036]*4,[.0036]*4,k=.001,n=30); tp.tube('t',[e,(e[0]+.001,e[1]+y*.001,e[2]-.022)],[.0044]*2,[.0044]*2,k=.001,n=8)
def flannel(P,add,S_,kx,ky,**_):
    """an open checked overshirt with a soft collar, over a striped tee"""
    g=.0135; tee(add,kx,ky,S_,band=S_['rib'],mat='stripe',stripe=S_['rib']); b=add('shirt','check',S_['shirt'],0,9000,.0040,fine=.0060,inkfold=1,check=S_['sleeve']); trunk(b,kx,ky,g+.004)
    for y in (1,-1): ap,rx,ry=arm(b,b,y,kx,ky,g,fat=1.20); ridges(b,ap,rx,ry,y,FOLDS)
    b.ell((.150*kx,0,1.130),(.135,.060*ky,.560),k=.006,op=-1); b.ell((.030,0,1.478),(.112,.082+.03*(ky-1),.100),k=.008,op=-1); b.ell((.095,0,1.360),(.060,.066*ky,.070),k=.010,op=-1)
    a=1+.45*(ky-1); r_=add('collar','flat',S_['shirt'],0,3000,.0036,fine=.005)
    r_.tube('c',[(.026,-.088*a,1.406),(-.034,-.078*a,1.436),(-.080,0,1.448),(-.034,.078*a,1.436),(.026,.088*a,1.406)],[.018,.021,.022,.021,.018],[.0070]*5,lat=(0,0,1),k=.004,n=40)
    for y in (1,-1): r_.tube('f',[(.024,y*.086*a,1.414),(.062,y*.086*a,1.384),(.080*kx,y*.090*a,1.362),(.096*kx,y*.098*a,1.340)],[.016,.026,.024,.0060],[.0060,.0060,.0055,.0040],lat=(0,1,.35),k=.004,n=26)
    bt=add('buttons','flat',S_['zip'],0,500,.0026)
    for z in (1.285,1.215,1.140): x_=np.interp(z,[1.14,1.285],[.119,.107])*kx; bt.tube('d',[(x_-.003,-.071*ky,z),(x_+.0035,-.071*ky,z)],[.0066]*2,[.0066]*2,k=.001,n=8)
def bomber(P,add,S_,kx,ky,**_):
    """a zipped bomber jacket with a ribbed stand collar, a scarf tucked in"""
    g=.017; tee(add,kx,ky,S_); b=add('jacket','flat',S_['shirt'],0,9000,.0040,fine=.0060,inkfold=1); trunk(b,kx,ky,g+.002)
    for y in (1,-1): ap,rx,ry=arm(b,b,y,kx,ky,g,fat=1.10); ridges(b,ap,rx,ry,y,FOLDS)
    b.ell((.050,0,1.470),(.098,.072,.110),k=.010,op=-1)
    r_=add('collar','rib',S_['rib'],0,2600,.0036,fine=.004); r_.tube('c',[(.110,-.011,1.306),(.082,-.062,1.360),(.026,-.082,1.408),(-.034,-.072,1.440),(-.078,0,1.450),(-.034,.072,1.440),(.026,.082,1.408),(.082,.062,1.360),(.110,.011,1.306)],[.008,.018,.024,.027,.028,.027,.024,.018,.008],[.0085]*9,lat=(0,0,1),k=.005,n=52)
    z_=add('zip','flat',S_['zip'],0,500,.0030); z_.tube('z',[(.112*kx,0,1.300),(.121*kx,0,1.240),(.128*kx,0,1.160),(.124*kx,0,1.080)],[.0036]*4,[.0036]*4,k=.001,n=30)
# ---------------------------------------------------------------- hair
def ponytail(P,q,lk,R,S_,V,**_):
    T=q(*TIE)
    h=P.add('tail','hair',S_['hair'],1,8000,.0025,seam=.28); h2=P.add('streak','hair',S_['hair2'],1,2600,.0025,seam=.28)
    for i in range(44):
        a=i*2.39996; r=(i/44)**.5; ca,sa=np.cos(a)*r*.56,np.sin(a)*r*.56; side=.055+.030*ca; L=.25+.085*R.random()-.03*r; w=.0070+.0022*R.random()
        p0=T+V3(-.004,.010*ca,.010*sa); p1=T+V3(-.026-.024*sa,.026+.020*ca,.044+.018*sa); p2=T+V3(-.050-.040*sa,.080+.032*ca,.050+.024*sa); p3=T+V3(-.054-.046*sa,.132+.036*ca,-.014+.020*sa); p4=T+V3(-.046-.044*sa,.150+.036*ca+.006*np.sin(i),-L*.50); p5=T+V3(-.030-.024*sa+.010*R.normal(),.128+.030*ca,-L)
        lk(h2 if i%4==1 else h,[p0,p1,p2,p3,p4,p5],[w*.55,w,w*1.15,w*1.1,w*.9,.0010],[w*.42,w*.6,w*.65,w*.6,w*.5,.0008],k=.0024)
    t=P.add('tie','cloth','f0c04a',1,500,.0030); d=nrm(T-q(*SK)); u=nrm(np.cross(d,[0,1,0])); w_=np.cross(d,u); t.tube('t',[T+d*.004+.0165*(np.cos(a)*u+np.sin(a)*w_) for a in np.linspace(0,2*np.pi,15)],[.0065]*15,[.0055]*15,k=.001,n=36)
    F1=P.add('frame','hair',S_['hair'],1,2600,.0016,seam=.28); F2=P.add('frame2','hair',S_['hair2'],1,1200,.0016,seam=.28)
    for sx in (1,-1):                                                      # a few big clumps out of the hairline: parted off center, framing the face
        for i,(x0,L,w,hh) in enumerate(((.007,.120,.0078,F1),(.013,.150,.0070,F2 if sx<0 else F1),(.022,.098,.0066,F1),(.034,.070,.0052,F2 if sx>0 else F1))):
            z0=1.3690-.09*max(0,x0-.02); out=.0640+.0020*i
            lk(hh,[q(sx*(x0*.6-.004),-.064+.30*x0,z0+.017),q(sx*(x0-.001),-.095+.30*x0,z0+.018),q(sx*(x0+.0248),-.1090+.45*x0,z0+.004-.006*(i==0)),q(sx*(out-.0066),-.0895+.42*x0,z0-.038),q(sx*out,-.074+.35*x0,z0-.082),q(sx*(out+.0035-.004*(i%2)),-.076+.30*x0,z0-.082-L*.26),q(sx*(out-.0045+.003*(i%2)),-.084+.30*x0,z0-.082-L*.46),q(sx*(out+.0030-.007*(i%2)),-.088+.30*x0,z0-.082-L*.66)],[w*.5,w*1.0,w*1.15,w*1.0,w*.85,w*.66,w*.40,.0009],[w*.40,w*.50,w*.55,w*.5,w*.44,w*.36,w*.26,.0009],k=.0022)
    for i in range(15):                                                    # and wide clumps combed back to the tie, so the top isn't one smooth cap
        a=-1.0+2.0*i/14; x0=.052*np.sin(a); y0=-.1005+.070*(1-np.cos(a)); z0=1.3690+.0035*np.sin(i*2.3)-.020*(1-np.cos(a)); m_=lambda t,up: q(*( (np.array([x0,y0,z0])*(1-t)+TIE*t)+nrm((np.array([x0,y0,z0])*(1-t)+TIE*t)-SK)*up )); w=.0080+.0016*R.random(); lk(h2 if i in (4,11) else h,[m_(.0,.0005),m_(.10,.0085),m_(.45,.0165),m_(.75,.0110),m_(.97,.0015)],[.0016,w*.8,w*1.1,w*.9,w*.5],[.0014,w*.36,w*.42,w*.38,w*.3],k=.0024)
def locs(P,q,lk,R,S_,V,W,**_):
    """short locs that spring from the crown and fall over a close fade"""
    h=P.add('locs','hair',S_['hair'],1,17000,.0024,seam=.28); h2=P.add('locs2','hair',S_['hair2'],1,3600,.0024,seam=.28); n=78; C=np.array([0,-.022,1.330])
    for i in range(n):
        e=np.arcsin(.40+.60*(i+.5)/n); a=i*2.39996+.12*R.normal(); d=np.array([np.sin(a)*np.cos(e),-np.cos(a)*np.cos(e),np.sin(e)]); r0=.078; p0=C+d*np.array([r0*.96,r0*1.10,r0]); out=np.array([d[0],d[1],0]); out=out/max(np.linalg.norm(out),.05); low=1-np.sin(e); front=d[1]<-.35
        L=.062+.030*R.random()+.030*low; L=L if not front else (.030+.014*R.random()+.040*abs(d[0])); up=.026-.012*low; side=np.array([-out[1],out[0],0])*R.normal()*.010
        p1=p0+d*.016+np.array([0,0,.008]); p2=p0+d*.020+out*(.018+.016*low)+np.array([0,0,up])*.6+side*.5; p3=p0+out*(.034+.016*low)+np.array([0,0,-L*.30])+side; p4=p0+out*(.036+.014*low)+np.array([0,0,-L*.80])+side*1.4; w=.0050+.0012*R.random()
        lk(h2 if i%6==2 else h,[q(*p) for p in (p0,p1,p2,p3,p4)],[w*.9,w,w*1.05,w*1.0,w*.85],[w*.9,w,w*1.05,w*1.0,w*.85],k=.0016,tip=.10)
def bob(P,q,lk,R,S_,V,W,**_):
    """chin length, parted on one side, a long fringe swept across"""
    h=P.add('bob','hair',S_['hair'],1,15000,.0026,seam=.28); h2=P.add('bob2','hair',S_['hair2'],1,4200,.0026,seam=.28); px=.022                # the part sits over one eye
    for i in range(15):                                                    # an under layer, wide and close to the head, so no gaps show
        a=-2.75+5.5*i/14
        if abs(a)<.70: continue
        sx=np.sin(a); cy=-np.cos(a); y0=-.060+.085*min(1,abs(a)/2.6); f_=lambda e_,k: q(sx*(.0735+k),-.022+cy*(.092+k),e_); lk(h,[q(px*.75,y0,1.4035-.55*(y0+.030)**2/.09-.004),f_(1.375,-.006),f_(1.335,.003),f_(1.290,.004),f_(1.250,.004),f_(1.228,.000)],[.012,.022,.024,.024,.023,.016],[.005]*6,k=.004,tip=.08,lat=(-sx,-cy,0))
    n=0
    for lay_,(lift,cnt) in enumerate(((.006,26),(.013,24))):
        for i in range(cnt):
            a=-2.62+5.24*(i+.5*lay_+.25)/cnt; sx=np.sin(a); cy=-np.cos(a)                    # round the head: 0 = front
            if abs(a)<.62: continue
            y0=-.082+.105*min(1,abs(a)/2.6); root=np.array([px*.75+.004*np.sign(sx)*1.,y0,0]); z0=1.4035-.55*(y0+.030)**2/.09; root[2]=z0; w=.0125+.002*R.random()
            rad=lambda e_,k: np.array([sx*(.0735+lift+k),-.022+cy*(.092+lift+k),e_]); inn=.010*(1 if lay_ else .4); end=1.226+.012*np.cos(a)*(-1)+.006*R.normal()
            pts=[root,rad(1.385,-.020+.004*lay_),rad(1.345,.004),rad(1.300,.009),rad(1.262,.010),rad(end+.010,.002),rad(end-.006,-.012-inn)]; n+=1
            lk(h2 if n%7==3 else h,[q(*p) for p in pts],[w*.5,w*.95,w*1.15,w*1.15,w*1.1,w*.85,w*.45],[w*.30,w*.42,w*.46,w*.46,w*.46,w*.40,w*.3],k=.0030,tip=.12,lat=(-sx,-cy,0))
    for i in range(9):                                                     # the fringe, combed from the part across the brow and tucked back by the far ear
        t=i/8; w=.0100; x0=px-.002; y0=-.092+.030*t; z0=1.3900+.010*t; far=-1
        lk(h2 if i==5 else h,[q(x0,y0,z0),q(x0-.022,-.1075+.018*t,1.3845+.006*t),q(-.026,-.1120+.024*t,1.3600+.014*t),q(-.052-.002*t,-.0930+.030*t,1.3300+.016*t),q(-.0700-.005*t,-.0700+.028*t,1.3000+.010*t),q(-.0740-.005*t,-.0580+.022*t,1.2700+.002*t),q(-.0680-.004*t,-.0560+.018*t,1.2460-.004*t)],[w*.5,w,w*1.2,w*1.15,w*1.0,w*.8,w*.4],[w*.3,w*.42,w*.46,w*.46,w*.42,w*.36,w*.25],k=.0030,tip=.15)
    for i in range(5):                                                     # the short side
        t=i/4; w=.0092; lk(h,[q(px+.002,-.092+.026*t,1.3900+.010*t),q(px+.018,-.1040+.020*t,1.3810+.008*t),q(.0560,-.0900+.028*t,1.3480+.018*t),q(.0720+.004*t,-.0690+.028*t,1.3080+.012*t),q(.0750+.005*t,-.0590+.024*t,1.2720+.004*t),q(.0690+.004*t,-.0560+.018*t,1.2440-.004*t)],[w*.5,w,w*1.2,w*1.1,w*.9,w*.4],[w*.3,w*.42,w*.46,w*.44,w*.38,w*.25],k=.0030,tip=.15)
def waves(P,q,lk,R,S_,V,W,**_):
    """thick wavy hair pushed back off the face, short at the sides"""
    h=P.add('waves','hair',S_['hair'],1,14000,.0026,seam=.28); h2=P.add('waves2','hair',S_['hair2'],1,3000,.0026,seam=.28)
    def at(x,th,up): t=np.radians(th); k=np.sqrt(max(.12,1-(x/.082)**2)); return q(x,-.022-np.cos(t)*(.0935*k+up),1.318+np.sin(t)*(.0890*k+up))
    n=64
    for i in range(n):
        u=((i*.61803)%1)*2-1; r=i/n; x0=.054*np.sign(u)*abs(u)**.85; th0=33+100*r+10*u*u; sp=52+16*R.random(); w=.0088+.0024*R.random(); ph=R.random()*6.28; hi=(.030-.014*r)*(1-.45*u*u); pts=[]
        for t in np.linspace(0,1,7): wob=np.sin(ph+t*8.5); pts.append(at(x0*(1+.30*t)+.0055*wob*t+.006*t,th0+sp*t,.004+hi*np.sin(np.pi*min(1,.10+t*.86))+.0045*wob*t))
        lk(h2 if i%8==4 else h,pts,[w*.5,w*1.05,w*1.2,w*1.15,w*1.0,w*.8,w*.35],[w*.4,w*.55,w*.6,w*.6,w*.55,w*.45,w*.3],k=.0024,tip=.20)
# ---------------------------------------------------------------- small things
def hoops(P,q,V,**_):
    g=P.add('hoops','flat','e3b24a',1,700,.0016,quiet=1); lob=V[(np.abs(V[:,0])>.066)&(V[:,2]<1.276)&(V[:,2]>1.262)&(np.abs(V[:,1]+.030)<.02)]
    for sx in (1,-1): m=lob[lob[:,0]*sx>0]; e=m[m[:,2].argmin()] if len(m) else np.array([sx*.072,-.03,1.268]); r=.0095; g.tube('h',[TO(np.array([[e[0]+sx*.0010,e[1]+r*np.sin(a),e[2]+.0025-r+r*np.cos(a)]]))[0] for a in np.linspace(0,2*np.pi,17)],[.0012]*17,[.0012]*17,k=.0004,n=44)
def glasses(P,E,W,**_):
    """round wire frames that sit on this person's own nose"""
    g=P.add('glasses','flat',W['glasses'],1,2600,.0017,quiet=1); t=lambda *a: TO(np.array([a],float))[0]; r=.0225
    for e,re_ in E:
        s=np.sign(e[0]); c=(e[0]+s*.0010,e[1]-re_-.0088,e[2]-.0030); g.tube('r',[t(c[0]+r*1.06*np.cos(a),c[1]+.0040*abs(np.cos(a))*(np.cos(a)*s>0),c[2]+r*np.sin(a)) for a in np.linspace(0,2*np.pi,29)],[.0014]*29,[.0014]*29,k=.0004,n=70)
        o=c[0]+s*r*1.06; g.tube('arm',[t(o,c[1]+.0040,c[2]+.004),t(o+s*.0090,c[1]+.0200,c[2]+.0050),t(s*.0755,-.050,c[2]+.0040),t(s*.0770,-.020,c[2]+.0020)],[.0013]*4,[.0013]*4,k=.0004,n=30)
    a,b=[e for e,_ in E]; x=min(abs(a[0]),abs(b[0]))+.0010-r*1.06; y=a[1]-E[0][1]-.0088; z=a[2]+.0020; g.tube('br',[t(x,y,z),t(x*.5,y-.0030,z+.0036),t(0,y-.0036,z+.0044),t(-x*.5,y-.0030,z+.0036),t(-x,y,z)],[.0014]*5,[.0014]*5,k=.0004,n=24)
