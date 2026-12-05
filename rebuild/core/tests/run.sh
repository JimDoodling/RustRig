#!/usr/bin/env bash
# Build and run the native physics tests (no Godot needed): bash rebuild/core/tests/run.sh
set -euo pipefail
cd "$(dirname "$0")/.."
B2=../../thirdparty/box2d
OUT=build/native
mkdir -p "$OUT/box2d"
for f in "$B2"/src/*.c; do
	o="$OUT/box2d/$(basename "${f%.c}").o"
	[ "$o" -nt "$f" ] || gcc -std=c17 -O2 -ffp-contract=off -DBOX2D_DOUBLE_PRECISION -DNDEBUG -I"$B2/include" -I"$B2/src" -c "$f" -o "$o" &
	while [ "$(jobs -r | wc -l)" -ge "$(nproc)" ]; do wait -n; done
done
wait
g++ -std=c++17 -O2 -g -Wall -Wextra -DBOX2D_DOUBLE_PRECISION -I"$B2/include" \
	src/soil/*.cpp src/tyre/*.cpp src/drive/*.cpp src/rig/*.cpp src/world/*.cpp tests/*.cpp \
	"$OUT"/box2d/*.o -lm -lpthread -o "$OUT/tests"
"$OUT/tests" "$@"
