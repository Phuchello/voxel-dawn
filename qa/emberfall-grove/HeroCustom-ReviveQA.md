# Grove Hero Custom · KO and respawn

[Download the solo place](https://github.com/Phuchello/voxel-dawn/blob/qa/grove-hero-revive-2a582ef/qa/emberfall-grove/Grove-HeroCustom-ReviveQA.rbxl?raw=true) and open it locally in Roblox Studio. Press F5. Keep the QA place local and avoid syncing Rojo over it.

The [animation source](https://github.com/Phuchello/voxel-dawn/tree/2a582ef87e1291e18d6c820a6f5b14f09fef7c16/prototypes/base-v2) runs on the original Grove5c map with the same Hero art and WalkSpeed 16.

1. Equip Staff with 7 and change the skirt with 3. Stand still and press K or select **K • REVIVE**. K previews both phases without changing HP. Move or press K again to cancel.
2. At 1×, check the knee bend, amber dissolve, mint ring and return to standing. Look for drift at the feet and a sudden change when the weapon returns.
3. During a real KO the character stays hidden until Roblox creates the next character. Check that the selected outfit returns and that the staff can cast again. Compare with ReduceFlashes enabled to check readability without decorative effects.

Studio solo checks covered the K preview, cancel on movement, real KO, respawn at 100 HP, skirt and staff retention and a successful cast after respawn. Multiplayer and touch remain untested.

SHA-256 `a5e8ae528e664ccd67eb5515f7dc8595acba464e2a079f7536097eb2dcc89514`
