# Voxel Dawn | builder brief

Phuc owns design. Answer in Vietnamese. English ASCII in game. Roblox Luau + Rojo, pixel sprites over 3D simulation, 2.5D top-down, feet anchored, crisp pixels. No new art direction or weapons during P0. Five waves, Blood Moon, Crimson Warden. Keep 96x96 for v0.1.

Work from a clean branch off origin/main. Confirm git status -sb and git rev-parse --short HEAD. Never reset someone's work. No auto-publish, merge or tag. Follow root AGENTS.md. Read docs/COLLABORATION.md and docs/agents/README.md and the relevant topic pair. Only fetch additional context by path or symbol. Avoid full logs, raw atlases, binaries, build/, archive branches and broad diffs.

**Baseline** #30, #34, #35, #37, #48 and #51 merged. Read git status first. PixelAssetIds contains empty strings, so a plain Rojo build can show the voxel fallback. For the local pixel preview, use BUILD.md.

**Current coordination** [P0 #50](https://github.com/Phuchello/voxel-dawn/issues/50). Check current state before relying on a PR number. To save tokens use gh issue view 50 --json title,state and gh pr view NUMBER --json state,headRefOid,isDraft. See BUILD.md only for builds and QA.

- Claude builds, reproduces issues, reports exact failing check and minimal proposed patch. No assigned A/B authorship. Codex coordinates merges, CI and auto aim.
- Anti (A) owns arena, mobs, boss and effects #30. Eclipse Wolf = Runner. Keep atlas v23 and separate attack clips.
- Minh Anh (B) owns hero rig, combat HUD, class, weapons, sentry and economy. #37 rig and selection. #47 motion needs Weld compatibility. Never replace the Boss renderer to fix Hero.
- #49 optional trial. Hold mouse to override. X cycles modes. Server owns hits, cooldown, ammo and rewards.
- Emberfall V8 hub and A-014 arena/class experiments are deferred. #48 is art only.

Find files via git ls-files src | rg KEYWORD. Start at src/{server,client}/init.*. Target files only. Never paste secrets or a full trace into a report. Report SHA, changed paths, checks, untested items, next owner.
