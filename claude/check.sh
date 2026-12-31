#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
stylua --check src
selene src
rojo build -o build/P0.rbxl
for test in tests/*.luau; do
  lune run "$test"
done
lune run tests/playerKit.luau build/P0.rbxl
