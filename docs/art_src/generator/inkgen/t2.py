import sys; from render import *
for n in sys.argv[1:]:
    c,V=build(pure(n)); shoot(V,f'/home/user/wm/t_{n}.png',res=760,spp=32)
