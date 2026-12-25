# ren.sh "k1 k2" : render built people
cd /home/user/pocket-fight; cp /home/user/wm/bust7.gd tools/_p.gd; timeout 110 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 900x900 --script tools/_p.gd -- ${1// /,} 2>&1 | grep "SCRIPT" -A3; rm -f tools/_p.gd*
for k in $1; do python3 - $k <<'P'
import sys; from PIL import Image
k=sys.argv[1]; im=Image.new('RGB',(4500,900)); [im.paste(Image.open(f'/tmp/ppl/{k}_{v}.png').convert('RGB').resize((900,900),3),(900*i,0)) for i,v in enumerate(('bust','side','front','prof','profb'))]; im.save(f'/tmp/q/m_{k}.png')
P
python3 /tmp/five.py /tmp/q/m_$k.png /tmp/q/z_$k.png; done; ls -la /tmp/q/z_*
