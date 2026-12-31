#!/bin/bash
# The full check. Run after every large change; everything must say ok before a build goes out.
#   tools/check_all.sh          the whole thing (about 15 minutes on two cores)
#   tools/check_all.sh quick    parse, fast tier, tests, motion, two random players (about 3 minutes)
# GODOT=path/to/godot if it is not on the PATH. Steps marked * need a display and use xvfb-run when it is installed.
cd "$(dirname "$0")/.."; G=${GODOT:-godot}; Q=$1; L=$(mktemp -d); BAD=0; X=""; command -v xvfb-run >/dev/null && X="xvfb-run -a -s '-screen 0 1280x800x24'"
say() { printf "%-46s %s\n" "$1" "$2"; [[ $2 == ok* ]] || BAD=1; }
# engine errors count too, apart from the bookkeeping Godot prints on its way out
errs() { cat "$@" | grep -E "^ERROR: " | grep -vE "resources still in use at exit|leaked at exit|RID allocations" | sort | uniq -c | sort -rn; }
$G --headless --import >"$L/imp" 2>&1
$G --headless -s tools/check.gd >"$L/parse" 2>&1; grep -qE "SCRIPT ERROR|BAD " "$L/parse" && say "every script parses" "FAILED, see $L/parse" || say "every script parses" ok
timeout 120 $G --headless res://tests/fast.tscn >"$L/fast" 2>&1; R=$(grep -E "^fast:" "$L/fast"); [[ $R == *" 0 failed"* && $(grep -c "SCRIPT ERROR" "$L/fast") == 0 ]] && say "fast tier" "ok (${R#fast: })" || { say "fast tier" "FAILED ${R:-did not finish}"; grep -E "^FAIL|SCRIPT ERROR" "$L/fast" | sort -u | head -12; }
timeout 900 $G --headless --fixed-fps 60 res://tests/tests.tscn >"$L/unit" 2>&1; R=$(grep -E "checks," "$L/unit"); [[ $R == *" 0 failed"* && $(grep -c "SCRIPT ERROR" "$L/unit") == 0 ]] && say "unit and scene tests" "ok ($R)" || { say "unit and scene tests" "FAILED ${R:-did not finish}"; grep -E "^FAIL|SCRIPT ERROR" "$L/unit" | sort -u | head -12; }
timeout 200 $G --headless --fixed-fps 144 res://tests/smooth_test.tscn >"$L/smooth" 2>&1 && say "motion is even at 144 frames a second" "ok" || say "motion is even at 144 frames a second" "FAILED $(grep smooth: $L/smooth)"
N=12; S=300; [[ $Q == quick ]] && N=2 && S=120
C=(Knight Vanguard Reaver Sentinel Ranger Mage); M=(Easy Normal Hard Nightmare)
for i in $(seq 1 $N); do echo "$i $S ${C[$((i % 6))]} ${M[$((i % 4))]} $((1 + i % 2))"; done | xargs -P2 -L1 sh -c 'timeout 600 '"$G"' --headless --fixed-fps 60 res://tests/fuzz.tscn -- $0 $1 $2 $3 $4 > '"$L"'/fuzz$0 2>&1'
F=$(cat $L/fuzz* | grep -cE "^FAIL|SCRIPT ERROR"); D=$(cat $L/fuzz* | grep -c "^fuzz seed"); [[ $F == 0 && $D == "$N" ]] && say "$N random players, any class, any floor" ok || { say "$N random players, any class, any floor" "FAILED ($D finished)"; cat $L/fuzz* | grep -E -A1 "^FAIL|SCRIPT ERROR" | sort -u | head -12 | cut -c1-260; }
E=$(errs $L/fuzz*); [[ -z $E ]] && say "no engine errors in those" ok || { say "no engine errors in those" FAILED; echo "$E" | head -8 | cut -c1-220; }
if [[ $Q != quick ]]; then
	if [[ -n $X ]]; then for t in input pad; do eval "timeout 400 $X $G --rendering-method gl_compatibility --fixed-fps 60 res://tests/${t}_test.tscn" >"$L/$t" 2>&1; grep -qE "[^0-9]0 failed" "$L/$t" && say "* $t: title to combat and back" ok || { say "* $t: title to combat and back" FAILED; grep -E "^FAIL|SCRIPT" "$L/$t" | head -6; }; done; else say "* keyboard and controller runs" "skipped (no display)"; fi
	timeout 500 $G --headless --fixed-fps 60 res://tools/town_test.tscn -- 150 >"$L/town" 2>&1 && say "townsfolk go about their day" ok || { say "townsfolk go about their day" FAILED; grep FAIL "$L/town" | head -5; }
	for t in errand floor1 floor2 floor3 floors cities; do timeout 900 $G --headless --fixed-fps 60 res://tools/${t}_test.tscn >"$L/x_$t" 2>&1; R=$(grep -E "[0-9]+ checks, " "$L/x_$t" | tail -1); [[ $R == *" 0 failed"* && $(grep -c "SCRIPT ERROR" "$L/x_$t") == 0 ]] && say "$t: every way through" "ok (${R#*: })" || { say "$t: every way through" "FAILED ${R:-did not finish}"; grep -E "^FAIL|SCRIPT ERROR" "$L/x_$t" | sort -u | head -6; }; done
	for t in fresh again; do timeout 300 $G --headless --fixed-fps 60 res://tools/visit_test.tscn -- $t >"$L/visit_$t" 2>&1; R=$(grep -E "^visits:" "$L/visit_$t"); [[ $R == *" 0 failed"* && $(grep -c "SCRIPT ERROR" "$L/visit_$t") == 0 ]] && say "in and out of the city, realistic, $t" "ok (${R#visits: })" || { say "in and out of the city, realistic, $t" "FAILED ${R:-crashed}"; grep "^FAIL" "$L/visit_$t" | head -4; }; done
	W=0; T=0; for q in "1 Easy sword" "1 Easy hammer" "1 Normal axe" "1 Hard spear" "1 Normal bow" "1 Easy staff" "2 Normal sword" "2 Normal hammer" "3 Normal sword" "4 Normal bow" "5 Normal sword"; do set -- $q; T=$((T + 1)); FLOOR=$1 timeout 420 $G --headless --fixed-fps 60 res://tests/playthrough.tscn -- $2 $3 12 .85 >"$L/bot$T" 2>&1; grep -q "^CLEARED" "$L/bot$T" && W=$((W + 1)); grep -A1 "SCRIPT ERROR" "$L/bot$T" | head -2; done; E=$(errs $L/bot*); [[ -z $E ]] && say "no engine errors in the bot runs" ok || { say "no engine errors in the bot runs" FAILED; echo "$E" | head -8 | cut -c1-220; }; [[ $W -ge 9 ]] && say "bots clear Floors 1 to 5" "ok ($W of $T)" || say "bots clear Floors 1 to 5" "FAILED ($W of $T)"
fi
grep -qilw "hell" README.md docs/WALKTHROUGH.md docs/ASSETS.md docs/credits.txt && say "nothing for players mentions the secret mode" "FAILED" || say "nothing for players mentions the secret mode" ok
echo; [[ $BAD == 0 ]] && echo "All clear." || echo "NOT READY. Logs in $L"; exit $BAD
