# pr.sh "name:areas[:k=v]" ... -> /tmp/h/cmp.png, one row each
cd /home/user/wm/human; for a in "$@"; do IFS=: read n o k <<< "$a"; (timeout 100 python3 probe2.py /tmp/h/$n $o $k 2>&1 | grep "Error\|line\|fit" | tail -2)& done; wait
python3 - "$@" <<'P'
import sys; from PIL import Image
K=[a.split(':')[0] for a in sys.argv[1:]]; im=Image.new("RGB",(2480,620*len(K))); [im.paste(Image.open(f'/tmp/h/{n}.png'),(0,620*i)) for i,n in enumerate(K)]; im.save('/tmp/h/cmp.png')
P
