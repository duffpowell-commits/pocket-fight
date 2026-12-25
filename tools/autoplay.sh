#!/bin/sh
# Plays the whole flow with the autoplay bot and saves screenshots to docs/renders/, plus 12 s of the boar fight, wide (16:9),
# as a clip (gameplay.mp4 in the same folder; needs ffmpeg, which CI has).
# Usage: tools/autoplay.sh [shots_dir]   (needs godot + xvfb-run; CI runs this on every push)
set -e
# Plays at the game's own base size (project.godot: 1280x720, wide since Dec 22 2026), so screenshots match
# the phone layout. SIZE=1560x720 plays it at the shape of Duff's phone instead.
W=$(sed -n 's/^window\/size\/viewport_width=//p' project.godot); H=$(sed -n 's/^window\/size\/viewport_height=//p' project.godot)
SIZE=${SIZE:-${W}x$H}
SHOTS=${1:-$(pwd)/docs/renders}
XDG=$(mktemp -d)
CLIP=$(mktemp -d)
XDG_DATA_HOME=$XDG timeout 900 xvfb-run -a -s "-screen 0 1920x1920x24" godot --path . \
  --rendering-driver opengl3 --resolution $SIZE -- --autoplay --shots="$SHOTS" --clip="$CLIP" 2>&1 | tee autoplay.log
rm -rf "$XDG"
if command -v ffmpeg >/dev/null && [ -f "$CLIP/fps.txt" ]; then
  ffmpeg -loglevel error -y -framerate "$(cat "$CLIP/fps.txt")" -i "$CLIP/f%04d.jpg" \
    -vf "fps=30,scale=-2:720:flags=lanczos,setsar=1" -c:v libx264 -pix_fmt yuv420p -crf 26 -movflags +faststart "$SHOTS/gameplay.mp4" \
    && echo "CLIP VIDEO $SHOTS/gameplay.mp4"
fi
rm -rf "$CLIP"
grep -q "^AUTOPLAY PASS" autoplay.log && ! grep -qE "^FAIL|^AUTOPLAY FAIL|SCRIPT ERROR" autoplay.log || { echo "autoplay failed"; exit 1; }

# Wildmade's creator also supports the owner's 390x844 portrait view. This is a
# separate real-input/render gate so the existing wide flow and clip remain intact.
PORTRAIT_DATA=$(mktemp -d)
XDG_DATA_HOME=$PORTRAIT_DATA timeout 120 xvfb-run -a -s "-screen 0 1920x1920x24" godot --path . \
  --rendering-driver opengl3 --audio-driver Dummy --resolution 390x844 --script tools/creator_look_check.gd \
  -- --shots="$SHOTS/creator-portrait" 2>&1 | tee "$SHOTS/creator-portrait.log"
rm -rf "$PORTRAIT_DATA"
grep -q "^CREATOR LOOK PASS" "$SHOTS/creator-portrait.log" && ! grep -qE "^CREATOR FAIL|SCRIPT ERROR" "$SHOTS/creator-portrait.log" || { echo "creator portrait failed"; exit 1; }
