--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config.Turrets)
local Classes = require(Shared.Config.Classes)
local Assets = require(Shared.Assets.VoxelAssetRegistry)
local Placement = require(Shared.SentryPlacement)
local Remotes = require(Shared.Remotes)

type Enemy = { Id: number, Position: Vector3, Model: Model, HP: number }
type Targets = { GetEnemiesFolder: () -> Folder, GetEnemyState: (number) -> Enemy? }
type Combat = {
	GetClassId: (Player) -> string?,
	GetMarkedEnemyId: (Player) -> number?,
	TrySpendDiamonds: (Player, number) -> boolean,
	FireSentry: (Player, Model, Vector3, number) -> (),
}
type Sentry = { Model: Model, Muzzle: BasePart, Pivot: Vector3, NextShot: number, Status: string }
type Build = { Units: { Sentry }, Ready: number, NextRequest: number }
local builds: { [Player]: Build } = {}
local folder: Folder
local combat: Combat
local enemies: Targets
local phase: () -> string
local placeEvent: RemoteEvent
local TurretService = {}

local function aliveRoot(player: Player): BasePart?
	local hero = player.Character
	local hum = hero and hero:FindFirstChildOfClass("Humanoid")
	local root = hero and hero:FindFirstChild("HumanoidRootPart")
	return if player.Parent == Players
			and hum
			and hum.Health > 0
			and root
			and root:IsA("BasePart")
		then root
		else nil
end

local function remove(player: Player)
	local build = builds[player]
	if build then
		for _, unit in build.Units do
			unit.Model:Destroy()
		end
		builds[player] = nil
	end
end

function TurretService.ResetAll()
	for player in builds do
		remove(player)
		player:SetAttribute("SentryReady", 0)
		player:SetAttribute("SentryCount", 0)
	end
end

local function buildAt(player: Player, build: Build, point: Vector3, now: number): string?
	local id = combat.GetClassId(player)
	local root = aliveRoot(player)
	local deck = Placement.Floor()
	if not id or not root or not deck then
		return "Unavailable"
	end
	local stats = Classes[id].Stats
	if #build.Units >= stats.MaxTurrets then
		return "Limit reached"
	end
	if now < build.Ready then
		return "Cooling down"
	end
	local pos = Vector3.new(point.X, deck.Position.Y + deck.Size.Y / 2, point.Z)
	local reason = Placement.Check(pos, root.Position, deck, folder)
	if reason then
		return reason
	end

	-- Prepare the asset before charging. No yields between footprint check and publication.
	local model = Assets.CloneModel("turret_sentry")
	local muzzle = model:FindFirstChild("Muzzle", true)
	local base = model.PrimaryPart
	if not base or not muzzle or not muzzle:IsA("BasePart") then
		model:Destroy()
		return "Sentry unavailable"
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		end
	end
	local pivot = pos + Vector3.new(0, base.Size.Y / 2, 0)
	model:PivotTo(CFrame.new(pivot))
	model:SetAttribute("FootprintCenter", pos)
	model:SetAttribute("OwnerUserId", player.UserId)
	if not combat.TrySpendDiamonds(player, Config.Cost) then
		model:Destroy()
		return "Need Diamonds"
	end
	build.Ready = now + Config.BuildCooldown * stats.CooldownMult
	table.insert(
		build.Units,
		{ Model = model, Muzzle = muzzle, Pivot = pivot, NextShot = 0, Status = "" }
	)
	model.Parent = folder
	player:SetAttribute("SentryReady", build.Ready)
	player:SetAttribute("SentryCount", #build.Units)
	return nil
end

local function place(player: Player, point: any)
	if
		typeof(point) ~= "Vector3"
		or not (point.Magnitude < math.huge)
		or player.Parent ~= Players
	then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local build: Build = builds[player] or { Units = {}, Ready = 0, NextRequest = 0 }
	if now < build.NextRequest then
		return
	end
	build.NextRequest = now + 0.2
	builds[player] = build
	local stage = phase()
	if stage ~= "Active" and stage ~= "Intermission" then
		return
	end
	local reason = buildAt(player, build, point, now)
	placeEvent:FireClient(player, reason or "Deployed")
end

local colors = {
	Rest = Color3.fromRGB(105, 115, 137),
	Paused = Color3.fromRGB(240, 181, 80),
	Scanning = Color3.fromRGB(90, 215, 255),
	Tracking = Color3.fromRGB(93, 255, 168),
}
local function status(unit: Sentry, name: string)
	if unit.Status == name then
		return
	end
	unit.Status = name
	unit.Model:SetAttribute("Status", name)
	unit.Muzzle.Color = colors[name]
end

-- Check the line from the axis of rotation, not just the tip beyond a wall.
local function pick(unit: Sentry, list: { Enemy }, marked: number?, params: RaycastParams): Enemy?
	local origin = Vector3.new(unit.Pivot.X, unit.Muzzle.Position.Y, unit.Pivot.Z)
	local best: Enemy? = nil
	local distance = Config.Range ^ 2
	for _, target in list do
		if target.HP <= 0 or not target.Model.Parent then
			continue
		end
		local delta = target.Position - origin
		local d = delta.X ^ 2 + delta.Z ^ 2
		if d > Config.Range ^ 2 then
			continue
		end
		if
			target.Id ~= marked
			and (d > distance or (d == distance and best and target.Id > best.Id))
		then
			continue
		end
		local aim = target.Position + Vector3.new(0, 1, 0)
		if Workspace:Raycast(origin, aim - origin, params) then
			continue
		end
		if target.Id == marked then
			return target
		end
		best, distance = target, d
	end
	return best
end

local function scan(now: number, params: RaycastParams)
	local list: { Enemy }? = nil
	for owner, build in builds do
		if #build.Units == 0 then
			continue
		end
		local root = aliveRoot(owner)
		local id = combat.GetClassId(owner)
		local marked = combat.GetMarkedEnemyId(owner)
		for _, unit in build.Units do
			if not root or not id then
				status(unit, "Paused")
				continue
			end
			if phase() ~= "Active" then
				status(unit, "Rest")
				continue
			end
			if not list then
				list = {}
				for _, model in enemies.GetEnemiesFolder():GetChildren() do
					local enemyId = model:GetAttribute("EnemyId")
					if typeof(enemyId) == "number" then
						local enemy = enemies.GetEnemyState(enemyId)
						if enemy then
							table.insert(list, enemy)
						end
					end
				end
			end
			local target = pick(unit, list, marked, params)
			if not target then
				status(unit, "Scanning")
				continue
			end
			status(unit, "Tracking")
			local flat = Vector3.new(target.Position.X, unit.Pivot.Y, target.Position.Z)
			if (flat - unit.Pivot).Magnitude > 0.01 then
				unit.Model:PivotTo(CFrame.lookAt(unit.Pivot, flat))
			end
			if now < unit.NextShot then
				continue
			end
			unit.NextShot = now + Config.ShotInterval
			local stats = Classes[id].Stats
			local bonus = if marked == target.Id then stats.MarkedTargetTurretBonus else 0
			local damage = math.floor(Config.Damage * stats.TurretDamageMult * (1 + bonus) + 0.5)
			combat.FireSentry(owner, target.Model, unit.Muzzle.Position, damage)
		end
	end
end

function TurretService.Init(api: Combat, targets: Targets, getPhase: () -> string)
	combat, enemies, phase = api, targets, getPhase
	folder = Instance.new("Folder")
	folder.Name = "VoxelDawnSentries"
	folder.Parent = Workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace:WaitForChild("VoxelDawnArena") }
	params.RespectCanCollide = true
	placeEvent = Remotes.GetEvent("PlaceSentry")
	placeEvent.OnServerEvent:Connect(place)
	Players.PlayerRemoving:Connect(remove)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < Config.ScanInterval then
			return
		end
		elapsed %= Config.ScanInterval
		scan(Workspace:GetServerTimeNow(), params)
	end)
end

return table.freeze(TurretService)
