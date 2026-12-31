--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")

local GameConfig = require(Config:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local BossHUD = require(script:WaitForChild("BossHUD"))
local BossTelegraphVFX = require(script:WaitForChild("BossTelegraphVFX"))
local CombatAudio = require(script:WaitForChild("CombatAudio"))
local CombatVFX = require(script:WaitForChild("CombatVFX"))
local PixelArenaRenderer = require(script:WaitForChild("PixelArenaRenderer"))
local PixelSpriteRenderer = require(script:WaitForChild("PixelSpriteRenderer"))
local ScreenParticle2D = require(script:WaitForChild("ScreenParticle2D"))
local TopDownCamera = require(script:WaitForChild("TopDownCamera"))
local WeaponController = require(script:WaitForChild("WeaponController"))
local SentryController = require(script:WaitForChild("SentryController"))
local WorldIndicatorVFX = require(script:WaitForChild("WorldIndicatorVFX"))

local HeroMotionController = require(script:WaitForChild("HeroMotionController"))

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
Remotes.GetEvent("BossIntroState")

require(script:WaitForChild("AdaptiveQuality")).Init()
CombatVFX.Init()
TopDownCamera.Init()
WeaponController.Init()
SentryController.Init()
BossHUD.Init()
BossTelegraphVFX.Init(TopDownCamera)
CombatAudio.Init()
ScreenParticle2D.Init()
PixelSpriteRenderer.Init()
task.spawn(PixelArenaRenderer.Init)
WorldIndicatorVFX.Init()
HeroMotionController.Init()
Remotes.GetEvent("BossIntroState"):FireServer()
task.spawn(function()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	local player = game:GetService("Players").LocalPlayer
	local character = player.Character or player.CharacterAdded:Wait()
	character:WaitForChild("HumanoidRootPart", 10)
	Remotes.GetEvent("CombatClientReady"):FireServer()
end)

print(string.format("[VoxelDawn][Client] Ready v%s (A1-A5 + World Indicators)", GameConfig.VERSION))
