-- Paste into Studio Command Bar during Play. Never included in the Rojo game.
local expectedPlayers = 2 -- Set to 1 only for a solo run.
local kit = game:GetService("ReplicatedStorage").Shared.Assets.PlayerKit
local function check(model, before, count)
	local root = assert(model.PrimaryPart)
	local positions = {}
	local worst = 0
	local legs = { [-1] = 0, [1] = 0 }
	for _, part in model:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local actual = root.CFrame:ToObjectSpace(part.CFrame)
		local v = actual.Position
		positions[string.format(
			"%d/%d/%d",
			math.round(v.X * 1000),
			math.round(v.Y * 1000),
			math.round(v.Z * 1000)
		)] =
			true
		if part ~= root then
			local weld = assert(
				part:FindFirstChildOfClass("Weld") or part:FindFirstChildOfClass("Motor6D"),
				part.Name
			)
			assert(weld.Part0 == root and weld.Part1 == part)
			if weld:IsA("Motor6D") and weld:GetAttribute("MotionGroup") == "Leg" then
				legs[weld:GetAttribute("MotionSide")] += 1
			end
			local pose = if weld:IsA("Motor6D") then weld.Transform else CFrame.identity
			local expected = if before then before[part] else weld.C0 * pose * weld.C1:Inverse()
			worst = math.max(worst, (expected.Position - v).Magnitude)
			assert(
				actual.LookVector:Dot(expected.LookVector) > 0.99999
					and actual.UpVector:Dot(expected.UpVector) > 0.99999,
				part.Name
			)
		end
	end
	if not before and model.Name == "VoxelDawnHeroRig" then
		print("Live leg joints", legs[-1], legs[1])
		assert(legs[-1] == 5 and legs[1] == 5, "Missing leg motors")
	end
	local n = 0
	for _ in positions do
		n += 1
	end
	print(model:GetFullName(), "distinct", n, "max drift (stud)", worst)
	assert(worst < 0.001 and n == count, model.Name)
end

local counts = {
	hero_marksman = 46,
	hero_engineer = 46,
	hero_mech_gunner = 47,
	wpn_voxel_rifle = 24,
	wpn_pixel_shotgun = 26,
}
for id, count in counts do
	local model = kit[id]:Clone()
	local ok, err = pcall(function()
		local root = assert(model.PrimaryPart)
		root.Anchored = true
		local before = {}
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				before[part] = root.CFrame:ToObjectSpace(part.CFrame)
			end
		end
		model:PivotTo(CFrame.new(0, 20, 0) * CFrame.Angles(0, 0.6, 0))
		model.Parent = workspace
		task.wait(0.12)
		check(model, before, count)
	end)
	model:Destroy()
	assert(ok, err)
end

local players = game:GetService("Players"):GetPlayers()
print("Connected players", #players)
assert(#players == expectedPlayers and #players > 0, "Unexpected player count")
local checked = 0
for _, player in players do
	local character = assert(player.Character, player.Name)
	local hero = assert(character:FindFirstChild("VoxelDawnHeroRig"), player.Name)
	local gun = assert(character:FindFirstChild("VoxelDawnEquippedGun"), player.Name)
	local heroId = assert(hero:GetAttribute("PlayerKitId"))
	local gunId = assert(gun:GetAttribute("PlayerKitId"))
	assert(string.sub(heroId, 1, 5) == "hero_" and string.sub(gunId, 1, 4) == "wpn_")
	print(player.Name, heroId, gunId)
	check(hero, nil, assert(counts[heroId]))
	check(gun, nil, assert(counts[gunId]))
	local mount = hero.WeaponMount.CFrame
	local offset = mount:ToObjectSpace(gun.PrimaryPart.CFrame)
	assert((offset.Position - Vector3.new(0, 0, -0.55)).Magnitude < 0.001, player.Name)
	local muzzle = gun.Muzzle.CFrame
	local template = kit[gunId]
	local expected = mount
		* CFrame.new(0, 0, -0.55)
		* template.PrimaryPart.CFrame:ToObjectSpace(template.Muzzle.CFrame)
	local drift = (expected.Position - muzzle.Position).Magnitude
	local dot = muzzle.LookVector:Dot(mount.LookVector)
	print(player.Name, "muzzle drift (stud)", drift, "forward dot", dot)
	assert(
		drift < 0.001 and dot > 0.99999 and muzzle.UpVector:Dot(expected.UpVector) > 0.99999,
		player.Name
	)
	checked += 1
end
assert(checked == expectedPlayers)
print("PASS live hero/gun pairs", checked)
