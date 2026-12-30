--!strict
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage").Shared
local Fatebounds = require(Shared.Config.Fatebounds)
local FateboundService = {}

type Tier = Fatebounds.FateboundTier
type TargetApi = {
	GetEnemiesFolder: () -> Folder,
	GetEnemyState: (number) -> { Position: Vector3, HP: number, Model: Model }?,
	ApplyKnockback: (number, Vector3, number) -> boolean,
}
export type Trigger = {
	Source: Model,
	Center: Vector3,
	Direction: Vector3,
	Damage: number,
}
type Hit = (Model, number) -> (boolean, boolean, Vector3, Color3)

-- Only the original weapon loop creates a Trigger. No recursive rolls or marks.
local function split(tier: Tier, trigger: Trigger, api: TargetApi, hit: Hit, shots: { any })
	local count = assert(tier.ExtraProjectiles, "Missing Fatebound ExtraProjectiles")
	local spread = math.rad(assert(tier.SplitAngle, "Missing Fatebound SplitAngle"))
	local length = assert(tier.SplitRange, "Missing Fatebound SplitRange")
	local damage = math.max(
		1,
		math.round(
			trigger.Damage * assert(tier.DamageMultiplier, "Missing Fatebound DamageMultiplier")
		)
	)
	local enemies = api.GetEnemiesFolder()
	local arena = Workspace:FindFirstChild("VoxelDawnArena")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local models = enemies:GetChildren()
	for i = 1, count do
		local yaw = if count == 1 then 0 else spread * (2 * (i - 1) / (count - 1) - 1)
		local dir = CFrame.Angles(0, yaw, 0) * trigger.Direction
		local start = trigger.Center
		local finish = start + dir * length
		local skip: { Instance } = { trigger.Source }
		for _ = 1, 1 + (tier.PierceCount or 0) do
			local filter: { Instance } = {}
			if arena then
				table.insert(filter, arena)
			end
			for _, model in models do
				if model.Parent and not table.find(skip, model) then
					table.insert(filter, model)
				end
			end
			params.FilterDescendantsInstances = filter
			local result = Workspace:Raycast(start, finish - start, params)
			local point = if result then result.Position else finish
			local shot: any = { Effect = "Split", Origin = start, EndPos = point }
			table.insert(shots, shot)
			if not result then
				break
			end
			local model = result.Instance:FindFirstAncestorOfClass("Model")
			if not model or table.find(skip, model) or not model:IsDescendantOf(enemies) then
				break
			end
			table.insert(skip, model)
			local valid, killed, _, color = hit(model, damage)
			if not valid then
				break
			end
			shot.Damage = damage
			shot.Killed = killed
			shot.ShatterColor = color
			if not killed then
				shot.HitModel = model
			end
			start = point
			if (finish - start).Magnitude < 0.01 then
				break
			end
		end
	end
end

local function blast(tier: Tier, trigger: Trigger, api: TargetApi, hit: Hit, shots: { any })
	local radius = assert(tier.Radius, "Missing Fatebound Radius")
	local knockback = tier.Knockback or 0
	local damage = math.max(
		1,
		math.round(
			trigger.Damage * assert(tier.DamageMultiplier, "Missing Fatebound DamageMultiplier")
		)
	)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = true
	local arena = Workspace:FindFirstChild("VoxelDawnArena")
	params.FilterDescendantsInstances = if arena then { arena } else {}
	table.insert(shots, { Effect = "Blast", EndPos = trigger.Center, Radius = radius })
	local seen: { [number]: boolean } = {}
	for _, model in api.GetEnemiesFolder():GetChildren() do
		if model == trigger.Source then
			continue
		end
		local id = model:GetAttribute("EnemyId")
		if typeof(id) ~= "number" or seen[id] then
			continue
		end
		local enemy = api.GetEnemyState(id)
		if not enemy or enemy.Model ~= model or enemy.HP <= 0 then
			continue
		end
		seen[id] = true
		local delta = enemy.Position - trigger.Center
		local flat = Vector3.new(delta.X, 0, delta.Z)
		if
			flat.Magnitude > radius
			or (flat.Magnitude > 0 and Workspace:Raycast(trigger.Center, flat, params))
		then
			continue
		end
		local valid, killed, pos, color = hit(enemy.Model, damage)
		if valid then
			table.insert(shots, {
				Effect = "Splash",
				EndPos = pos,
				Damage = damage,
				Killed = killed,
				HitModel = if killed then nil else enemy.Model,
				ShatterColor = color,
			})
			if not killed and knockback > 0 and flat.Magnitude > 0 then
				api.ApplyKnockback(id, flat, knockback)
			end
		end
	end
end

function FateboundService.Resolve(
	id: string,
	tierNumber: number,
	trigger: Trigger,
	api: TargetApi,
	hit: Hit,
	shots: { any }
)
	local def = Fatebounds[id]
	local tier = if tierNumber == 3 then def.Tier3 else def.Tier2
	if id == "Split" then
		split(tier, trigger, api, hit, shots)
	elseif id == "Blast" then
		blast(tier, trigger, api, hit, shots)
	end
end

return table.freeze(FateboundService)
