from PIL import Image
exec(open('/tmp/five.py').read().split("def sheet")[0]); D='/mnt/project-files/wildmade/blend/'
C={'quarter':(230,30,1070,641),'face':(300,30,1220,699),'game':(280,110,920,575)}
def I(d,p,l,v): return Image.open(f'{d}/{p}-{l}_{v}.png').convert('RGB').crop(C[v]).resize((640,466),3)
im=Image.new('RGB',(1920,466*4))
for j,(k,b) in enumerate((('S','S'),('8','p8'))):
  for i,v in enumerate(('quarter','face','game')): im.paste(I('/tmp/look_before',b,'merge',v),(640*i,932*j)); im.paste(I('/tmp/look',k,'six',v),(640*i,932*j+466))
  lab(im,18,932*j+14,'Number 6 before'); lab(im,18,932*j+480,'Number 6 now')
im.save(D+'35-number-6-before-and-now.jpg',quality=88)
g=Image.open('/tmp/look/group_front.png').convert('RGB'); g.crop((120,90,1480,855)).save(D+'36-all-five-together.jpg',quality=90)
m=Image.new('RGB',(1920,466*3))
for j,(k,t) in enumerate((('7','Moon stag'),('9','Night jaguar'),('boar','Boar'))):
  for i,v in enumerate(('quarter','face','game')): m.paste(I('/tmp/look',k,'six',v),(640*i,466*j))
  lab(m,18,466*j+14,t)
m.save(D+'37-stag-jaguar-boar.jpg',quality=88)
