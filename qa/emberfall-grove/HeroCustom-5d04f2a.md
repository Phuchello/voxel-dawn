# Grove · Hero Custom animation review

[Download the solo Studio place](https://github.com/Phuchello/voxel-dawn/blob/qa/grove-hero-5d04f2a/qa/emberfall-grove/Grove-HeroCustom-5d04f2a.rbxl?raw=true). Open locally and press F5. Keep this QA place local. Do not publish or sync Rojo over it.

Based on Phúc's Grove5c Hero Custom place at `24d3c9ac` with [PR #67 animation code at 5d04f2a](https://github.com/Phuchello/voxel-dawn/tree/5d04f2ac3e2f7786b4e603ec054c4e5746b21d21/prototypes/base-v2). The QA labels use English. WalkSpeed is 16. The Grove map, atlas and Hero art are unchanged.

## Review at 1×

- Watch the shoulders and eyelids as you hold and release right-click to aim. Run opposite your aim with WASD, toggle hoodie, skirt and shoes with 2, 3 and 4, and look for a skipped stride.
- Select Rifle with 6 or Staff with 7. Fire with left-click. Hold for 0.28 seconds to cast or release early to cancel. Watch both hands and the seed at the tip.
- Dash with left Shift on the east bridge and the north stairs. Check the trail, foot contact and dust. Walk behind the Guild roof to check visibility. Active jumping is disabled.
- Press H or click the Wardrobe portrait to preview a hit without losing HP. Check the 0.31-second flinch and recovery while armed.

Solo Studio checks covered idle, outfit changes, Rifle, Staff, hit preview, bridge and stair dashes, and Guild roof fade. Falling was simulated by placing the character above the plaza in Play because the ledges have rails. Airborne Shift was ignored, one landing burst fired and the next grounded Dash worked. No extra test platform was added. Touch, P2 and Arena transitions were not tested in this build.

SHA-256 `c23c7c8837f0fb235973000e1e754affd255e8d4b96c9fb42214c3c813acba02`
