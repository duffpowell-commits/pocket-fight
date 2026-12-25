"""grey views of heads: python3 gray.py OUT KEY  (KEY: ponytail, locs, bob, waves). Writes OUT.png: front, both three-quarter views, side"""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import folk as K, girl as GL; from lib import *; import who
def go(out,w,views=(('front',0),('q',40),('q2',-40),('side',90)),size=560):
    o,E=K.head(w.get('mix',0),w.get('F'),w.get('X')); B=[GL.ball(c,r) for c,r in E]; I=[]
    for c,r in E: b=GL.ball(c,r*1.004,'iris'); bm=bmesh.new(); bm.from_mesh(b.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if math.hypot(v.co.x,v.co.z)>.0080 or v.co.y>0],context='VERTS'); bm.to_mesh(b.data); bm.free(); I.append(b)
    M={b.name:mat('i',(.05,.03,.02),.2) for b in I}; grey([o]+B+I,(0,-.06,1.285),out,size=size,dist=.76,mats=M,views=views)
go(sys.argv[1],who.WHO[sys.argv[2]])
