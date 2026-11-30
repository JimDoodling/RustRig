#!/usr/bin/env bash
# Build the IRONROAD sim core GDExtension (debug by default: ./build.sh release for an optimised build).
set -euo pipefail
cd "$(dirname "$0")/extension"
TARGET=template_debug; [ "${1:-}" = "release" ] && TARGET=template_release
python3 -m SCons platform=linux target=$TARGET arch=x86_64 -j"$(nproc)"
