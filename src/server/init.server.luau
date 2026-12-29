--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Assets = Shared:WaitForChild("Assets")

local GameConfig = require(Config:WaitForChild("GameConfig"))
local Weapons = require(Config:WaitForChild("Weapons"))
local Classes = require(Config:WaitForChild("Classes"))
local Fatebounds = require(Config:WaitForChild("Fatebounds"))
local Enemies = require(Config:WaitForChild("Enemies"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local VoxelAssetRegistry = require(Assets:WaitForChild("VoxelAssetRegistry"))

local ArenaBootstrap = require(script:WaitForChild("ArenaBootstrap"))
local CharacterAppearanceService = require(script:WaitForChild("CharacterAppearanceService"))
local DummyTargetService = require(script:WaitForChild("DummyTargetService"))
local WeaponService = require(script:WaitForChild("WeaponService"))

local CORE_EVENTS = {
	"FireWeapon",
	"WeaponEffect",
	"SwitchWeapon",
	"ReloadWeapon",
	"PlayerStateUpdate",
	"WaveStateChanged",
	"EnemyBatchUpdate",
}

local function countEntries(tbl: { [string]: any }): number
	local count = 0
	for _ in pairs(tbl) do
		count += 1
	end
	return count
end

for _, eventName in ipairs(CORE_EVENTS) do
	Remotes.GetEvent(eventName)
end

VoxelAssetRegistry.EnsureFolders()
ArenaBootstrap.Init()
CharacterAppearanceService.Init()
DummyTargetService.Init()
WeaponService.Init(DummyTargetService, CharacterAppearanceService)

print(
	string.format(
		"[VoxelDawn][Server] Ready v%s (Top-Down 2.5D + Custom Voxel Hero) | Weapons=%d Classes=%d Fatebounds=%d Enemies=%d | SimHz=%d",
		GameConfig.VERSION,
		countEntries(Weapons),
		countEntries(Classes),
		countEntries(Fatebounds),
		countEntries(Enemies),
		GameConfig.SERVER_SIM_HZ
	)
)
