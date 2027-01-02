#!/bin/sh
# Plays the whole flow with the autoplay bot and saves screenshots to docs/renders/, plus 12 s of the boar fight, wide (16:9),
# as a clip (gameplay.mp4 in the same folder; needs ffmpeg, which CI has).
# Usage: tools/autoplay.sh [shots_dir]   (needs godot + xvfb-run; CI runs this on every push)
set -e
# The existing workflow supplies this exact directory. Keep the normal local flow separate.
review_start=$(date +%s)
if [ "${1:-}" = "$PWD/renders" ] && [ -L "$1" ]; then
  echo "Refusing a linked renders directory" >&2
  exit 1
fi
case "${1:-}" in
  --forest-traces) mode=trace ;;
  --forest-film) mode=frames ;;
  --forest-review-traces) mode=review-trace ;;
  --forest-review) mode=review ;;
  --forest-*) echo "Unknown Forest option" >&2; exit 1 ;;
  *) mode= ;;
esac
if [ -n "$mode" ]; then
  [ "$#" = 2 ] && [ -n "$2" ] && [ ! -e "$2" ] && [ ! -L "$2" ] || { echo "Choose a new evidence folder" >&2; exit 1; }
  mkdir -p -- "$(dirname -- "$2")"
  mkdir -- "$2"
  out=$(realpath -- "$2")
  touch "$out/INCOMPLETE"
  fps=30; stride=1
  case "$mode" in review*) fps=6; stride=5 ;; esac
  case "$mode" in
    frames|review)
      for tool in xvfb-run ffmpeg ffprobe; do command -v "$tool" >/dev/null || exit 1; done ;;
  esac
  {
    echo "SCRIPTED FIXTURES. Seeded hand-shaped fox/owl and locations. No participant or speed claim."
    echo "UTC $(date -u +%FT%TZ) mode=$mode fps=$fps simulation=30Hz stride=$stride"
    echo "Injected loss. CARRY IT HOME, pickup, walk without Skip, dawn, fade, face or shoulder scar, pullback."
    echo "Seeded prior loss. Bot touch events. Water STRIKE and legs, night SWOOP and wings, CLOSE!, win, power and reclaim."
    echo "Frame n shows tick (n+1)*stride-1. Check legibility and movement visually before acceptance."
  } > "$out/ABOUT.txt"
  for tier in 0 2; do
    view=portrait; size=390x844
    if [ "$tier" = 2 ]; then view=wide; size=1280x720; fi
    cases="face shoulder otter bat"
    if [ "$stride" = 5 ]; then
      cases="shoulder bat"
      if [ "$tier" = 2 ]; then cases="face otter"; size=640x360; fi
    fi
    for which in $cases; do
      take="$out/fixture-$which-$tier-$view"
      profile=$(mktemp -d)
      touch "$profile/.forest-fixture"
      set -- --verbose --path . --fixed-fps "$fps" --resolution "$size" --script tools/forest_film.gd -- "$which" "$tier" "$view" "$mode" "$take"
      case "$mode" in
        frames|review) set -- xvfb-run -a -s "-screen 0 1920x1920x24" godot --rendering-driver opengl3 --audio-driver Dummy "$@" ;;
        *) set -- godot --headless "$@" ;;
      esac
      result=0
      if [ "$mode" = review ]; then
        # Stay in the batch timeout's process group so it also stops Xvfb and Godot.
        XDG_DATA_HOME="$profile" timeout --foreground 300 "$@" > "$take.log" 2>&1 || result=$?
      else
        XDG_DATA_HOME="$profile" timeout 900 "$@" > "$take.log" 2>&1 || result=$?
      fi
      rm -rf "$profile"
      grep -E '^(SCRIPTED |ticks=|FOREST FIXTURE|FIXTURE FAIL|SCRIPT ERROR|Leaked instance:)' "$take.log" || true
      [ "$result" = 0 ] && grep -qx "FOREST FIXTURE PASS $which $mode" "$take.log" && ! grep -qE '^(SCRIPT ERROR|ERROR:|FIXTURE FAIL)' "$take.log" || exit 1
      samples=$(awk -F, -v step="$stride" 'NR>1 && $1 != NR-2 {bad=1}
        END { if (bad || NR<=1 || (NR-1)%step) exit 1; print (NR-1)/step }' "$take/motion.csv")
      grep -q "^ticks=$((samples*stride)) samples=$samples stride=$stride " "$take.log" || exit 1
      case "$mode" in
        frames|review)
          set -- "$take"/*.jpg
          [ "$#" -eq "$samples" ] && [ -s "$take/00000.jpg" ] || exit 1
          unique=$(sha256sum "$take"/*.jpg | cut -d ' ' -f 1 | sort -u | wc -l)
          [ "$unique" -gt 1 ] || { echo "Frozen capture $take" >&2; exit 1; }
          ffmpeg -nostdin -xerror -loglevel error -framerate "$fps" -start_number 0 -i "$take/%05d.jpg" -an -c:v libx264 -preset veryfast -crf 16 -pix_fmt yuv420p -movflags +faststart "$take.partial.mp4"
          ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=codec_name,width,height,avg_frame_rate,nb_read_frames -of csv=p=0 "$take.partial.mp4" > "$take/probe.csv"
          [ "$(cat "$take/probe.csv")" = "h264,${size%x*},${size#*x},$fps/1,$samples" ] || { echo "Invalid movie $take" >&2; exit 1; }
          mv "$take.partial.mp4" "$take.mp4"
          (cd "$out" && sha256sum "$(basename "$take").mp4" "$(basename "$take")/motion.csv" >> SHA256SUMS) ;;
      esac
      printf '%s %s %s %s samples=%s\n' "$(date -u +%FT%TZ)" "$which" "$tier" "$size" "$samples" >> "$out/ABOUT.txt"
    done
  done
  if [ -f "$out/SHA256SUMS" ]; then (cd "$out" && sha256sum -c SHA256SUMS); fi
  echo "FOREST SCRIPTED $mode COMPLETE" > "$out/INCOMPLETE"
  mv "$out/INCOMPLETE" "$out/COMPLETE"
  cat "$out/COMPLETE"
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

# Never spend the original verdicts' time on optional extra views. CI checks out a
# fresh workflow file before install/import/tests. Leave 120s from that clock for
# checkout overhead, upload and cleanup, and at least 5s to terminate a slow batch.
if [ "$SHOTS" = "$PWD/renders" ]; then
  grep -q '^CLIP PASS' autoplay.log && [ -s "$SHOTS/gameplay.mp4" ] || exit 1
  now=$(date +%s)
  budget=$((840 - (now - review_start)))
  if [ "${GITHUB_ACTIONS:-}" = true ]; then
    checkout=$(stat -c %Y .github/workflows/build.yml)
    [ "$checkout" -le "$review_start" ] || exit 1
    left=$((1080 - (now - checkout)))
    if [ "$left" -lt "$budget" ]; then budget=$left; fi
  fi
  if [ "$budget" -gt 300 ]; then budget=300; fi
  [ "$budget" -gt 0 ] || { echo "No time left for Forest evidence" >&2; exit 1; }
  dest="$SHOTS/forest-$(date -u +%Y%m%dT%H%M%SZ)-$$"
  echo "Forest review $dest, shared limit ${budget}s"
  timeout --kill-after=5s "$budget" tools/autoplay.sh --forest-review "$dest"
  grep -qx 'FOREST SCRIPTED review COMPLETE' "$dest/COMPLETE"
fi
