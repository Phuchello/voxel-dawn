--!strict

local GameConfig = {
	GAME_NAME = "Voxel Dawn",
	VERSION = "0.1.0",

	-- Match rules
	MAX_PLAYERS = 4,
	BLOOD_MOON_INTERVAL = 5,
	DAWN_WAVE = 10,

	-- Simulation & networking
	SERVER_SIM_HZ = 20,
	MAX_ACTIVE_ENEMIES = 100,

	-- Fatebound thresholds
	FATEBOUND_TIER2_COUNT = 2,
	FATEBOUND_TIER3_COUNT = 3,
}

return table.freeze(GameConfig)
