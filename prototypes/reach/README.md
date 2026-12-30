# Ember Reach V6.1

![Camp preview in the offline client](preview.png)

Download and extract [EmberReach-Playtest.zip](EmberReach-Playtest.zip). Open EmberReach-V6.1.rbxlx in Roblox Studio and press F5, or open EmberReach.html in Chrome offline.

This is an isolated single-player prototype. It renders a pixel scene in a ScreenGui with a local EditableImage atlas and a Studio-only guard. It does not modify the main place, run live waves, or connect to multiplayer or DataStore. Records reset when you stop or reload.

## Camp outfit study

![Outfit preview](wardrobe.png)

Press V or click Outfit. Use 1, 2, 3 to switch hairstyle, coat and scarf, then R to return. These 12 looks are session-only. The camp model faces south, with a breathing and stepping cycle. Combat retains the directional Marksman kit. The hair options include the face, with no hat or weapon sockets. This is a proportion study for A-009, not the B runtime.

Click the cache southeast of spawn to call a guiding wisp. Interact again to dismiss it. Stoke the southern hearth to brighten nearby lights for 18 seconds. The eastern bell sends a visual pulse to highlight the three stations. No rewards, sounds or server writes are attached to these props.

## Play

- Walk with WASD or arrows, click or tap a destination, or use the three station buttons. E interacts nearby.
- Use 1 for Stage + Mode, 2 for Play and 3 for Rankings in camp. Follow the on-screen shortcuts inside each station. R goes back.
- Choose Outer Sundial or Ash Foundry. In Wolf Hunt, keep moving through three packs while the hero fires automatically. Each hit adds two seconds. In Beacon Sprint, touch all four beacons.
- Compare the three fastest clears for each stage and mode during this session.

## Rebuild

From this folder in a full repository checkout, use Node.js 20+, npm, Rojo 7.4.4 and Lune.

~~~sh
npm ci --ignore-scripts
node pack-model.cjs
npm run build
rojo build reach.project.json -o out/EmberReach-V6.1.rbxlx
lune run test.luau
~~~

Game.lua and Scene.lua are shared between Studio and the offline Fengari client. The build reads the decoder from ../../tools/build_sprite_preview.py and creates out/EmberReach.html plus the atlas, tile data and Rojo inputs. No asset upload is needed.

The original transparent chibi study (study.png) was generated with OpenAI ImageGen. pack-model.cjs samples its landmarks into parts.png for the atlas. The Ember batch uses project-provided Gemini artwork (atlas.png, rects.json, sources.json). Reference-only images are recorded by hash. The camp sprites and tile data use the project camp preview kit (23dbf01), including the B Marksman prototype (acc426a) and environment art (83cef39). Wolf frames come from the project wolf kit (5fd6e5f). The offline page includes the Fengari Web license.

## Verification

Lune covers 12 outfit combinations, three prop routes, both stages and trials, defeat, replay and session scores. Studio solo V6.1 verified the silver, navy and amber outfit, cache, fire, bell, and a 10.17s Ash Foundry Beacon Sprint clear. Returning to the wardrobe preserved the look. Chrome smoke-tested outfit changes and return. Studio logged a type mismatch for 203785492. The saved place contains no reference to this ID. Its origin is unconfirmed.
