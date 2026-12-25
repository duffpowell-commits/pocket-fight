from PIL import Image,ImageDraw,ImageFont
ft=lambda z: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',z)
W,H,g=760,540,12; im=Image.new('RGB',(2*W+3*g,70+2*(H+g)+60+540+g),'#171d26'); d=ImageDraw.Draw(im); d.text((g,14),'Fox-snake-owl in plain grey: shape only',font=ft(36),fill='#f1eee2')
for i,k in enumerate(('front','side','quarter','rear')):
    a=Image.open(f'/tmp/clay_{k}.png').convert('RGB'); a=a.crop(((a.width-W)//2,0,(a.width+W)//2,H)); x,y=g+(i%2)*(W+g),70+(i//2)*(H+g); im.paste(a,(x,y)); d.text((x+12,y+8),{'front':'Front','side':'Side','quarter':'Three-quarter','rear':'Back'}[k],font=ft(28),fill='#171d26')
y=70+2*(H+g); d.text((g,y+6),"The boar fight's camera, whole phone screen",font=ft(30),fill='#f0b050'); im.paste(Image.open('/tmp/clay_game.png').convert('RGB'),(g+(2*W+g-1170)//2,y+55)); im.save('/tmp/clay.jpg',quality=91)
