--!strict
-- Package A SFX Registry.
-- Upload the .wav files from assets/audio/ in Roblox Studio Asset Manager and paste each
-- rbxassetid://... string below. Empty strings safely no-op with zero warnings.

export type SoundDef = {
	AssetId: string,
	Volume: number,
	PitchMin: number,
	PitchMax: number,
}

local SoundConfig: { [string]: SoundDef } = {
	sfx_boss_drum_intro = { AssetId = "", Volume = 0.72, PitchMin = 0.98, PitchMax = 1.02 },
	sfx_boss_pillar_slam = { AssetId = "", Volume = 0.78, PitchMin = 0.96, PitchMax = 1.04 },
	sfx_boss_slam = { AssetId = "", Volume = 0.70, PitchMin = 0.94, PitchMax = 1.05 },
	sfx_boss_scythe_charge = { AssetId = "", Volume = 0.62, PitchMin = 0.95, PitchMax = 1.08 },
	sfx_boss_rain_burst = { AssetId = "", Volume = 0.45, PitchMin = 0.92, PitchMax = 1.12 },
	sfx_boss_phase2_crack = { AssetId = "", Volume = 0.75, PitchMin = 0.98, PitchMax = 1.02 },
	sfx_boss_defeat = { AssetId = "", Volume = 0.80, PitchMin = 0.98, PitchMax = 1.02 },
	sfx_dawn_reclaimed = { AssetId = "", Volume = 0.68, PitchMin = 1.00, PitchMax = 1.00 },
	sfx_beacon_on = { AssetId = "", Volume = 0.55, PitchMin = 0.96, PitchMax = 1.04 },
	sfx_zombie_death = { AssetId = "", Volume = 0.35, PitchMin = 0.90, PitchMax = 1.12 },
	sfx_hit_confirm = { AssetId = "", Volume = 0.28, PitchMin = 0.96, PitchMax = 1.10 },
}

return table.freeze(SoundConfig)
