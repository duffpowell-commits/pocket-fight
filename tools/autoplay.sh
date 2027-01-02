#!/bin/sh
# Plays the whole flow with the autoplay bot and saves screenshots to docs/renders/, plus 12 s of the boar fight, wide (16:9),
# as a clip (gameplay.mp4 in the same folder; needs ffmpeg, which CI has).
# Usage: tools/autoplay.sh [shots_dir]   (needs godot + xvfb-run; CI runs this on every push)
set -e
# Opt-in, separate from the standard CI run. One isolated profile and continuous take per case.
# tools/autoplay.sh --forest-traces OUTPUT  (headless) or --forest-film OUTPUT (existing display runner).
if [ "${1:-}" = --forest-traces ] || [ "${1:-}" = --forest-film ]; then
  [ "$#" = 2 ] && [ ! -e "$2" ] || { echo "Choose a new evidence folder" >&2; exit 1; }
  mkdir -p -- "$2"
  out=$(cd "$2" && pwd)
  mode=trace
  if [ "$1" = --forest-film ]; then
    mode=frames
    for tool in xvfb-run ffmpeg ffprobe; do command -v "$tool" >/dev/null || exit 1; done
  fi
  printf '%s\n' 'SCRIPTED FIXTURES. Seeded fox/owl and positions. Injected loss for each carry. Seeded lost territory and bot touch controls for combat. No player or performance claim.' > "$out/ABOUT.txt"
  for tier in 0 2; do
    view=portrait; size=390x844
    if [ "$tier" = 2 ]; then view=wide; size=1280x720; fi
    for which in face shoulder otter bat; do
      take="$out/fixture-$which-$tier-$view"
      profile=$(mktemp -d)
      touch "$profile/.forest-fixture"
      set -- godot --verbose --path . --fixed-fps 30 --resolution "$size" --script tools/forest_film.gd -- "$which" "$tier" "$view" "$mode" "$take"
      if [ "$mode" = frames ]; then
        shift
        set -- xvfb-run -a -s "-screen 0 1920x1920x24" godot --rendering-driver opengl3 --audio-driver Dummy "$@"
      else
        shift
        set -- godot --headless "$@"
      fi
      result=0
      XDG_DATA_HOME="$profile" timeout 900 "$@" > "$take.log" 2>&1 || result=$?
      rm -rf "$profile"
      grep -E '^(SCRIPTED |ticks=|FOREST FIXTURE|FIXTURE FAIL|SCRIPT ERROR|Leaked instance:)' "$take.log" || true
      [ "$result" = 0 ] && grep -qx "FOREST FIXTURE PASS $which $mode" "$take.log" && ! grep -qE '^(SCRIPT ERROR|ERROR:|FIXTURE FAIL)' "$take.log" || exit 1
      if [ "$mode" = frames ]; then
        ffmpeg -nostdin -loglevel error -framerate 30 -start_number 0 -i "$take/%05d.jpg" -an -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart "$take.mp4"
        count=$(ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=nb_read_frames -of csv=p=0 "$take.mp4")
        [ "$count" -eq "$(awk 'END {print NR-1}' "$take/motion.csv")" ] || { echo "Incomplete take $take" >&2; exit 1; }
      fi
    done
  done
  echo "FOREST SCRIPTED $mode COMPLETE"
  exit 0
fi
# Plays at the game's own base size (project.godot: 1280x720, wide since Dec 22 2026), so screenshots match
# the phone layout. SIZE=1560x720 plays it at the shape of Duff's phone instead.
W=$(sed -n 's/^window\/size\/viewport_width=//p' project.godot); H=$(sed -n 's/^window\/size\/viewport_height=//p' project.godot)
SIZE=${SIZE:-${W}x$H}
SHOTS=${1:-$(pwd)/docs/renders}
XDG=$(mktemp -d)
CLIP=$(mktemp -d)
XDG_DATA_HOME=$XDG timeout 900 xvfb-run -a -s "-screen 0 1920x1920x24" godot --verbose --path . \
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
XDG_DATA_HOME=$PORTRAIT_DATA timeout 120 xvfb-run -a -s "-screen 0 1920x1920x24" godot --verbose --path . \
  --rendering-driver opengl3 --audio-driver Dummy --resolution 390x844 --script tools/creator_look_check.gd \
  -- --shots="$SHOTS/creator-portrait" 2>&1 | tee "$SHOTS/creator-portrait.log"
rm -rf "$PORTRAIT_DATA"
grep -q "^CREATOR LOOK PASS" "$SHOTS/creator-portrait.log" && ! grep -qE "^CREATOR FAIL|SCRIPT ERROR" "$SHOTS/creator-portrait.log" || { echo "creator portrait failed"; exit 1; }
