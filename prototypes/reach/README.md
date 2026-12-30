# Ember Reach V5.1

![Camp preview in the offline client](preview.png)

Download and extract [EmberReach-Playtest.zip](EmberReach-Playtest.zip). Open EmberReach-V5.1.rbxlx in Roblox Studio and press F5, or open EmberReach.html in Chrome offline.

This is an isolated single-player prototype. It renders a pixel scene in a ScreenGui with a local EditableImage atlas and a Studio-only guard. It does not modify the main place, run live waves, or connect to multiplayer or DataStore. Records reset when you stop or reload.

## Play

- Walk with WASD or arrows, click or tap a destination, or use the three station buttons. E interacts nearby.
- Use 1 for Stage + Mode, 2 for Play and 3 for Rankings in camp. Follow the on-screen shortcuts inside each station. R goes back.
- Choose Outer Sundial or Ash Foundry. In Wolf Hunt, keep moving through three packs while the hero fires automatically. Each hit adds two seconds. In Beacon Sprint, touch all four beacons.
- Compare the three fastest clears for each stage and mode during this session.

## Rebuild

From this folder in a full repository checkout, use Node.js 20+, npm, Rojo 7.4.4 and Lune.

~~~sh
npm ci --ignore-scripts
npm run build
rojo build reach.project.json -o out/EmberReach-V5.1.rbxlx
lune run test.luau
~~~

Game.lua and Scene.lua are shared between Studio and the offline Fengari client. The build reads the decoder from ../../tools/build_sprite_preview.py and creates out/EmberReach.html plus the atlas, tile data and Rojo inputs. No asset upload is needed.

The Ember batch uses project-provided Gemini artwork (atlas.png, rects.json, sources.json). Reference-only images are recorded by hash. The camp sprites and tile data use the project camp preview kit (23dbf01), including the B Marksman prototype (acc426a) and environment art (83cef39). Wolf frames come from the project wolf kit (5fd6e5f). The offline page includes the Fengari Web license.

## Verification

Lune checks routes, both trials in both stages, render calls, defeat, replay, records and return. Studio solo checks covered idle defeat on Outer Sundial and a four-beacon clear on Ash Foundry with session rank and return. Chrome smoke-tested the camp and selection panel. Studio reported an asset type mismatch for 203785492. The saved place contains no reference to this ID. Its origin is unconfirmed.
