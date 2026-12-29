--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")

local GameConfig = require(Config:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

-- Ensure core remotes are replicated and ready before combat modules attach.
Remotes.GetEvent("FireWeapon")
Remotes.GetEvent("WeaponEffect")
Remotes.GetEvent("WaveStateChanged")
Remotes.GetEvent("EnemyBatchUpdate")

print(string.format("[VoxelDawn][Client] Ready v%s", GameConfig.VERSION))
