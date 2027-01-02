return function()
	local stage = Instance.new("Folder")
	stage.Name = "PixelFloor"
	local arena = workspace:WaitForChild("VoxelDawnArena")
	local deck = arena:WaitForChild("ArenaFloor")
	local oldMaterial, oldColor = deck.Material, deck.Color
	local rng = Random.new(71)
	local function tile(x, z, w, h, hex, elevation)
		local a = Instance.new("Part")
		a.Size = Vector3.new(w, 0.02, h)
		a.CFrame = CFrame.new(x, 1 + elevation, z)
		a.Anchored = true
		a.CanQuery = false
		a.CanTouch = false
		a.CanCollide = false
		a.CastShadow = false
		a.Material = Enum.Material.Neon
		a.Color = Color3.fromHex(hex)
		a.Parent = stage
	end
	for i = -6, 5 do
		for j = -6, 5 do
			local x, z = i * 8 + 4, j * 8 + 4
			local colors = { "30334a", "34354a", "2d3046", "313449" }
			local road = math.abs(x) < 8 or math.abs(z) < 8
			tile(x, z, 7.93, 7.93, road and colors[rng:NextInteger(1, 4)] or "242740", 0.012)
			tile(x - 1, z - 3.85, 5.55, 0.13, "363251", 0.026)
			for _ = 1, 3 do
				local u, v = x + rng:NextInteger(-12, 12) / 4, z + rng:NextInteger(-12, 12) / 4
				tile(u, v, 0.75, 0.25, "35304e", 0.028)
				tile(u + 0.5, v + 0.25, 0.25, 0.25, "1c1932", 0.03)
			end
			if math.abs(x) > 9 and math.abs(z) > 9 and (i + j) % 2 == 0 then
				local u, v = x + rng:NextInteger(-2, 2), z + rng:NextInteger(-2, 2)
				tile(u, v, 1.35, 0.34, "16172f", 0.034)
				for k = -1, 1 do
					tile(
						u + k * 0.35,
						v - 0.22,
						0.27,
						k == 0 and 0.85 or 0.45,
						k == 0 and "355754" or "294245",
						0.037
					)
				end
			end
		end
	end
	local ink = "191c32"
	local seam = "484562"
	local brass = "97633e"
	for _, side in ipairs({ -1, 1 }) do
		for _, axis in ipairs({ false, true }) do
			local function path(u, v, w, h, c, t)
				if axis then
					tile(v, side * u, h, w, c, t)
				else
					tile(side * u, v, w, h, c, t)
				end
			end
			for _, sign in ipairs({ -1, 1 }) do
				path(8.25, sign * 28, 0.5, 39.5, ink, 0.041)
				path(8.5, sign * 28, 0.15, 39.5, seam, 0.055)
				for j = 10, 46, 4 do
					path(7.5, sign * j, 0.23, 2.2, "795036", 0.044)
					path(8.25, sign * j, 0.33, 0.42, "575474", 0.06)
				end
			end
			for j = -2, 2 do
				path(9.5, j * 1.2, 2.3, 0.56, "48445c", 0.054)
			end
			for j = -5, 5 do
				path(31, j * 8, 1.65, 7.7, ink, 0.045)
				for k = -2, 2 do
					path(31, j * 8 + k * 1.4, 1.16, 0.65, "333653", 0.064)
				end
			end
		end
	end
	for h = 0, 3 do
		for _, pair in ipairs({ { -18, -14 }, { 18, 14 }, { -18, 14 }, { 18, -14 } }) do
			local x, z = pair[1], pair[2]
			local sx = h % 2 == 1 and -1 or 1
			local sz = h < 2 and -1 or 1
			tile(x + sx * 3.3, z + sz * 2.8, 0.3, 1.4, brass, 0.056)
			tile(x + sx * 2.8, z + sz * 3.3, 1.4, 0.3, brass, 0.056)
		end
	end
	local mark = {
		".......#.......",
		"...#.......#...",
		"....#..#..#....",
		"......###......",
		"..#..#####..#..",
		"....#######....",
		".#############.",
		"....#######....",
		"......###......",
	}
	for row, line in ipairs(mark) do
		for x = 1, #line do
			if line:sub(x, x) == "#" then
				tile(
					(x - 8) * 0.62,
					(row - 5) * 0.62,
					0.625,
					0.625,
					row < 7 and "72503e" or "513b42",
					0.043
				)
			end
		end
	end

	return stage, arena, deck, oldMaterial, oldColor
end
