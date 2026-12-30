--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")

local GameConfig = require(Config:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local BossHUD = require(script:WaitForChild("BossHUD"))
local BossTelegraphVFX = require(script:WaitForChild("BossTelegraphVFX"))
local CombatVFX = require(script:WaitForChild("CombatVFX"))
local TopDownCamera = require(script:WaitForChild("TopDownCamera"))
local WeaponController = require(script:WaitForChild("WeaponController"))
local SentryController = require(script:WaitForChild("SentryController"))
local WorldIndicatorVFX = require(script:WaitForChild("WorldIndicatorVFX"))

-- Ensure core remotes are replicated and ready before combat modules attach.
Remotes.GetEvent("FireWeapon")
Remotes.GetEvent("WeaponEffect")
Remotes.GetEvent("SwitchWeapon")
Remotes.GetEvent("ReloadWeapon")
Remotes.GetEvent("PlayerStateUpdate")
Remotes.GetEvent("PlayerDamaged")
Remotes.GetEvent("WaveStateChanged")
Remotes.GetEvent("SkipWave")
Remotes.GetEvent("RestartMatch")
Remotes.GetEvent("EnemyBatchUpdate")
Remotes.GetEvent("BossStateChanged")
Remotes.GetEvent("BossTelegraph")

CombatVFX.Init()
TopDownCamera.Init()
WeaponController.Init()
SentryController.Init()
BossHUD.Init()
BossTelegraphVFX.Init(TopDownCamera)
WorldIndicatorVFX.Init()

print(string.format("[VoxelDawn][Client] Ready v%s (A1-A5 + World Indicators)", GameConfig.VERSION))
