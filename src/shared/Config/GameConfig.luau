--!strict

local GameConfig = {
	GAME_NAME = "Voxel Dawn",
	VERSION = "0.1.0",

	-- Match & demo rules
	MAX_PLAYERS = 4,
	BLOOD_MOON_INTERVAL = 5,
	DEMO_WAVE_COUNT = 5,
	DAWN_WAVE = 10,
	ARENA_SIZE = 96,

	-- Simulation & networking
	SERVER_SIM_HZ = 20,
	DEMO_MAX_ACTIVE_ENEMIES = 40,
	MAX_ACTIVE_ENEMIES = 100,

	-- Top-Down / 2.5D Overhead Camera
	CAMERA_HEIGHT = 38,
	CAMERA_BACK_OFFSET = 22,
	CAMERA_FOV = 45,
	CAMERA_SMOOTHNESS = 12,
	CAMERA_LOOK_AHEAD = 3.5,

	-- Movement & dash
	DASH_SPEED = 56,
	DASH_DURATION = 0.16,
	DASH_COOLDOWN = 1.4,

	-- Combo
	COMBO_TIMEOUT = 4.0,

	-- Fatebound thresholds
	FATEBOUND_TIER2_COUNT = 2,
	FATEBOUND_TIER3_COUNT = 3,
}

return table.freeze(GameConfig)
