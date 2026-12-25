#!/bin/sh
# The rule tests must never run in a player's folder. Here their own folder can't be made (a file is in its way), beside a player's
# files: they have to stop before anything is opened, and leave every file as it was. Usage: tools/test_own_folder.sh -> OWN FOLDER PASS
cd "$(dirname "$0")/.." || exit 1
D=$(mktemp -d); U="$D/godot/app_userdata/Wildmade"; mkdir -p "$U"; : > "$D/WildmadeTests"
for f in boar_fight.json brawl.cfg run.json forest.json settings.cfg controls.cfg tune.cfg install.cfg events.jsonl; do echo "mine $f" > "$U/$f"; done
touch -d 2020-01-01 "$U"/*
BEFORE=$(cd "$U" && stat -c '%n %Y %s' *.* | sort)
OUT=$(XDG_DATA_HOME="$D" timeout 60 godot --headless --path . --script tests/run_tests.gd 2>&1); CODE=$?
AFTER=$(cd "$U" && stat -c '%n %Y %s' *.* | sort)
case "$D" in /tmp/*) rm -rf "$D";; esac
echo "$OUT" | grep -q "^FAILED: the tests have no folder of their own" || { echo "OWN FOLDER FAIL: it didn't say so"; exit 1; }
echo "$OUT" | grep -qE "^(ok|FAIL) " && { echo "OWN FOLDER FAIL: tests ran all the same"; exit 1; }
[ $CODE -ne 0 ] || { echo "OWN FOLDER FAIL: it ended as if all was well"; exit 1; }
[ "$BEFORE" = "$AFTER" ] || { echo "OWN FOLDER FAIL: a player's file was touched"; exit 1; }
echo "OWN FOLDER PASS"
