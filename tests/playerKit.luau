-- lune run tests/playerKit.luau [optional Rojo .rbxl]
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local luau = require("@lune/luau")
local path = require("@lune/process").args[1]
local storage = r.Instance.new("Folder")
local parent = r.Instance.new("Folder")
if path then
	storage = r.deserializePlace(fs.readFile(path)).ReplicatedStorage
	parent = storage.Shared.Assets
else
	local kit = r.deserializeModel(fs.readFile("src/shared/Assets/PlayerKit.rbxm"))[1]
	kit.Parent = parent
end
if not path then
	local shared = r.Instance.new("Folder")
	shared.Name = "Shared"
	shared.Parent = storage
	local config = r.Instance.new("Folder")
	config.Name = "Config"
	config.Parent = shared
	local enemies = r.Instance.new("ModuleScript")
	enemies.Name = "Enemies"
	enemies.Parent = config
end
local registry = luau.load(fs.readFile("src/shared/Assets/VoxelAssetRegistry.luau"), {
	environment = {
		script = { Parent = parent },
		Instance = r.Instance,
		game = {
			GetService = function()
				return storage
			end,
		},
		require = function(m)
			return m
		end,
	},
})()
local root = registry.EnsureFolders()
registry.EnsureFolders()
assert(#parent.PlayerKit:GetChildren() == 6)
for group, ids in
	{
		Heroes = { "hero_marksman", "hero_engineer", "hero_mech_gunner" },
		Weapons = { "wpn_voxel_rifle", "wpn_pixel_shotgun" },
		Turrets = { "turret_sentry" },
	}
do
	local folder = root[group]
	assert(#folder:GetChildren() == #ids)
	for _, id in ids do
		local m = registry.CloneModel(id)
		assert(
			m ~= folder[id]
				and m.PrimaryPart.Name == (if group == "Weapons" then "Body" else "Root")
		)
		local socket = m[if group == "Heroes" then "WeaponMount" else "Muzzle"]
		assert(
			socket.CFrame.Z < 0
				and socket.CFrame.LookVector.Z < 0
				and (group == "Turrets" or socket.Transparency == 1)
		)
		local lo, hi = math.huge, -math.huge
		for _, p in m:GetChildren() do
			assert(not p.CanCollide and not p.CanTouch and not p.CanQuery and p.Massless)
			assert(p.Anchored == (group == "Turrets"))
			if not p.Anchored and p ~= m.PrimaryPart then
				assert(p.WeldConstraint.Part0 == m.PrimaryPart and p.WeldConstraint.Part1 == p)
			end
			local axis = if group == "Weapons" then "Z" else "Y"
			local center, half = p.CFrame.Position[axis], p.Size[axis] / 2
			lo = math.min(lo, center - half)
			hi = math.max(hi, center + half)
		end
		local size = hi - lo
		local range = ({ Heroes = { 4.8, 5.2 }, Weapons = { 2.2, 3.5 }, Turrets = { 3.2, 4 } })[group]
		assert(size >= range[1] and size <= range[2], id)
		print("PASS", id, size)
	end
end
