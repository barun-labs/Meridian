#!/bin/bash
# Compiles the shaders here: common.glsl in front of each .frag, to a .frag.qsb.
set -euo pipefail; cd "$(dirname "$0")"
for source in *.frag; do
  whole=$(mktemp --suffix .frag); { grep -v '^//' common.glsl; cat "$source"; } >"$whole"
  /usr/lib/qt6/bin/qsb --glsl "100 es,120,150,300 es" -O -o "$source.qsb" "$whole"; rm "$whole"
done
