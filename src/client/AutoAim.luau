--!strict
-- Keep a lock through small distance changes. A closer threat inside six studs wins immediately.
local function pick(
	folder: Instance,
	camera: Camera,
	character: Model,
	root: BasePart,
	range: number,
	previous: BasePart?,
	kinds: any,
	world: Workspace
): BasePart?
	local gun = character:FindFirstChild("VoxelDawnEquippedGun")
	local muzzle = gun and gun:FindFirstChild("Muzzle", true)
	local origin = if muzzle and muzzle:IsA("BasePart")
		then muzzle.Position
		else root.Position + root.CFrame.LookVector * 2
	local options: { { part: BasePart, distance: number, delta: Vector3 } } = {}
	for _, model in folder:GetChildren() do
		if
			not model:IsA("Model")
			or not kinds[model:GetAttribute("EnemyKind")]
			or not model:GetAttribute("EnemyId")
			or model:GetAttribute("Invulnerable")
			or (model:GetAttribute("HP") or 0) <= 0
		then
			continue
		end
		local part = model.PrimaryPart or model:FindFirstChild("Root")
		if not part or not part:IsA("BasePart") then
			continue
		end
		local pos = part.Position
		local delta = Vector3.new(pos.X - origin.X, 0, pos.Z - origin.Z)
		if delta.Magnitude > range or delta.Magnitude <= 0.25 then
			continue
		end
		local _, visible = camera:WorldToViewportPoint(pos)
		if visible then
			local offset = pos - root.Position
			local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
			table.insert(options, { part = part, distance = distance, delta = delta })
		end
	end
	if #options == 0 then
		return nil
	end
	local function score(option)
		if option.part == previous then
			return math.min(option.distance, math.max(6, option.distance * 0.8))
		end
		return option.distance
	end
	table.sort(options, function(a, b)
		return score(a) < score(b)
	end)
	-- Match WeaponService's horizontal shot and include filter, including other enemy hitboxes.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local arena = world:FindFirstChild("VoxelDawnArena")
	params.FilterDescendantsInstances = if arena then { folder, arena } else { folder }
	for _, option in options do
		local hit = world:Raycast(origin, option.delta, params)
		if hit and hit.Instance:IsDescendantOf(option.part.Parent :: Instance) then
			return option.part
		end
	end
	return nil
end
return pick
