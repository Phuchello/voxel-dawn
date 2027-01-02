#!/bin/sh
set -eu
mkdir -p input
base=https://raw.githubusercontent.com/Phuchello/voxel-dawn
for name in front front_hat back back_hat; do
  cp "../sprites/hero_marksman_female/chuan_80px/marksman_$name.png" "input/F_$name.png"
  curl -fsSL "$base/83a92605dfce0223c6c73b30fba26fbc0790ee1a/assets/sprites/hero_marksman_male/chuan_80px/marksman_$name.png" -o "input/M_$name.png"
done
curl -fsSL "$base/cc1274d5e5ae1d2d24dba3bd15b90a0f1a9aa65d/prototypes/reach/atlas.png" -o input/atlas.png
