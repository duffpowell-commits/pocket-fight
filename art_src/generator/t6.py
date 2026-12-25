import sys; from render import *; import photo; from animals import blend
g=pure('cat'); p=photo.palette('cat'); g['pal'].update(p,iris=photo.iris('cat')); g['pat'].update(stripe=.7,edge=.55); g['coat']['ruff']=.35; g['extra']=dict(photo='cat',nosecol='9c4a36',eyering=0,tips=.5)
c,V=build(g,yaw=-30,hairn=140000,seed=1); hv=V[np.linalg.norm(V-c.hc,axis=1)<c.hs*1.55]; shoot(hv,'/home/user/wm/h_cat.png',res=700,spp=20)
