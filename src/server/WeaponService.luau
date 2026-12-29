--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local VoxelAssetRegistry = require(ReplicatedStorage.Shared.Assets.VoxelAssetRegistry)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local WeaponsConfig = require(ReplicatedStorage.Shared.Config.Weapons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local WeaponService = {}

type PlayerCombatState = {
	WeaponId: string,
	Ammo: number,
	IsReloading: boolean,
	ReloadEndTime: number,
	LastFireTime: number,
	Diamonds: number,
	Kills: number,
	Combo: number,
	LastKillTime: number,
}

type DummyServiceApi = {
	GetEnemiesFolder: () -> Folder,
	GetAliveCount: () -> number,
	ApplyDamage: (Model, number) -> (boolean, boolean, Vector3, Color3, number),
}

type AppearanceServiceApi = {
	GetWeaponMount: (Model) -> BasePart?,
}

local GUN_MODEL_NAME = "VoxelDawnEquippedGun"

local playerStates: { [Player]: PlayerCombatState } = {}
local dummyApi: DummyServiceApi? = nil
local appearanceApi: AppearanceServiceApi? = nil
local rng = Random.new()

local weaponEffectEvent: RemoteEvent
local playerStateEvent: RemoteEvent

local function createPlayerState(): PlayerCombatState
	local defaultId = "VoxelRifle"
	local def = WeaponsConfig[defaultId]
	return {
		WeaponId = defaultId,
		Ammo = def.MagazineSize,
		IsReloading = false,
		ReloadEndTime = 0,
		LastFireTime = 0,
		Diamonds = 0,
		Kills = 0,
		Combo = 0,
		LastKillTime = 0,
	}
end

local function sendPlayerState(player: Player, state: PlayerCombatState)
	local def = WeaponsConfig[state.WeaponId]
	local aliveCount = if dummyApi then dummyApi.GetAliveCount() else 0
	playerStateEvent:FireClient(player, {
		WeaponId = state.WeaponId,
		Ammo = state.Ammo,
		MaxAmmo = def.MagazineSize,
		IsReloading = state.IsReloading,
		ReloadDuration = def.ReloadTime,
		Diamonds = state.Diamonds,
		Kills = state.Kills,
		Combo = state.Combo,
		AliveEnemies = aliveCount,
	})
end

function WeaponService.AwardDiamondsToAll(amount: number)
	if amount <= 0 then
		return
	end
	for player, state in pairs(playerStates) do
		state.Diamonds += amount
		sendPlayerState(player, state)
	end
end

function WeaponService.ResetAllPlayers()
	for player, state in pairs(playerStates) do
		local def = WeaponsConfig[state.WeaponId]
		state.Ammo = def.MagazineSize
		state.IsReloading = false
		state.ReloadEndTime = 0
		state.Diamonds = 0
		state.Kills = 0
		state.Combo = 0
		state.LastKillTime = 0
		sendPlayerState(player, state)
	end
end

local function attachGunModel(character: Model, weaponId: string)
	local existing = character:FindFirstChild(GUN_MODEL_NAME)
	if existing then
		existing:Destroy()
	end

	local mount: BasePart? = if appearanceApi then appearanceApi.GetWeaponMount(character) else nil
	if not mount then
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			mount = hrp
		end
	end
	if not mount then
		return
	end

	local assetId = VoxelAssetRegistry.GetAssetIdForWeapon(weaponId)
	local gun = VoxelAssetRegistry.CloneModel(assetId)
	gun.Name = GUN_MODEL_NAME

	local body = gun.PrimaryPart or gun:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then
		gun:Destroy()
		return
	end

	for _, desc in ipairs(gun:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = false
			desc.CanCollide = false
			desc.CanQuery = false
			desc.CanTouch = false
			desc.Massless = true
		end
	end

	local mountCF = if mount.Name == "WeaponMount"
		then mount.CFrame * CFrame.new(0, 0, -0.55)
		else mount.CFrame * CFrame.new(1.15, 0.1, -1.2)
	gun:PivotTo(mountCF)
	gun.Parent = character

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = mount
	weld.Part1 = body
	weld.Parent = body
end

local function getMuzzleOrigin(character: Model): Vector3
	local gun = character:FindFirstChild(GUN_MODEL_NAME)
	if gun then
		local muzzle = gun:FindFirstChild("Muzzle", true)
		if muzzle and muzzle:IsA("BasePart") then
			return muzzle.Position
		end
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp.Position + hrp.CFrame.LookVector * 2.0
	end
	return Vector3.new(0, 3, 0)
end

-- Fatebound-ready shot direction generator:
-- Hook `splitDepth` and `pellets` here when integrating Split/Multishot in Milestone 4.
local function computeShotRays(
	baseDir: Vector3,
	pellets: number,
	spreadDeg: number,
	_splitDepth: number
): { Vector3 }
	local dirs: { Vector3 } = {}
	local halfSpreadRad = math.rad(spreadDeg)
	for _ = 1, pellets do
		local yawJitter = rng:NextNumber(-halfSpreadRad, halfSpreadRad)
		local rot = CFrame.Angles(0, yawJitter, 0)
		local dir = (rot * baseDir).Unit
		table.insert(dirs, dir)
	end
	return dirs
end

local function startReload(player: Player, state: PlayerCombatState)
	if state.IsReloading then
		return
	end
	local def = WeaponsConfig[state.WeaponId]
	if state.Ammo >= def.MagazineSize then
		return
	end

	state.IsReloading = true
	state.ReloadEndTime = os.clock() + def.ReloadTime
	sendPlayerState(player, state)

	task.delay(def.ReloadTime, function()
		if playerStates[player] ~= state or not state.IsReloading then
			return
		end
		if os.clock() >= state.ReloadEndTime - 0.05 then
			state.IsReloading = false
			state.Ammo = WeaponsConfig[state.WeaponId].MagazineSize
			sendPlayerState(player, state)
		end
	end)
end

local function handleFireWeapon(player: Player, weaponId: any, aimWorldPos: any)
	if typeof(weaponId) ~= "string" or typeof(aimWorldPos) ~= "Vector3" then
		return
	end
	local state = playerStates[player]
	if not state or state.WeaponId ~= weaponId or state.IsReloading then
		return
	end

	local def = WeaponsConfig[weaponId]
	if not def then
		return
	end

	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		not character
		or not hrp
		or not hrp:IsA("BasePart")
		or not humanoid
		or humanoid.Health <= 0
		or not dummyApi
	then
		return
	end

	local now = os.clock()
	local minInterval = (1 / def.FireRate) * 0.82
	if now - state.LastFireTime < minInterval then
		return
	end

	if state.Ammo <= 0 then
		startReload(player, state)
		return
	end

	state.LastFireTime = now
	state.Ammo -= 1

	local origin = getMuzzleOrigin(character)
	local flatAim = Vector3.new(aimWorldPos.X, origin.Y, aimWorldPos.Z)
	local rawDir = flatAim - origin
	local baseDir = if rawDir.Magnitude > 0.25 then rawDir.Unit else hrp.CFrame.LookVector
	baseDir = Vector3.new(baseDir.X, 0, baseDir.Z).Unit

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Include
	local filterList: { Instance } = { dummyApi.GetEnemiesFolder() }
	local arena = Workspace:FindFirstChild("VoxelDawnArena")
	if arena then
		table.insert(filterList, arena)
	end
	rayParams.FilterDescendantsInstances = filterList

	local shotDirs = computeShotRays(baseDir, def.Pellets, def.SpreadDeg, 0)
	local shotResults = {}

	for _, dir in ipairs(shotDirs) do
		local result = Workspace:Raycast(origin, dir * def.Range, rayParams)
		local endPos = origin + dir * def.Range
		local hitEnemyModel: Model? = nil
		local damage = 0
		local isCrit = false
		local killed = false
		local shatterColor: Color3? = nil

		if result then
			endPos = result.Position
			local hitInst = result.Instance
			local model = hitInst:FindFirstAncestorOfClass("Model")
			if model and model:IsDescendantOf(dummyApi.GetEnemiesFolder()) then
				isCrit = rng:NextNumber() < def.CritChance
				damage = math.floor(def.Damage * (if isCrit then def.CritMultiplier else 1) + 0.5)
				local didHit, didKill, _hitCenter, bodyColor, reward =
					dummyApi.ApplyDamage(model, damage)
				if didHit then
					hitEnemyModel = model
					killed = didKill
					if didKill then
						shatterColor = bodyColor
						if now - state.LastKillTime <= GameConfig.COMBO_TIMEOUT then
							state.Combo += 1
						else
							state.Combo = 1
						end
						state.LastKillTime = now
						state.Kills += 1
						local comboBonus = math.min(state.Combo - 1, 10)
						state.Diamonds += reward + comboBonus
					end
				end
			end
		end

		table.insert(shotResults, {
			EndPos = endPos,
			HitModel = hitEnemyModel,
			Damage = damage,
			IsCrit = isCrit,
			Killed = killed,
			ShatterColor = shatterColor,
		})
	end

	weaponEffectEvent:FireAllClients({
		ShooterUserId = player.UserId,
		WeaponId = weaponId,
		Origin = origin,
		RightVector = hrp.CFrame.RightVector,
		Shots = shotResults,
	})

	if state.Ammo <= 0 then
		startReload(player, state)
	else
		sendPlayerState(player, state)
	end
end

local function handleSwitchWeapon(player: Player, weaponId: any)
	if typeof(weaponId) ~= "string" then
		return
	end
	local def = WeaponsConfig[weaponId]
	local state = playerStates[player]
	if not def or not state or state.WeaponId == weaponId then
		return
	end

	state.WeaponId = weaponId
	state.IsReloading = false
	state.Ammo = def.MagazineSize
	if player.Character then
		attachGunModel(player.Character, weaponId)
	end
	sendPlayerState(player, state)
end

local function handleReloadWeapon(player: Player)
	local state = playerStates[player]
	if state then
		startReload(player, state)
	end
end

local function onPlayerAdded(player: Player)
	local state = createPlayerState()
	playerStates[player] = state

	local function onCharacterAdded(character: Model)
		task.defer(function()
			character:WaitForChild("VoxelDawnHeroRig", 2)
			if character.Parent then
				attachGunModel(character, state.WeaponId)
				sendPlayerState(player, state)
			end
		end)
	end

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

function WeaponService.Init(targetApi: DummyServiceApi, heroAppearanceApi: AppearanceServiceApi)
	dummyApi = targetApi
	appearanceApi = heroAppearanceApi

	weaponEffectEvent = Remotes.GetEvent("WeaponEffect")
	playerStateEvent = Remotes.GetEvent("PlayerStateUpdate")
	local fireEvent = Remotes.GetEvent("FireWeapon")
	local switchEvent = Remotes.GetEvent("SwitchWeapon")
	local reloadEvent = Remotes.GetEvent("ReloadWeapon")

	fireEvent.OnServerEvent:Connect(handleFireWeapon)
	switchEvent.OnServerEvent:Connect(handleSwitchWeapon)
	reloadEvent.OnServerEvent:Connect(handleReloadWeapon)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player: Player)
		playerStates[player] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	task.spawn(function()
		while true do
			task.wait(0.8)
			local now = os.clock()
			for player, state in pairs(playerStates) do
				if state.Combo > 0 and now - state.LastKillTime > GameConfig.COMBO_TIMEOUT then
					state.Combo = 0
				end
				sendPlayerState(player, state)
			end
		end
	end)
end

return table.freeze(WeaponService)
