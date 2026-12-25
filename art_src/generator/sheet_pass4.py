from PIL import Image,ImageDraw,ImageFont
ft=lambda z: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',z); B='/home/user/wm/pass4_before/_rev_2_'; A='/home/user/wm/pass4_after/_rev_%d_'; O='/tmp/'
def crop(p,cx,cy,z,W,H):
    a=Image.open(p+'.png').convert('RGB'); w,h=a.size; ch=h/z; cw=ch*W/H; x=min(max(w*cx-cw/2,0),w-cw); y=min(max(h*cy-ch/2,0),h-ch); return a.crop((int(x),int(y),int(x+cw),int(y+ch))).resize((W,H),3)
W,H,g=900,560,14; rows=[('col_side_w0',.417,.50,1.10),('col_quarter_w0',.52,.45,1.35),('col_game_w0',.40,.42,1.45),('col_quarter_w1',.45,.42,1.1)]
im=Image.new('RGB',(2*W+3*g,80+len(rows)*(H+g)),'#171d26'); d=ImageDraw.Draw(im)
for i,(t,c,p) in enumerate((('Earlier today','#9fb0c0',B),('Now','#f0b050',A%2))):
    d.text((g+i*(W+g)+4,14),t,font=ft(44),fill=c)
    for r,(n,cx,cy,z) in enumerate(rows): im.paste(crop(p+n,cx,cy,z,W,H),(g+i*(W+g),80+r*(H+g)))
im.save(O+'15.jpg',quality=90)
W,H=620,440; im=Image.new('RGB',(3*W+4*g,70+3*(H+g)),'#171d26'); d=ImageDraw.Draw(im)
for i,(k,t) in enumerate(((1,'Fox first'),(2,'More owl'),(3,'More snake'))):
    x=g+i*(W+g); d.text((x+4,14),t,font=ft(36),fill='#f0b050')
    for j,(n,cx,cy,z) in enumerate((('col_face_w0',.55,.48,1.35),('col_side_w-1',.417,.50,1.0),('col_quarter_w1',.45,.42,1.15))): im.paste(crop(A%k+n,cx,cy,z,W,H),(x,64+j*(H+g)))
im.save(O+'16.jpg',quality=90)
