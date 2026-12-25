import glob; from PIL import Image,ImageDraw,ImageFont
b=[f for f in glob.glob('/home/user/pocket-fight/assets/**/*.ttf',recursive=True) if 'old' in f] or ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"]; ft=lambda z: ImageFont.truetype(b[0],z)
W,H,g=900,675,14; im=Image.new('RGB',(2*W+3*g,130+H+g+H+g+300),'#171d26'); d=ImageDraw.Draw(im)
for i,(k,t) in enumerate((('_face_2','Three: fox, snake, owl'),('_face_5','Five: plus elk and shark'))):
    x=g+i*(W+g); d.text((x+6,40),t,font=ft(46),fill='#f0b050'); w=Image.open(f'/tmp/face/{k}_whole.png').convert('RGB'); q=Image.open(f'/tmp/face/{k}_quarter.png').convert('RGB')
    im.paste(w.resize((W,H),3),(x,120)); im.paste(q.resize((W,H),3),(x,120+H+g)); s=w.resize((320,240),3); y=120+2*(H+g)+16; im.paste(s,(x,y)); d.text((x+345,y+90),'Phone size',font=ft(34),fill='#f1eee2')
im.save('/tmp/five.jpg',quality=91)
