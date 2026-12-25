#!/bin/bash
# rev.sh "1 2": build baked pets rev_N into temp folders with quick imports
cd /home/user/pocket-fight
for v in $1; do d=assets/pets/_rev_$v; mkdir -p $d; cp /home/user/wm/rev_$v/pet_*.png /home/user/wm/rev_$v/wings_*.png $d/; cp /home/user/wm/rev_$v/look.json $d/ 2>/dev/null; for t in pet_0_color pet_0_coat pet_1_color pet_1_coat wings_color pet_0_ink pet_1_ink pet_0_ink2 pet_1_ink2 wings_ink; do [ -f $d/$t.png ] || continue; b=$t; case $t in *ink*) b=pet_0_coat;; esac; [ $t = wings_color ] && b=pet_0_color; sed "s#res://assets/pets/fso_owl/$b.png#res://$d/$t.png#; /^uid=/d; /^path/d; /^dest_files/d; s/compress\/mode=2/compress\/mode=0/; s/high_quality=true/high_quality=false/" assets/pets/fso_owl/$b.png.import > $d/$t.png.import; done
timeout 40 godot --headless --path . --script tools/build_pet.gd -- --src=/home/user/wm/rev_$v --out=res://$d 2>&1 | grep "PET SAVED\|ERR"; timeout 40 godot --headless --path . --script tools/build_part.gd -- --src=/home/user/wm/rev_$v --out=res://$d 2>&1 | grep "PART\|ERR"; done
timeout 60 godot --headless --path . --import >/tmp/imp.log 2>&1
