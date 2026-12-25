import sys; from PIL import Image,ImageDraw,ImageFont
F="/home/user/pocket-fight/assets/"; import glob; fs=glob.glob(F+"**/*.ttf",recursive=True)
b=[f for f in fs if "old" in f] or fs or ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"]
ft=lambda z: ImageFont.truetype(b[0],z)
D,out=sys.argv[1],sys.argv[2]; V=[('_face_1','1  Fox first'),('_face_2','2  More owl (my pick)'),('_face_3','3  More snake')]; W=620; H=465; g=12
im=Image.new('RGB',(3*W+4*g,150+3*(H+g)),'#171d26'); d=ImageDraw.Draw(im); d.text((g+6,18),'Fox + snake + owl, in the game engine',font=ft(44),fill='#f1eee2')
for i,(k,t) in enumerate(V):
    x=g+i*(W+g); d.text((x+6,92),t,font=ft(34),fill='#f0b050')
    for j,v in enumerate(('front','quarter','whole')): im.paste(Image.open(f'{D}/{k}_{v}.png').convert('RGB').resize((W,H),3),(x,145+j*(H+g)))
im.save(out,quality=92)
