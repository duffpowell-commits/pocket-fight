"""Many people from one clean pair of heads (MakeHuman woman and man, CC0). Both share the same points, so a head can sit anywhere between them, and past them.
Then each person gets their own bones: every change slides skin along the face (girl2.py) or raises a broad, soft area (raise_), so nothing bulges."""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from lib import *; import girl as G1, girl2 as G; from scipy.spatial import cKDTree
hump,plate,ss=G.hump,G.plate,G.ss
LM=dict(chin=(0,-.122,1.2125),mouth=(0,-.129,1.2485),corner=(.0245,-.113,1.2485),nose=(0,-.130,1.2790),tip=(0,-.137,1.2775),cheek=(.040,-.103,1.2745),brow=(0,-.128,1.3280),top=(0,-.05,1.405),ala=(.0145,-.122,1.2760),jaw=(.0560,-.055,1.2430))
def uvs(me): u=np.zeros(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',u); l=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',l); return u.reshape(-1,2).round(6),l
_M=None
def man():
    """where every point of the woman's mesh sits on the man, scaled and moved to the same place"""
    global _M
    if _M is None:
        clear(); d=load('civilian_man_rig',('base','high-poly')); u,l=uvs(d['base'].data); _M=(u,co(d['base'])[l],co(d['high-poly']))
    return _M
def head(mix=0.,F=None,X=None):
    f=dict(G.F0,**(F or {})); x=dict(nw=0,nb=0,np=0,nl=0,lip=0,lipo=0,lipw=0,cheek=0,bone=0,ridge=0,jaw=0,long=0,chin=0,wide=0,hollow=0); x.update(X or {}); mu,mv,me_=man(); z={k:0. for k in G1.F0}; z['ball']=1.; o,E=G1.head(f=z); W=co(o); u,l=uvs(o.data); d,i=cKDTree(mu).query(u); assert d.max()<1e-4
    m=np.zeros_like(W); m[l]=mv[i]; h=W[:,2]>1.20; a,b=W[h],m[h]; s=np.sqrt(((a-a.mean(0))**2).sum()/((b-b.mean(0))**2).sum()); t=a.mean(0)-s*b.mean(0); D=s*m+t-W; ids={k:np.linalg.norm(W-np.array(p),axis=1).argmin() for k,p in LM.items()}
    if mix:
        v=W+mix*D; E2=[]
        for j,sd in enumerate((1,-1)): p=me_[me_[:,0]*sd>0]; lo,hi=p.min(0),p.max(0); r=(hi[0]-lo[0])/2*.985; c=s*np.array([(lo[0]+hi[0])/2,lo[1]+r+.0009,(lo[2]+hi[2])/2])+t; e,r0=E[j]; E2.append((e+mix*(c+np.array([0,.0004,0])-e),r0+mix*(s*r-r0)))
        for c,r in E2: q=v-c; L=np.linalg.norm(q,axis=1); k=(L<r+.0016)&(L>r-.0060)&(q[:,1]<-r*.25); v[k]=c+q[k]/L[k][:,None]*(r+.0016)
        E=E2
    else: v=W.copy()
    lm={k:v[n].copy() for k,n in ids.items()}; setco(o,v); v,E=shape(v,G.norm(o),E,f,x,lm); setco(o,v); return o,E
def shape(v,N,E,f,x,lm):
    P=lambda n: G.toP(lm[n][None])[0]; B=base(v,N,E,P); p=G.toP(v); p0=p.copy(); fr=(p[:,2]>.055)&(np.abs(p[:,0])<.150)&(p[:,1]>-.120)
    p=mouth(p,B,f,x,P); p=nose(p,B,f,x,P); p,E=G.eyes(p,B,E,f); ec=[G.toP(c[None])[0] for c,_ in E]; ax=np.abs(p[:,0]); w=p[:,1]
    # broad, soft lifts: metres straight out of the face
    e=ec[0]; r_=lambda c,a,b: hump(np.hypot((ax-c[0])/a,(w-c[1])/b)); ck=P('cheek'); jw=P('jaw'); up=np.zeros(len(p))
    up+=x['bone']*r_((abs(e[0])+.022,e[1]-.026),.034,.026)+x['cheek']*r_((ck[0]+.012,ck[1]-.014),.050,.050)-x['hollow']*r_((ck[0]+.016,ck[1]-.022),.026,.030)+x['ridge']*r_((abs(e[0])-.004,e[1]+.0225),.034,.016)+x['jaw']*r_((jw[0],jw[1]),.050,.034); front=ss(.062,.075,p[:,2]); p[:,2]+=up*front
    mv=np.abs(p-p0).max(1)>1e-9; v=v.copy(); v[mv]=G.frP(p[mv]); return lower(v,E,f,x,lm)
class base(G.Base):
    def __init__(s,v,N,E,P):
        p=G.toP(v); n=(v-G.C)/p[:,2:3]; m=(v[:,2]>1.195)&(np.abs(p[:,0])<.150)&((N*n).sum(1)>.25)&(p[:,2]>.070); u,w=np.abs(p[:,0]),p[:,1]; e=G.toP(E[0][0][None])[0]; mo=P('mouth'); no=P('nose')
        m&=~((np.hypot((u-abs(e[0]))/1.35,w-e[1])<.0135)|((u<.023)&(np.abs(w-mo[1])<.0175))|((u<.022)&(w>no[1]-.013)&(w<no[1]+.042))|(np.hypot(v[:,1]+.022,(v[:,2]-1.29)*.7)<.032)&(np.abs(v[:,0])>.058)); A=s.terms(p[m,0],p[m,1]); y=p[m,2]; k=np.ones(len(y),bool)
        for it in range(12): s.c=np.linalg.solve(A[k].T@A[k]+1e-9*k.sum()*np.eye(A.shape[1]),A[k].T@y[k]); e_=y-A@s.c; k=(e_>-max(.0022,.008-.001*it))&(e_<max(.0030,.010-.001*it))
def mouth(p,B,f,x,P):
    q=f['smile']; c0=P('corner'); k0=P('cheek'); c0=c0+np.array([-.0007*0,0,0]); mo=P('mouth'); m=(p[:,2]>.07)&(np.abs(p[:,0])<.085)&(p[:,1]>-.095)&(p[:,1]<.03)
    def fn(Q):
        ax=np.abs(Q[:,0]); s=np.sign(Q[:,0]); near=plate(np.hypot(ax/.034,(Q[:,1]-mo[1])/.0125),.60,1.45); w=mo[1]+(Q[:,1]-mo[1])*(1+x['lip']*near); u=Q[:,0]*(1+x['lipw']*near); ax=np.abs(u); c=hump(np.hypot((ax-c0[0]-.002)/.034,(w-c0[1])/.030)); k=hump(np.hypot((ax-k0[0])/.030,(w-k0[1])/.027))
        o=G.slide(Q,B,u+s*q*(.0040*c+.0006*k),w+q*(.0038*c+.0034*k)); o[:,2]+=q*(.0004*k-.0002*c)+x['lipo']*hump(np.hypot(ax/.034,(Q[:,1]-mo[1])/.0150)); return o
    return G.on_part(p,m,fn)
def nose(p,B,f,x,P):
    b=P('nose'); t=P('tip'); br=P('brow'); m=(np.abs(p[:,0])<.044)&(p[:,1]>b[1]-.050)&(p[:,1]<br[1]+.02)&(p[:,2]>.075)
    def fn(Q):
        k=plate(np.hypot(Q[:,0]/.020,(Q[:,1]-b[1])/.018),.7,2.0); s=1+(f['nose']-1)*k; wd=plate(np.hypot(Q[:,0]/.018,(Q[:,1]-b[1]+.002)/.016),.75,2.2); u=Q[:,0]*s*(1+x['nw']*wd); w=b[1]+(Q[:,1]-b[1])*s+f['nshort']*k-x['nl']*k
        o=G.slide(Q,B,u,w,s); ht=np.clip((Q[:,1]-b[1])/(br[1]-b[1]),-.4,1.3); ridge=np.exp(-(Q[:,0]/.0085)**2)*ss(-.05,.25,ht)*ss(1.25,.80,ht); o[:,2]+=x['nb']*ridge+x['np']*hump(np.hypot(Q[:,0]/.020,(Q[:,1]-t[1])/.017)); o[:,1]+=f['tip']*hump(np.hypot(Q[:,0]/.013,(Q[:,1]-t[1])/.013))*ss(.110,.118,Q[:,2]); return o
    return G.on_part(p,m,fn)
def lower(v,E,f,x,lm):
    """jaw, chin and the length of the face, in the woman's own heights so the same numbers mean the same thing on every head"""
    ez=E[0][0][2]; zz=[1.0,1.115,LM['chin'][2],LM['mouth'][2],LM['nose'][2],1.3080,1.41]; own=[1.0,1.115,lm['chin'][2],lm['mouth'][2],lm['nose'][2],ez,1.41+(ez-1.308)]; c=lambda z: np.interp(z,own,zz)
    def go(v):
        z=c(v[:,2]); o=v.copy(); y=v[:,1]; o[:,0]*=1-f['jaw']*ss(1.300,1.222,z)*ss(1.135,1.185,z)*ss(.020,-.035,y)-f['chinw']*ss(1.250,1.222,z)*ss(1.185,1.205,z)*ss(-.075,-.100,y)-f['neck']*ss(1.215,1.185,z)*ss(1.120,1.160,z)
        o[:,0]*=1+x['wide']*ss(1.170,1.215,z)*ss(1.400,1.330,z); o[:,2]+=f['chinup']*ss(1.262,1.212,z)-x['long']*ss(1.300,1.215,z); o[:,1]-=x['chin']*np.exp(-((z-1.2140)/.012)**2)*ss(-.085,-.110,y)*np.exp(-(v[:,0]/.020)**2); return o
    return go(v),[(go(e[None])[0],r) for e,r in E]
