# shots.sh "keys" looks views
cd /home/user/pocket-fight; cp /home/user/wm/look_shot.gd tools/_ls.gd
for k in $1; do m=""; case $k in 7|8|9|X*|Z*|bat) m="--moth=1";; esac; (timeout 110 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/_ls.gd -- --looks=$2 --views=$3 $m --pet=res://assets/pets/_rev_$k --tag=$k- --ground=tattoo 2>&1 | grep -A3 "SCRIPT\|SHADER\|rror:" | grep -v ALSA | head -12) & done; wait; rm -f tools/_ls.gd*
