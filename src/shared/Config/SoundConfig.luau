--!strict
-- Package A SFX & Music Registry (CC0-1.0 audio from open-duelyst/duelyst).
-- Upload the .ogg files from assets/audio/ in Roblox Studio Asset Manager and paste each
-- rbxassetid://... string below. Empty strings safely no-op with zero warnings.

export type SoundDef = {
	AssetId: string,
	Volume: number,
	PitchMin: number,
	PitchMax: number,
}

export type MusicDef = {
	AssetId: string,
	Volume: number,
	Looped: boolean,
}

local SoundConfig = {
	Sfx = {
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
	} :: { [string]: SoundDef },

	-- 3-phase adaptive soundtrack: Night (Duskfall) -> Blood Moon (Abyssian) -> Dawn (Risen Sun)
	Music = {
		bgm_night = { AssetId = "", Volume = 0.36, Looped = true },
		bgm_bloodmoon = { AssetId = "", Volume = 0.44, Looped = true },
		bgm_dawn = { AssetId = "", Volume = 0.42, Looped = true },
	} :: { [string]: MusicDef },
}

-- Backwards-compatible direct index access for legacy callers reading SoundConfig["sfx_*"]
setmetatable(SoundConfig, {
	__index = function(_t, key)
		if typeof(key) == "string" then
			return SoundConfig.Sfx[key]
		end
		return nil
	end,
})

return table.freeze(SoundConfig)
