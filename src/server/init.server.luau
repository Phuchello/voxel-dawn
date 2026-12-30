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
local BeaconService = require(script:WaitForChild("BeaconService"))
local BossService = require(script:WaitForChild("BossService"))
local CharacterAppearanceService = require(script:WaitForChild("CharacterAppearanceService"))
local DummyTargetService = require(script:WaitForChild("DummyTargetService"))
local WeaponService = require(script:WaitForChild("WeaponService"))
local WaveService = require(script:WaitForChild("WaveService"))

local TurretService = require(script:WaitForChild("TurretService"))

local CORE_EVENTS = {
	"FireWeapon",
	"WeaponEffect",
	"SwitchWeapon",
	"ReloadWeapon",
	"PlayerStateUpdate",
	"PlayerDamaged",
	"WaveStateChanged",
	"SkipWave",
	"RestartMatch",
	"EnemyBatchUpdate",
	"BossStateChanged",
	"BossTelegraph",
	"BossIntroState",
	"BeaconNotice",
	"BuyUpgrade",
	"SelectClass",
	"SelectFatebound",
	"PlaceSentry",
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
BeaconService.Init(WaveService.GetPhase, WeaponService.TrySpendDiamonds)
DummyTargetService.Init()
BossService.Init(DummyTargetService)
WeaponService.Init(
	DummyTargetService,
	CharacterAppearanceService,
	WaveService.GetPhase,
	WaveService.GetCurrentWave,
	BeaconService.GetCritBonus,
	TurretService.ResetAll
)
TurretService.Init(WeaponService, DummyTargetService, WaveService.GetPhase)
DummyTargetService.SetBeaconQuery(BeaconService.IsPointInActiveBeacon)
WaveService.Init(DummyTargetService, WeaponService, ArenaBootstrap, BossService, BeaconService)

print(
	string.format(
		"[VoxelDawn][Server] Ready v%s (A1-A5 + B APIs) | Weapons=%d Classes=%d Fatebounds=%d Enemies=%d | FallbackArena=%s",
		GameConfig.VERSION,
		countEntries(Weapons),
		countEntries(Classes),
		countEntries(Fatebounds),
		countEntries(Enemies),
		tostring(ArenaBootstrap.IsUsingFallbackArena())
	)
)
