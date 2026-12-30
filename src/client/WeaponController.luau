--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local WeaponsConfig = require(ReplicatedStorage.Shared.Config.Weapons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local CombatHUD = require(script.Parent:WaitForChild("CombatHUD"))
local playShot = require(script.Parent:WaitForChild("PlayerAudio"))
local CombatVFX = require(script.Parent:WaitForChild("CombatVFX"))
local TopDownCamera = require(script.Parent:WaitForChild("TopDownCamera"))

local SentryController = require(script.Parent:WaitForChild("SentryController"))

local WeaponController = {}

local localPlayer = Players.LocalPlayer

local equippedWeaponId = "VoxelRifle"
local ammo = WeaponsConfig.VoxelRifle.MagazineSize
local isReloading = false
local isHoldingFire = false
local autoFireEnabled = false
local lastLocalFireTime = 0
local rateMultiplier = 1

local fireEvent: RemoteEvent
local switchEvent: RemoteEvent
local reloadEvent: RemoteEvent
local skipWaveEvent: RemoteEvent
local restartEvent: RemoteEvent

local function toggleAutoFire()
	autoFireEnabled = not autoFireEnabled
	CombatHUD.SetAutoFire(autoFireEnabled)
end

local function selectWeapon(weaponId: string)
	if not WeaponsConfig[weaponId] or equippedWeaponId == weaponId then
		return
	end
	-- Wait for the authoritative magazine and weapon together.
	switchEvent:FireServer(weaponId)
end

local function requestReload()
	if not isReloading then
		reloadEvent:FireServer()
	end
end

local function requestSkipWave()
	if CombatHUD.CanSkipWave() then
		skipWaveEvent:FireServer()
	end
end

local function requestRestart()
	restartEvent:FireServer()
end

function WeaponController.Init()
	fireEvent = Remotes.GetEvent("FireWeapon")
	switchEvent = Remotes.GetEvent("SwitchWeapon")
	reloadEvent = Remotes.GetEvent("ReloadWeapon")
	skipWaveEvent = Remotes.GetEvent("SkipWave")
	restartEvent = Remotes.GetEvent("RestartMatch")

	local classEvent = Remotes.GetEvent("SelectClass")
	local function choose(id: string)
		if CombatHUD.CanChooseClass() then
			classEvent:FireServer(id)
		end
	end
	local fateEvent = Remotes.GetEvent("SelectFatebound")
	local function chooseFate(id: string, tier: number)
		if CombatHUD.CanChooseFate() then
			fateEvent:FireServer(id, tier)
		end
	end
	local buyEvent = Remotes.GetEvent("BuyUpgrade")
	local effectEvent = Remotes.GetEvent("WeaponEffect")
	local stateEvent = Remotes.GetEvent("PlayerStateUpdate")
	local waveEvent = Remotes.GetEvent("WaveStateChanged")
	local damagedEvent = Remotes.GetEvent("PlayerDamaged")

	CombatHUD.Init(
		toggleAutoFire,
		selectWeapon,
		TopDownCamera.GetDashCooldownAlpha,
		requestSkipWave,
		requestRestart,
		function(id: string)
			buyEvent:FireServer(id)
		end,
		choose,
		chooseFate
	)
	CombatHUD.SetAutoFire(false)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			isHoldingFire = not SentryController.IsPlacing()
				and not CombatHUD.IsOverPurchaseOrClass(input.Position)
		elseif input.KeyCode == Enum.KeyCode.Three then
			choose("Marksman")
		elseif input.KeyCode == Enum.KeyCode.Four then
			choose("Engineer")
		elseif input.KeyCode == Enum.KeyCode.Five then
			choose("MechGunner")
		elseif input.KeyCode == Enum.KeyCode.Six then
			chooseFate("Split", 2)
		elseif input.KeyCode == Enum.KeyCode.Seven then
			chooseFate("Split", 3)
		elseif input.KeyCode == Enum.KeyCode.Eight then
			chooseFate("Blast", 2)
		elseif input.KeyCode == Enum.KeyCode.Nine then
			chooseFate("Blast", 3)
		elseif input.KeyCode == Enum.KeyCode.C then
			CombatHUD.RequestUpgrade("HP")
		elseif input.KeyCode == Enum.KeyCode.V then
			CombatHUD.RequestUpgrade("Damage")
		elseif input.KeyCode == Enum.KeyCode.Z then
			CombatHUD.RequestUpgrade("Boost")
		elseif input.KeyCode == Enum.KeyCode.X then
			toggleAutoFire()
		elseif input.KeyCode == Enum.KeyCode.R then
			requestReload()
		elseif input.KeyCode == Enum.KeyCode.G then
			requestSkipWave()
		elseif input.KeyCode == Enum.KeyCode.One then
			selectWeapon("VoxelRifle")
		elseif input.KeyCode == Enum.KeyCode.Two then
			selectWeapon("PixelShotgun")
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			isHoldingFire = false
		end
	end)

	effectEvent.OnClientEvent:Connect(function(payload: any)
		local anyHit, anyCrit, anyKill = CombatVFX.PlayShotEffect(payload)
		if payload.ShooterUserId == localPlayer.UserId then
			local def = WeaponsConfig[payload.WeaponId]
			if def then
				playShot(payload.WeaponId)
				TopDownCamera.AddShake(def.CameraShake)
				CombatHUD.AddCrosshairBloom(if payload.WeaponId == "PixelShotgun" then 10 else 4.5)
			end
			if anyHit then
				CombatHUD.TriggerHitmarker(anyCrit, anyKill)
			end
		end
	end)

	stateEvent.OnClientEvent:Connect(function(state: any)
		equippedWeaponId = state.WeaponId
		rateMultiplier = state.FireRate / WeaponsConfig[state.WeaponId].FireRate
		ammo = state.Ammo
		isReloading = state.IsReloading
		CombatHUD.UpdatePlayerState(state)
	end)

	waveEvent.OnClientEvent:Connect(function(waveState: any)
		CombatHUD.UpdateWaveState(waveState)
	end)

	damagedEvent.OnClientEvent:Connect(function(_damage: any)
		CombatHUD.FlashDamage()
		TopDownCamera.AddShake(0.45)
	end)

	RunService.Heartbeat:Connect(function()
		if not isHoldingFire and not autoFireEnabled then
			return
		end
		if isReloading or ammo <= 0 then
			return
		end
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end

		local def = WeaponsConfig[equippedWeaponId]
		if not def then
			return
		end
		local now = os.clock()
		if now - lastLocalFireTime < 1 / (def.FireRate * rateMultiplier) then
			return
		end
		lastLocalFireTime = now
		fireEvent:FireServer(equippedWeaponId, TopDownCamera.GetAimPosition())
	end)
end

return table.freeze(WeaponController)
