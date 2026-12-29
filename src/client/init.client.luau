--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")

local GameConfig = require(Config:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local CombatVFX = require(script:WaitForChild("CombatVFX"))
local TopDownCamera = require(script:WaitForChild("TopDownCamera"))
local WeaponController = require(script:WaitForChild("WeaponController"))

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

CombatVFX.Init()
TopDownCamera.Init()
WeaponController.Init()

print(string.format("[VoxelDawn][Client] Ready v%s (Wave 1-5 Survival Loop)", GameConfig.VERSION))
