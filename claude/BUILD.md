# Build from repository root

Rokit installed once. Inspect rokit.toml, run `rokit install` and trust only the pinned project tools. Windows PowerShell runs `./claude/check.ps1`. Linux runs `bash claude/check.sh` with ~/.rokit/bin on PATH. Output is build/P0.rbxl. Both scripts check StyLua, Selene, Rojo, tests/*.luau and PlayerKit inside the built place. Run from a clean revision and record git rev-parse HEAD. Use a separate name for modified test builds.

For a small task, run only the relevant Lune test first. buyHud = firing/selection/UI. playerKit = hero + gun. sentry = placement. wallet = economy/reload. autoAim and animationMotion exist only on branches containing those changes.

Open the local place in Studio. Do not publish or connect multiple Rojo sessions. Distinguish actual client results from mocks. If present, tools/checkPlayerKitStudio.luau checks each client's replicated rigs. Test normal solo Waves 1–5, Boss intro and attacks, Victory/replay. Then 2 and 4 clients, late join, switch class/weapon, touch and HUD, audio. Record FPS, frame p95 and server SimStepMs separately. A 40-enemy benchmark, invulnerability or a QA shortcut is not a normal win. No release until Phuc accepts the evidence on the same revision.

If blocked, report the first failing path:line and reproduction. Avoid re-reading unrelated docs.

For local pixel QA only, install Python Pillow, put Rojo on PATH and create build/ first. Run `python tools/build_2d_qa.py --out build/PixelQA.rbxlx` from the root. Add `--wave5 --verify-p0` for the isolated Boss test or `--wave5 --benchmark --godmode` for 40 mobs. Keep output names distinct. Log missing optional hero preview and audio warnings. Never ship these modified places.
