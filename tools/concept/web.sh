#!/bin/bash
# Builds the public concept test for a browser from one commit: tools/concept/web.sh <commit> <empty folder>
# Works on a copy, so the game's own export settings and CI stay as they are. The copy gets the Concept preset, a name of its own (its saves never
# meet the game's), sound for Safari, and the page that turns itself sideways on an upright phone. Needs Godot 4.8 first on PATH and its templates.
set -e
SHA=$(git rev-parse "$1"); S=${SHA::7}; D=$(mkdir -p "$2" && cd "$2" && pwd); mkdir -p "$D/src" "$D/out"; git archive "$SHA" | tar x -C "$D/src"
[ -d .godot/imported ] && cp -r .godot "$D/src/.godot"
cd "$D/src"; echo "$S $(date -u +%F) concept test" > build.txt; echo duffpowell-commits/pocket-fight > repo.txt
python3 - <<'P'
head = '<meta name="apple-mobile-web-app-capable" content="yes"><meta name="description" content="Ten questions. One animal that isn\'t in any book. A concept test: a full game is on the way."><style>html,body{background:#12140f;overscroll-behavior:none;touch-action:none;-webkit-user-select:none;user-select:none}</style><script>\n' + open('tools/concept/sound.js').read() + open('tools/concept/sideways.js').read() + '</script>'
preset = open('tools/concept/web_preset.cfg').read().replace('@HEAD@', head.replace('\\', '\\\\').replace('"', '\\"'))
s = open('export_presets.cfg').read(); assert 'name="Concept"' not in s; open('export_presets.cfg', 'w').write(s.rstrip() + '\n\n' + preset)
p = open('project.godot').read(); assert 'config/name="Wildmade"' in p
open('project.godot', 'w').write(p.replace('config/name="Wildmade"', 'config/name="Wildmade concept test"\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="WildmadeConcept"', 1))
P
timeout 100 godot --headless --path . --import > "$D/import.log" 2>&1 || true
timeout 280 godot --headless --path . --export-release Concept "$D/out/index.html" > "$D/export.log" 2>&1
! grep -E "^ERROR|SCRIPT ERROR" "$D/export.log"
sed -i 's#<title>.*</title>#<title>Wildmade: a concept test</title>#' "$D/out/index.html"
ls -l "$D/out"; (cd "$D/out" && sha256sum index.pck index.html)
