#!/usr/bin/env bash
# Headless smoke test: drive 600 frames, dig a hole, verify terrain changed. Needs GODOT=/path/to/godot4.
set -euo pipefail
cd "$(dirname "$0")/project"
"${GODOT:?set GODOT to the Godot 4.4 binary}" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -- --autotest 2>&1 | grep AUTOTEST
# era 1-2 progression walk: every unlocked part and recipe must be makeable
"$GODOT" --headless --path . -s tests/progcheck.gd 2>&1 | grep PROG
# the opening played through the real input handlers (keys and clicks)
"$GODOT" --headless --path . -- --playtest 2>&1 | grep PLAYTEST
