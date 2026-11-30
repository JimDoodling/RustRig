#!/usr/bin/env bash
# Headless smoke test: drive 600 frames, dig a hole, verify terrain changed. Needs GODOT=/path/to/godot4.
set -euo pipefail
cd "$(dirname "$0")/project"
"${GODOT:?set GODOT to the Godot 4.4 binary}" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -- --autotest 2>&1 | grep AUTOTEST
