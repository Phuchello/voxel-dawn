-- lune run tests/autoAim.luau
local r = require("@lune/roblox")
local source = require("@lune/fs").readFile("src/client/AutoAim.luau")
local pick = require("@lune/luau").load(source, {
	environment = {
		Vector3 = r.Vector3,
		Enum = r.Enum,
		RaycastParams = {
			new = function()
				return {}
			end,
		},
	},
})()
local function make(kind, name, parent)
	local obj = r.Instance.new(kind)
	obj.Name = name
	obj.Parent = parent
	return obj
end
local folder = make("Folder", "Enemies")
local hero = make("Model", "Hero")
local root = make("Part", "HumanoidRootPart", hero)
root.Position = r.Vector3.zero
local gun = make("Model", "VoxelDawnEquippedGun", hero)
local muzzle = make("Part", "Muzzle", gun)
muzzle.Position = r.Vector3.new(0, 3, 0)
local wall = make("Part", "Cover")
local function add(id, x)
	local model = make("Model", "Mob", folder)
	model:SetAttribute("EnemyId", id)
	model:SetAttribute("EnemyKind", "Walker")
	model:SetAttribute("HP", 10)
	local part = make("Part", "Root", model)
	part.Position = r.Vector3.new(x, 1, 0)
	model.PrimaryPart = part
	return part
end
local a, b = add(1, 10), add(2, -9)
local hidden, blocked
local camera = {
	WorldToViewportPoint = function(_, pos)
		return pos, pos.X ~= hidden
	end,
}
local world = {
	FindFirstChild = function()
		return wall
	end,
	Raycast = function(_, origin, delta, params)
		assert(
			origin == muzzle.Position
				and delta.Y == 0
				and params.FilterDescendantsInstances[2] == wall
		)
		return { Instance = if blocked == delta.X then wall elseif delta.X > 0 then a else b }
	end,
}
local function selectTarget(prev)
	return pick(folder, camera, hero, root, 20, prev, { Walker = true }, world)
end
assert(selectTarget() == b)
assert(selectTarget(a) == a)
blocked = 10
assert(selectTarget(a) == b)
hidden = -9
assert(selectTarget() == nil)
hidden = nil
blocked = nil
b.Position = r.Vector3.new(-5, 1, 0)
assert(selectTarget(a) == b)
b.Parent:SetAttribute("Invulnerable", true)
assert(selectTarget(b) == a)
a.Parent:SetAttribute("HP", 0)
assert(selectTarget() == nil)
b.Parent:SetAttribute("Invulnerable", false)
b.Parent:SetAttribute("EnemyKind", "NPC")
assert(selectTarget() == nil)
b.Parent:SetAttribute("EnemyKind", "Walker")
b.Position = r.Vector3.new(-21, 1, 0)
assert(selectTarget() == nil)
print("PASS: muzzle, cover, screen, lock, close threat, immunity, death, neutral, range")
