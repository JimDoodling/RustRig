#!/usr/bin/env bash
# Headless tests. Needs GODOT=/path/to/godot4.
#   bash run_tests.sh                 every suite (before an export)
#   bash run_tests.sh quick           the core set: smoke, saves, UI, building, steering, placing, the cargo grid
#   bash run_tests.sh fire wreck ...  just the named suites (names as in SUITES below)
# Suites run in parallel, JOBS at a time (default 6); each saves to its own file (--test-save=<suite>). The suites
# that change shared files (key bindings, settings) run alone at the end. Fails fast on script parse errors (a parse
# error otherwise leaves the game running without its script, so a headless run never quits); every run has a time
# limit (T seconds, default 600).
set -uo pipefail
cd "$(dirname "$0")/project"
G="${GODOT:?set GODOT to the Godot 4.4 binary}"
JOBS="${JOBS:-6}"
out=$("$G" --headless --path . --import 2>&1)
if echo "$out" | grep -E "Parse Error|Failed to load script" ; then echo "FAIL: script errors"; exit 1; fi

# name | godot arguments (user args after --)
SUITES=(
  "autotest|-- --autotest"
  "progcheck|-s tests/progcheck.gd"
  "progcheck_all|-s tests/progcheck.gd -- --era=6"
  "watercheck|-s tests/watercheck.gd"
  "walkercheck|-s tests/walkercheck.gd"
  "kitcheck|-s tests/kitcheck.gd"
  "goalcheck|-s tests/goalcheck.gd"
  "mapcheck|-s tests/mapcheck.gd"
  "turncheck|-s tests/turncheck.gd"
  "framecheck|-s tests/framecheck.gd"
  "loosecheck|-s tests/loosecheck.gd"
  "handcheck|-s tests/handcheck.gd"
  "derelictcheck|-s tests/derelictcheck.gd"
  "signoffcheck|-s tests/signoffcheck.gd"
  "contentcheck|-s tests/contentcheck.gd"
  "groundcheck|-s tests/groundcheck.gd"
  "tradecheck|-s tests/tradecheck.gd"
  "wildcheck|-s tests/wildcheck.gd"
  "endcheck|-s tests/endcheck.gd"
  "storycheck|-s tests/storycheck.gd"
  "citycheck|-s tests/citycheck.gd"
  "cullcheck|-s tests/cullcheck.gd"
  "steercheck|-s tests/steercheck.gd"
  "hidecheck|-s tests/hidecheck.gd"
  "firecheck|-s tests/firecheck.gd"
  "ballisticscheck|-s tests/ballisticscheck.gd"
  "freewheelcheck|-s tests/freewheelcheck.gd"
  "buildcamcheck|-s tests/buildcamcheck.gd"
  "freebodycheck|-s tests/freebodycheck.gd"
  "padcheck|-s tests/padcheck.gd"
  "inventorycheck|-s tests/inventorycheck.gd"
  "parkcheck|-s tests/parkcheck.gd"
  "layercheck|-s tests/layercheck.gd"
  "drivecheck|-s tests/drivecheck.gd"
  "fallscheck|-s tests/fallscheck.gd"
  "wreckcheck|-s tests/wreckcheck.gd"
  "hitchcheck|-s tests/hitchcheck.gd"
  "pileupcheck|-s tests/pileupcheck.gd"
  "placecheck|-s tests/placecheck.gd"
  "pitbuildcheck|-s tests/pitbuildcheck.gd"
  "sitecheck|-s tests/sitecheck.gd"
  "flipcheck|-s tests/flipcheck.gd"
  "invcheck|-s tests/invcheck.gd"
  "boardcheck|-s tests/boardcheck.gd"
  "glitchcheck|-s tests/glitchcheck.gd"
  "rebuildcheck|-s tests/rebuildcheck.gd"
  "savecheck|-s tests/savecheck.gd"
  "fuzzcheck|-s tests/fuzzcheck.gd"
  "buildcheck|-s tests/buildcheck.gd"
  "librarycheck|-s tests/librarycheck.gd"
  "presetcheck|-s tests/presetcheck.gd"
  "weldcheck|-s tests/weldcheck.gd"
  "loopcheck|-s tests/loopcheck.gd"
  "suspcheck|-s tests/suspcheck.gd"
  "guncheck|-s tests/guncheck.gd"
  "volleycheck|-s tests/volleycheck.gd"
  "smoke|-- --smoke"
  "playtest|-- --playtest"
  "soak|-- --soak=2"
)
SERIAL=("keycheck|-s tests/keycheck.gd" "uicheck|-s tests/uicheck.gd")   # they write the shared keys/settings files
QUICK=" smoke savecheck uicheck buildcheck buildcamcheck freebodycheck steercheck placecheck invcheck boardcheck "

want=" ${*:-all} "
pick() { local name=$1; [ "$want" = " all " ] && return 0; [ "$want" = " quick " ] && [[ "$QUICK" == *" $name "* ]] && return 0; [[ "$want" == *" $name "* ]]; }
logs=$(mktemp -d)
fail=0
run() { local name=$1; local args=$2; local r code
  # every run saves to its own file: add --test-save=<name> to the user args
  if [[ "$args" == *" -- "* ]] || [[ "$args" == "-- "* ]]; then args="$args --test-save=$name"; else args="$args -- --test-save=$name"; fi
  r=$(timeout "${T:-600}" "$G" --headless --path . $args 2>&1); code=$?
  { [ $code -eq 124 ] && echo "FAIL $name: timed out"
    echo "$r" | grep -q "SCRIPT ERROR" && { echo "FAIL $name: script errors"; echo "$r" | grep -A1 "SCRIPT ERROR" | head -6; }
    echo "$r" | grep -E "^(AUTOTEST|PROG|PLAYTEST|SOAK done|SOAK prof|SMOKE|FAIL  |[A-Z]+CHECK (OK|FAIL|[0-9]))" ; } > "$logs/$name.log"
}
start=$(date +%s)
for s in "${SUITES[@]}"; do
  name=${s%%|*}; args=${s#*|}
  pick "$name" || continue
  while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do wait -n; done
  run "$name" "$args" &
done
wait
for s in "${SERIAL[@]}"; do
  name=${s%%|*}; args=${s#*|}
  pick "$name" || continue
  run "$name" "$args"
done
for f in "$logs"/*.log; do
  [ -f "$f" ] || continue
  cat "$f"
  grep -qE "FAIL|FAILED|problems FAIL" "$f" && fail=1
done
rm -rf "$logs"
if [ "$want" = " all " ]; then (command -v python3 >/dev/null && python3 tests/pacing_model.py || python tests/pacing_model.py) | tail -3; fi
echo "TESTS done in $(( $(date +%s) - start )) s: $([ $fail -eq 0 ] && echo 'all passed' || echo 'FAILURES above')"
exit $fail
