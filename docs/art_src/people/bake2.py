"""Bake the girl for the game's look: skin from the shaped base head, hair and clothes sculpted round it. python3 bake.py OUT"""
import sys,os,json; sys.path[:0]=['/home/user/wm/human','/home/user/wm/inkgen']
import girl2 as GL, people4 as P4; from lib import *; import people as B, people3 as P3, people2 as P2; from people import V3,Person,ss,vn,lin,nrm; from scipy.ndimage import map_coordinates,distance_transform_edt; from PIL import Image
DX,DZ=-.022,.238; TO=lambda p: np.c_[-p[:,1]+DX,p[:,0],p[:,2]+DZ]; FR=lambda q: np.c_[q[:,1],-(q[:,0]-DX),q[:,2]-DZ]
rb=lambda d,w,a=.00025: ss(w+a,w-a*.3,np.abs(d)); mx=lambda c,h,w: c*(1-w[:,None])+(lin(h) if isinstance(h,str) else h)*w[:,None]
S_=dict(skin='c39474',lip='b25f52',hair='5a3029',hair2='d0713f',iris='7a4a1c',brow='2a1816',shirt='2f7f86',sleeve='efe0c2',rib='1f4d57',tee='f3e9d8',zip='e3b24a')
TIE=np.array([0,.0345,1.3825])                                                               # where the ponytail is held: high on the back of the crown
SK=np.array([0,-.030,1.318])
def hairline(p):
    """signed distance-ish: >0 where hair grows. Rounded front, soft corners, a sideburn in front of the ear, behind the ear down to the nape"""
    x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]; front=1.3680-.0095*np.clip(x/.046,0,1.3)**2.2; a=z-front; side=(y+.0755+.30*np.clip(z-1.330,0,1)); b=np.minimum(side*.9,z-1.296); burn=np.minimum.reduce([(y+.0600),z-1.283-.0*x,-(y+.0390)]); c=np.minimum(y+.0170-.80*np.clip(1.300-z,0,1),z-1.232-.35*np.clip(.05-y,0,1)*1.0)
    ear=np.hypot(y+.0300,(z-1.291)/2.4)-.0135; a_=np.minimum(a,.02); b_=np.minimum(b,.02); ab=(a_+b_+np.sqrt((a_-b_)**2+.011**2))/2; h=np.maximum.reduce([ab,np.minimum(burn,.006),np.minimum(c,.02)]); return np.where(z>1.322,h,np.minimum(h,ear))
def curv(V,F,N):
    n=len(V); A=np.zeros((n,3)); w=np.zeros(n)
    for a,b in ((0,1),(1,2),(2,0)): np.add.at(A,F[:,a],V[F[:,b]]); np.add.at(A,F[:,b],V[F[:,a]]); np.add.at(w,F[:,a],1); np.add.at(w,F[:,b],1)
    L=A/np.maximum(w,1)[:,None]-V; e=np.linalg.norm(V[F[:,0]]-V[F[:,1]],axis=1).mean(); return (L*N).sum(1)/e
def ao(V,F,N,dist=.03,n=40,only=None):
    from mathutils.bvhtree import BVHTree; from mathutils import Vector; t=BVHTree.FromPolygons([Vector(v) for v in V],[tuple(int(i) for i in f) for f in F]); r=np.random.default_rng(1); D=nrm(r.normal(size=(n,3))); o=np.zeros(len(V))
    for i in (range(len(V)) if only is None else only):
        d=D*np.sign(D@N[i])[:,None]; p=Vector(V[i]+N[i]*.0006); o[i]=np.mean([t.ray_cast(p,Vector(q),dist)[0] is None for q in d])
    return o
def skin():
    o,E=GL.head(); m=o.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=1; dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    n=len(me.vertices); v=np.empty(n*3,np.float32); me.vertices.foreach_get('co',v); v=v.reshape(-1,3).astype(float); f=np.array([p.vertices[:] for p in me.polygons]); uv=np.zeros(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); ls=np.array([p.loop_start for p in me.polygons]); fuv=uv[ls[:,None]+np.arange(3)]
    N=B.nrms(v,f); fc=v[f].mean(1); 
    if (N*(v-np.array([0,-.03,1.29]))).sum(1).mean()<0: f=f[:,::-1]; fuv=fuv[:,::-1]; N=-N
    w=np.linspace(0,1,2); z_=v[:,2]; bx=(z_<1.268)&(z_>1.185)&(np.abs(v[:,0])<.050)&(v[:,1]>-.135)&(v[:,1]<-.015); hid=np.zeros(len(v),bool); I=np.where(bx)[0]; fs=np.isin(f,I).any(1)|True; hid[I]=ao(v,f,N,dist=.5,n=48,only=I)[I]<=.0; k=hid[f].all(1); print('hidden faces removed',k.sum()); f,fuv=f[~k],fuv[~k]           # the inside of the mouth
    h=hairline(v); t=ss(.0,.013,h); lift=.0062*t+.0010*t*vn(v,90.,4); v2=v+N*lift[:,None]; return v2,f,fuv,E,v
def paint_skin(pm,nm,uvm,at,E):
    """pm = on the base head's own coordinates before the hair was raised"""
    n=len(pm); x,y,z=pm.T; ax=np.abs(x); c=np.tile(lin(S_['skin']),(n,1)); lumk=lambda c0,h,w: (lambda t: c0*(1-w[:,None])+t*w[:,None])(lin(h)*(c0@[.3,.59,.11])[:,None]/float(lin(h)@[.3,.59,.11])); line=np.zeros(n); pen=np.zeros(n); shd=np.zeros(n); hil=np.zeros(n)
    fr=y<-.045; ld=nrm(V3(.60,-.66,.46)); nf=np.c_[-nm[:,1],nm[:,0],nm[:,2]] if BASEN else nm; lit=nf@ld; sh=np.zeros(n); c=c*(1-sh[:,None])+c*np.array([.74,.52,.56])*sh[:,None]
    nz=nm[:,2]; pen=pen*1.
    g_=.0026; a_=(x+z)/2**.5/g_; b_=(z-x)/2**.5/g_; dd=np.hypot(np.mod(a_,1)-.5,np.mod(b_,1)-.5); amt=np.exp(-((ax-.0420)/.0135)**2-((z-1.2790)/.0080)**2)*fr; c=lumk(c,'cf6a54',ss(.03,-.03,dd-.44*np.sqrt(np.clip(amt*1.25-.12,0,1)))*(amt>.10)*.55); c=lumk(c,'b8654c',ss(.070,.076,ax)*(np.abs(z-1.29)<.04)*.45)
    col,row=uvm[:,0]*1024,(1-uvm[:,1])*1024; t=(row-529.6)/22.; o=np.clip(1-np.abs(t)**2.1,0,1); q=col-928.4                     # the lips, drawn on the head's own flat map: a clean cupid's bow over a full lower lip
    ue=o**.80*(7.6+1.5*np.exp(-((np.abs(t)-.30)/.17)**2)-1.0*np.exp(-(t/.12)**2)); le=17.5*o**.72; mouth=(np.abs(z-1.249)<.022)&(ax<.034)&(y<-.080); lip=mouth*(np.abs(t)<1)*np.where(q<0,ss(-.45,.45,ue+q),ss(-.45,.45,le-q))
    c=mx(c,S_['lip'],lip*.95); tq=mouth*(np.abs(t)<.86)*np.clip(1-(t/.86)**2,0,1)**.75; tee=mouth*(np.abs(t)<.86)*ss(-.35,.35,q+.5*tq)*ss(-.35,.35,7.2*tq-q); tee=tee*0; c=mx(c,'fbf3e4',tee); lip=lip*(1-tee); up=q<0; c=mx(c,lin(S_['lip'])*.80,lip*up*.45); hil=np.maximum(hil,lip*(~up)*ss(1.4,.6,np.abs(q-13.5))*ss(.50,.25,np.abs(t+.10))*.8); pen=np.maximum(pen,np.maximum(mouth*ss(1.35,.8,np.abs(q+.5*tq+.2))*ss(1.05,.96,np.abs(t))*.95,mouth*ss(.8,.35,np.abs(q-7.2*tq-.1))*(np.abs(t)<.9)*.8))
    for (e,r_) in E:                                                       # lashes: ink where the lid meets the eye, heavier above and toward the outer corner
        q=pm-e; sx=np.sign(e[0]); d=np.linalg.norm(q,axis=1)-r_; ux=q[:,0]*sx; near=(ux>-.0195)&(ux<.032)&(np.abs(q[:,2])<.024)&(q[:,1]<.004); top=q[:,2]>-.0010+.05*ux; w=.0012+.0012*ss(-.014,.016,ux); pen=np.maximum(pen,near*top*ss(w+.0011,w+.0004,d)*ss(-.0180,-.0110,ux)); pen=np.maximum(pen,near*(~top)*ss(.0010,.0005,d)*ss(-.004,.010,ux)*.6)
        wing=rb((q[:,2]-.0016)-.48*(ux-.0188),.0010*ss(.0246,.0190,ux))*(ux>.0176)*(ux<.0246)*(q[:,1]<.012); pen=np.maximum(pen,wing); c=mx(c,lin(S_['skin'])*np.array([.60,.44,.42]),near*(q[:,2]>0)*ss(.0085,.0018,d)*.35)
        cr=np.exp(-((d-.0058)/.0007)**2)*near*(q[:,2]>.004)*ss(-.016,-.004,ux)*ss(.019,.006,ux); pen=np.maximum(pen,cr*.42)
        t=(ux+.0165)/.0415; up_=.0022 if sx>0 else .0010; bz=.0226+up_*(.35+.65*np.sin(np.clip(t,0,1)*np.pi*.8))+.0046*np.sin(np.clip(t,0,1)*np.pi*.72)*1.05-.0020*np.clip(t,0,1)**2; bw=.0027*ss(1.03,.45,t)*ss(-.05,.12,t)+.0002; k=ss(bw+.0006,bw-.0004,np.abs(q[:,2]-bz))*(t>-.05)*(t<1.03)*(q[:,1]<.020); c=mx(c,S_['brow'],k*.92); pen=np.maximum(pen,k*ss(.50,.62,np.abs(np.mod((ux*.7-(q[:,2]-bz)*1.5)/.0026,1)-.5)*2)*.7)
    a=at[:,0]; pen=np.maximum(pen,ss(.50,.38,a)*fr*(z<1.283)*(z>1.262)*(ax<.015)*(ax>.0025)); pen=np.maximum(pen,(ax<.0275)*ss(.42,.26,a)*(np.abs(z-1.2485)<.008)*fr); pen=np.maximum(pen,ss(.26,.14,a)*(ax>.062)*.9)       # nostrils, the line between the lips, inside the ear
    h=hairline(pm); T=nrm(TIE-SK); q=nrm(pm-SK); a1=nrm(np.cross(T,[1,0,0])); a2=np.cross(T,a1); ph=np.arctan2(q@a2,q@a1); rr=np.arccos(np.clip(q@T,-1,1)); edge=h+.0014*vn(np.c_[ph*5,rr*.8,ph*0],2.,3)+.0002*vn(np.c_[ph*22,rr*.6,ph*0+5],2.,6); k=ss(-.0010,.0016,edge); fade=ss(.0015,.0150,edge+.006*vn(np.c_[ph*14,rr*0,ph*0+8],2.,9)); c=mx(c,S_['hair'],k)
    st=vn(np.c_[ph*9,rr*.55,ph*0+3],1.6,7); s2=vn(np.c_[ph*26,rr*.8,ph*0+9],1.5,11); line=np.maximum(line,k*np.maximum(ss(.10,.02,np.abs(st))*.85,ss(.10,.03,np.abs(s2))*.50)*fade); hil=np.maximum(hil*(1-k),k*ss(.10,.45,s2)*np.exp(-((rr-.62)/.16)**2)*.9); shd=np.maximum(shd,k*ss(.0,-.5,st)*.5); pen*=1-k
    return c,line,pen,shd,hil
def B_blur(a,s): from scipy.ndimage import gaussian_filter; return gaussian_filter(a,s)
FLIP=True; LT=.17; CORNER=(.0262,1.2500)
LID=None
def paint_eye(pm,E):
    n=len(pm); c=np.tile(lin('efe6da'),(n,1)); pen=np.zeros(n); hil=np.zeros(n); shd=np.zeros(n); i=(pm[:,0]<0).astype(int)
    for j,(e,r) in enumerate(E):
        k=i==j; q=pm[k]-e; g=nrm(np.array([-.020*0,-1,.0])); u,v=q[:,0]+GAZE,q[:,2]; fr=q[:,1]<0; R=.0103; d=np.hypot(u,v)/R; a=np.arctan2(v,u); ic=lin(S_['iris']); C=c[k]; C=mx(C,'c9ab9c',ss(.0135,.0195,np.abs(q[:,0]))*.35); ins=(d<1)&fr; C=mx(C,ic*1.5,ins*1.); C=mx(C,ic*.42,(ins&(d>.70+.14*np.abs(np.mod(a*3.8,1)-.5)*2))*1.); C=mx(C,ic*.38,(ins&(v>R*.18))*.8); C=mx(C,'0d090a',(ins&(d<.47))*1.); P=ss(.13,.05,np.abs(d-1.))*fr; P=np.maximum(P,(ins&(d<.47))*1.); hl=((np.hypot(u+R*.36,v-R*.36)<R*.31)|(np.hypot(u-R*.34,v+R*.36)<R*.13))&fr; C=mx(C,'fffdf6',hl*1.); P[hl]=0
        dl=LID.query(pm[k])[0]; sx=np.sign(e[0]); ux=q[:,0]*sx; w=np.where(v>-.0015+.06*ux,.0021+.0014*ss(-.012,.016,ux),.0004+.0006*ss(-.004,.012,ux)); la=ss(w+.0006,w-.0003,dl)*fr; P=np.maximum(P,la); C=mx(C,'1a1012',la*.9)        # the lash line, drawn on the eye right where the lid meets it
        c[k]=C; pen[k]=P; hil[k]=hl*.9; shd[k]=ss(.004,.011,v)*.5
    return c,np.zeros(n),pen,shd,hil
GAZE=.0004; BASEN=False; TILT=(0,-1,5); HS=1.05
def extras(E,V):
    """hair that hangs, ear hoops, hoodie: sculpted the same way as before, but round a real head"""
    P=Person(); R=np.random.default_rng(3); q=lambda *a: TO(np.array([a],float))[0]; T=q(*TIE)
    def lk(p,*a_,**k_):                                                    # a lock that ends in a point
        n0=len(p.tubes); P3.lock(p,*a_,**k_)
        for t_ in p.tubes[n0:]: u_=np.linspace(0,1,len(t_['w'])); e_=np.clip((1-u_)/.30,0,1)**.75; t_['w']=np.maximum(t_['w']*e_,.0014); t_['h']=np.maximum(t_['h']*e_,.0014); p._c=None
    j=dict(sh=.93,trap=.004,dz=.010); fat=.80; add=lambda *a,**k: P.add(*a,**{'seam':.20,**k}); g=.0125
    t=add('tee','flat',S_['tee'],0,2400,.0050,fine=.004); t.tube('trunk',[(-.006,0,1.00),(.002,0,1.12),(.002,0,1.24),(-.010,0,1.330),(-.024,0,1.405)],[.112,.108,.112,.090,.058],[.090,.090,.099,.076,.058],k=.03); t.ell((.020,0,1.462),(.095,.064,.082),k=.006,op=-1); nb_=add('neckband','flat','e2d3bb',0,900,.0034,fine=.003); nb_.tube('n',[(.066,0,1.372),(.040,.046,1.386),(-.008,.066,1.410),(-.064,0,1.438),(-.008,-.066,1.410),(.040,-.046,1.386),(.066,0,1.372)],[.0080]*7,[.0048]*7,lat=(0,0,1),k=.004,n=44)
    b=add('jacket','flat',S_['shirt'],0,3400,.0050,fine=.0045); b.tube('trunk',[(-.006,0,1.00),(.002,0,1.12),(.002,0,1.24),(-.010,0,1.335),(-.024,0,1.400)],[.118+g,.114+g,.120+g,.098+g,.060+g],[.092+g,.092+g,.100+g,.078+g,.060+g],k=.03)
    sl=add('sleeves','flat',S_['sleeve'],0,7000,.0040,fine=.0060); br=add('bands','flat',S_['shirt'],0,1500,.0036,fine=.004)
    from scipy.interpolate import CubicSpline
    def ridges(body,P0,Rx,Ry,sd,L):
        """folds: soft cords laid round a sleeve. Each: where along it, how far it climbs, from which angle to which (0 = front, 90 = outside, -90 = armpit), how thick"""
        P0=np.array(P0); u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P0,axis=0),axis=1))]; u/=u[-1]; ax_=CubicSpline(u,P0); rx=CubicSpline(u,Rx); ry=CubicSpline(u,Ry)
        for t0,rise,a0,a1,w in L:
            a=np.radians(np.linspace(a0,a1,9)); t=t0-rise*np.sin(np.linspace(0,1,9)*np.pi/2); p=[]
            for t_,a_ in zip(t,a): T_=nrm(ax_(t_,1)); o=nrm(np.cross(T_,[1.,0,0])); o=o if o[1]*sd>0 else -o; f_=nrm(np.cross(o,T_)); f_=f_ if f_[0]>0 else -f_; p.append(ax_(t_)+f_*np.cos(a_)*(float(rx(t_))-.0012-.05*w-.60*w*(1-np.sin((a_-a[0])/(a[-1]-a[0])*np.pi)**1.2))+o*np.sin(a_)*(float(ry(t_))-.0012-.05*w-.60*w*(1-np.sin((a_-a[0])/(a[-1]-a[0])*np.pi)**1.2)))
            e=np.sin(np.linspace(.0,1,9)*np.pi)**1.2; e=np.maximum(e,.10); body.tube('fold',p,w*1.35*e,w*.95*e,k=.0100,n=26)
    for y in (1,-1):
        z=1.362+y*j['dz']; A_=V3(-.018,y*.119,z); b.tube('trap',[V3(-.032,y*.030,1.440),V3(-.030,y*.070,1.410+y*.005),A_+V3(0,-y*.016,.002)],[.026+g,.027+g,.032+g],[.024+g,.026+g,.033+g],lat=(1,0,0),k=.045)
        S1=A_+V3(.0,y*.010,-.004); E_=V3(-.030,y*.182,z-.255); W_=V3(.026,y*.170,z-.44); sl.tube('arm',[S1+V3(0,-y*.012,.004),S1+V3(0,y*.010,-.030),S1*.55+E_*.45+V3(0,y*.010,0),E_,W_],[.022+g,.031+g,.033+g,.032+g,.029+g],[.028+g,.037+g,.036+g,.034+g,.030+g],k=.03,n=36)
        ap=[S1+V3(0,-y*.012,.004),S1+V3(0,y*.010,-.030),S1*.55+E_*.45+V3(0,y*.010,0),E_,W_]; ridges(sl,ap,[.028+g,.037+g,.036+g,.034+g,.030+g],[.022+g,.031+g,.033+g,.032+g,.029+g],y,[(.150,.070,-95,30,.0095),(.215,.085,-92,48,.0110),(.285,.075,-90,15,.0100),(.345,.060,-85,62,.0105),(.420,.040,-70,30,.0095),(.500,.025,-75,75,.0115),(.560,.000,-80,50,.0105),(.620,-.030,-70,80,.0100)])
        for t_ in (.405,.440):                                             # two stripes round the upper arm
            P0=np.array(ap); u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P0,axis=0),axis=1))]; u/=u[-1]; c_=CubicSpline(u,P0); T_=nrm(c_(t_,1)); o_=nrm(np.cross(T_,[1.,0,0])); f_=np.cross(o_,T_); br.tube('b',[c_(t_)+(f_*np.cos(a)*.0500+o_*np.sin(a)*.0468) for a in np.linspace(0,2*np.pi,25)],[.0060]*25,[.0035]*25,lat=tuple(T_),k=.002,n=60)
    for y in (1,-1): b.ell((0,y*1.119,1.250),(1.,1.,1.),k=.003,op=-1)                       # the jacket ends at the armhole, the sleeve starts there
    b.ell((.130,0,1.150),(.112,.056,.620),k=.007,op=-1); b.ell((.030,0,1.470),(.112,.086,.104),k=.008,op=-1); b.ell((.085,0,1.350),(.050,.064,.060),k=.010,op=-1)
    r_=add('collar','rib',S_['rib'],0,2200,.0036,fine=.004)                # a ribbed collar that stands round the neck and runs down into the zip
    r_.tube('c',[(.090,-.057,1.318),(.070,-.074,1.362),(.026,-.086,1.402),(-.034,-.074,1.434),(-.078,0,1.446),(-.034,.074,1.434),(.026,.086,1.402),(.070,.074,1.362),(.090,.057,1.318)],[.004,.013,.018,.021,.022,.021,.018,.013,.004],[.0075]*9,lat=(0,0,1),k=.005,n=52)
    zp=add('zip','flat',S_['zip'],0,700,.0034)
    for y in (1,-1): zp.tube('z',[(.089,y*.0565,1.318),(.103,y*.0555,1.270),(.113,y*.0555,1.200),(.108,y*.0560,1.080)],[.0034]*4,[.0042]*4,k=.001,n=34)
    st=add('strap','leather','7a4a2e',0,1500,.0040,fine=.004); st.tube('s',[(-.106,.040,1.200),(-.108,-.020,1.300),(-.092,-.070,1.385),(-.052,-.096,1.424),(.022,-.098,1.402),(.082,-.074,1.335),(.121,-.022,1.255),(.127,.040,1.165),(.112,.096,1.075),(.085,.125,1.010)],[.0125]*10,[.0045]*10,lat=(0,.62,.78),k=.003,n=60)
    pz=add('pockets','flat',S_['zip'],0,500,.0030)                          # a slanted zip pocket on each side of the chest
    for y in (1,-1): pz.tube('p',[(.098,y*.076,1.262),(.090,y*.092,1.232),(.078,y*.106,1.200)],[.0030]*3,[.0040]*3,k=.001,n=18)
    bk=add('buckle','flat','e3b24a',0,420,.0028); bk.tube('q',[V3(.1285,-.006,1.236)+V3(0,.62,.78)*(.0165*np.cos(a))+V3(.10,-.78,.62)*(.0135*np.sin(a)) for a in np.linspace(0,2*np.pi,13)],[.0026]*13,[.0026]*13,k=.001,n=34)
    h=P.add('tail','hair',S_['hair'],1,8000,.0025,seam=.28); h2=P.add('streak','hair',S_['hair2'],1,2600,.0025,seam=.28)
    for i in range(44):
        a=i*2.39996; r=(i/44)**.5; ca,sa=np.cos(a)*r*.56,np.sin(a)*r*.56; side=.055+.030*ca; L=.25+.085*R.random()-.03*r; w=.0070+.0022*R.random()
        p0=T+V3(-.004,.010*ca,.010*sa); p1=T+V3(-.026-.024*sa,.026+.020*ca,.044+.018*sa); p2=T+V3(-.050-.040*sa,.080+.032*ca,.050+.024*sa); p3=T+V3(-.054-.046*sa,.132+.036*ca,-.014+.020*sa); p4=T+V3(-.046-.044*sa,.150+.036*ca+.006*np.sin(i),-L*.50); p5=T+V3(-.030-.024*sa+.010*R.normal(),.128+.030*ca,-L)
        lk(h2 if i%4==1 else h,[p0,p1,p2,p3,p4,p5],[w*.55,w,w*1.15,w*1.1,w*.9,.0010],[w*.42,w*.6,w*.65,w*.6,w*.5,.0008],k=.0024)
    t=P.add('tie','cloth','f0c04a',1,500,.0030); d=nrm(T-q(*SK)); u=nrm(np.cross(d,[0,1,0])); w_=np.cross(d,u); t.tube('t',[T+d*.004+.0165*(np.cos(a)*u+np.sin(a)*w_) for a in np.linspace(0,2*np.pi,15)],[.0065]*15,[.0055]*15,k=.001,n=36)
    def lay(x,y,z,d=0.): return q(x,y,z)+0*d
    F1=P.add('frame','hair',S_['hair'],1,2600,.0016,seam=.28); F2=P.add('frame2','hair',S_['hair2'],1,1200,.0016,seam=.28)
    for sx in (1,-1):                                                      # a few big clumps out of the hairline: parted off center, framing the face
        for i,(x0,L,w,hh) in enumerate(((.007,.120,.0078,F1),(.013,.150,.0070,F2 if sx<0 else F1),(.022,.098,.0066,F1),(.034,.070,.0052,F2 if sx>0 else F1))):
            z0=1.3690-.09*max(0,x0-.02); out=.0640+.0020*i
            lk(hh,[q(sx*(x0*.6-.004),-.064+.30*x0,z0+.017),q(sx*(x0-.001),-.095+.30*x0,z0+.018),q(sx*(x0+.0248),-.1090+.45*x0,z0+.004-.006*(i==0)),q(sx*(out-.0066),-.0895+.42*x0,z0-.038),q(sx*out,-.074+.35*x0,z0-.082),q(sx*(out-.001),-.074+.30*x0,z0-.082-L*.30),q(sx*(out-.010+.004*i),-.086+.30*x0,z0-.082-L*.62)],[w*.5,w*1.0,w*1.15,w*1.0,w*.80,w*.42,.0009],[w*.40,w*.50,w*.55,w*.5,w*.42,w*.30,.0009],k=.0022)
    for i in range(15):                                                    # and wide clumps combed back to the tie, so the top isn't one smooth cap
        a=-1.0+2.0*i/14; x0=.052*np.sin(a); y0=-.1005+.070*(1-np.cos(a)); z0=1.3690+.0035*np.sin(i*2.3)-.020*(1-np.cos(a)); m_=lambda t,up: q(*( (np.array([x0,y0,z0])*(1-t)+TIE*t)+nrm((np.array([x0,y0,z0])*(1-t)+TIE*t)-SK)*up )); w=.0080+.0016*R.random(); lk(h2 if i in (4,11) else h,[m_(.0,.0005),m_(.10,.0085),m_(.45,.0165),m_(.75,.0110),m_(.97,.0015)],[.0016,w*.8,w*1.1,w*.9,w*.5],[.0014,w*.36,w*.42,w*.38,w*.3],k=.0024)
    g=P.add('hoops','flat','e3b24a',1,700,.0016,quiet=1); lob=V[(np.abs(V[:,0])>.066)&(V[:,2]<1.276)&(V[:,2]>1.262)&(np.abs(V[:,1]+.030)<.02)]
    for sx in (1,-1): m=lob[lob[:,0]*sx>0]; e=m[m[:,2].argmin()] if len(m) else np.array([sx*.072,-.03,1.268]); r=.0095; g.tube('h',[q(e[0]+sx*.0010,e[1]+r*np.sin(a),e[2]+.0025-r+r*np.cos(a)) for a in np.linspace(0,2*np.pi,17)],[.0012]*17,[.0012]*17,k=.0004,n=44)
    return P
def calm(v,f,N):
    """two spots where the real folds of the skin shade like bruises in a two tone cartoon: beside the bridge of the nose, and next to the corners of the mouth. The shape stays, the shading there is evened out"""
    from scipy.sparse import coo_matrix; n=len(v); i=np.r_[f[:,0],f[:,1],f[:,2]]; j=np.r_[f[:,1],f[:,2],f[:,0]]; A=coo_matrix((np.ones(2*len(i)),(np.r_[i,j],np.r_[j,i])),(n,n)).tocsr(); d=np.maximum(np.asarray(A.sum(1)).ravel(),1)[:,None]; S=N.copy()
    for _ in range(160): S=(A@S)/d
    ax=np.abs(v[:,0]); z=v[:,2]; w=np.maximum(.85*np.exp(-((ax-.0110)/.0075)**2-((z-1.3200)/.0150)**2),.92*np.exp(-((ax-.0400)/.0150)**2-((z-1.2600)/.0170)**2))*(v[:,1]<-.05); return nrm(N*(1-w[:,None])+nrm(S)*w[:,None])
def big(v,g):
    """drop crumbs: loose bits smaller than a fiftieth of the part's biggest piece"""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as cc
    n=len(v); l=cc(coo_matrix((np.ones(len(g)*2),(np.r_[g[:,0],g[:,1]],np.r_[g[:,1],g[:,2]])),(n,n)),directed=False)[1]; c=np.bincount(l); k=c[l]>=c.max()/50; m=np.cumsum(k)-1; return v[k],m[g[k[g].all(1)]]
def main(OUT):
    os.makedirs(OUT,exist_ok=True); v2,f,fuv,E,v0=skin(); global LID; from scipy.spatial import cKDTree; fv=v0[f]; tri=np.concatenate([(fv*np.array(w)[None,:,None]).sum(1) for w in ((1,0,0),(0,1,0),(0,0,1),(.5,.5,0),(0,.5,.5),(.5,0,.5),(.34,.33,.33))]); near=np.min([np.abs(np.linalg.norm(tri-e,axis=1)-r_) for e,r_ in E],axis=0)<.004; out=np.min([np.where(np.linalg.norm(tri-e,axis=1)<r_*1.25,0,1) for e,r_ in E],axis=0)<1; d_=np.max([np.linalg.norm(tri-e,axis=1)-r_*0 for e,r_ in E],axis=0); keep=near&out&(np.min([np.where(np.abs(np.linalg.norm(tri-e,axis=1)-r_)<.004,-(np.linalg.norm(tri-e,axis=1)-r_),1) for e,r_ in E],axis=0)<.0004); LID=cKDTree(tri[keep]); N0=B.nrms(v0,f); A=np.c_[ao(v0,f,N0)]; print('skin',len(v2),len(f),flush=True); P=extras(E,v0); B.SCALE=1.; VV=[TO(v2)];FF=[f];K=[np.full(len(f),-1)];o=len(v2)
    for e,r in E:                                                          # eyeballs: only the front matters
        bpy.ops.mesh.primitive_uv_sphere_add(segments=40,ring_count=20,radius=r,location=(0,0,0),rotation=(math.pi/2,0,0)); b=bpy.context.object; bpy.ops.object.transform_apply(rotation=True); m=b.data; bm=bmesh.new(); bm.from_mesh(m); bmesh.ops.triangulate(bm,faces=bm.faces); bmesh.ops.delete(bm,geom=[q for q in bm.verts if q.co.y>r*.25 or q.co.x*np.sign(e[0])<-r*.80 or q.co.z<-r*.66],context='VERTS'); bm.to_mesh(m); bm.free(); w=co(b)+e+np.array([0,.0002,0]); g=np.array([p.vertices[:] for p in m.polygons]); nn=B.nrms(w,g); g=g if (nn*(w-e)).sum(1).mean()>0 else g[:,::-1]; VV.append(TO(w)); FF.append(g+o); K.append(np.full(len(g),-2)); o+=len(w)
    for i,p in enumerate(P.p):
        b=p.b; q=np.concatenate([np.r_[t['Q']-np.maximum(t['w'],t['h'])[:,None],t['Q']+np.maximum(t['w'],t['h'])[:,None]] for t in b.tubes]+[np.array([z['c']-z['r'].max(),z['c']+z['r'].max()]) for z in b.ells if z['op']>0]); v,g=b.mesh(q.min(0)-.02,q.max(0)+.02,p.vox); v,g=big(v,g); v=B.smooth(v,g,3 if p.vox<.005 else 5)
        me=bpy.data.meshes.new('p'); me.from_pydata(v,[],g); ob=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; [x.select_set(False) for x in bpy.context.scene.objects]; ob.select_set(True); m=ob.modifiers.new('d','DECIMATE'); m.ratio=min(1,p.tris/len(g)); bpy.ops.object.modifier_apply(modifier='d'); v=co(ob); g=np.array([q.vertices[:] for q in me.polygons]); n_=B.nrms(v,g); k=np.arange(0,len(v),max(1,len(v)//60)); g=g if np.mean([b.f(q) for q in (v+n_*.003)[k]])>0 else g[:,::-1]; VV.append(v); FF.append(g+o); K.append(np.full(len(g),i)); o+=len(v); bpy.data.objects.remove(ob)
    V=np.concatenate(VV); F=np.concatenate(FF); K=np.concatenate(K); N=B.nrms(V,F); sh=np.where(K<0,1,np.array([p.sheet for p in P.p])[np.maximum(K,0)]); print('tris',len(F),flush=True); hd=np.zeros(len(V)); hd[np.unique(F[sh==1])]=1; ty,tp,tr=np.radians(TILT); RR=P4.rot(ty,tp,tr); pv=V3(-.022,0,1.405); isk=np.arange(len(V))<len(v0); ww=hd*np.where(isk,ss(1.395,1.470,V[:,2]),ss(1.33,1.45,V[:,2])); Vp=V*(1-ww[:,None])+(((V-pv)*HS)@RR.T+pv)*ww[:,None]; Np=B.nrms(Vp,F)
    Np[:len(v0)]=calm(v0,f,Np[:len(v0)]); ey_=np.zeros(len(V),bool); ey_[np.unique(F[K==-2])]=1; noln=1.-ey_; noln[:len(v0)]*=ss(.0060,.0230,np.min([np.linalg.norm(v0-e,axis=1)-r_ for e,r_ in E],axis=0)); gx=np.abs(v0[:,0]); noln[:len(v0)]*=1-ss(.030,.024,gx)*ss(.004,.007,gx)*ss(1.272,1.278,v0[:,2])*ss(1.335,1.328,v0[:,2])*(v0[:,1]<-.07); fw=np.array([1.,0,.12])@RR.T; Np[ey_]=nrm(Np[ey_]*.22+fw*.78)      # the eyes are lit flat, so the whites stay white
    base=np.r_[v0,FR(V[len(v0):])]; FU=np.zeros((len(F),3,2)); FU[:len(f)]=fuv; AT=np.ones((len(V),1)); AT[:len(v0)]=A; surf=[];blob=[]
    for s in (0,1):
        ix=np.where(sh==s)[0]; vi,uv,g=B.unwrap(V,F[ix]); kk=K[ix]; fu=FU[ix]
        for T_,which in ((2048 if s else 1024,'color'),(2048,'ink')):
            pid=-np.ones((T_,T_),np.int32); bc=np.zeros((T_,T_,3),np.float32); B.raster(uv.astype(float),g,T_,pid,bc); yy,xx=np.where(pid>=0); fi=pid[yy,xx]; t=g[fi]; w=bc[yy,xx][...,None]; pos=(V[vi][t]*w).sum(1); nn=nrm((N[vi][t]*w).sum(1)); pb=(base[vi][t]*w).sum(1); uvm=(fu[fi]*w).sum(1); at=(AT[vi][t]*w).sum(1); kt=kk[fi]; n=len(pos); C=np.zeros((n,3)); ink=np.tile([0,1.,.5,1.],(n,1)); ink2=np.zeros((n,4)); ink2[:,1]=np.abs(np.mod(pos[:,2]/.012+.4*vn(pos,14.,5),1)-.5)*2
            m=kt>=0
            if m.any(): c_,i_,j_=B.draw(P,pos[m],nn[m],kt[m]); C[m]=c_; ink[m]=i_; ink2[m]=j_
            for code,fn in ((-1,lambda m: paint_skin(pb[m],nn[m],uvm[m],at[m],E)),(-2,lambda m: paint_eye(pb[m],E))):
                m=kt==code
                if m.any(): c_,l_,p_,s_,h_=fn(m); C[m]=c_; ink[m,0]=l_; ink2[m,0]=p_; ink2[m,2]=s_; ink2[m,3]=h_; ink2[m,1]=0.
            ind=distance_transform_edt(pid<0,return_distances=False,return_indices=True)
            def put(a,name,mode): im=np.zeros((T_,T_,a.shape[1]),np.float32); im[yy,xx]=a; im=im[ind[0],ind[1]]; Image.fromarray((np.clip(im,0,1)*255).astype('uint8'),mode).save(f'{OUT}/pet_{s}_{name}.png')
            if which=='color': put(B.srgb(np.clip(C,.002,1)),'color','RGB')
            else: put(ink,'ink','RGBA'); put(np.clip(ink2,0,1),'ink2','RGBA')
        n=len(vi); surf.append(dict(name=['body','head'][s],nv=n,nf=len(g))); W=np.zeros((n,4)); W[:,0]=1; blob+=[Vp[vi].astype('<f4'),Np[vi].astype('<f4'),np.c_[np.tile([0,0,-1.],(n,1)),np.ones(n)].astype('<f4'),uv.astype('<f4'),np.c_[np.zeros((n,3)),noln[vi]].astype('<f4'),np.zeros((n,4),'<i4'),W.astype('<f4'),g.astype('<i4')]
    with open(f'{OUT}/pet.bin','wb') as fh: [fh.write(np.ascontiguousarray(a).tobytes()) for a in blob]
    json.dump(dict(bones=[dict(name='root',parent=-1,pos=[0,0,0])],surfaces=surf,legs=[],feet={}),open(f'{OUT}/pet.json','w')); json.dump(dict(iris='ffffff',pw=.5,ph=.8,moth=False),open(f'{OUT}/look.json','w')); print('baked')
if __name__=='__main__': main(sys.argv[1])
