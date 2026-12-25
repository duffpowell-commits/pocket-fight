import sys; from render import *; from animals import blend
N=['cat','snake','zebra']
V3=dict(
 A=dict(lead='cat',tail='cat',seed=3,yaw=-38,over=dict(coat=dict(crestend=.80,crest=.10,tuft=.35,ruff=.5),frame=dict(ta=5,tc=120,sway=.06,tl=1.45),extra=dict(scalesize=.030))),
 B=dict(lead='snake',face='cat',eyes='snake',seed=5,yaw=-46,pitch=-8,over=dict(coat=dict(crestend=.30,crest=.16,tuft=.6,ruff=.25),frame=dict(bl=1.2,tl=1.9,sway=.24,ta=-6,tc=50,lg=.24,lh=.25,nl=.74,na=70),extra=dict(scalesize=.036,taper=1,tailang=[-12,-8,5,25,55,85,95,60,0,-40]))),
 C=dict(lead='zebra',face='snake',eyes='cat',ears='zebra',seed=8,yaw=-36,pitch=-12,over=dict(coat=dict(crestend=.22,crest=.19,tuft=.9),frame=dict(lg=.80,lh=.82,nl=.68,na=60,bl=.86,ungul=.85,tl=1.1,ta=-45,tc=50),head=dict(whisk=0),extra=dict(scalesize=.028,tailang=[-10,-45,-65,-60,-40,-10,10]))))
if __name__=='__main__':
  for k in sys.argv[1]:
    q=dict(V3[k]); sd=q.pop('seed'); cam={i:q.pop(i) for i in ('yaw','pitch') if i in q}; g=blend(N,**q)
    c,V=build(g,seed=sd,hairn=240000,**cam); shoot(V,f'/home/user/wm/x_{k}.png',res=640,spp=20)
    if 'h' in sys.argv[2:]:
        hv=V[np.linalg.norm(V-c.hc,axis=1)<c.hs*1.7]; [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type in('CAMERA','LIGHT') or o.name.startswith('g')]
        shoot(hv,f'/home/user/wm/h_{k}.png',res=560,spp=20)
