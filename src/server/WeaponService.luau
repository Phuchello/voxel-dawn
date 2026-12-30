--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local VoxelAssetRegistry = require(ReplicatedStorage.Shared.Assets.VoxelAssetRegistry)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local WeaponsConfig = require(ReplicatedStorage.Shared.Config.Weapons)
local FateboundService = require(script.Parent.FateboundService)
local Fatebounds = require(ReplicatedStorage.Shared.Config.Fatebounds)
local Classes = require(ReplicatedStorage.Shared.Config.Classes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local WeaponService = {}

type PlayerCombatState = {
	ClassId: string,
	ClassChosen: boolean,
	FateId: string,
	FateTier: number,
	FateChosen: boolean,
	Mark: { Target: Model, EnemyId: number, Owner: Model, Until: number }?,
	WeaponId: string,
	Ammo: number,
	Magazines: { [string]: number },
	NextSwitch: number,
	IsReloading: boolean,
	ReloadEndTime: number,
	LastFireTime: number,
	Diamonds: number,
	Kills: number,
	Combo: number,
	LastKillTime: number,
	Levels: { [string]: number },
	NextBuyTime: number,
}

type DummyServiceApi = {
	GetEnemiesFolder: () -> Folder,
	GetAliveCount: () -> number,
	GetEnemyState: (number) -> { Position: Vector3, HP: number, Model: Model }?,
	ApplyKnockback: (number, Vector3, number) -> boolean,
	ApplyDamage: (Model, number) -> (boolean, boolean, Vector3, Color3, number),
}

type AppearanceServiceApi = {
	SetPlayerClass: (Player, string) -> (),
	ResetPlayerClass: (Player) -> (),
	GetWeaponMount: (Model) -> BasePart?,
}

local GUN_MODEL_NAME = "VoxelDawnEquippedGun"

local playerStates: { [Player]: PlayerCombatState } = {}
local dummyApi: DummyServiceApi? = nil
local appearanceApi: AppearanceServiceApi? = nil
local readPhase: (() -> string)? = nil
local readWave: () -> number
local beaconCrit: (Player) -> number
local MARK_SECONDS = 3
local clearSentries: () -> ()
local rng = Random.new()

local weaponEffectEvent: RemoteEvent
local playerStateEvent: RemoteEvent

local function createPlayerState(): PlayerCombatState
	local defaultId = "VoxelRifle"
	local def = WeaponsConfig[defaultId]
	return {
		ClassId = "Marksman",
		ClassChosen = false,
		FateId = "Split",
		FateTier = 2,
		FateChosen = false,
		Mark = nil,
		WeaponId = defaultId,
		Ammo = def.MagazineSize,
		Magazines = {},
		NextSwitch = 0,
		IsReloading = false,
		ReloadEndTime = 0,
		LastFireTime = 0,
		Diamonds = 0,
		Kills = 0,
		Combo = 0,
		LastKillTime = 0,
		Levels = { HP = 0, Damage = 0, Boost = 0 },
		NextBuyTime = 0,
	}
end

local function choiceWindow(): boolean
	local phase = readPhase
	return phase ~= nil and phase() == "Intermission" and readWave() == 1
end

local function activeMark(player: Player, state: PlayerCombatState)
	local mark = state.Mark
	if not mark then
		return nil
	end
	local humanoid = mark.Owner:FindFirstChildOfClass("Humanoid")
	if
		os.clock() >= mark.Until
		or not mark.Target.Parent
		or player.Character ~= mark.Owner
		or not humanoid
		or humanoid.Health <= 0
		or not readPhase
		or readPhase() ~= "Active"
	then
		state.Mark = nil
		return nil
	end
	return mark
end

-- B3 still checks range and cover before applying this owner's turret bonus.
function WeaponService.GetMarkedEnemyId(player: Player): number?
	local state = playerStates[player]
	local mark = state and activeMark(player, state)
	return if mark then mark.EnemyId else nil
end

function WeaponService.GetClassId(player: Player): string?
	local state = playerStates[player]
	return if state then state.ClassId else nil
end

local function sendPlayerState(player: Player, state: PlayerCombatState)
	local def = WeaponsConfig[state.WeaponId]
	local aliveCount = if dummyApi then dummyApi.GetAliveCount() else 0
	local stats = Classes[state.ClassId].Stats
	local mark = activeMark(player, state)
	playerStateEvent:FireClient(player, {
		ClassId = state.ClassId,
		CanChooseClass = not state.ClassChosen and choiceWindow(),
		CanChooseFate = not state.FateChosen and choiceWindow(),
		FateId = state.FateId,
		FateTier = state.FateTier,
		FireRate = def.FireRate * stats.FireRateMult,
		MarkedTarget = if mark then mark.Target else nil,
		MarkRemaining = if mark then math.max(0, mark.Until - os.clock()) else 0,
		WeaponId = state.WeaponId,
		Ammo = state.Ammo,
		MaxAmmo = def.MagazineSize,
		IsReloading = state.IsReloading,
		ReloadDuration = def.ReloadTime / stats.ReloadSpeedMult,
		Diamonds = state.Diamonds,
		Levels = state.Levels,
		Kills = state.Kills,
		Combo = state.Combo,
		AliveEnemies = aliveCount,
	})
end

local function isCurrency(amount: number): boolean
	return typeof(amount) == "number" and amount > 0 and amount < math.huge and amount % 1 == 0
end

-- Do not yield between validation and debit. Publish only after the whole purchase.
local function debit(player: Player, state: PlayerCombatState, amount: number): Humanoid?
	local getPhase = readPhase
	if
		player.Parent ~= Players
		or not getPhase
		or not isCurrency(amount)
		or state.Diamonds < amount
	then
		return nil
	end
	local phase = getPhase()
	if phase ~= "Active" and phase ~= "Intermission" then
		return nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	state.Diamonds -= amount
	return humanoid
end

function WeaponService.TrySpendDiamonds(player: Player, amount: number): boolean
	local state = playerStates[player]
	if not state or not debit(player, state, amount) then
		return false
	end
	sendPlayerState(player, state)
	return true
end

-- Track the bonus applied to this particular spawn, so a delayed spawn callback
-- cannot apply a purchase twice. Preserve damage taken before the upgrade.
local function syncHealth(humanoid: Humanoid, state: PlayerCombatState)
	local bonus = state.Levels.HP * Upgrades.HealthPerLevel
		+ Classes[state.ClassId].Stats.MaxHealthBonus
	local delta = bonus - (humanoid:GetAttribute("DawnHPBonus") or 0)
	if delta == 0 then
		return
	end
	local health = humanoid.Health
	humanoid:SetAttribute("DawnHPBonus", bonus)
	humanoid.MaxHealth += delta
	if health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, health + math.max(delta, 0))
	end
end

local function handleBuyUpgrade(player: Player, id: any)
	local state = playerStates[player]
	local now = os.clock()
	if not state or now < state.NextBuyTime or typeof(id) ~= "string" then
		return
	end
	state.NextBuyTime = now + Upgrades.BuyInterval
	local level = state.Levels[id]
	if not level then
		return
	end
	local cost = Upgrades.NextPrice(id, level)
	if not cost then
		return
	end
	local humanoid = debit(player, state, cost)
	if not humanoid then
		return
	end
	state.Levels[id] = level + 1
	if id == "HP" then
		syncHealth(humanoid, state)
	end
	sendPlayerState(player, state)
end

function WeaponService.AwardDiamondsToAll(amount: number)
	if not isCurrency(amount) then
		return
	end
	for player, state in pairs(playerStates) do
		state.Diamonds += amount
		sendPlayerState(player, state)
	end
end

function WeaponService.ResetAllPlayers()
	clearSentries()
	for player, state in pairs(playerStates) do
		local fresh = createPlayerState()
		fresh.WeaponId = state.WeaponId
		fresh.Ammo = WeaponsConfig[fresh.WeaponId].MagazineSize
		playerStates[player] = fresh
		-- WaveService respawns everyone immediately after this reset.
		if appearanceApi then
			appearanceApi.ResetPlayerClass(player)
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			syncHealth(humanoid, fresh)
		end
		sendPlayerState(player, fresh)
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

local function selectFatebound(player: Player, id: any, tier: any)
	local state = playerStates[player]
	if not state or state.FateChosen or player.Parent ~= Players or not choiceWindow() then
		return
	end
	if
		(id ~= "Split" and id ~= "Blast")
		or (tier ~= 2 and tier ~= 3)
		or not Fatebounds[id].EnabledInDemo
	then
		return
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	state.FateId, state.FateTier, state.FateChosen = id, tier, true
	sendPlayerState(player, state)
end

local function selectClass(player: Player, id: any)
	local state = playerStates[player]
	local api = appearanceApi
	if
		not state
		or not api
		or player.Parent ~= Players
		or state.ClassChosen
		or not choiceWindow()
	then
		return
	end
	if typeof(id) ~= "string" or not Classes[id] then
		return
	end
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if
		not character
		or not hum
		or hum.Health <= 0
		or not character:FindFirstChild("HumanoidRootPart")
	then
		return
	end
	-- Commit once, before changing the rig. Never refill ammo or HP by reselecting.
	state.ClassChosen = true
	state.ClassId = id
	syncHealth(hum, state)
	if id ~= "Marksman" then
		api.SetPlayerClass(player, id)
		attachGunModel(character, state.WeaponId)
	end
	sendPlayerState(player, state)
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

local function computeShotRays(baseDir: Vector3, pellets: number, spreadDeg: number): { Vector3 }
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
	local duration = def.ReloadTime / Classes[state.ClassId].Stats.ReloadSpeedMult
	state.ReloadEndTime = os.clock() + duration
	sendPlayerState(player, state)

	task.delay(duration, function()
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

local function creditKill(state: PlayerCombatState, reward: number, now: number)
	if now - state.LastKillTime <= GameConfig.COMBO_TIMEOUT then
		state.Combo += 1
	else
		state.Combo = 1
	end
	state.LastKillTime = now
	state.Kills += 1
	state.Diamonds += Upgrades.KillReward(reward, state.Levels.Boost, state.Combo)
end

local function applyHit(
	state: PlayerCombatState,
	targets: DummyServiceApi,
	model: Model,
	amount: number
): (boolean, boolean, Vector3, Color3)
	if not (amount > 0 and amount < math.huge) then
		return false, false, Vector3.zero, Color3.new()
	end
	local hit, killed, center, color, reward = targets.ApplyDamage(model, amount)
	if hit and killed then
		creditKill(state, reward, os.clock())
	end
	return hit, killed, center, color
end

function WeaponService.FireSentry(player: Player, model: Model, origin: Vector3, damage: number)
	local state = playerStates[player]
	local targets = dummyApi
	if not state or not targets or not (damage > 0 and damage < math.huge) then
		return
	end
	local hit, killed, center, color = applyHit(state, targets, model, damage)
	if not hit then
		return
	end
	if killed then
		sendPlayerState(player, state)
	end
	weaponEffectEvent:FireAllClients({
		WeaponId = "Sentry",
		Origin = origin,
		Shots = {
			{
				EndPos = center,
				HitModel = if killed then nil else model,
				Damage = damage,
				Killed = killed,
				ShatterColor = color,
			},
		},
	})
end

local function handleFireWeapon(player: Player, weaponId: any, aimWorldPos: any)
	if
		typeof(weaponId) ~= "string"
		or typeof(aimWorldPos) ~= "Vector3"
		or not (aimWorldPos.Magnitude < math.huge)
	then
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
	local stats = Classes[state.ClassId].Stats
	local minInterval = 0.82 / (def.FireRate * stats.FireRateMult)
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

	local shotDirs = computeShotRays(baseDir, def.Pellets, def.SpreadDeg)
	local shotResults = {}
	local trigger: FateboundService.Trigger? = nil
	local targets = dummyApi
	local critChance = math.clamp(def.CritChance + stats.CritChanceBonus + beaconCrit(player), 0, 1)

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
				isCrit = rng:NextNumber() < critChance
				damage = Upgrades.Damage(
					def.Damage * stats.DamageMult,
					state.Levels.Damage,
					if isCrit then def.CritMultiplier else 1
				)
				local didHit, didKill, hitCenter, bodyColor =
					applyHit(state, targets, model, damage)
				if didHit then
					-- A shotgun volley can trigger one effect, after all primary hits.
					if not trigger and (state.FateId == "Split" or isCrit or didKill) then
						trigger =
							{ Source = model, Center = hitCenter, Direction = dir, Damage = damage }
					end
					hitEnemyModel = if didKill then nil else model
					killed = didKill
					if state.ClassId == "MechGunner" and not didKill then
						local enemyId = model:GetAttribute("EnemyId")
						if typeof(enemyId) == "number" then
							state.Mark = {
								Target = model,
								EnemyId = enemyId,
								Owner = character,
								Until = now + MARK_SECONDS,
							}
						end
					end
					if didKill then
						shatterColor = bodyColor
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

	if trigger then
		FateboundService.Resolve(
			state.FateId,
			state.FateTier,
			trigger,
			targets,
			function(model, amount)
				return applyHit(state, targets, model, amount)
			end,
			shotResults
		)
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

	local now = os.clock()
	if now < state.NextSwitch then
		return
	end
	state.NextSwitch = now + 0.12
	state.Magazines[state.WeaponId] = state.Ammo
	state.WeaponId = weaponId
	state.IsReloading = false
	state.Ammo = state.Magazines[weaponId] or def.MagazineSize
	if player.Character then
		attachGunModel(player.Character, weaponId)
	end
	if state.Ammo == 0 then
		startReload(player, state)
	else
		sendPlayerState(player, state)
	end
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
			local humanoid = character:WaitForChild("Humanoid", 5)
			local current = playerStates[player]
			if not current or player.Character ~= character then
				return
			end
			if humanoid and humanoid:IsA("Humanoid") then
				syncHealth(humanoid, current)
			end
			character:WaitForChild("VoxelDawnHeroRig", 2)
			if
				character.Parent
				and player.Character == character
				and playerStates[player] == current
			then
				attachGunModel(character, current.WeaponId)
				sendPlayerState(player, current)
			end
		end)
	end

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

function WeaponService.Init(
	targetApi: DummyServiceApi,
	heroAppearanceApi: AppearanceServiceApi,
	getPhase: () -> string,
	getWave: () -> number,
	getCritBonus: (Player) -> number,
	resetSentries: () -> ()
)
	readPhase = getPhase
	readWave = getWave
	beaconCrit = getCritBonus
	clearSentries = resetSentries
	dummyApi = targetApi
	appearanceApi = heroAppearanceApi

	weaponEffectEvent = Remotes.GetEvent("WeaponEffect")
	playerStateEvent = Remotes.GetEvent("PlayerStateUpdate")
	local fireEvent = Remotes.GetEvent("FireWeapon")
	local switchEvent = Remotes.GetEvent("SwitchWeapon")
	local reloadEvent = Remotes.GetEvent("ReloadWeapon")

	Remotes.GetEvent("SelectFatebound").OnServerEvent:Connect(selectFatebound)
	Remotes.GetEvent("SelectClass").OnServerEvent:Connect(selectClass)
	Remotes.GetEvent("BuyUpgrade").OnServerEvent:Connect(handleBuyUpgrade)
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
