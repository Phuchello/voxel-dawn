-- Run from repo root with Lune 0.10.4. Static, axis-aligned free models, 4 units/stud.
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local serde = require("@lune/serde")
local palette = string.split(
	"101728 212c43 344662 556888 839bb4 f1f4de 227891 49e7ef b0fff3 994529 f48b30 ffcc57 553378 9a68ed e8b3ff dd4459",
	" "
)
local kit = r.Instance.new("Folder")
kit.Name = "PlayerKit"
for _, id in
	{
		"hero_marksman",
		"hero_engineer",
		"hero_mech_gunner",
		"wpn_pixel_shotgun",
		"wpn_voxel_rifle",
		"turret_sentry",
	}
do
	local raw = serde.decode("json", fs.readFile("assets/models/" .. id .. ".bbmodel"))
	assert(raw.name == id and raw.resolution.width == 32)
	local model = r.Instance.new("Model")
	model.Name = id
	model.Parent = kit
	local turret = id == "turret_sentry"
	for _, cube in raw.elements do
		assert(cube.type == "cube" and not cube.rotation, "Only axis-aligned cubes supported")
		local part = r.Instance.new("Part")
		part.Name = cube.name
		local a, b = r.Vector3.new(unpack(cube.from)), r.Vector3.new(unpack(cube.to))
		part.Size = (b - a) / 4
		part.CFrame = r.CFrame.new((a + b) / 8)
		local uv = cube.faces.north.uv
		local hex = palette[1 + math.floor(uv[1] / 8) + 4 * math.floor(uv[2] / 8)]
		part.Color = r.Color3.fromHex(hex)
		local hidden = part.Name == "WeaponMount" or (not turret and part.Name == "Muzzle")
		part.Transparency = if hidden then 1 else 0
		part.CastShadow = not hidden
		part.Material = if table.find({ "Eye", "Core", "Lens", "Muzzle", "Signal" }, part.Name)
			then r.Enum.Material.Neon
			else r.Enum.Material.SmoothPlastic
		part.Anchored = turret
		part.Massless = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = model
		if part.Name == "Body" or part.Name == "Root" then
			model.PrimaryPart = part
		end
	end
	assert(model.PrimaryPart)
	if not turret then
		model:SetAttribute("PlayerKitId", id)
		for _, part in model:GetChildren() do
			if part ~= model.PrimaryPart then
				-- Persist the offset explicitly so a raw clone keeps its shape on physics activation.
				local weld = r.Instance.new("Weld")
				weld.C0 = model.PrimaryPart.CFrame:ToObjectSpace(part.CFrame)
				weld.C1 = r.CFrame.identity
				weld.Part0 = model.PrimaryPart
				weld.Part1 = part
				weld.Parent = part
			end
		end
	end
end
fs.writeFile("src/shared/Assets/PlayerKit.rbxm", r.serializeModel({ kit }))
