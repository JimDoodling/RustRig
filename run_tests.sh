#!/usr/bin/env bash
# Headless tests. Needs GODOT=/path/to/godot4. Fails fast on script parse errors (a parse error otherwise leaves the
# game running without its script, so a headless run never quits), and every run has a time limit.
set -uo pipefail
cd "$(dirname "$0")/project"
G="${GODOT:?set GODOT to the Godot 4.4 binary}"
fail=0
out=$("$G" --headless --path . --import 2>&1)
if echo "$out" | grep -E "Parse Error|Failed to load script" ; then echo "FAIL: script errors"; exit 1; fi
run() { local name=$1; shift; local r; r=$(timeout "${T:-600}" "$G" --headless --path . "$@" 2>&1); local code=$?
  if [ $code -eq 124 ]; then echo "FAIL $name: timed out"; fail=1; fi
  if echo "$r" | grep -q "SCRIPT ERROR"; then echo "FAIL $name: script errors"; echo "$r" | grep -A1 "SCRIPT ERROR" | head -6; fail=1; fi
  echo "$r" | grep -E "^(AUTOTEST|PROG|PLAYTEST|SOAK done|SOAK prof)" ; }
# gameplay autotest: drive, dig, foot, crash, camp, research, joints, loads, logic, flight, combat, save/load ...
run autotest -- --autotest
# era 1-2 progression walk: every unlocked part and recipe must be makeable
run progcheck -s tests/progcheck.gd
# the opening played through the real input handlers (keys and clicks)
run playtest -- --playtest
# two game minutes of autopilot at 4x: memory, frame cost, stalls
run soak -- --soak=2
python3 tests/pacing_model.py | tail -3
exit $fail
