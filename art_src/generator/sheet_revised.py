from PIL import Image,ImageDraw,ImageFont
ft=lambda z: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',z); D='/tmp/rev/'
W,H,g=900,560,14; lab=48; A='_old'; B='_rev_2'
def crop(p,cx=.5,z=1.): a=Image.open(D+p+'.png').convert('RGB'); w,h=a.size; cw=h*W/H/z; ch=h/z; x=min(max(w*cx-cw/2,0),w-cw); y=(h-ch)*.62; return a.crop((int(x),int(y),int(x+cw),int(y+ch))).resize((W,H),3)
rows=[('Shape only, side',f'{A}_clay_side_w-1',f'{B}_clay_side_w-1',.46,1.),('Three-quarter',f'{A}_col_quarter_w-1',f'{B}_col_quarter_w0',.52,1.12),("Boar fight camera",f'{A}_col_game_w-1',f'{B}_col_game_w0',.42,1.35)]
im=Image.new('RGB',(2*W+3*g,86+len(rows)*(H+lab+g)),'#171d26'); d=ImageDraw.Draw(im)
for i,(t,c) in enumerate((('Before','#9fb0c0'),('After','#f0b050'))): d.text((g+i*(W+g)+4,18),t,font=ft(46),fill=c)
for r,(t,a,b,cx,z) in enumerate(rows):
    y=86+r*(H+lab+g); d.text((g+4,y+4),t,font=ft(30),fill='#f1eee2'); im.paste(crop(a,cx,z),(g,y+lab)); im.paste(crop(b,cx,z),(2*g+W,y+lab))
im.save('/tmp/10.jpg',quality=90)
names=[('_rev_1','Fox first'),('_rev_2','More owl'),('_rev_3','More snake')]; W,H=620,440; im=Image.new('RGB',(3*W+4*g,70+2*(H+g)),'#171d26'); d=ImageDraw.Draw(im)
for i,(k,t) in enumerate(names):
    x=g+i*(W+g); d.text((x+4,14),t,font=ft(36),fill='#f0b050')
    for j,(v,cx,z) in enumerate((('face_w0',.52,1.25),('quarter_w1',.47,1.))): im.paste(crop(f'{k}_col_{v}',cx,z).resize((W,H),3) if 0 else (lambda a:(a.crop((int(min(max(a.width*cx-a.height*W/H/z/2,0),a.width-a.height*W/H/z)),int((a.height-a.height/z)*.6),int(min(max(a.width*cx-a.height*W/H/z/2,0),a.width-a.height*W/H/z)+a.height*W/H/z),int((a.height-a.height/z)*.6+a.height/z))).resize((W,H),3)))(Image.open(D+f'{k}_col_{v}.png').convert('RGB')),(x,64+j*(H+g)))
im.save('/tmp/11.jpg',quality=90)
