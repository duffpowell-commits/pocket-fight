#!/bin/sh
# Do the rule tests notice when they're broken? A copy of the project keeps a few quick tests, and each case breaks that copy one way: the
# run must not say ALL PASS, and must end with an error. Needs an imported project. Usage: tools/test_the_tests.sh -> TEST THE TESTS PASS
cd "$(dirname "$0")/.." || exit 1
HERE=$PWD; D=$(mktemp -d); WENT=$(mktemp)
for f in * ; do [ "$f" = tests ] || ln -s "$HERE/$f" "$D/$f"; done
ln -s "$HERE/.godot" "$D/.godot"; mkdir "$D/tests"
T="$D/tests/run_tests.gd"
case_() {   # $1 = what it is, $2 = "pass" or "fail", $3 = a line it has to say; the extra script is on stdin
	cp tests/*.gd "$D/tests/"
	sed -i 's/^func test_/func _not_now_/' "$T"
	printf '\n\nfunc test_a() -> void:\n\tcheck(true, "a")\n\n\nfunc test_c() -> void:\n\tcheck(true, "c")\n' >> "$T"
	cat >> "$T"
	OUT=$(cd "$D" && XDG_DATA_HOME=$(mktemp -d) timeout 60 godot --headless --path . --script tests/run_tests.gd 2>&1); CODE=$?
	GOT=fail; echo "$OUT" | grep -q "^ALL PASS" && GOT=pass
	[ $CODE -eq 0 ] && [ $GOT = fail ] && GOT="fail, but it ended as if all was well"
	[ $CODE -ne 0 ] && [ $GOT = pass ] && GOT="pass, but it ended with an error"
	if [ "$GOT" = "$2" ] && echo "$OUT" | grep -q "$3"; then echo "ok   $1: $(echo "$OUT" | grep "^ALL PASS\|^FAILED")"
	else echo "FAIL $1: $GOT"; echo "$OUT" | tail -20; echo bad >> "$WENT"; fi
}
# Tests take turns: the 1st, 3rd, 5th... are the first half's, the others the second half's. test_a is 1st, test_c 2nd, the case's own 3rd and 4th.
HERE_="func test_e() -> void:"; THERE_="func test_e() -> void:\n\tcheck(true, \"e\")\n\n\nfunc test_g() -> void:"
BROKE='\tvar no: Variant = "bob"\n\tvar d := no as Dictionary\n\tcheck(d.is_empty(), "never gets here")'
printf "\n\n$THERE_\n\tcheck(true, \"g\")\n" | case_ "nothing broken" pass "^SECOND HALF 2 0$"
printf "\n\n$HERE_\n$BROKE\n" | case_ "a script error in the first half" fail "^FAIL test_e$"
printf "\n\n$THERE_\n$BROKE\n" | case_ "a script error in the second half" fail "^FAIL test_g$"
printf "\n\n$HERE_\n\tcheck(false, \"no\")\n" | case_ "a failed check in the first half" fail "^FAIL test_e$"
printf "\n\n$THERE_\n\tcheck(false, \"no\")\n" | case_ "a failed check in the second half" fail "^SECOND HALF 2 1$"
printf "\n\n$THERE_\n\tOS.kill(OS.get_process_id())\n" | case_ "the second half stops before its end" fail "the second half stopped before its end"
printf "\n\n$THERE_\n\tn -= 1\n" | case_ "a test goes missing" fail "all 4 tests ran, not 3"
printf "\n\n$HERE_\n\t_later.call_deferred()\n\n\nfunc _later() -> void:\n\tawait create_timer(0.1).timeout\n$BROKE\n" | case_ "a script error after its test is over" fail "before, between or after"
case "$D" in /tmp/*) rm -rf "$D";; esac
BAD=$(wc -l < "$WENT"); rm -f "$WENT"
[ "$BAD" -eq 0 ] || { echo "TEST THE TESTS FAIL: $BAD of 8"; exit 1; }
echo "TEST THE TESTS PASS"
