--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

type CameraApi = {
	AddShake: (number) -> (),
}

local BossTelegraphVFX = {}

local vfxFolder: Folder? = nil
local cameraApi: CameraApi? = nil

local function makeFloorCircle(
	center: Vector3,
	radius: number,
	color: Color3,
	transparency: number
): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	-- Rotate cylinder 90 deg around Z so its circular face lies flat on the ground plane
	part.Size = Vector3.new(0.08, radius * 2, radius * 2)
	part.CFrame = CFrame.new(center.X, 1.06, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = vfxFolder
	return part
end

local function playCircleTelegraph(
	center: Vector3,
	radius: number,
	duration: number,
	isPhaseShift: boolean
)
	if not vfxFolder then
		return
	end

	local outerColor = if isPhaseShift
		then Color3.fromRGB(255, 200, 56)
		else Color3.fromRGB(220, 34, 48)
	local innerColor = if isPhaseShift
		then Color3.fromRGB(255, 240, 120)
		else Color3.fromRGB(255, 76, 86)

	local outer = makeFloorCircle(center, radius, outerColor, 0.68)
	local inner = makeFloorCircle(center, 0.4, innerColor, 0.35)
	inner.CFrame = CFrame.new(center.X, 1.09, center.Z) * CFrame.Angles(0, 0, math.rad(90))

	local startTime = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - startTime) / duration, 0, 1)
		local d = math.max(0.4, radius * 2 * t)
		inner.Size = Vector3.new(0.08, d, d)
		inner.Transparency = 0.45 - t * 0.25

		if t >= 1 then
			conn:Disconnect()
			outer.Transparency = 0.1
			inner.Transparency = 0.05
			inner.Color = Color3.fromRGB(255, 232, 180)
			if cameraApi then
				cameraApi.AddShake(if isPhaseShift then 0.9 else 0.7)
			end
			task.delay(0.14, function()
				outer:Destroy()
				inner:Destroy()
			end)
		end
	end)
end

local function playChargeTelegraph(
	origin: Vector3,
	dir: Vector3,
	length: number,
	width: number,
	duration: number
)
	if not vfxFolder then
		return
	end
	local flatDir = Vector3.new(dir.X, 0, dir.Z).Unit
	local mid = origin + flatDir * (length * 0.5)
	local baseCF =
		CFrame.lookAt(Vector3.new(mid.X, 1.06, mid.Z), Vector3.new(mid.X, 1.06, mid.Z) + flatDir)

	local outer = Instance.new("Part")
	outer.Size = Vector3.new(width, 0.08, length)
	outer.CFrame = baseCF
	outer.Color = Color3.fromRGB(220, 34, 48)
	outer.Material = Enum.Material.Neon
	outer.Transparency = 0.68
	outer.Anchored = true
	outer.CanCollide = false
	outer.CanQuery = false
	outer.CanTouch = false
	outer.CastShadow = false
	outer.Parent = vfxFolder

	local inner = Instance.new("Part")
	inner.Size = Vector3.new(width * 0.88, 0.08, 0.5)
	inner.CFrame = CFrame.lookAt(
		Vector3.new(origin.X, 1.09, origin.Z),
		Vector3.new(origin.X, 1.09, origin.Z) + flatDir
	)
	inner.Color = Color3.fromRGB(255, 92, 92)
	inner.Material = Enum.Material.Neon
	inner.Transparency = 0.35
	inner.Anchored = true
	inner.CanCollide = false
	inner.CanQuery = false
	inner.CanTouch = false
	inner.CastShadow = false
	inner.Parent = vfxFolder

	local startTime = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - startTime) / duration, 0, 1)
		local curLen = math.max(0.5, length * t)
		local fillMid = origin + flatDir * (curLen * 0.5)
		inner.Size = Vector3.new(width * 0.88, 0.08, curLen)
		inner.CFrame = CFrame.lookAt(
			Vector3.new(fillMid.X, 1.09, fillMid.Z),
			Vector3.new(fillMid.X, 1.09, fillMid.Z) + flatDir
		)
		if t >= 1 then
			conn:Disconnect()
			if cameraApi then
				cameraApi.AddShake(0.6)
			end
			task.delay(0.42, function()
				outer:Destroy()
				inner:Destroy()
			end)
		end
	end)
end

function BossTelegraphVFX.Init(topDownCamApi: CameraApi)
	cameraApi = topDownCamApi

	local existing = Workspace:FindFirstChild("VoxelDawnBossVFX")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnBossVFX"
	folder.Parent = Workspace
	vfxFolder = folder

	local event = Remotes.GetEvent("BossTelegraph")
	event.OnClientEvent:Connect(function(payload: any)
		local attackType = payload.AttackType
		if attackType == "Slam" then
			playCircleTelegraph(payload.Center, payload.Radius, payload.Duration, false)
		elseif attackType == "PhaseShift" then
			playCircleTelegraph(payload.Center, payload.Radius, payload.Duration, true)
		elseif attackType == "Charge" then
			playChargeTelegraph(
				payload.Origin,
				payload.Direction,
				payload.Length,
				payload.Width,
				payload.Duration
			)
		elseif attackType == "Rain" then
			local positions = payload.Positions
			local stagger = payload.Stagger or 0.18
			for i, spot in ipairs(positions) do
				task.delay((i - 1) * stagger, function()
					playCircleTelegraph(spot, payload.Radius, payload.Duration, false)
				end)
			end
		end
	end)
end

return table.freeze(BossTelegraphVFX)
