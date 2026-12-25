import sys; sys.path.insert(0,'/home/user/wm/human'); from lib import *
for n in sys.argv[1:]:
    clear(); D=load(n); v=co(D['base']); print(n,{k:len(o.data.vertices) for k,o in D.items()},'quads',sum(len(p.vertices)==4 for p in D['base'].data.polygons),len(D['base'].data.polygons),v.min(0),v.max(0)); e=co(D['high-poly']); print('eyes',e.min(0),e.max(0)); z=e[:,2].mean()
    for o in D.values(): crop(o,z-.30)
    grey(list(D.values()),(0,float(e[:,1].mean())+.03,float(z)-.03),'/tmp/h/'+n)
