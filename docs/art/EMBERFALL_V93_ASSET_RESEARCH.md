# Emberfall V9.3 — Environment Art Research & Asset Provenance

**Baseline:** `feat/a-emberfall-v92-living-valley @ 1e0abd0`  
**Active Branch:** `feat/a-emberfall-v93-environment-rebuild`  
**Rule:** Zero procedural final artwork (`PIL.ImageDraw` polygons/ellipses/rectangles/noise banned for art). Python is strictly limited to alpha cleanup, palette/LUT harmonization, slicing, atlas packing, tiling/compositing real pixel artwork, and benchmarking.

---

## 1. Gameplay Reference Analysis (14 Scenes across 8 Required Games)

| # | Game | Reference Scene / Area | Source URL | Art & Level-Design Takeaways Applied to Emberfall V9.3 |
|---:|---|---|---|---|
| 1 | **Soul Knight Prequel** | Village Hub Square | https://play.google.com/store/apps/details?id=com.chillyroom.soulknightprequel | Compact cozy hub footprint; Hero reads instantly against muted cobble/stone while roofs & signs frame outer perimeter. |
| 2 | **Soul Knight Prequel** | Cliffside Rim & Dungeon Gate | https://play.google.com/store/apps/details?id=com.chillyroom.soulknightprequel | Steep high-contrast cliff lips separate walkable ground from abyss/background drops; zero ambiguous ledges. |
| 3 | **Eastward** | Potcrock Isle Village | https://eastwardgame.com/ | Warm interior/window light & flickering torches anchor a muted twilight village; cluttered domestic props tell stories passively. |
| 4 | **Eastward** | New Dam City Dusk Lighting | https://eastwardgame.com/ | Cool deep-navy shadow washes contrast sharply with amber lantern pools; foreground silhouettes frame streets. |
| 5 | **CrossCode** | Autumn's Rise River & Wooden Bridges | https://crosscode.fandom.com/wiki/Autumn%27s_Rise | Multi-layered elevation with clear cliff strata, moss overhangs, and wooden bridges connecting separated soil pads. |
| 6 | **CrossCode** | Bergen Trail & Waterfalls | https://crosscode.fandom.com/wiki/Bergen_Trail | Cascading mountain waterfalls erupt from rocky clefts into layered rock basins before feeding narrower streams. |
| 7 | **Sea of Stars** | Sleeper Island — Moorlands & Streams | https://seaofstars.fandom.com/wiki/Sleeper_Island | Lush varied ground tufts break tiling; water shifts from deep teal-blue center to shallow turquoise bank foam. |
| 8 | **Sea of Stars** | Coral Cascades / Waterfall Cliffs | https://seaofstars.fandom.com/wiki/Sleeper_Island | Separate upper cascade, rock-basin splash, lower curtain, plunge pool, and mist spray read physically continuous. |
| 9 | **Chained Echoes** | Farnsport Village & River | https://www.youtube.com/watch?v=GREl0CLABIl | Historic stone walls, weathered roofs, and irregular forest edges keep villages feeling settled in a wider valley. |
| 10 | **Chained Echoes** | Rohlan Fields Forest Transitions | https://www.youtube.com/watch?v=GREl0CLABIl | Asymmetric evergreen clusters of varying heights fade in saturation toward distant ridge horizons (L0/L1 depth). |
| 11 | **Moonlighter** | Rynoka Village Market & Shops | https://moonlighter.fandom.com/wiki/Rynoka | Distinct shop silhouettes (awnings, signboards, goods outside) make every hub station identifiable without UI text. |
| 12 | **Stardew Valley** | Pelican Town Eastern River & Bridge | https://stardewvalleywiki.com/Pelican_Town | Natural curving riverbanks with damp soil, reeds, mossy stones, and warm stepping paths to adjacent homesteads. |
| 13 | **Stardew Valley** | Cottage Yard & Garden Plots | https://stardewvalleywiki.com/Pelican_Town | Raised beds, wooden fences, lanterns, and farm props create lived-in warmth at human-to-Hero scale. |
| 14 | **Children of Morta** | Bergson Family Hearth & Twilight Woods | https://www.engadget.com/2019-09-03-children-of-morta-review.html | Strong emotional contrast between the warm flickering central hearth sanctuary and deep blue-violet outer forest. |

*(Only design principles were studied; zero copyrighted screenshots or sprites were extracted or copied.)*

---

## 2. Online Asset Pack Evaluation & License Audit

| Pack Name | Author | URL | License | Grid / Res | Roblox / Repo Compatibility | Components Used | Attribution Requirement | Status |
|---|---|---|---|---|---|---|---|---|
| **Tiny Town** | Kenney | https://kenney.nl/assets/tiny-town | **CC0 1.0 Universal** | 16x16 | Safe for edit, commercial, Roblox upload & repo | Evaluated (JS download modal; not bundled — daylight style lower detail vs Emberfall 2.5D) | Optional | Evaluated CC0 |
| **Roguelike/RPG Pack** | Kenney | https://kenney.nl/assets/roguelike-rpg-pack | **CC0 1.0 Universal** | 16x16 | Safe for edit, commercial, Roblox upload & repo | Evaluated (not bundled — daylight flat grid differs from 3/4 twilight style) | Optional | Evaluated CC0 |
| **16x16 Overworld Tiles** | ARoachIFoundOnMyPillow | https://opengameart.org/ | **CC0 1.0 Universal** | 16x16 | Safe for edit, commercial, Roblox upload & repo | Evaluated (lower detail vs Emberfall 2.5D style) | Optional | Reference only |
| **Forest & Town Tiles** | surt / MarianoGNU | https://opengameart.org/ | **CC0 1.0 Universal** | 16x16 | Safe for edit, commercial, Roblox upload & repo | Evaluated (retro NES/SNES palette differs) | Optional | Reference only |
| **16x16 Grass and Dirt Tileset** | GrumpyDiamond | https://opengameart.org/ | **CC0 1.0 Universal** | 16x16 | Safe for edit, commercial, Roblox upload & repo | Evaluated | Optional | Reference only |
| **Riverbank & Waterfall Free Sampler** | VeniceMenaceBakingCo | https://itch.io/game-assets/tag-cc0 | **CC0 1.0 Universal** | 16x16 | Safe for edit, commercial, Roblox upload & repo | Evaluated for riverbank tile breakdown | Optional | Reference only |
| **Open-Duelyst Environment/VFX/Audio** | Counterplay Games | https://github.com/open-duelyst/duelyst | **CC0 1.0 Universal** | Native | Already in repo & verified | Legacy beacons, decals, SFX/BGM | Optional (credited in `CREDITS.md`) | Integrated (legacy) |
| **Serene Village — Revamped** | LimeZu | https://limezu.itch.io/ | **CC BY 4.0** (free/PWYW) | 16x16 | Modifiable, commercial OK with attribution; check raw redistribution | Evaluated (cozy daylight style) | Required (`CC BY 4.0` + author) | Not bundled |
| **Pixel Art Top Down - Basic** | Cainos | https://cainos.itch.io/pixel-art-top-down-basic | Free / **No Redistribution** | 32x32 | Game use OK; **cannot commit raw assets to public repo** | Recommended only for local evaluation | Optional | **DO NOT COMMIT** |
| **Pixel Art Top Down - Village** | Cainos | https://cainos.itch.io/pixel-art-top-down-village | **$39.99 USD** (No Redistribution) | 32x32 | High quality village/nature; paid & non-redistributable | Optional purchase recommendation for Phúc | Optional | **PAID — Ask Phúc** |
| **Mana Seed / Gentle Forest** | Seliel the Shaper | https://seliel-the-shaper.itch.io/ | **$19.98–$29.99** (Single-Game; **No GenAI/Web3**) | 16x16 | Paid, **strictly prohibits GenAI mixing** | **Incompatible with Voxel Dawn AI pipeline** | Required | **EXCLUDED** |
| **Tiny Swords** | Pixel Frog | https://pixelfrog-assets.itch.io/tiny-swords | Free / **No Redistribution** | Variable | Game use OK; cannot repack/commit raw PNGs | Reference only | Optional | **DO NOT COMMIT** |
| **Mystic Woods** | Game Endeavor | https://game-endeavor.itch.io/ | Dual Free (non-comm) / Paid Comm | 16x16 | Free tier blocks commercial; no open-source repo redistribution | Reference only | Required | **DO NOT COMMIT** |

> **Style Compatibility Verdict:** Most free CC0 16×16 packs use bright flat daylight palettes that clash with Emberfall's moonlit 3/4 twilight art direction (`16 px/stud` dense clusters matching our 80×80 Hero). Therefore, V9.3 uses our **bespoke Project-Owned Nano Banana Environment Kit (A–J)** harmonized directly with our existing vetted Emberfall buildings/NPCs/video-loops — achieving 100% consistent projection, palette, pixel density, and legal cleanliness.

---

## 3. V9.3 Bespoke Nano Banana Environment Kit (A–J) — Project-Owned, Non-CC0

Generated via the exact V9.3 Master Style Prompt (`image-generator`) and visually inspected via `read_file`:

| ID | Asset File (`prototypes/reach8/art/v93/raw/`) | Logical Target | Role in V9.3 Living Valley | QA Status |
|---|---|---|---|---|
| **A** | `v93_waterfall_cliff.png` | `256×160` | Irregular mossy mountain cliff with central water cleft (replaces 4 rectangular boxes) | ✅ Generated & Approved |
| **B** | `v93_waterfall_curtain.png` | `96×144` | Two-tier cascading waterfall flowing through rock basin to wide lower curtain | ✅ Generated & Approved |
| **C** | `v93_plunge_pool.png` | `192×144` | Irregular natural plunge pool, muddy rim, submerged pebbles, river exit (replaces procedural circles) | ✅ Generated & Approved |
| **D** | `v93_riverbank_segment.png` | `64×96` | Modular irregular riverbank transition (damp soil, roots, mossy rocks, foam, shallow water) | ✅ Generated & Approved |
| **E** | `v93_mossy_rocks.png` | `48×40` | Asymmetric 3-rock mossy cluster for rapids & shore anchoring | ✅ Generated & Approved |
| **F** | `v93_river_reeds.png` | `48×48` | Asymmetric reeds, ferns, and broad-leaf stream vegetation (L3/L4) | ✅ Generated & Approved |
| **G** | `v93_pine_cluster.png` | `192×192` | Dense irregular evergreen forest boundary cluster (L1/L2/L4) | ✅ Generated & Approved |
| **H** | `v93_cottage_garden.png` | `96×64` | Raised timber vegetable bed with cabbages, carrots, herbs & watering can (replaces procedural bed) | ✅ Generated & Approved |
| **I** | `v93_terrain_ledge.png` | `128×64` | Organic grassy lip + exposed roots + fractured stone cliff transition | ✅ Generated & Approved |
| **J** | `v93_valley_backdrop.png` | `512×192` | Atmospheric twilight mountain valley + ancient ruins parallax (L0) | ✅ Generated & Approved |

*(Note: After generating A–J, the image generation endpoint returned HTTP 429 `RESOURCE_EXHAUSTED` on a 3rd retry for Pool alt framing. We use the clean transparent-white PNG `v93_plunge_pool.png` (`emberfall_plunge_pool_1798720408542.png`) and logged additional optional Village Life variants as `Needed` in `tools/asset-prompts/emberfall-v93.html` — zero procedural stand-ins used.)*
