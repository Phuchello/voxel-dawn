-- Paste into Studio Command Bar during Play. Never included in the Rojo game.
local kit = game:GetService("ReplicatedStorage").Shared.Assets.PlayerKit
local function check(model, before, count)
	local root = assert(model.PrimaryPart)
	local positions = {}
	local worst = 0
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
			local weld = assert(part:FindFirstChildOfClass("Weld"), part.Name)
			assert(weld.Part0 == root and weld.Part1 == part)
			local expected = if before then before[part] else weld.C0 * weld.C1:Inverse()
			worst = math.max(worst, (expected.Position - v).Magnitude)
			assert(
				actual.LookVector:Dot(expected.LookVector) > 0.99999
					and actual.UpVector:Dot(expected.UpVector) > 0.99999,
				part.Name
			)
		end
	end
	local n = 0
	for _ in positions do
		n += 1
	end
	print(model:GetFullName(), "distinct", n, "max drift (stud)", worst)
	assert(worst < 0.001 and (if count then n == count else n > 1), model.Name)
end

for id, count in
	{
		hero_marksman = 46,
		hero_engineer = 46,
		hero_mech_gunner = 47,
		wpn_voxel_rifle = 24,
		wpn_pixel_shotgun = 26,
	}
do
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

for _, player in game:GetService("Players"):GetPlayers() do
	local character = assert(player.Character, player.Name)
	local hero = assert(character:FindFirstChild("VoxelDawnHeroRig"), player.Name)
	local gun = assert(character:FindFirstChild("VoxelDawnEquippedGun"), player.Name)
	check(hero)
	check(gun)
	assert(gun:FindFirstChild("Muzzle"))
	local offset = hero.WeaponMount.CFrame:ToObjectSpace(gun.PrimaryPart.CFrame)
	assert((offset.Position - Vector3.new(0, 0, -0.55)).Magnitude < 0.001, player.Name)
end
