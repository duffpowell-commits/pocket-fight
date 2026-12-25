from compose import *
def crop(p,box): return Image.open(p).convert('RGB').crop(box)
def cover(im,w,h): s=max(w/im.width,h/im.height); im=im.resize((int(im.width*s)+1,int(im.height*s)+1),Image.LANCZOS); x,y=(im.width-w)//2,(im.height-h)//2; return im.crop((x,y,x+w,y+h))
def photos():
    S=new(1200,2560); d=ImageDraw.Draw(S); head(d,30,24,'Real photos in, one pet out',50)
    P=[('Cat','gives face, fur, eyes',crop('ref/cat_chelsea.png',(20,0,400,300))),('Zebra','gives the stripes',crop('ref/zebra_grants_fws.png',(0,90,640,650))),('Snake','gives scales and green',crop('ref/snake_rough_green_fws.png',(320,150,640,470)))]
    for i,(a,b,im) in enumerate(P): S.paste(cover(im,376,300),(24+i*392,104)); d.text((30+i*392,414),a,font=f(36,'Bold'),fill=AMB); d.text((30+i*392,458),b,font=f(29,'Medium'),fill=INK)
    for i,(k,t) in enumerate((('A','Cat leads'),('B','Snake leads'),('C','Zebra leads'))):
        y=540+i*660; S.paste(panel(740,630),(24,y)); put(S,pet(k),(44,y+20,700,590)); h=cut(Image.open(f'final/h_{k}.png')); S.paste(panel(396,630),(780,y)); im=Image.open(f'final/h_{k}.png').convert('RGBA'); im=im.resize((470,470),Image.LANCZOS).crop((37,0,433,470)); S.paste(im,(780,y+160),im); head(d,46,y+14,t,40,AMB)
    d.text((30,2524),'Photos: Stefan van der Walt (CC0), Gary Stolz/USFWS and Mike Boylan/USFWS (public domain)',font=f(22,'Medium'),fill=DIM)
    S.save(O+'5-real-photos-new-blend.jpg',quality=90)
def eyes():
    S=new(1200,760); d=ImageDraw.Draw(S); head(d,30,24,'The eyes',50)
    for i,(p,t,c) in enumerate((('final_v1/A.png','Before: each eye looked its own way',DIM),('final/A.png','Now: both look the same way',AMB))):
        im=Image.open(p).convert('RGBA'); im=im.crop((600,190,900,490)).resize((560,560),Image.LANCZOS); S.paste(panel(572,572),(24+i*584,160)); S.paste(im,(30+i*584,166),im); d.text((30+i*584,108),t,font=f(31,'Bold'),fill=c)
    S.save(O+'6-eyes-before-and-now.jpg',quality=91)
def engine():
    S=new(1200,1110); d=ImageDraw.Draw(S); head(d,30,24,'Running in the game engine',50)
    for i,(n,t) in enumerate((('front','Look around it'),('walk1','Tap grass, it walks'),('face','See its face'))):
        im=Image.open(f'/tmp/pet/{n}.png').convert('RGB'); S.paste(cover(im.crop((0,150,720,1170)),380,540*1),(20+i*392,170)) if 0 else S.paste(im.crop((0,128,720,1280)).resize((380,608),Image.LANCZOS),(20+i*392,170)); d.text((26+i*392,112),t,font=f(33,'Bold'),fill=AMB)
    S=S.crop((0,0,1200,808)); S.save(O+'7-in-the-game-engine.jpg',quality=90)
if __name__=='__main__': photos(); eyes(); engine()
