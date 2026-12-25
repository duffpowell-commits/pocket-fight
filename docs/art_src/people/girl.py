"""One good face: a MakeHuman base head (CC0) shaped into a young adult of our own. python3 girl.py OUT(.npz) [grey]"""
import sys; sys.path.insert(0,'/home/user/wm/human'); from lib import *
ss=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a+1e-12),0,1))
def bump(v,c,r,p=1.): d=np.linalg.norm((v-np.array(c))/np.array(r),axis=1); return np.clip(1-d**2,0,1)**max(2.,2*p)
def shape(v,E,f):
    """v head points; E eye centres (x>0 first). f = what to change. Everything is a soft push on the real head"""
    s=np.sign(v[:,0]+1e-12); ax=np.abs(v[:,0]); m=np.c_[ax,v[:,1],v[:,2]]; e=np.array([abs(E[0]),E[1],E[2]]); d=np.zeros_like(m)
    mz=1.2486; ex=1+f['eye']*bump(m,e+[0,-.006,.0],(.043,.055,.040),1.05)*ss(.0015,.0150,ax); q=(m-e)*np.c_[ex,np.ones(len(m)),1+f['open']*(ex-1)/max(f['eye'],1e-6)]+e; q[:,1]=m[:,1]; d+=q-m
    d[:,2]+=f['tilt']*bump(m,e+[.017,-.004,.002],(.016,.03,.014))                                                # outer corners up
    d[:,1]+=-.0022*f['lips']*(bump(m,(0,-.129,1.2545),(.020,.014,.0085))+1.1*bump(m,(0,-.127,1.2425),(.019,.014,.0085))); d[:,2]+=f['lips']*(.0011*bump(m,(0,-.129,1.2570),(.022,.014,.007))-.0014*bump(m,(0,-.126,1.2395),(.020,.014,.007)))
    k=bump(m,(.0250,-.112,mz+.0005),(.014,.026,.012)); d+=f['smile']*k[:,None]*np.array([.0026,.0012,.0042]); k=bump(m,(.036,-.108,1.272),(.024,.026,.022)); d+=f['smile']*k[:,None]*np.array([.0012,-.0022,.0028])
    k=bump(m,(.048,-.075,1.236),(.030,.050,.034)); d[:,0]+=f['jaw']*k*.006; k=bump(m,(.0,-.112,1.222),(.022,.030,.018)); d+=f['chin']*k[:,None]*np.array([0,-.0040,-.0030]); d[:,0]-=f['chinnarrow']*k*ax*.25
    k=bump(m,(.052,-.080,1.283),(.022,.034,.018)); d[:,0]+=f['cheek']*k*.0040; d[:,1]-=f['cheek']*k*.0022; k=bump(m,(.044,-.092,1.252),(.020,.030,.022)); d[:,0]-=f['hollow']*k*.0030
    k=bump(m,(0,-.137,1.2775),(.016,.020,.014)); d+=f['nosetip']*k[:,None]*np.array([0,-.0022,.0018]); k=bump(m,(.012,-.124,1.2715),(.012,.018,.010)); d[:,0]+=f['nosew']*k*.0024; k=bump(m,(0,-.127,1.297),(.013,.020,.020)); d[:,1]-=f['bridge']*k*.0030
    k=ss(1.224,1.188,v[:,2])*ss(1.125,1.165,v[:,2]); d[:,0]-=f['neck']*k*ax; d[:,1]+=f['neck']*k*.030*ss(-.020,-.055,v[:,1])                       # a slimmer neck, set back under the jaw
    k=bump(m,(.049,-.050,1.243),(.024,.034,.024)); d[:,0]+=f['corner']*k*.0050; d[:,2]-=f['corner']*k*.0022
    zz=.052*ss(1.270,1.208,v[:,2]); d[:,2]+=f['short']*zz                                                      # nose to chin shorter, the neck rides up with it
    k=ss(1.318,1.214,v[:,2])*ss(-.02,-.075,v[:,1]); d[:,0]-=f['slim']*k*ax                                       # the lower face comes in toward the chin
    k=bump(m,e+[.002,-.010,-.0105],(.020,.022,.0075)); d[:,2]+=f['lowlid']*k*.0022                                  # lower lids up: a smile that reaches the eyes
    a=v[:,0]>0; k=bump(m,(.0250,-.112,mz+.0005),(.015,.026,.014)); d+=(a*f['smirk'])[:,None]*k[:,None]*np.array([.0022,.0008,.0038]); k=bump(m,(.030,-.118,1.262),(.020,.026,.018)); d+=(a*f['smirk'])[:,None]*k[:,None]*np.array([.0010,-.0018,.0024])
    o=v.copy(); o[:,0]+=s*d[:,0]; o[:,1:]+=d[:,1:]; return o
F0=dict(eye=1.10,open=1.22,short=.24,slim=.22,lowlid=-.6,smirk=.55,ball=1.62,tilt=.0016,lips=-.35,smile=2.3,jaw=.0,chin=.7,chinnarrow=1.5,cheek=.5,hollow=.45,nosetip=.9,nosew=.0,bridge=1.3,neck=.27,corner=1.)
def head(name='civilian_woman_rig',f=F0,low=1.115):
    clear(); D=load(name); o=D['base']; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<low or abs(v.co.x)>.16],context='VERTS'); 
    # only the piece that holds the face (drops the arms)
    seen=set(); st=[max(bm.verts,key=lambda v:v.co.z)]; seen.add(st[0])
    while st:
        a=st.pop()
        for e in a.link_edges:
            b=e.other_vert(a)
            if b not in seen: seen.add(b); st.append(b)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if v not in seen],context='VERTS'); bm.to_mesh(o.data); bm.free()
    h=co(D['high-poly']); E=[]; 
    for sd in (1,-1): p=h[h[:,0]*sd>0]; lo,hi=p.min(0),p.max(0); r=(hi[0]-lo[0])/2*.985; E.append((np.array([(lo[0]+hi[0])/2,lo[1]+r+.0009,(lo[2]+hi[2])/2]),r))
    v=shape(co(o),E[0][0],f); E=[(np.array([c[0],c[1]+(f['ball']-1)*r+.0004,c[2]]),r*f['ball']) for c,r in E]; 
    for c,r in E:                                                          # the lids lie on the eye, never inside it
        q=v-c; L=np.linalg.norm(q,axis=1); k=(L<r+.0016)&(L>r-.0060)&(q[:,1]<-r*.25); v[k]=c+q[k]/L[k][:,None]*(r+.0016)
    setco(o,v); [bpy.data.objects.remove(D[k]) for k in ('eyebrow001','eyelashes01','high-poly')]
    return o,E
def ball(c,r,n='eye'): bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,radius=r,location=c); b=bpy.context.object; b.name=n; return b
if __name__=='__main__':
    o,E=head(); print('eyes',E); B=[ball(c+np.array([0,.0004,0]),r*1.0) for c,r in E]
    # what an eye looks at matters even in grey: a dark iris disc
    I=[]
    for (c,r) in E: b=ball(c+np.array([0,.0004-r*.0,0]),r*1.004,'iris'); bm=bmesh.new(); bm.from_mesh(b.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if math.hypot(v.co.x-0*.001,v.co.z)>.0070 or v.co.y>0],context='VERTS'); bm.to_mesh(b.data); bm.free(); I.append(b)
    M={b.name:mat('i',(.05,.03,.02),.2) for b in I}; grey([o]+B+I,(0,-.06,1.275),'/tmp/h/girl',size=620,dist=.78,mats=M)
