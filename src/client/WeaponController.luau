--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local pickTarget = require(script.Parent:WaitForChild("AutoAim"))
local enemyKinds = require(ReplicatedStorage.Shared.Config.Enemies)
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
local modes = { "AUTO AIM + FIRE", "AIM + AUTO FIRE", "MANUAL" }
local mode = 1
local active = false
local intro = false
local target: BasePart? = nil
local nextScan = 0
local autoTracking = false
local function track(auto: boolean, part: BasePart?)
	if autoTracking == auto and target == part then
		return
	end
	autoTracking = auto
	target = part
	TopDownCamera.SetAutoTarget(auto, part)
	CombatHUD.SetAutoTarget(auto, part)
end

local function reset()
	isHoldingFire = false
	nextScan = 0
	track(false, nil)
end
local lastLocalFireTime = 0
local rateMultiplier = 1

local fireEvent: RemoteEvent
local switchEvent: RemoteEvent
local reloadEvent: RemoteEvent
local skipWaveEvent: RemoteEvent
local restartEvent: RemoteEvent

local function canTapDash(): boolean
	return active and not intro and not SentryController.IsPlacing()
end

local function toggleAutoFire()
	reset()
	mode = mode % #modes + 1
	CombatHUD.SetAutoFire(modes[mode])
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
		function()
			if UserInputService.TouchEnabled and not canTapDash() then
				return nil
			end
			return TopDownCamera.GetDashCooldownAlpha()
		end,
		requestSkipWave,
		requestRestart,
		function(id: string)
			buyEvent:FireServer(id)
		end,
		choose,
		chooseFate,
		function()
			if canTapDash() then
				TopDownCamera.TryDash()
			end
		end
	)
	CombatHUD.SetAutoFire(modes[mode])
	UserInputService.WindowFocusReleased:Connect(reset)
	localPlayer.CharacterRemoving:Connect(reset)
	Remotes.GetEvent("BossStateChanged").OnClientEvent:Connect(function(state: any)
		-- A short cinematic pause across all modes. WaveService also holds the spawn queue.
		intro = state.IntroActive == true
		if intro then
			reset()
		end
	end)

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
		if equippedWeaponId ~= state.WeaponId then
			-- A switch invalidates the range and muzzle, not an ongoing mouse press.
			nextScan = 0
			track(false, nil)
		end
		equippedWeaponId = state.WeaponId
		rateMultiplier = state.FireRate / WeaponsConfig[state.WeaponId].FireRate
		ammo = state.Ammo
		isReloading = state.IsReloading
		CombatHUD.UpdatePlayerState(state)
	end)

	waveEvent.OnClientEvent:Connect(function(waveState: any)
		active = waveState.Phase == "Active"
		if not active then
			intro = false
			reset()
		end
		CombatHUD.UpdateWaveState(waveState)
	end)

	damagedEvent.OnClientEvent:Connect(function(_damage: any)
		CombatHUD.FlashDamage()
		TopDownCamera.AddShake(0.45)
	end)

	RunService.Heartbeat:Connect(function()
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if
			not active
			or intro
			or not character
			or not humanoid
			or humanoid.Health <= 0
			or not root
			or not root:IsA("BasePart")
			or localPlayer:GetAttribute("LocationZone") == "Camp"
			or character:GetAttribute("LocationZone") == "Camp"
			or SentryController.IsPlacing()
		then
			reset()
			return
		end
		local def = WeaponsConfig[equippedWeaponId]
		local now = os.clock()
		local ready = not isReloading
			and ammo > 0
			and now - lastLocalFireTime >= 1 / (def.FireRate * rateMultiplier)
		local aim: Vector3
		if mode == 1 and not isHoldingFire then
			if now < nextScan and not (ready and target) then
				return
			end
			local folder = workspace:FindFirstChild("VoxelDawnEnemies")
			local camera = workspace.CurrentCamera
			local selected = if folder and camera
				then pickTarget(
					folder,
					camera,
					character,
					root,
					def.Range,
					target,
					enemyKinds,
					workspace
				)
				else nil
			local changed = target ~= selected
			track(true, selected)
			-- Give the camera a render step to turn the hero, then verify the muzzle again.
			nextScan = if changed and selected then now else now + 0.08
			if not selected or changed or not ready then
				return
			end
			aim = selected.Position
		else
			local wasTracking = autoTracking
			track(false, nil)
			nextScan = 0
			if wasTracking or not ready or (mode == 3 and not isHoldingFire) then
				return
			end
			aim = TopDownCamera.GetAimPosition()
		end
		lastLocalFireTime = now
		nextScan = now + 0.08
		fireEvent:FireServer(equippedWeaponId, aim)
	end)
end

return table.freeze(WeaponController)
