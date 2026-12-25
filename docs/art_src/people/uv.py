import sys; sys.path.insert(0,'/home/user/wm/human'); from lib import *
clear(); D=load('civilian_woman_rig'); o=D['base']; me=o.data; v=co(o); print(len(v)); uv=np.zeros(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2); print(uv.min(0),uv.max(0)); li=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',li)
hd=v[:,2]>1.18; print('head verts',hd.sum()); h=v[li][:,2]>1.18; print('head uv',uv[h].min(0),uv[h].max(0))
# landmarks along the middle line, front
m=np.where((np.abs(v[:,0])<.0008)&(v[:,1]<-.03)&(v[:,2]>1.12))[0]; m=m[np.argsort(-v[m,2])]
for i in m: print(i,v[i].round(4))
