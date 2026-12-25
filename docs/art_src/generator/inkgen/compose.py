from PIL import Image,ImageDraw,ImageFont,ImageFilter
import numpy as np,os,sys
W='/home/user/wm/'; O='/mnt/project-files/wildmade/blend/'; os.makedirs(O,exist_ok=True)
f=lambda s,b='SemiBold':ImageFont.truetype(f'/usr/share/fonts/opentype/inter/Inter-{b}.otf',s)
INK=(236,233,224); DIM=(168,178,192); AMB=(240,178,84); BG=(24,30,40); PAN=(47,57,72)
def new(w,h): return Image.new('RGB',(w,h),BG)
def panel(w,h):
    y,x=np.mgrid[0:h,0:w]; d=np.sqrt(((x-w/2)/(w*.62))**2+((y-h*.50)/(h*.62))**2)[...,None]; c=np.array([104,118,138])*(1-np.clip(d,0,1)**1.5)+np.array(PAN)*np.clip(d,0,1)**1.5
    return Image.fromarray(np.clip(c+np.random.default_rng(0).normal(0,1.2,c.shape),0,255).astype('uint8'))
def cut(im,m=None):
    im=im.convert('RGBA'); a=np.asarray((m or im).convert('RGBA'))[...,3]; ys,xs=np.where(a>60); return im.crop((max(0,xs.min()-14),max(0,ys.min()-10),min(im.width,xs.max()+15),min(im.height,ys.max()+30)))
def pet(k):
    im=cut0(k); return im
def cut0(k):
    im=Image.open(f'{W}final/{k}.png').convert('RGBA'); m=Image.open(f'{W}final/{k}_m.png').convert('RGBA'); ma=np.asarray(m)[...,3]/255.; a=np.array(im); ys,xs=np.where(ma>.25)
    x0,x1,y0,y1=xs.min()-14,xs.max()+15,ys.min()-10,ys.max()+30; H,Wd=ma.shape; y,x=np.mgrid[0:H,0:Wd]
    r=np.clip(np.minimum(x-x0,x1-x)/110.,0,1)*np.clip((y1-y)/26.,0,1); r=r*r*(3-2*r); a[...,3]=(a[...,3]*np.maximum(ma,r)).astype('uint8')
    return Image.fromarray(a).crop((max(0,x0),max(0,y0),min(Wd,x1),min(H,y1)))
def _old(k): return cut(Image.open(f'{W}final/{k}.png'),Image.open(f'{W}final/{k}_m.png'))
def today(n): return cut(Image.open(f'{W}today/{n}.png'))
def sil(k,old=False):
    m=(Image.open(f'{W}today/{k}.png') if old else Image.open(f'{W}final/{k}_m.png')).convert('RGBA'); a=np.asarray(m)[...,3]
    if old: a=(a>150)*255
    im=Image.new('RGBA',m.size,(16,20,28,255)); im.putalpha(Image.fromarray(a.astype('uint8'))); return cut(im)
def fit(im,w,h): s=min(w/im.width,h/im.height); return im.resize((max(1,int(im.width*s)),max(1,int(im.height*s))),Image.LANCZOS)
def put(bg,im,box,anchor='c'):
    x,y,w,h=box; im=fit(im,w,h); p=(int(x+(w-im.width)/2),int(y+(h-im.height)*(1 if anchor=='b' else .5))); bg.paste(im,p,im)
def head(d,x,y,t,s=46,c=INK,b='Bold',**k): d.text((x,y),t,font=f(s,b),fill=c,**k)
def tags(d,x,y,items,w):
    cx=x
    for a,t in items:
        d.text((cx,y),a,font=f(32,'Bold'),fill=AMB); d.multiline_text((cx,y+42),t,font=f(30,'Medium'),fill=INK,spacing=6); cx+=w/len(items)
def one():
    rows=[('Cat + snake + zebra','cat_snake_zebra','A',[('Cat leads','body, face, fur'),('Snake','long tail, scales'),('Zebra','stripes, dark crest')]),
          ('Shark + rabbit + wolf','shark_bunny_wolf','E',[('Wolf leads','face, ruff, stance'),('Shark','skin, fin, gills, tail'),('Rabbit','ears, big haunches')]),
          ('Owl + croc + deer','owl_crocodile_deer','D',[('Deer leads','legs, hooves, antlers'),('Owl','face, feather chest'),('Croc','ridge, tail, scales')])]
    H=840; S=new(1200,110+H*3); d=ImageDraw.Draw(S)
    head(d,40,34,'In the game today',42,DIM); head(d,500,34,'Blended',42,AMB)
    for i,(t,old,k,tg) in enumerate(rows):
        y=110+i*H; S.paste(panel(420,620),(24,y+70)); S.paste(panel(700,620),(476,y+70)); head(d,24,y+8,t,44)
        put(S,today(old),(44,y+130,380,500)); put(S,pet(k),(492,y+86,668,590)); tags(d,30,y+712,tg,1160)
    S.save(O+'1-today-vs-blended.jpg',quality=90)
def two():
    rows=[('A','Cat leads','A striped hunter.\nFur melts into scales\ndown the legs and tail.'),('B','Snake leads','Long, low and scaled.\nCat face and whiskers,\nzebra crest on the neck.'),('C','Zebra leads','Tall, on hooves.\nScaled snake face and\ntongue, cat-slit eyes.')]
    H=780; S=new(1200,150+H*3); d=ImageDraw.Draw(S); head(d,30,24,'Cat + snake + zebra, three players',50); d.text((30,90),'Same three animals. What changed: who leads, who gives face, eyes, ears.',font=f(32,'Medium'),fill=DIM)
    for i,(k,t,s) in enumerate(rows):
        y=150+i*H; S.paste(panel(760,740),(24,y+10)); put(S,pet(k),(44,y+30,720,700)); head(d,815,y+40,t,44,AMB); d.multiline_text((815,y+106),s,font=f(31,'Medium'),fill=INK,spacing=10)
        d.rounded_rectangle((815,y+300,1175,y+640),20,fill=(150,160,174)); put(S,sil(k),(835,y+320,320,300))
    S.save(O+'2-same-animals-three-pets.jpg',quality=90)
def three():
    S=new(1200,1660); d=ImageDraw.Draw(S); L=(158,168,182)
    head(d,30,24,'As black shapes',50); 
    for r,(lab,old,ks) in enumerate((('Today',True,['cat_snake_zebra','shark_bunny_wolf','owl_crocodile_deer']),('Blended',False,['A','E','D']))):
        y=100+r*430; head(d,30,y+4,lab,38,AMB if r else DIM)
        for i,k in enumerate(ks): d.rounded_rectangle((24+i*392,y+60,24+i*392+376,y+400),20,fill=L); put(S,sil(k,old),(44+i*392,y+80,336,300))
    y=985; head(d,30,y,'Small, the size they would be walking the world',44); S.paste(panel(1152,560),(24,y+76))
    for i,k in enumerate('ABCED'): put(S,pet(k),((50,430,810,230,640)[i],y+(110 if i<3 else 360),300,230),'b')
    S.save(O+'3-shapes-and-small-size.jpg',quality=90)
def four():
    S=new(1200,1130); d=ImageDraw.Draw(S); head(d,30,24,'Still fails: ant + horse',50)
    S.paste(panel(420,640),(24,110)); S.paste(panel(700,640),(476,110)); put(S,today('ant_horse'),(44,180,380,480)); put(S,pet('F'),(492,126,668,610)); head(d,44,122,'Today',36,DIM); head(d,496,122,'Blended',36,AMB)
    d.multiline_text((30,785),'An ant has no backbone, no neck and six legs, so none of its body has\na place to go on a horse. It ends up as a sick, thin-waisted horse with\nantennae, and hardly anyone would guess ant.\n\nFix: insects need their own body plan. Until one exists, keep the\nanimals to ones with a backbone.',font=f(33,'Medium'),fill=INK,spacing=12)
    S.save(O+'4-still-fails.jpg',quality=90)
if __name__=='__main__':
    for a in sys.argv[1:]: dict(zip('1234',(one,two,three,four)))[a]()
