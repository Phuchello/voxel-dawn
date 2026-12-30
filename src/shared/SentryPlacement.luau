--!strict
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config.Turrets)
local half = Config.Footprint / 2
local Placement = {}

function Placement.Floor(): BasePart?
	local arena = Workspace:FindFirstChild("VoxelDawnArena")
	local deck = arena and arena:FindFirstChild("ArenaFloor", true)
	return if deck and deck:IsA("BasePart") then deck else nil
end

-- Conservative XZ projection also handles rotated obstacles and non-queryable spawns.
local function overlaps(point: Vector3, part: BasePart): boolean
	local cf = part.CFrame
	local extent = (
		cf.RightVector:Abs() * part.Size.X
		+ cf.UpVector:Abs() * part.Size.Y
		+ cf.LookVector:Abs() * part.Size.Z
	) * 0.5
	local delta = point - part.Position
	return math.abs(delta.X) < half + extent.X and math.abs(delta.Z) < half + extent.Z
end

function Placement.Check(
	point: Vector3,
	playerPos: Vector3,
	deck: BasePart,
	folder: Instance
): string?
	local delta = point - playerPos
	if delta.X * delta.X + delta.Z * delta.Z > Config.BuildReach ^ 2 then
		return "Too far"
	end
	local offset = deck.CFrame:PointToObjectSpace(point)
	local margin = half
		* (math.abs(deck.CFrame.RightVector.X) + math.abs(deck.CFrame.RightVector.Z))
	if
		math.abs(offset.X) + margin > deck.Size.X / 2
		or math.abs(offset.Z) + margin > deck.Size.Z / 2
	then
		return "Outside arena"
	end
	for _, item in folder:GetChildren() do
		local pos = item:GetAttribute("FootprintCenter")
		if
			typeof(pos) == "Vector3"
			and math.abs(point.X - pos.X) < Config.Footprint
			and math.abs(point.Z - pos.Z) < Config.Footprint
		then
			return "Occupied"
		end
	end
	local arena = Workspace:FindFirstChild("VoxelDawnArena")
	if not arena then
		return "Arena unavailable"
	end
	for _, part in arena:GetDescendants() do
		if
			part:IsA("BasePart")
			and part ~= deck
			and (part.CanCollide or part:IsA("SpawnLocation") or part.Name == "ArenaSpawn" or part.Name:match(
				"^Cover"
			))
			and overlaps(point, part)
		then
			return "Blocked"
		end
	end
	local beacons = Workspace:FindFirstChild("VoxelDawnBeacons")
	if beacons then
		for _, part in beacons:GetDescendants() do
			if part.Name == "Pedestal" and part:IsA("BasePart") and overlaps(point, part) then
				return "Beacon base"
			end
		end
	end
	return nil
end

return table.freeze(Placement)
