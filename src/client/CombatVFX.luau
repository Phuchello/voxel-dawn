--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local WeaponsConfig = require(ReplicatedStorage.Shared.Config.Weapons)

local Detail = require(script.Parent.CombatDetail)
local CombatVFX = {}

type ActiveTracer = {
	Part: Part,
	StartPos: Vector3,
	EndPos: Vector3,
	Elapsed: number,
	Duration: number,
	BaseThickness: number,
}

type ActiveParticle = {
	Part: Part,
	Pos: Vector3,
	Vel: Vector3,
	RotVel: Vector3,
	Elapsed: number,
	Duration: number,
	Bounced: boolean,
}

local TRACER_POOL_SIZE = 44
local DEBRIS_POOL_SIZE = 80
local FLOOR_Y = 1.08

local rng = Random.new()
local vfxFolder: Folder? = nil

local tracerPool: { Part } = {}
local activeTracers: { ActiveTracer } = {}

local debrisPool: { Part } = {}
local activeParticles: { ActiveParticle } = {}

local flashTokens: { [Model]: number } = {}
local muzzlePart: Part? = nil
local muzzleLight: PointLight? = nil
local muzzleRemaining = 0

local function createPooledPart(name: string, size: Vector3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.CFrame = CFrame.new(0, -1000, 0)
	part.Parent = vfxFolder
	return part
end

-- Keep primary shots visible under burst load without growing the pool.
local function borrowTracer(): Part
	if #tracerPool > 0 then
		return table.remove(tracerPool) :: Part
	end
	return (table.remove(activeTracers, 1) :: ActiveTracer).Part
end

local function spawnTracer(startPos: Vector3, endPos: Vector3, color: Color3, thickness: number)
	local dist = (endPos - startPos).Magnitude
	if dist < 0.2 then
		return
	end
	local part = borrowTracer()
	part.Color = color
	part.Transparency = 0
	part.Size = Vector3.new(thickness, thickness, dist)
	part.CFrame = CFrame.lookAt((startPos + endPos) * 0.5, endPos)
	table.insert(activeTracers, {
		Part = part,
		StartPos = startPos,
		EndPos = endPos,
		Elapsed = 0,
		Duration = 0.08,
		BaseThickness = thickness,
	})
end

local function spawnMuzzleFlash(origin: Vector3)
	if not muzzlePart or not muzzleLight then
		return
	end
	muzzlePart.CFrame = CFrame.new(origin)
	muzzlePart.Size = Vector3.new(1.1, 1.1, 1.1)
	muzzlePart.Transparency = 0.05
	muzzleLight.Enabled = Detail.current().name ~= "Low"
	muzzleRemaining = 0.045
end

local function spawnShellCasing(origin: Vector3, rightVec: Vector3)
	if Detail.current().name == "Low" then
		return
	end
	local part = table.remove(debrisPool)
	if not part then
		return
	end
	part.Size = Vector3.new(0.16, 0.1, 0.26)
	part.Color = Color3.fromRGB(240, 198, 72)
	part.Material = Enum.Material.Metal
	part.Transparency = 0

	local vel = rightVec * rng:NextNumber(8, 14)
		+ Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(8, 12), rng:NextNumber(-2.5, 2.5))
	table.insert(activeParticles, {
		Part = part,
		Pos = origin,
		Vel = vel,
		RotVel = Vector3.new(
			rng:NextNumber(-12, 12),
			rng:NextNumber(-12, 12),
			rng:NextNumber(-12, 12)
		),
		Elapsed = 0,
		Duration = 0.65,
		Bounced = false,
	})
end

local function spawnVoxelShatter(center: Vector3, baseColor: Color3)
	for _ = 1, math.round(12 * Detail.current().particles) do
		local part = table.remove(debrisPool)
		if not part then
			return
		end
		local cubeSize = rng:NextNumber(0.35, 0.72)
		part.Size = Vector3.new(cubeSize, cubeSize, cubeSize)
		part.Color = baseColor
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 0

		local angle = rng:NextNumber(0, math.pi * 2)
		local speed = rng:NextNumber(8, 22)
		local vel =
			Vector3.new(math.cos(angle) * speed, rng:NextNumber(10, 22), math.sin(angle) * speed)
		table.insert(activeParticles, {
			Part = part,
			Pos = center + Vector3.new(
				rng:NextNumber(-0.8, 0.8),
				rng:NextNumber(-0.5, 1.0),
				rng:NextNumber(-0.8, 0.8)
			),
			Vel = vel,
			RotVel = Vector3.new(
				rng:NextNumber(-10, 10),
				rng:NextNumber(-10, 10),
				rng:NextNumber(-10, 10)
			),
			Elapsed = 0,
			Duration = 0.78,
			Bounced = false,
		})
	end
end

local function flashEnemyWhite(model: Model)
	if not model.Parent then
		return
	end

	local token = (flashTokens[model] or 0) + 1
	flashTokens[model] = token

	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") and child:GetAttribute("IsEye") ~= true then
			-- Save original appearance once so rapid hits never overwrite with white
			if child:GetAttribute("OrigColor") == nil then
				child:SetAttribute("OrigColor", child.Color)
				child:SetAttribute("OrigMatName", child.Material.Name)
			end
			child.Color = Color3.new(1, 1, 1)
			child.Material = Enum.Material.Neon
		end
	end

	task.delay(0.07, function()
		if flashTokens[model] ~= token or not model.Parent then
			return
		end
		flashTokens[model] = nil
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("BasePart") and child:GetAttribute("IsEye") ~= true then
				local origColor = child:GetAttribute("OrigColor")
				local origMatName = child:GetAttribute("OrigMatName")
				if typeof(origColor) == "Color3" then
					child.Color = origColor
				end
				if typeof(origMatName) == "string" then
					local matEnum = (Enum.Material :: any)[origMatName]
					if matEnum then
						child.Material = matEnum
					end
				end
			end
		end
	end)
end

type DamageLabel = {
	anchor: Part,
	gui: BillboardGui,
	label: TextLabel,
	start: Vector3,
	elapsed: number,
	duration: number,
}

local idleLabels: { DamageLabel } = {}
local activeLabels: { DamageLabel } = {}

local function createLabel(): DamageLabel
	local anchor =
		createPooledPart("DmgAnchor", Vector3.new(0.2, 0.2, 0.2), Enum.Material.SmoothPlastic)
	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextStrokeColor3 = Color3.fromRGB(16, 12, 18)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = gui
	return {
		anchor = anchor,
		gui = gui,
		label = label,
		start = Vector3.zero,
		elapsed = 0,
		duration = 0,
	}
end

local function spawnDamageNumber(worldPos: Vector3, damage: number, isCrit: boolean)
	if not vfxFolder then
		return
	end
	local item = table.remove(idleLabels) or createLabel()
	item.start = worldPos + Vector3.new(rng:NextNumber(-0.9, 0.9), 1.4, rng:NextNumber(-0.9, 0.9))
	item.elapsed = 0
	item.duration = if isCrit then 0.65 else 0.5
	item.anchor.Position = item.start
	item.gui.Size = if isCrit then UDim2.new(4.4, 0, 1.35, 0) else UDim2.new(2.2, 0, 0.95, 0)
	item.label.Text = if isCrit then `CRIT {damage}` else tostring(damage)
	item.label.TextColor3 = if isCrit
		then Color3.fromRGB(255, 224, 64)
		else Color3.fromRGB(255, 118, 72)
	item.label.TextTransparency = 0
	item.label.TextStrokeTransparency = 0
	item.gui.Enabled = true
	table.insert(activeLabels, item)
end

local function stepLabels(dt: number)
	for i = #activeLabels, 1, -1 do
		local item = activeLabels[i]
		item.elapsed += dt
		local t = item.elapsed / item.duration
		if t >= 1 then
			activeLabels[i] = activeLabels[#activeLabels]
			table.remove(activeLabels)
			-- Keep every hit visible but don't retain a peak wave's allocations.
			if #idleLabels < 32 then
				item.gui.Enabled = false
				table.insert(idleLabels, item)
			else
				item.anchor:Destroy()
			end
		else
			local rise = 3.2 * (1 - (1 - t) ^ 2)
			item.anchor.Position = item.start + Vector3.new(0, rise, 0)
			item.label.TextTransparency = math.clamp((t - 0.55) / 0.45, 0, 1)
			item.label.TextStrokeTransparency = item.label.TextTransparency
		end
	end
end

function CombatVFX.Init()
	if vfxFolder then
		return
	end
	local existing = Workspace:FindFirstChild("VoxelDawnVFX")
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnVFX"
	folder.Parent = Workspace
	vfxFolder = folder

	for _ = 1, TRACER_POOL_SIZE do
		table.insert(
			tracerPool,
			createPooledPart("Tracer", Vector3.new(0.18, 0.18, 1), Enum.Material.Neon)
		)
	end
	for _ = 1, DEBRIS_POOL_SIZE do
		table.insert(
			debrisPool,
			createPooledPart("Debris", Vector3.new(0.25, 0.25, 0.25), Enum.Material.SmoothPlastic)
		)
	end

	muzzlePart = createPooledPart("MuzzleFlash", Vector3.new(1, 1, 1), Enum.Material.Neon)
	muzzlePart.Shape = Enum.PartType.Ball
	muzzlePart.Color = Color3.fromRGB(255, 246, 200)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 224, 140)
	light.Brightness = 3.5
	light.Range = 14
	light.Enabled = false
	light.Parent = muzzlePart
	muzzleLight = light

	RunService.RenderStepped:Connect(function(dt: number)
		stepLabels(dt)
		-- Muzzle flash decay
		if muzzleRemaining > 0 then
			muzzleRemaining -= dt
			if muzzleRemaining <= 0 and muzzlePart and muzzleLight then
				muzzlePart.Transparency = 1
				muzzleLight.Enabled = false
			end
		end

		-- Active tracers update
		for i = #activeTracers, 1, -1 do
			local tr = activeTracers[i]
			tr.Elapsed += dt
			local t = tr.Elapsed / tr.Duration
			if t >= 1 then
				tr.Part.Transparency = 1
				tr.Part.CFrame = CFrame.new(0, -1000, 0)
				table.insert(tracerPool, tr.Part)
				table.remove(activeTracers, i)
			else
				local thickness = tr.BaseThickness * (1 - t * 0.6)
				local dist = (tr.EndPos - tr.StartPos).Magnitude
				tr.Part.Size = Vector3.new(thickness, thickness, dist)
				tr.Part.Transparency = t * 0.85
			end
		end

		-- Active shell casings & voxel shatter cubes
		for i = #activeParticles, 1, -1 do
			local p = activeParticles[i]
			p.Elapsed += dt
			local t = p.Elapsed / p.Duration
			if t >= 1 then
				p.Part.Transparency = 1
				p.Part.CFrame = CFrame.new(0, -1000, 0)
				table.insert(debrisPool, p.Part)
				table.remove(activeParticles, i)
			else
				p.Vel += Vector3.new(0, -48 * dt, 0)
				p.Pos += p.Vel * dt
				if p.Pos.Y <= FLOOR_Y and p.Vel.Y < 0 then
					p.Pos = Vector3.new(p.Pos.X, FLOOR_Y, p.Pos.Z)
					if not p.Bounced then
						p.Bounced = true
						p.Vel = Vector3.new(p.Vel.X * 0.5, -p.Vel.Y * 0.42, p.Vel.Z * 0.5)
					else
						p.Vel = Vector3.new(p.Vel.X * 0.82, 0, p.Vel.Z * 0.82)
					end
				end
				local rot = CFrame.Angles(
					p.RotVel.X * p.Elapsed,
					p.RotVel.Y * p.Elapsed,
					p.RotVel.Z * p.Elapsed
				)
				p.Part.CFrame = CFrame.new(p.Pos) * rot
				p.Part.Transparency = math.clamp((t - 0.6) / 0.4, 0, 1)
			end
		end
	end)
end

function CombatVFX.PlayShotEffect(payload: any): (boolean, boolean, boolean)
	local def = WeaponsConfig[payload.WeaponId]
	local color = if def then def.TracerColor else Color3.fromRGB(255, 224, 90)
	local origin = payload.Origin :: Vector3
	local rightVec = (payload.RightVector :: Vector3?) or Vector3.new(1, 0, 0)
	local thickness = if payload.WeaponId == "PixelShotgun" then 0.16 else 0.22

	spawnMuzzleFlash(origin)
	if payload.WeaponId == "Sentry" then
		color = Color3.fromRGB(93, 255, 210)
		thickness = 0.13
	else
		spawnShellCasing(origin, rightVec)
	end

	local anyHit = false
	local anyCrit = false
	local anyKill = false

	for _, shot in ipairs(payload.Shots) do
		if shot.Effect == "Blast" then
			-- Brief segmented perimeter, leaving the boss warning area readable.
			local center = Vector3.new(shot.EndPos.X, FLOOR_Y, shot.EndPos.Z)
			-- Reserve room for pellets. Never draw a partial ring.
			local segments = math.max(4, math.round(16 * Detail.current().particles))
			if #tracerPool >= segments + 8 then
				local step = 2 * math.pi / segments
				for i = 0, segments - 1 do
					local angle = i * step
					local a = Vector3.new(math.cos(angle), 0, math.sin(angle))
					local b =
						Vector3.new(math.cos(angle + step * 0.76), 0, math.sin(angle + step * 0.76))
					spawnTracer(
						center + a * shot.Radius,
						center + b * shot.Radius,
						Color3.fromRGB(255, 194, 85),
						0.15
					)
				end
			end
		elseif shot.Effect == "Split" then
			spawnTracer(shot.Origin, shot.EndPos, Color3.fromRGB(106, 206, 255), 0.14)
		elseif shot.Effect ~= "Splash" then
			spawnTracer(origin, shot.EndPos, color, thickness)
		end
		if shot.Damage and shot.Damage > 0 then
			anyHit = true
			if shot.IsCrit then
				anyCrit = true
			end
			if shot.Killed then
				anyKill = true
				local shatterColor = shot.ShatterColor or Color3.fromRGB(92, 128, 86)
				spawnVoxelShatter(shot.EndPos, shatterColor)
			elseif shot.HitModel and shot.HitModel:IsA("Model") then
				flashEnemyWhite(shot.HitModel)
			end
			spawnDamageNumber(shot.EndPos, shot.Damage, shot.IsCrit == true)
		end
	end

	return anyHit, anyCrit, anyKill
end

return table.freeze(CombatVFX)
