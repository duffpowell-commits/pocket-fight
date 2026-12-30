"""A whole person, head to shoes, with a skeleton and few enough triangles for a phone: python3 full.py KEY OUT
The head, hair and top are the ones bake.py makes (same shapes, same paint). This adds the hem, trousers, shoes, hands and a bag, stands the arms
a little out so they can swing, and writes pet.bin / pet.json with bones and weights for the game's tools/build_pet.gd."""
import os,sys,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, tempfile, bake as BK, wear as W, people as B, who; from people import V3,ss,nrm
LEGK=(1,1,1,1,1); SHAFT=1.                                          # how full a leg is at the hip, thigh, knee, calf and ankle, and the shoe under it
CUFF=1.                                                             # clean.py's slimmer sleeves take slimmer cuffs
OUTWARD=.075                                                       # how far the elbows and wrists stand off, metres
HIP,KNEE,ANKLE=.850,.470,.085
LEG=lambda y,ky: [V3(-.004,y*.078*ky**.5,HIP),V3(.012,y*.088*ky**.5,KNEE),V3(-.014,y*.094*ky**.5,ANKLE)]
THIN=dict(tee=700,neckband=260,jacket=1700,sleeves=1900,hoodie=3000,shirt=3000,bands=420,band2=200,collar=520,armholes=360,zip=160,strap=420,cuffs=300,hood=900,cords=160,tips=80,buttons=120,tail=1500,streak=520,tie=120,frame=520,frame2=260,locs=3400,locs2=760,bob=2600,bob2=760,waves=2600,waves2=600,hoops=220,glasses=620)
LOOK=dict(   # trousers, how loose, shoes, sole, laces, hem
 ponytail=dict(legs='3d4a63',loose=.94,shoe='7a4a2e',sole='efe0c2',lace='e3b24a',top=.150,bag='7a4a2e'),
 locs=dict(legs='4a4f45',loose=1.10,shoe='d8dde2',sole='f3e9d8',lace='c9862f',top=.125),
 bob=dict(legs='2f3b52',loose=1.10,shoe='a83a2c',sole='f0e6cf',lace='f0e6cf',top=.130),
 waves=dict(legs='6d5a44',loose=.98,shoe='3a2f2c',sole='8d7458',lace='d9b25a',top=.165))
ARMF=[(.62,-.03,-70,80,.0095),(.76,.0,-80,60,.0085)]
def armline(y,ky,dz=.010,out=OUTWARD):
    z=1.362+y*dz; A=V3(-.018,y*(.119*ky+.004*(ky>1)),z); S1=A+V3(0,y*.010,-.004); El=V3(-.028,y*(.176*ky+out),z-.250); Wr=V3(.012,y*(.200*ky+out*1.85),z-.440); return A,S1,El,Wr,[S1+V3(0,-y*.012,.004),S1+V3(0,y*.014,-.026),S1*.55+El*.45+V3(0,y*.004,0),El,Wr]
W.armline=armline
def trunk(b,kx,ky,g=0.,k=.03):
    b.tube('trunk',[(-.006,0,.900),(-.006,0,1.00),(.002,0,1.12),(.002,0,1.24),(-.010,0,1.335),(-.024,0,1.402)],[(r+g)*ky for r in (.129,.119,.109,.113,.091,.058)],[(r+g)*kx for r in (.104,.095,.090,.099,.076,.057)],k=k); b.ell((0,0,.862-3.),(3.,3.,3.),k=.004,op=-1)
W.trunk=trunk
_dress=W.dress
def dress(cfg,*a):
    P=_dress(cfg,*a); key=[k for k,v in who.WHO.items() if v is cfg][0]; L=LOOK[key]; kx,ky=cfg.get('kx',1.),cfg.get('ky',1.); lo=L['loose']; add=lambda *a,**k: P.add(*a,**{'seam':.20,**k}); sk=a[-1]['skin']
    for p in P.p: p.tris=THIN.get(p.name,p.tris)
    t=add('trousers','flat',L['legs'],0,2300,.0050,fine=.0050,inkfold=1); kb=(kx*ky)**.5
    t.tube('seat',[(-.006,0,.965),(-.008,0,.900),(-.012,0,.830)],[.098*ky,.107*ky,.104*ky],[.080*kx,.089*kx,.088*kx],k=.03)
    for y in (1,-1):
        H,K,A=LEG(y,ky); p=[H+V3(0,-y*.010,-.010),H*.5+K*.5+V3(.012,0,0),K,K*.5+A*.5+V3(-.016,0,0),A+V3(0,0,.045)]; rx=[a_*b_ for a_,b_ in zip([.076*kb,.071*kb*lo,.056*lo,.054*lo,.049*lo],LEGK)]; ry=[a_*b_ for a_,b_ in zip([.070*kb,.066*kb*lo,.053*lo,.050*lo,.047*lo],LEGK)]; t.tube('arm',p,ry,rx,k=.03,n=40)
        W.ridges(t,p,rx,ry,y,[(.10,.03,-95,40,.0100),(.44,.02,-60,90,.0095),(.52,-.02,-90,40,.0095),(.86,.02,-80,80,.0100),(.94,.0,-90,60,.0095)])
        t.tube('turnup',[A+V3(0,0,.075),A+V3(0,0,.045)],[.0535*lo*LEGK[4]]*2,[.0560*lo*LEGK[4]]*2,k=.004)
    t.ell((0,0,.118-3.),(3.,3.,3.),k=.003,op=-1)
    s=add('shoes','flat',L['shoe'],0,1000,.0042,fine=.004); so=add('soles','flat',L['sole'],0,360,.0042); lc=add('laces','flat',L['lace'],0,300,.0030)
    for y in (1,-1):
        A=LEG(y,ky)[2]; q=lambda x,o,z: V3(A[0]+x,A[1]+y*o,z); s.tube('shaft',[q(.004,0,L['top']),q(.004,0,.085),q(.016,0,.055)],[.041*SHAFT,.040*SHAFT,.040],[.046*SHAFT,.045*SHAFT,.050],k=.02); s.tube('foot',[q(-.040,0,.044),q(.040,.002,.048),q(.100,.006,.040),q(.140,.008,.034)],[.036,.040,.043,.034],[.036,.038,.030,.022],lat=(0,1,0),k=.025); s.ell(q(.004,0,L['top']+.060),(.036,.032,.075),k=.006,op=-1); s.ell((A[0]+.05,A[1],-.5+.018),(.5,.5,.5),k=.002,op=-1)
        so.tube('s',[q(-.052,0,.012),q(.040,.002,.012),q(.105,.006,.012),q(.150,.008,.014)],[.036,.043,.047,.034],[.013]*4,lat=(0,1,0),k=.004); so.ell((A[0]+.05,A[1],-.5),(.5,.5,.5),k=.002,op=-1)
        for i in range(4): x=.052+.017*i; z=.094-.0125*i; lc.tube('l',[q(x-.004,-.021,z-.004),q(x,.002,z+.0035),q(x-.004,.023,z-.004)],[.0036]*3,[.0034]*3,k=.001,n=8)
    h=add('hands','skin',sk,0,1300,.0036,fine=.003); f=[c for c in a if isinstance(c,dict)]
    for y in (1,-1):
        S0,S1,El,Wr,ap=W.armline(y,ky); d=nrm(Wr-El); d=nrm(d+V3(.10,0,-.25)); fr=nrm(V3(1,y*-.18,0)-d*d[0]); sd=np.cross(d,fr); sd=sd if sd[1]*y>0 else -sd; w=Wr+d*.022
        h.tube('palm',[w-d*.020,w+d*.022,w+d*.056,w+d*.078],[.0215,.0270,.0345,.0310],[.0190,.0170,.0155,.0120],lat=tuple(fr),k=.010)
        for i,o in enumerate((.0255,.0088,-.0080,-.0240)): r=w+d*.072+fr*o; l=(.052,.060,.056,.044)[i]; c=-sd*(.006+.003*i); h.tube('f',[r,r+d*l*.5+c*.6,r+d*l*.95+c*2.2],[.0088,.0082,.0064],[.0088,.0082,.0064],k=.004)
        h.tube('f',[w+d*.018+fr*.018,w+d*.046+fr*.041-sd*.004,w+d*.074+fr*.046-sd*.010],[.0115,.0102,.0078],[.0115,.0102,.0078],k=.008)
    cf=add('hemcuffs','rib' if key!='bob' else 'flat',{'ponytail':'1f4d57','locs':'efe0c2','bob':'8a3540','waves':'2a3a30'}[key],0,360,.0042)
    for y in (1,-1): S0,S1,El,Wr,ap=W.armline(y,ky); d=nrm(Wr-El); r=(.0465 if key=='ponytail' else .0495)*CUFF; cf.tube('c',[Wr-d*.016,Wr+d*.034],[r,r*.93],[r,r*.93],k=.004)
    if key in('locs','waves'): r_=add('hem','rib',a[-1]['rib'],0,500,.0045); g=.0245; r_.tube('t',[(-.006,0,.905),(-.006,0,.872)],[(.129+g)*ky]*2,[(.104+g)*kx]*2,k=.004); r_.ell((0,0,.858-3.),(3.,3.,3.),k=.004,op=-1)
    if L.get('bag'):
        g=add('bag','leather',L['bag'],0,620,.0050,fine=.004); g.ell((-.004,.176,.900),(.086,.030,.066),k=.012); g.tube('flap',[(-.004,.170,.962),(-.004,.205,.945),(-.004,.210,.888)],[.084,.086,.078],[.009,.008,.007],lat=(1,0,0),k=.006); bk=add('buckle','flat','e3b24a',0,80,.0030); bk.tube('b',[(-.014,.2175,.892),(.006,.2175,.892)],[.0085]*2,[.0040]*2,lat=(0,0,1),k=.001,n=8)
        p_=[p for p in P.p if p.name=='strap'][0]; p_.b.tubes.clear(); p_.b.tube('s',[(-.070*kx,.150,.965),(-.112*kx,.060,1.080),(-.110*kx,-.012,1.240),(-.098,-.070*ky,1.385),(-.052,-.096*ky,1.424),(.022,-.098*ky,1.402),(.082*kx,-.074*ky,1.335),(.121*kx,-.022,1.255),(.127*kx,.040,1.165),(.116*kx,.092*ky,1.075),(.060*kx,.158*ky,.975)],[.0125]*11,[.0045]*11,lat=(0,.62,.78),k=.003,n=64)
    return P
W.dress=dress
_sub=BK.sub
def sub(o):                                                         # the head as it was made, without the extra rounding: a quarter of the triangles
    import bpy; return o.data.copy()
BK.sub=sub; BK.CANON=os.path.join(tempfile.gettempdir(),'wildmade_first_head_low.npz')
_ao=BK.ao
def ao(V,F,N,dist=.03,n=40,only=None):
    a=_ao(V,F,N,dist,n,only)
    if only is None: a=np.where(np.abs(V[:,0])>.062,a,np.maximum(a,.9))                          # on a coarse face the dark under the nose spreads into a smudge: nostrils are drawn instead
    return a
BK.ao=ao
_ps=BK.paint_skin
def paint_skin(pm,nm,uvm,at,E):
    c,line,pen,shd,hil=_ps(pm,nm,uvm,at,E); x,y,z=np.abs(pm[:,0]),pm[:,1],pm[:,2]; d=np.hypot((x-.0068-.25*(z-1.2712))/.0036,(z-1.2712)/.0017); return c,line,np.maximum(pen,ss(1.15,.75,d)*(y<-.095)),shd,hil
BK.paint_skin=paint_skin
PARTS=[]
_glb=BK.write_glb
def glb(fn,parts,tex):
    if tex: PARTS.extend(parts)
    _glb(fn,parts,tex)
BK.write_glb=glb
BONES=['hips','spine','chest','neck','head','armL0','armL1','armL2','armR0','armR1','armR2','legL0','legL1','legL2','legR0','legR1','legR2','tail0','tail1']
PAR=[-1,0,1,2,3,2,5,6,2,8,9,0,11,12,0,14,15,4,17]
def rig(key):
    ky=who.WHO[key].get('ky',1.); at=[V3(-.006,0,.900),V3(-.004,0,1.040),V3(-.004,0,1.180),V3(-.022,0,1.405),V3(-.014,0,1.470)]
    for y in (1,-1): S0,S1,El,Wr,ap=W.armline(y,ky); at+=[S1+V3(0,-y*.006,-.010),El,Wr]
    for y in (1,-1): at+=LEG(y,ky)
    return at+[V3(-.085,0,1.640),V3(-.190,0,1.560)]
def weights(key,name,v):
    ky=who.WHO[key].get('ky',1.); n=len(v); w=np.zeros((n,len(BONES))); I={b:i for i,b in enumerate(BONES)}; x,y,z=v.T; J=rig(key)
    def trunkw(z): a=np.zeros((n,len(BONES))); k1=ss(.93,1.06,z); k2=ss(1.08,1.20,z); k3=ss(1.385,1.425,z); k4=ss(1.425,1.475,z); a[:,0]=1-k1; a[:,1]=k1*(1-k2); a[:,2]=k2*(1-k3); a[:,3]=k3*(1-k4); a[:,4]=k4; return a
    w=trunkw(z)
    if name in('skin','eyes'): return w
    if name in('tail','streak'):
        t=ss(-.075,-.17,x)*1.; w[:]=0; w[:,I['tail0']]=1-t; w[:,I['tail1']]=t; r=ss(-.095,-.075,x); w*=1-r[:,None]; w[:,4]+=r; return w
    if name in('tie','frame','frame2','locs','locs2','bob','bob2','waves','waves2','hoops','glasses'): w[:]=0; w[:,4]=1; return w
    if name in('tee','neckband','collar','hood','cords','tips','zip','buttons','strap','armholes','hem'):
        w=trunkw(np.minimum(z,1.36)); 
        if name!='armholes': return w
    if name in('bag','buckle'): w[:]=0; w[:,0]=1; return w
    if name in('trousers','shoes','soles','laces'):
        L=y>0; hip=ss(.905,.790,z) if name=='trousers' else np.ones(n); kn=ss(.525,.415,z); an=ss(.125,.075,z) if name=='trousers' else np.ones(n); mid=ss(-.016,.016,y); w[:]=0; w[:,0]=1-hip
        for s,m in (('L',mid),('R',1-mid)): w[:,I[f'leg{s}0']]=hip*m*(1-kn); w[:,I[f'leg{s}1']]=hip*m*kn*(1-an); w[:,I[f'leg{s}2']]=hip*m*kn*an
        return w
    # sleeves, hands and tops: where along the arm, and how much of it is arm at all
    for s,sg in (('L',1),('R',-1)):
        S1,El,Wr=J[I[f'arm{s}0']],J[I[f'arm{s}1']],J[I[f'arm{s}2']]; ys=y*sg; side=ss(.098*ky,.150*ky,ys) if name not in('hands','hemcuffs','bands','band2') else (ys>0)*1.
        low=z<1.275; line=np.interp(z,[.86,1.12,1.275],[(.140*ky+Wr[1]*sg-.045)/2,(.128*ky+El[1]*sg-.045)/2,.118*ky]); a=np.where(low,np.maximum(ss(line-.004,line+.010,ys),0),side)
        up=nrm(El-S1); fo=nrm(Wr-El); te=((v-El)@nrm(up+fo)); el=ss(-.040,.040,te); wr=ss(-.010,.016,(v-Wr)@fo); w*=1-a[:,None]; w[:,I[f'arm{s}0']]+=a*(1-el); w[:,I[f'arm{s}1']]+=a*el*(1-wr); w[:,I[f'arm{s}2']]+=a*el*wr
    return w
def main(key,OUT):
    BK.main(key,OUT); J=json.load(open(f'{OUT}/pet.json')); raw=open(f'{OUT}/pet.bin','rb').read(); o=0; out=[]
    for si,s in enumerate(J['surfaces']):
        nv,nf=s['nv'],s['nf']; sz=[nv*12,nv*12,nv*16,nv*8,nv*16,nv*16,nv*16,nf*12]; c=[]
        for k in sz: c.append(raw[o:o+k]); o+=k
        v=np.frombuffer(c[0],'<f4').reshape(-1,3).astype(float); wt=np.zeros((nv,len(BONES))); done=np.zeros(nv,bool)
        for (pi,nm,pv,pn,uv,al,f) in PARTS:
            if pi!=si: continue
            u=np.unique(f); wt[u]=weights(key,nm,v[u]); done[u]=True
        for (pi,nm,pv,pn,uv,al,f) in PARTS:                       # no outline inside the face: from a few steps off, the line round a nose and lips runs together into a mustache
            if pi!=si or nm!='skin': continue
            u=np.unique(f); q=v[u]; k=ss(.058,.040,np.abs(q[:,1]))*ss(.030,.050,q[:,0])*ss(1.445,1.462,q[:,2])*ss(1.640,1.615,q[:,2]); col=np.frombuffer(c[4],'<f4').reshape(-1,4).copy(); col[u,3]*=1-k; c[4]=col.astype('<f4').tobytes()
        assert done.all() or (~done).sum()<50,(key,si,(~done).sum()); wt[~done,0]=1; ix=np.argsort(-wt,1)[:,:4]; ww=np.take_along_axis(wt,ix,1); ww/=ww.sum(1,keepdims=True); c[5]=ix.astype('<i4').tobytes(); c[6]=ww.astype('<f4').tobytes(); out+=c
    open(f'{OUT}/pet.bin','wb').write(b''.join(out)); J['bones']=[dict(name=b,parent=p,pos=[float(q) for q in a]) for b,p,a in zip(BONES,PAR,rig(key))]; json.dump(J,open(f'{OUT}/pet.json','w')); print(key,'triangles',sum(s['nf'] for s in J['surfaces']),{n:sum(len(q[6]) for q in PARTS if q[1]==n) for n in dict.fromkeys(q[1] for q in PARTS)})
if __name__=='__main__': main(sys.argv[1],sys.argv[2])
