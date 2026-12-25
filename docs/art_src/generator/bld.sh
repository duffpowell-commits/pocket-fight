# build pet.res for several, then one import
for k in $1; do bash /tmp/revb.sh p_$k 2>/dev/null | grep SAVED & done; wait; cd /home/user/pocket-fight; timeout 85 godot --headless --path . --import >/tmp/imp.log 2>&1; echo import $?
