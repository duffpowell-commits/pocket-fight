"""grey views of head variants, same cameras. python3 probe.py OUT f=val,f=val  (f 'raw' = the untouched base)"""
import sys; sys.path.insert(0,'/home/user/wm/human'); import girl as GL, girl2 as G2; from lib import *
def go(out,f,only=None,views=(('front',0),('q',40),('q2',-40),('side',90)),size=620):
    o,E=G2.head(f,only) if only!='old' else GL.head(f=f); B=[GL.ball(c,r) for c,r in E]; I=[]
    for c,r in E: b=GL.ball(c,r*1.004,'iris'); bm=bmesh.new(); bm.from_mesh(b.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if math.hypot(v.co.x,v.co.z)>.0080 or v.co.y>0],context='VERTS'); bm.to_mesh(b.data); bm.free(); I.append(b)
    M={b.name:mat('i',(.05,.03,.02),.2) for b in I}; grey([o]+B+I,(0,-.06,1.285),out,size=size,dist=.72,mats=M,views=views)
if __name__=='__main__':
    f=dict(G2.F0); only=None if sys.argv[2]=='all' else [] if sys.argv[2]=='raw' else sys.argv[2].split('+')
    for a in (sys.argv[3].split(',') if len(sys.argv)>3 else []): k,v=a.split('='); f[k]=float(v)
    go(sys.argv[1],f,only)
