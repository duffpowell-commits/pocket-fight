bash /tmp/revb.sh p_$1 2>/dev/null | grep "PET SAVED"; cd /home/user/pocket-fight; timeout 60 godot --headless --path . --import >/tmp/imp.log 2>&1; cp /home/user/wm/bust7.gd tools/_p.gd; timeout 50 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 900x900 --script tools/_p.gd -- $1 2>&1 | grep "SCRIPT" -A3; rm -f tools/_p.gd*; python3 - $1 <<'P'
import sys; from PIL import Image
k=sys.argv[1]; im=Image.new('RGB',(4500,900)); [im.paste(Image.open(f'/tmp/ppl/{k}_{v}.png').convert('RGB').resize((900,900),3),(900*i,0)) for i,v in enumerate(('bust','side','front','prof','profb'))]; im.save('/tmp/q/g.png')
P
