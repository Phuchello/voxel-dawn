local P = game:GetService("Players")
local R = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local me = P.LocalPlayer

Lighting.ClockTime = 0
Lighting.FogColor = Color3.fromRGB(16, 24, 48)
Lighting.FogStart = 95
Lighting.FogEnd = 340
Lighting.Ambient = Color3.fromRGB(58, 70, 98)
Lighting.OutdoorAmbient = Color3.fromRGB(48, 60, 86)
Lighting.Brightness = 1

-- V8.3 vibrant jewel-toned color grading & gentle soft bloom
for _, oldFx in Lighting:GetChildren() do
	if oldFx.Name == "EmberfallCC" or oldFx.Name == "EmberfallBloom" then
		oldFx:Destroy()
	end
end
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "EmberfallCC"
cc.Contrast = 0.14
cc.Saturation = 0.26
cc.Brightness = 0.03
cc.TintColor = Color3.fromRGB(255, 248, 240)
cc.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "EmberfallBloom"
bloom.Intensity = 0.28
bloom.Size = 22
bloom.Threshold = 0.92
bloom.Parent = Lighting

local world = workspace:WaitForChild("EmberReach")
local event = R:WaitForChild("CampAction")
local L = require(R:WaitForChild("Layout"))
local pos = L.pos
local tiles = game:GetService("HttpService"):JSONDecode(script:WaitForChild("Rects").Value)
local textures = require(script:WaitForChild("Atlas"))
local atlas = textures.world
local texture = Content.fromObject(atlas)
local a16Texture = Content.fromObject(textures.a16)
local a16w2Texture = Content.fromObject(textures.a16_w2)
local a16v83Texture = Content.fromObject(textures.a16_v83)
local groundW = Content.fromObject(textures.ground_w)
local groundE = Content.fromObject(textures.ground_e)

local function clock()
	return workspace:GetServerTimeNow()
end

local function frame(im, key, n)
	local r = tiles[key][n or 1]
	im.ImageRectOffset = Vector2.new(r[1], r[2])
	im.ImageRectSize = Vector2.new(r[3], r[4])
end

local function image(parent, key)
	local im = Instance.new("ImageLabel")
	im.Size = UDim2.fromScale(1, 1)
	im.BackgroundTransparency = 1
	im.ResampleMode = Enum.ResamplerMode.Pixelated
	im.ImageContent = if string.sub(key, 1, 7) == "a16_w2_"
		then a16w2Texture
		elseif string.sub(key, 1, 4) == "v83_" then a16v83Texture
		elseif string.sub(key, 1, 4) == "a16_" then a16Texture
		else texture
	frame(im, key)
	im.Parent = parent
	return im
end

local function floorArt(p, key, repeatTile)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.ZOffset = if key == "r_water" then -60 elseif p:GetAttribute("Floor") then -12 else -9
	if key == "r_water" then
		p.Transparency = 0
		p.Color = Color3.fromRGB(12, 26, 48)
	end
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(p.Size.Z * 16, p.Size.X * 16)
	gui.LightInfluence = 0
	gui.Parent = p
	local canvas = Instance.new("Frame")
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(p.Size.X / p.Size.Z, p.Size.Z / p.Size.X)
	canvas.BackgroundTransparency = 1
	canvas.Rotation = 90
	canvas.Parent = gui
	if key == "ground" then
		local v = p.Position - L.Origin
		local x0, x1 = v.X - p.Size.X / 2, v.X + p.Size.X / 2
		local z0, z1 = v.Z - p.Size.Z / 2, v.Z + p.Size.Z / 2
		local totalW = x1 - x0
		local function addGroundSlice(tex, sx0, sx1, originX)
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1
			im.ResampleMode = Enum.ResamplerMode.Pixelated
			im.ImageContent = tex
			-- Moody nocturnal slate-emerald base makes warm light pools pop strongly
			im.ImageColor3 = Color3.fromRGB(168, 184, 214)
			local u0 = math.round((sx0 - originX) * 16)
			local u1 = math.round((sx1 - originX) * 16)
			local v0 = math.round((z0 + 28) * 16)
			local v1 = math.round((z1 + 28) * 16)
			im.ImageRectOffset = Vector2.new(u0, v0)
			im.ImageRectSize = Vector2.new(u1 - u0, v1 - v0)
			im.Position = UDim2.fromScale((sx0 - x0) / totalW, 0)
			im.Size = UDim2.new((sx1 - sx0) / totalW, 1, 1, 0)
			im.Parent = canvas
			return im
		end
		if x0 < 0 and x1 > 0 then
			addGroundSlice(groundW, x0, 0, -50)
			return addGroundSlice(groundE, 0, x1, 0)
		elseif x1 <= 0 then
			return addGroundSlice(groundW, x0, x1, -50)
		else
			return addGroundSlice(groundE, x0, x1, 0)
		end
	end
	local floorTint = if key == "r_water"
		then Color3.fromRGB(170, 205, 238)
		elseif p.Name == "GateCourt" then Color3.fromRGB(232, 224, 214)
		elseif p.Name == "Forge" then Color3.fromRGB(228, 198, 174)
		else Color3.new(1, 1, 1)
	local im = image(canvas, key)
	im.ImageColor3 = floorTint
	if repeatTile then
		local step = key == "r_water" and 13 or key == "camp_step" and 2.5 or 5
		local cols, rows = math.ceil(p.Size.X / step), math.ceil(p.Size.Z / step)
		for i = 0, cols - 1 do
			for j = 0, rows - 1 do
				local part = if i + j == 0 then im else image(canvas, key)
				part.ImageColor3 = floorTint
				part.Size = UDim2.new(1 / cols, 1, 1 / rows, 1)
				part.Position = UDim2.fromScale(i / cols, j / rows)
			end
		end
	end
	return im
end

local function flat(k, x, y, z, w, d)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = Vector3.new(w, 0.02, d)
	p.Transparency = 1
	p.Position = pos(x, y + 0.015, z)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = world
	return floorArt(p, k, k == "r_water"), p
end

-- V8.3 layered floor FX helper (AO shadows, glowing ground pools, water reflections, leaf beds, wildflowers)
local function floorFx(k, x, y, z, w, d, zOff, brightness, alpha, tint)
	local p = Instance.new("Part")
	p.Name = "Fx_" .. k
	p.Anchored = true
	p.Size = Vector3.new(w, 0.02, d)
	p.Transparency = 1
	p.Position = pos(x, y, z)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = world
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.ZOffset = zOff
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(math.max(16, math.round(d * 16)), math.max(16, math.round(w * 16)))
	gui.LightInfluence = 0
	gui.Brightness = brightness or 1
	gui.Parent = p
	local canvas = Instance.new("Frame")
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(w / d, d / w)
	canvas.BackgroundTransparency = 1
	canvas.Rotation = 90
	canvas.Parent = gui
	local im = image(canvas, k)
	im.ImageTransparency = alpha or 0
	if tint then
		im.ImageColor3 = tint
	end
	return im, p
end

local function dress(p)
	if p.Name == "Footbridge" then
		p.Transparency = 1
		return
	end
	local k = p:GetAttribute("Floor")
	if k then
		floorArt(p, k, k == "r_slate" or k == "r_brick" or k == "camp_step")
	end
end

for _, p in world:GetChildren() do
	dress(p)
end
world.ChildAdded:Connect(dress)

local outerVoid = Instance.new("Part")
outerVoid.Name = "OuterNightSea"
outerVoid.Anchored = true
outerVoid.Size = Vector3.new(520, 0.2, 420)
outerVoid.Position = pos(0, -3.55, -20)
outerVoid.Color = Color3.fromRGB(14, 22, 40)
outerVoid.Material = Enum.Material.SmoothPlastic
outerVoid.CanCollide = false
outerVoid.CanQuery = false
outerVoid.CanTouch = false
outerVoid.CastShadow = false
outerVoid.Parent = world

local water = flat("r_water", 0, -3.4, 0, 220, 172)
flat("r_water", 0, -3.4, -110, 180, 96)
flat("sun_mosaic", -11, 0.04, -5.3, 9, 9)
flat("r_dial", 0, 0.04, -110, 16, 16)

local function cliffFace(k, x, y0, y1, z, w)
	local p = Instance.new("Part")
	p.Name = "Cliff_" .. k
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(w, y1 - y0, 0.04)
	p.Position = pos(x, (y0 + y1) / 2, z)
	p.Parent = world
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize =
		Vector2.new(math.max(16, math.round(w * 16)), math.max(16, math.round((y1 - y0) * 16)))
	gui.LightInfluence = 0
	gui.ZOffset = 2
	gui.Parent = p
	return image(gui, k)
end

local function cliffEastFace(k, xEast, y0, y1, z0, z1)
	local p = Instance.new("Part")
	p.Name = "CliffEast_" .. k
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.04, y1 - y0, z1 - z0)
	p.Position = pos(xEast, (y0 + y1) / 2, (z0 + z1) / 2)
	p.Parent = world
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Right
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(
		math.max(16, math.round((z1 - z0) * 16)),
		math.max(16, math.round((y1 - y0) * 16))
	)
	gui.LightInfluence = 0
	gui.ZOffset = 2
	gui.Parent = p
	return image(gui, k)
end

local anchors = Instance.new("Part")
anchors.Anchored = true
anchors.Transparency = 1
anchors.CanCollide = false
anchors.CanQuery = false
anchors.CanTouch = false
anchors.CFrame = CFrame.new(L.Origin)
anchors.Parent = world

local motion, occluders, lamps, pads = {}, {}, {}, {}
local breezeSway = {}
local worldLights = {}

local function addLight(x, y, z, color, brightness, range, group)
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(x, y, z)
	a.Parent = anchors
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Shadows = false
	l.Parent = a
	if group then
		table.insert(worldLights, { light = l, base = brightness, group = group, phase = x })
	end
	return l
end

local function sprite(k, x, y, z, w, fade, alpha, h, fadeAlpha)
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(x, y + 0.19, z)
	a.Parent = anchors
	local r = tiles[k][1]
	local gui = Instance.new("BillboardGui")
	gui.Name = k
	gui.Size = UDim2.fromScale(w, h or w * r[4] / r[3])
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.Adornee = a
	gui.LightInfluence = 0
	gui.MaxDistance = 224
	gui.Parent = a
	local im = image(gui, k)
	im.ImageTransparency = alpha or 0
	if #tiles[k] > 1 then
		table.insert(motion, { im, k, x })
	end
	if fade then
		table.insert(occluders, {
			im = im,
			x = x,
			y = y,
			z = z,
			w = w,
			fadeAlpha = fadeAlpha or 0.55,
			current = alpha or 0,
		})
	end
	return im, a, gui
end

local function prop(k, x, y, z, w, fadeAlpha)
	flat("shade", x, y + 0.05, z, w * 0.94, w * 0.27).ImageTransparency = 0.25
	local im, a, gui = sprite(k, x, y, z, w, true, 0, nil, fadeAlpha)
	if k == "a16_w2_pine" or k == "pine" then
		table.insert(breezeSway, { im = im, amp = 1.0, freq = 1.1, phase = x * 0.37 + z * 0.23 })
	elseif k == "camp_banner" then
		table.insert(breezeSway, { im = im, amp = 2.4, freq = 2.2, phase = x * 0.5 })
	end
	return im, a, gui
end

local function glow(x, y, z, w)
	local im = sprite("warm", x, y - w * 0.35, z + 0.3, w, false, 0.52)
	table.insert(lamps, { im, x })
	return im
end

-- Distant mountain & treeline backdrop with cool twilight atmospheric perspective
for i = -6, 6 do
	local rd = sprite("r_ridge", i * 24, -2, -54, 27)
	rd.ImageColor3 = Color3.fromRGB(92, 108, 164)
	local sk = sprite("r_skyline", i * 22, -1, -46, 24)
	sk.ImageColor3 = Color3.fromRGB(115, 134, 188)
	local pn = sprite("r_pine", i * 16, 0, -37.2, 19)
	pn.ImageColor3 = Color3.fromRGB(145, 162, 208)
end

-- V8.3 drifting twilight valley mist ribbons separating village island from mountain ridge & south water
local mistRibbons = {}
for idx, mr in
	{
		{ -34, -0.5, -36.5, 28, 8.5, 0.36, 0.45 },
		{ -10, -0.2, -39.0, 32, 9.5, 0.32, 0.32 },
		{ 14, -0.2, -38.5, 30, 9.0, 0.34, 0.40 },
		{ 38, -0.6, -34.5, 26, 8.0, 0.38, 0.35 },
		{ -28, -2.9, 25.0, 26, 6.2, 0.56, 0.28 },
		{ 22, -2.9, 26.5, 28, 6.8, 0.54, 0.32 },
		{ 52, -2.8, 0.5, 24, 6.5, 0.52, 0.36 },
	}
do
	local mim, ma = sprite("v83_mist_band", mr[1], mr[2], mr[3], mr[4], false, mr[6], mr[5])
	table.insert(mistRibbons, {
		im = mim,
		a = ma,
		baseX = mr[1],
		y = mr[2],
		z = mr[3],
		baseAlpha = mr[6],
		speed = mr[7],
		phase = idx * 1.15,
	})
end

-- V8.3 ambient occlusion drop-shadow strips beneath elevated terraces & island water drop
for _, a in
	{
		-- South bases of GateCourt (+4) & Landing (+2)
		{ -11.2, 0.04, -21.8, 9.0, 2.8, -10, 0.16 },
		{ 11.2, 0.04, -21.8, 9.0, 2.8, -10, 0.16 },
		{ 0.0, 0.04, -13.0, 14.2, 2.6, -10, 0.22 },
		-- South & east bases of Forge (+2)
		{ -40.2, 0.04, -6.9, 5.4, 2.4, -10, 0.18 },
		{ -25.8, 0.04, -6.9, 5.4, 2.4, -10, 0.18 },
		-- Water-edge AO drop beneath south Meadow cliffs & Dock pier
		{ -17.5, -3.36, 19.3, 21.0, 3.0, -55, 0.12 },
		{ 9.5, -3.36, 19.3, 16.0, 3.0, -55, 0.12 },
		{ -32.5, -3.36, 17.3, 10.0, 2.8, -55, 0.14 },
		{ 22.5, -3.36, 17.3, 11.5, 2.8, -55, 0.14 },
		{ -40.0, -3.36, 14.3, 6.5, 2.6, -55, 0.16 },
		{ 31.0, -3.36, 14.3, 6.5, 2.6, -55, 0.16 },
		{ -3.0, -3.36, 31.0, 14.2, 2.8, -55, 0.10 },
	}
do
	floorFx("v83_ao_strip", a[1], a[2], a[3], a[4], a[5], a[6], 1.0, a[7])
end

-- V8.3 shoreline turquoise-white foam strips hugging south creek rocks & east waterfall base
for _, sf in
	{
		{ -21.0, -3.33, 18.4, 10.0, 1.8 },
		{ -12.0, -3.33, 18.4, 9.0, 1.8 },
		{ 6.0, -3.33, 18.4, 9.0, 1.8 },
		{ 14.0, -3.33, 18.4, 8.0, 1.8 },
		{ -32.5, -3.33, 16.4, 9.0, 1.7 },
		{ 22.5, -3.33, 16.4, 10.0, 1.7 },
		{ -40.0, -3.33, 13.4, 6.0, 1.6 },
		{ 31.0, -3.33, 13.4, 6.0, 1.6 },
		{ 45.6, -3.32, -8.5, 10.5, 2.4 },
	}
do
	floorFx("v83_shore_foam", sf[1], sf[2], sf[3], sf[4], sf[5], -48, 1.4, 0.18)
end

-- V8.3 shimmering golden lantern reflections on the dark water
local waterReflects = {}
for idx, wr in
	{
		{ 35.1, -3.33, 11.4, 7.5, 5.2, 0.24 },
		{ 44.9, -3.33, 11.4, 7.5, 5.2, 0.24 },
		{ 40.0, -3.33, 10.6, 11.0, 4.6, 0.36 },
		{ -3.0, -3.33, 32.0, 10.5, 5.8, 0.34 },
		{ 37.8, -3.33, -11.8, 8.2, 4.8, 0.38 },
		{ -36.0, -3.33, 19.6, 9.0, 5.0, 0.42 },
	}
do
	local rim, rp =
		floorFx("v83_water_reflect", wr[1], wr[2], wr[3], wr[4], wr[5], -52, 1.75, wr[6])
	table.insert(waterReflects, {
		im = rim,
		part = rp,
		baseW = wr[4],
		baseD = wr[5],
		baseAlpha = wr[6],
		phase = idx * 1.37,
	})
end

-- V8.3 warm golden, dawn & turquoise ground light pools (make the world genuinely glow!)
local hearthGroundPool = floorFx("v83_light_warm", -11, 0.05, -4, 21, 19, -7, 1.75, 0.26)
local hearthCorePool = floorFx("v83_light_warm", -11, 0.06, -4, 10.5, 9.5, -7, 2.05, 0.20)
local forgeGroundPool = floorFx("v83_light_warm", -33, 2.05, -12.6, 17, 14, -7, 1.85, 0.24)
local gateGroundPool = floorFx("v83_light_dawn", 0, 4.04, -27.2, 19, 16, -7, 1.75, 0.32)
local stairPools = {}
for _, sp in
	{
		{ -6, 0.05, -10, 12.5, 11.5, 1.65, 0.30 },
		{ 6, 0.05, -10, 12.5, 11.5, 1.65, 0.30 },
		{ -6, 2.05, -17, 9.5, 8.5, 1.6, 0.34 },
		{ 6, 2.05, -17, 9.5, 8.5, 1.6, 0.34 },
		{ 18.5, 0.05, 6.4, 14, 12, 1.7, 0.32 },
		{ 26, 0.05, -12.2, 16, 12.5, 1.65, 0.34 },
		{ -34, 0.05, 6.0, 11, 10, 1.45, 0.50 },
		{ 34.4, 0.05, 7.8, 5.2, 4.8, 1.55, 0.42 },
		{ 44.9, 0.05, 7.8, 4.2, 3.8, 1.45, 0.56 },
	}
do
	local pim = floorFx("v83_light_warm", sp[1], sp[2], sp[3], sp[4], sp[5], -7, sp[6], sp[7])
	table.insert(stairPools, { im = pim, baseAlpha = sp[7], phase = sp[1] * 0.4 + sp[3] * 0.2 })
end
local waterfallPool = floorFx("v83_light_cyan", 45.5, -3.33, -10.0, 17, 14, -50, 1.85, 0.22)

-- V8.3 vibrant autumn leaf carpets around Amber Tree, benches, tent & hearth plaza
for _, lc in
	{
		{ -16.0, 0.07, -7.8, 9.5, 6.8, 0.06 },
		{ -19.8, 0.07, -5.0, 6.4, 4.8, 0.14 },
		{ -13.2, 0.07, -6.2, 5.8, 4.4, 0.18 },
		{ -23.6, 0.07, -1.6, 6.2, 4.6, 0.18 },
		{ -17.5, 0.07, -9.8, 5.2, 3.8, 0.20 },
		{ -9.0, 0.07, -8.8, 4.8, 3.5, 0.26 },
	}
do
	floorFx("v83_leaf_carpet", lc[1], lc[2], lc[3], lc[4], lc[5], -6, 1.15, lc[6])
end

-- V8.3 colorful wildflower clusters eliminating bare grass patches (main cobble path stays clear!)
for _, fl in
	{
		{ "v83_flowers_gold", -19.5, 0.07, 12.2, 4.2, 2.8 },
		{ "v83_flowers_cyan", -12.5, 0.07, 14.0, 4.0, 2.6 },
		{ "v83_flowers_gold", -26.5, 0.07, 12.5, 4.4, 2.9 },
		{ "v83_flowers_cyan", 10.5, 0.07, 12.0, 4.2, 2.7 },
		{ "v83_flowers_gold", 15.8, 0.07, 13.6, 4.0, 2.6 },
		{ "v83_flowers_cyan", 24.5, 0.07, 11.4, 4.4, 2.8 },
		{ "v83_flowers_gold", 31.2, 0.07, -2.5, 4.0, 2.6 },
		{ "v83_flowers_cyan", 35.8, 0.07, -7.8, 4.2, 2.8 },
		{ "v83_flowers_gold", 14.5, 0.07, -6.5, 3.8, 2.5 },
		{ "v83_flowers_cyan", 18.2, 0.07, -3.0, 3.8, 2.5 },
		{ "v83_flowers_gold", -25.2, 0.07, 2.6, 4.0, 2.6 },
		{ "v83_flowers_cyan", -10.8, 0.07, 10.2, 3.6, 2.4 },
		{ "v83_flowers_gold", 29.0, 0.07, 6.2, 3.8, 2.5 },
		{ "v83_flowers_cyan", -42.0, 0.07, 1.5, 3.8, 2.5 },
	}
do
	floorFx(fl[1], fl[2], fl[3], fl[4], fl[5], fl[6], -6, 1.25, 0.04)
end

-- V8.3 drifting glowing dusk fireflies around Amber Tree, meadow wildflowers, creek & waterfall
local fireflies = {}
for i = 1, 18 do
	local anchorPts = {
		{ -16, 1.8, -7 },
		{ -12, 1.4, 12 },
		{ 12, 1.5, 11 },
		{ 25, 1.5, 10 },
		{ 34, 1.7, -4 },
		{ 44, 1.4, -10 },
		{ -24, 1.5, 2 },
		{ -8, 1.6, -2 },
		{ 16, 1.5, -5 },
	}
	local pt = anchorPts[((i - 1) % #anchorPts) + 1]
	local fim, fa, fgui = sprite("v83_firefly", pt[1], pt[2], pt[3], 0.62, false, 0.25)
	fgui.Brightness = 2.0
	fim.ImageColor3 = if i % 3 == 0
		then Color3.fromRGB(132, 245, 255)
		else Color3.fromRGB(255, 228, 112)
	table.insert(fireflies, {
		im = fim,
		a = fa,
		bx = pt[1],
		by = pt[2],
		bz = pt[3],
		phase = i * 1.91,
		rad = 1.6 + (i % 4) * 0.55,
	})
end

-- Meadow shoreline drops and perimeter pines (keep east Footbridge + Waterfall vista open)
for _, p in world:GetChildren() do
	if p.Name == "Meadow" then
		local v = p.Position - L.Origin
		local x, z = p.Size.X / 2, p.Size.Z / 2
		local south = v.Z + z
		for _, side in { -1, 1 } do
			if
				not (side == 1 and v.X + x >= 28)
				and south ~= 18
				and south ~= 16
				and south ~= 13
			then
				sprite("r_drop", v.X + side * x, -3.25, south, 3, false, 0, 3.3)
			end
			local blocksEastVista = (side == 1 and v.X + x >= 32 and v.Z > -16 and v.Z < 14)
			if not blocksEastVista then
				prop("a16_w2_pine", v.X + side * (x - 1), 0, v.Z, 4 + z, 0.55)
			end
		end
	end
end

-- Framing pine clusters at NW and NE edges (avoiding the East Waterfall vista)
for _, pt in
	{
		{ -46, -18, 8.5 },
		{ -48, -11, 9.5 },
		{ -47, -4, 7.5 },
		{ 39.5, -21, 8.5 },
		{ 43.0, -19, 9.0 },
		{ 50.8, -15.5, 8.2 },
		{ 51.5, -9.0, 6.8 },
	}
do
	prop("a16_w2_pine", pt[1], 0, pt[2], pt[3], 0.55)
end

-- Wrap exposed East vertical faces of Meadow steps, Forge, and GateCourt
for _, ef in
	{
		{ 17.04, -3.45, 0.08, 16, 18 },
		{ 28.04, -3.45, 0.08, 13, 16 },
		{ 34.04, -3.45, 0.08, 9, 13 },
		{ 37.04, -3.45, 0.08, 3, 9 },
		{ 38.04, -3.45, 0.08, -4, 3 },
		{ 41.04, -3.45, 0.08, -10, -4 },
		{ 43.04, -3.45, 0.08, -16, -10 },
		{ -23.46, -0.05, 2.08, -20, -8 },
		{ 15.54, -0.05, 4.08, -37, -23 },
	}
do
	cliffEastFace("a16_w2_cliff_east", ef[1], ef[2], ef[3], ef[4], ef[5])
end

-- A-016 mossy creek bank snapped flush to exact stepped Meadow south faces (z=18, 16, 13)
for _, seg in
	{
		{ -26.0, "a16_cliff_creek_l", 4.0, 18.05 },
		{ -21.0, "a16_cliff_creek_s", 6.0, 18.05 },
		{ -15.0, "a16_cliff_creek_s", 6.0, 18.05 },
		{ -9.75, "a16_cliff_creek_r", 4.5, 18.05 },
		{ 3.5, "a16_cliff_creek_l", 4.0, 18.05 },
		{ 9.25, "a16_cliff_creek_s", 7.5, 18.05 },
		{ 15.0, "a16_cliff_creek_r", 4.0, 18.05 },
		{ -35.5, "a16_cliff_creek_l", 3.0, 16.05 },
		{ -32.5, "a16_cliff_creek_s", 3.0, 16.05 },
		{ -29.5, "a16_cliff_creek_r", 3.0, 16.05 },
		{ 19.0, "a16_cliff_creek_l", 4.0, 16.05 },
		{ 22.5, "a16_cliff_creek_s", 3.0, 16.05 },
		{ 26.0, "a16_cliff_creek_r", 4.0, 16.05 },
		{ -41.5, "a16_cliff_creek_l", 3.0, 13.05 },
		{ -38.5, "a16_cliff_creek_r", 3.0, 13.05 },
		{ 29.5, "a16_cliff_creek_l", 3.0, 13.05 },
		{ 32.5, "a16_cliff_creek_r", 3.0, 13.05 },
	}
do
	cliffFace(seg[2], seg[1], -3.45, 0.08, seg[4], seg[3])
end

-- Symmetrical leading route from Spawn -> Stairs -> GateCourt
for _, side in { -1, 1 } do
	for i = 1, 5 do
		prop("a16_w2_pine", side * (13 + i * 2.8), 0, -25 + math.sin(i * 3) * 3, 5 + i % 3, 0.55)
	end
	local base = side == -1 and -14.0 or 8.0
	cliffFace("a16_cliff_stair_l", base, -0.05, 4.08, -22.95, 3.0)
	cliffFace("a16_cliff_stair_s", base + 3.0, -0.05, 4.08, -22.95, 3.0)
	cliffFace("a16_cliff_stair_r", base + 6.0, -0.05, 4.08, -22.95, 3.0)
	prop("camp_banner", side * 8, 4, -27, 2.5, 0.65)
	prop("burning_bowl", side * 6, 0, -10, 2.8, 0.65)
	glow(side * 6, 3, -10, 9)
	addLight(side * 6, 2.6, -10, Color3.fromRGB(255, 168, 82), 1.4, 18, "brazier")
	prop("lamp_light", side * 6, 2, -17, 1.8, 0.65)
	glow(side * 6, 4, -17, 6)
	addLight(side * 6, 4.2, -17, Color3.fromRGB(255, 198, 114), 1.1, 14, "lamp")
	prop("r_post", side * 7, 4, -23.7, 2.5, 0.65)
	for j = 1, 4 do
		prop(
			j % 3 == 0 and "grass" or "moss",
			side * (7.6 + 2 * math.sin(j * side * 2)),
			0,
			6 + j * 2.35 + side,
			1.5
		)
	end
end

-- Subtle leading warm light pools guiding the Spawn -> Fire -> Stairs -> Gate axis
addLight(0, 1.6, -4.5, Color3.fromRGB(255, 196, 118), 0.65, 16, "path")

-- A-016 intact Sun Gate (14x15 studs, shared pivot, 6.12-stud natural opening)
flat("shade", 0, 4.05, -29.8, 13.6, 3.4).ImageTransparency = 0.25
local gateGlow = sprite("a16_gate_glow", 0, 3.75, -30.05, 14, false, 0.24, 15)
sprite("a16_gate_stone", 0, 3.75, -30.0, 14, false, 0, 15)
local ring = sprite("a16_gate_gold", 0, 3.75, -29.95, 14, false, 0, 15)
local gateWash = glow(0, 7, -29, 13)
local gatePointLight = addLight(0, 7.6, -28.8, Color3.fromRGB(255, 214, 112), 1.8, 26)
-- V8.3 diagonal volumetric dawn god-rays streaming out of the Sun Gate archway
local godrayA, _, grGuiA = sprite("v83_godray", -0.8, 3.6, -28.6, 10.5, false, 0.36, 15.0)
grGuiA.Brightness = 1.75
local godrayB, _, grGuiB = sprite("v83_godray", 1.2, 4.0, -28.1, 8.5, false, 0.48, 12.5)
grGuiB.Brightness = 1.55

-- 4-Rune Ready Circle on GateCourt directly before the Sun Gate (pure visual read of Count/Total/Deadline)
local readyCircle = flat("ready_ring", 0, 4.05, -26.8, 9.4, 9.4)
readyCircle.ImageTransparency = 0.58
readyCircle.ImageColor3 = Color3.fromRGB(255, 212, 128)
local runeCoords = {
	{ -3.8, -26.3 },
	{ -1.4, -27.8 },
	{ 1.4, -27.8 },
	{ 3.8, -26.3 },
}
local gateRunes = {}
for i, rc in ipairs(runeCoords) do
	local runeImg = flat("ready_lit", rc[1], 4.06, rc[2], 1.95, 1.95)
	runeImg.ImageTransparency = 0.72
	runeImg.ImageColor3 = Color3.fromRGB(165, 178, 204)
	gateRunes[i] = runeImg
end

-- Diegetic Sun Gate sign tucked cleanly above the full golden solar crown (zero ray overlap)
local gateSignAnchor = Instance.new("Attachment")
gateSignAnchor.Position = Vector3.new(0, 25.0, -29.9)
gateSignAnchor.Parent = anchors
local gateSignGui = Instance.new("BillboardGui")
gateSignGui.Name = "SunGateSign"
gateSignGui.Size = UDim2.fromScale(7.6, 1.35)
gateSignGui.Adornee = gateSignAnchor
gateSignGui.LightInfluence = 0
gateSignGui.MaxDistance = 88
gateSignGui.Enabled = false
gateSignGui.Parent = gateSignAnchor
local gateSignFrame = Instance.new("Frame")
gateSignFrame.Size = UDim2.fromScale(1, 1)
gateSignFrame.BackgroundColor3 = Color3.fromRGB(13, 21, 35)
gateSignFrame.BackgroundTransparency = 0.16
gateSignFrame.BorderColor3 = Color3.fromRGB(218, 174, 92)
gateSignFrame.BorderSizePixel = 2
gateSignFrame.Parent = gateSignGui
local gateSignText = Instance.new("TextLabel")
gateSignText.Size = UDim2.fromScale(1, 1)
gateSignText.BackgroundTransparency = 1
gateSignText.Font = Enum.Font.RobotoMono
gateSignText.TextScaled = true
gateSignText.TextColor3 = Color3.fromRGB(255, 224, 146)
gateSignText.Text = "SUN GATE  READY 0/1"
gateSignText.Parent = gateSignFrame

-- Dawn breach motes rising inside the open Sun Gate archway
local gateMotes = {}
for i = 1, 6 do
	local im, a = sprite("ember_spark", (i - 3.5) * 0.85, 5, -29.92, 0.34, false, 0.5)
	im.ImageColor3 = Color3.fromRGB(255, 232, 148)
	gateMotes[i] = { im = im, a = a, idx = i }
end

-- Hearth, Amber Tree & Camp seating
prop("hearth_base", -11, 0, -4, 4)
local flame = sprite("fire", -11, 1.4, -3.85, 3)
local firelight = glow(-11, 2, -4, 11)
local hearthLight = addLight(-11, 2.3, -4, Color3.fromRGB(255, 170, 78), 2.1, 24)
flat("shade", -16, 0.05, -8, 10.5, 3.0).ImageTransparency = 0.25
sprite("a16_tree_trunk", -16, -0.25, -8.0, 12, false, 0, 11)
local treeCanopy = sprite("a16_tree_canopy", -16, -0.25, -7.95, 12, true, 0, 11, 0.45)
table.insert(breezeSway, { im = treeCanopy, amp = 1.15, freq = 0.95, phase = 0.6 })
prop("camp_bench", -13, 0, -7, 4)
prop("camp_bench", -8, 0, -7, 3.5)
flat("shade", -24.2, 0.05, -2.5, 6.4, 2.0).ImageTransparency = 0.25
sprite("a16_w2_camp_tent", -24.2, -0.15, -2.5, 6.8, true, 0, 5.8, 0.58)
prop("barrel", -18, 0, -6, 2)

-- Ground-bridging grass/moss accents around hearth, forge, and stairs
for _, pt in
	{
		{ "moss", -23.2, -6.5, 1.8 },
		{ "grass", -41.5, -6.2, 1.7 },
		{ "moss", -14.5, -3.2, 1.5 },
		{ "grass", -7.2, -3.5, 1.5 },
		{ "moss", -17.2, -7.2, 1.6 },
		{ "grass", -27.4, -3.2, 1.5 },
	}
do
	prop(pt[1], pt[2], 0, pt[3], pt[4])
end

-- A-016 mossy forge retaining wall (+2 studs) flush on Forge south face, split around ForgeStep [-37.5, -28.5]
cliffFace("a16_cliff_forge_l", -41.25, -0.05, 2.08, -7.95, 2.5)
cliffFace("a16_cliff_forge_s", -38.75, -0.05, 2.08, -7.95, 2.5)
cliffFace("a16_cliff_forge_s", -27.25, -0.05, 2.08, -7.95, 2.5)
cliffFace("a16_cliff_forge_r", -24.75, -0.05, 2.08, -7.95, 2.5)

-- Wave 2 Forge Pavilion (grounded shadow + hearth light + forge spark motes)
flat("shade", -33, 2.05, -14.8, 16.2, 4.4).ImageTransparency = 0.28
sprite("a16_w2_forge_pavilion", -33, 1.85, -15.2, 17, true, 0, 14, 0.58)
glow(-33, 4.2, -14.2, 10)
addLight(-33, 4.5, -14.0, Color3.fromRGB(255, 146, 62), 2.0, 22, "forge")
prop("tool_rack", -39, 2, -12, 4)
prop("anvil", -37, 2, -10, 3)
prop("sack", -26, 2, -11, 2.5)

local forgeMotes = {}
for i = 1, 6 do
	local im, a = sprite("ember_spark", -33, 3.6, -14.1, 0.30, false, 0.6)
	im.ImageColor3 = Color3.fromRGB(255, 184, 88)
	forgeMotes[i] = { im = im, a = a, idx = i }
end

-- Training yard
local dummyIm = prop("training_dummy", -34, 0, 6, 4)
prop("tool_rack", -39, 0, 5, 4)
prop("supply_crate", -40, 0, 9, 3.2)
for i = 1, 4 do
	prop("camp_parapet", -43 + i * 4, 0, 12, 4)
end
local dummySparks = {}
for i = 1, 3 do
	local im, a = sprite("ember_spark", -34, 2.2, 6.2, 0.42, false, 1)
	im.ImageColor3 = Color3.fromRGB(255, 226, 130)
	dummySparks[i] = { im = im, a = a, idx = i }
end

-- Wave 2 Guild Hall (grounded shadow + warm window lights)
flat("shade", 26, 0.05, -15.0, 18.2, 4.8).ImageTransparency = 0.28
sprite("a16_w2_guild_hall", 26, -0.2, -15.5, 19, true, 0, 15, 0.58)
glow(23.5, 3.2, -14.2, 4.5)
glow(28.5, 3.2, -14.2, 4.5)
addLight(26, 3.2, -13.6, Color3.fromRGB(255, 198, 118), 1.3, 18, "lamp")
prop("r_records", 21.0, 0, -12.6, 3.6)
prop("r_desk", 31, 0, -12, 6)
prop("camp_banner", 18, 0, -13, 2, 0.65)

-- A-016 Outfitter stall (20, 0, 6): grounded posts & counter + wardrobe tucked behind awning lip
flat("shade", 20, 0.05, 6, 10.6, 2.8).ImageTransparency = 0.25
sprite("a16_outfitter_posts", 20, -0.25, 6.0, 11, false, 0, 9)
sprite("wardrobe", 22.4, -0.05, 5.78, 3.3, false, 0)
sprite("a16_outfitter_awning", 20, -0.25, 6.20, 11, true, 0, 9, 0.58)
prop("lamp_light", 16.2, 0, 6.6, 1.8, 0.65)
glow(16.2, 2, 6.6, 6)
addLight(16.2, 2.5, 6.6, Color3.fromRGB(255, 200, 118), 1.25, 16, "lamp")
prop("books", 18, 0, 6.3, 2)
prop("barrel", 15, 0, 7, 2)
prop("moss", 17.2, 0, 7.6, 1.6)
prop("grass", 23.8, 0, 7.2, 1.6)
prop("moss", 21.0, 0, 8.2, 1.5)

-- Wave 2 Dock Bell post (shifted to x=-4.6, fade=false so slender post never disappears)
flat("shade", -4.6, -1.95, 24.0, 4.4, 1.6).ImageTransparency = 0.28
local dockBellIm = sprite("a16_w2_dock_bell", -4.6, -2.1, 24.0, 5.2, false, 0, 6.1)
local bellRippleIm, bellRipplePart = flat("ready_ring", -3, -3.32, 31.2, 4.0, 4.0)
bellRippleIm.ImageTransparency = 1
bellRippleIm.ImageColor3 = Color3.fromRGB(165, 225, 245)

-- Wave 2 Arched Footbridge (collision part hidden in dress(), grounded abutment shadows)
flat("shade", 35.2, -3.34, 7.8, 4.0, 5.6).ImageTransparency = 0.32
flat("shade", 44.8, -3.34, 7.8, 4.0, 5.6).ImageTransparency = 0.32
sprite("a16_w2_footbridge", 40, -1.65, 7.4, 13.8, false, 0, 8.0)
glow(35.1, 2.0, 7.6, 5)
glow(44.9, 2.0, 7.6, 5)
addLight(35.1, 2.5, 7.6, Color3.fromRGB(255, 198, 114), 1.0, 14, "lamp")
addLight(44.9, 2.5, 7.6, Color3.fromRGB(255, 198, 114), 1.0, 14, "lamp")

-- Wave 2 Two-tier East Waterfall (no hard-edged r_ridge cutout behind water!)
sprite("a16_w2_waterfall", 46.2, -3.4, -10.8, 8.8, false, 0, 15.0)
local waterfallFoam = {}
for i = 1, 3 do
	local fIm, fA = sprite("r_trickle", 44.2 + i * 1.9, -3.25, -10.3, 2.4, false, 0.35, 3.2)
	fIm.ImageColor3 = Color3.fromRGB(185, 242, 255)
	waterfallFoam[i] = { im = fIm, a = fA, baseX = 44.2 + i * 1.9, idx = i }
end

for i, pt in ipairs(L.Pads) do
	local v = pt - L.Origin
	local dim = prop("beacon_dark", v.X, 0, v.Z, 3.9)
	local lit = sprite("beacon_pulse", v.X, 0, v.Z, 3.9)
	local circle = flat("ready_ring", v.X, 0.05, v.Z, 7, 7)
	pads[i] = { dim, lit, circle }
end

for _, s in { -1, 1 } do
	for i = 1, 5 do
		sprite("r_drop", s * (i - 0.5) * 3.8, -3.1, -93.97, 4, false, 0, 3.1)
	end
	for _, z in { -124, -96 } do
		prop("r_post", s * 17.5, 0, z, 2)
		prop("lamp_light", s * 16, 0, z, 1.8)
	end
	flat("r_wall", s * 9, 0.05, -125, 18, 1)
	flat("r_wall", s * 9, 0.05, -95, 18, 1)
	prop("a16_w2_pine", s * 19, -3, -128, 6, 0.55)
	prop("a16_w2_pine", s * 15, -3, -128, 4.8, 0.55)
end

local motes = {}
for i = 1, 23 do
	local im, a = sprite("ember_spark", 0, 0, 0, 0.29)
	motes[i] = { im, a }
end

local heroes = {}
local function hero(p, root)
	local art, a, gui = sprite("front", 0, 0, 0, 4.65)
	gui.AlwaysOnTop = false
	local shadow = flat("shade", 0, 0, 0, 3.1, 1.35)
	local info = {
		art = art,
		anchor = a,
		shadow = shadow.Parent.Parent.Parent,
		root = root,
		face = "front",
		walk = 0,
	}
	heroes[p] = info
	return info
end
local function clear(p)
	local h = heroes[p]
	if h then
		h.anchor:Destroy()
		h.shadow:Destroy()
		heroes[p] = nil
	end
end
P.PlayerRemoving:Connect(clear)
local function hide(b)
	if b:IsA("BasePart") or b:IsA("Decal") then
		b.Transparency = 1
	end
end
local function connect(p)
	local function onChar(c)
		clear(p)
		c.DescendantAdded:Connect(hide)
		for _, b in c:GetDescendants() do
			hide(b)
		end
	end
	p.CharacterAdded:Connect(onChar)
	if p.Character then
		onChar(p.Character)
	end
end
P.PlayerAdded:Connect(connect)
for _, p in P:GetPlayers() do
	connect(p)
end
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
end)

local hud = Instance.new("ScreenGui")
hud.Name = "EmberReach7"
hud.ResetOnSpawn = false
hud.Parent = me:WaitForChild("PlayerGui")
local function label(id, width, y, clickable)
	local f = Instance.new(clickable and "TextButton" or "TextLabel")
	f.Name = id
	f.AnchorPoint = Vector2.new(0.5, y < 0 and 1 or 0)
	f.Position = UDim2.new(0.5, 0, y < 0 and 1 or 0, y)
	f.Size = UDim2.fromOffset(width, 34)
	f.Font = Enum.Font.RobotoMono
	f.TextSize = 15
	f.TextColor3 = Color3.fromRGB(255, 221, 151)
	f.BackgroundColor3 = Color3.fromRGB(13, 21, 35)
	f.BackgroundTransparency = 0.12
	f.BorderColor3 = Color3.fromRGB(143, 107, 63)
	f.Text = ""
	f.Visible = false
	f.Parent = hud
	return f
end
local heading = label("Area", 260, 10)
heading.AnchorPoint = Vector2.new(0, 0)
heading.Position = UDim2.new(0, 14, 0, 10)
heading.Size = UDim2.fromOffset(260, 28)
local use = label("Use", 234, -30, true)
local extra = label("Extra", 202, -71, true)
local note = label("Notice", 344, 44)
note.AnchorPoint = Vector2.new(0, 0)
note.Position = UDim2.new(0, 14, 0, 44)
local guide = label("Directions", 322, -18)
guide.TextSize = 13
guide.Text = "< Training    |    Gate ^    |    Guild >"

local nearby, noticeUntil, hitUntil = nil, 0, 0
local function send(action)
	event:FireServer(action, nearby, world:GetAttribute("Version"))
end
event.OnClientEvent:Connect(function(msg, hit)
	noticeUntil = clock() + 2.6
	note.Text = msg
	note.Size = UDim2.fromOffset(
		math.min(410, workspace.CurrentCamera.ViewportSize.X - 20),
		msg:find("\n") and 70 or 32
	)
	if hit then
		hitUntil = clock() + 0.18
	end
end)
local function interact()
	if me:GetAttribute("LocationZone") == "Arena" or me:GetAttribute("Ready") then
		send("back")
	elseif nearby then
		send("use")
	end
end
use.Activated:Connect(interact)
extra.Activated:Connect(function()
	send("swap")
end)
UIS.InputBegan:Connect(function(key, handled)
	if handled then
		return
	end
	if key.KeyCode == Enum.KeyCode.E then
		interact()
	elseif key.KeyCode == Enum.KeyCode.R and nearby == "Range" then
		send("swap")
	end
end)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local floors = {}
local function trackFloor(p)
	if p:GetAttribute("Floor") or p:GetAttribute("WalkRamp") then
		table.insert(floors, p)
		params.FilterDescendantsInstances = floors
	end
end
for _, p in world:GetChildren() do
	trackFloor(p)
end
world.ChildAdded:Connect(trackFloor)

local lastFrame = -1
local camAt = nil
local beat = 0

Run:BindToRenderStep("ReachCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local cam = workspace.CurrentCamera
	local t = clock()
	local v = root.Position - L.Origin
	local arena = me:GetAttribute("LocationZone") == "Arena"
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = arena and 26 or 24
	local gateShift = v.Z < -18 and -3.5 or 0
	local focus = arena and pos(0, 0, -110)
		or pos(
			math.clamp(v.X, -37, 37),
			math.clamp(v.Y - 3, -2, 4),
			math.clamp(v.Z - 6 + gateShift, -33.5, 20)
		)
	if not camAt or (camAt - focus).Magnitude > 42 then
		camAt = focus
	end
	camAt = camAt:Lerp(focus, 1 - math.exp(-dt * 8))
	local zoom = math.max(1, 1.26 * cam.ViewportSize.Y / cam.ViewportSize.X)
	-- V8.3 lower 42.3-degree camera reveals real vertical cliff/terrace depth & towering Sun Gate
	cam.CFrame = CFrame.lookAt(camAt + Vector3.new(0, 60, 66) * zoom, camAt)

	-- Hero sprite & ramp-clamped contact shadow update every frame
	for _, p in P:GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r then
			local h = heroes[p] or hero(p, r)
			h.art.ImageColor3 = if p == me
				then Color3.new(1, 1, 1)
				else Color3.fromRGB(175, 235, 255)
			local vel = r.AssemblyLinearVelocity
			local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
			if math.abs(vel.Z) > 2 then
				h.face = vel.Z < 0 and "back" or "front"
			end
			local key = h.face .. (p:GetAttribute("Hat") and "_hat" or "")
			if key ~= h.key then
				frame(h.art, key)
				h.key = key
			end
			h.walk += speed * dt * 1.1
			local walking = speed > 1
			local floor = workspace:Raycast(r.Position, Vector3.new(0, -18, 0), params)
			local foot = r.Position - Vector3.new(0, 2.63, 0)
			h.shadow.CFrame = CFrame.new(floor and floor.Position + Vector3.new(0, 0.1, 0) or foot)
			h.anchor.Position = foot
				- L.Origin
				+ Vector3.new(
					0,
					walking and math.abs(math.sin(h.walk)) * 0.19 or math.sin(t * 3) * 0.05,
					0
				)
			h.art.Rotation = walking and math.sin(h.walk) * 3 or 0
		else
			clear(p)
		end
	end

	-- Smooth terrace-aware occlusion lerp every RenderStep
	local occLerp = 1 - math.exp(-dt * 10)
	for _, a in occluders do
		local inHeightBand = math.abs(v.Y - a.y) < 3.5
		local occluded = inHeightBand
			and math.abs(v.X - a.x) < a.w * 0.55
			and v.Z < a.z
			and v.Z > a.z - a.w * 1.2
		local target = occluded and a.fadeAlpha or 0
		a.current += (target - a.current) * occLerp
		a.im.ImageTransparency = a.current
	end

	beat += dt
	if beat < 1 / 24 then
		return
	end
	beat = 0

	local tickId = math.floor(t * 9)
	if tickId ~= lastFrame then
		lastFrame = tickId
		for _, a in motion do
			frame(a[1], a[2], 1 + math.floor(tickId + a[3]) % #tiles[a[2]])
		end
	end

	local heated = t - (world:GetAttribute("Fire") or 0) < 15
	local forged = t - (world:GetAttribute("Workshop") or 0) < 20
	local dockElapsed = t - (world:GetAttribute("Dock") or -10)
	local start = world:GetAttribute("Start") or 0
	local deadline = world:GetAttribute("Deadline") or 0
	local n = world:GetAttribute("Count") or 0
	local total = world:GetAttribute("Total") or 1
	local ready = me:GetAttribute("Ready")

	-- Sun Gate intact gold + dynamic aura synced to replicated gate state
	ring.ImageTransparency = 0
	local gateIdle = math.sin(t * 1.8) * 0.07
	local gatePulse = math.sin(t * 6.5) * 0.08
	if deadline > 0 then
		gateGlow.ImageTransparency = math.clamp(0.02 + math.abs(gatePulse), 0, 0.25)
		gateWash.ImageTransparency = 0.22 + gatePulse
		gatePointLight.Brightness = 3.2 + math.sin(t * 8) * 0.6
		gateGroundPool.ImageTransparency = 0.08 + math.abs(gatePulse) * 0.5
		godrayA.ImageTransparency = 0.14 + math.abs(gatePulse) * 0.4
		godrayB.ImageTransparency = 0.24 + math.abs(gatePulse) * 0.4
	elseif n > 0 then
		gateGlow.ImageTransparency = math.clamp(0.09 + gateIdle * 0.5, 0, 0.3)
		gateWash.ImageTransparency = 0.34 + gateIdle * 0.5
		gatePointLight.Brightness = 2.5 + math.sin(t * 3.5) * 0.35
		gateGroundPool.ImageTransparency = 0.18 + gateIdle * 0.4
		godrayA.ImageTransparency = 0.24 + gateIdle * 0.4
		godrayB.ImageTransparency = 0.36 + gateIdle * 0.4
	else
		gateGlow.ImageTransparency = 0.28 + gateIdle
		gateWash.ImageTransparency = 0.52 + gateIdle * 0.6
		gatePointLight.Brightness = 1.65 + math.sin(t * 2.0) * 0.2
		gateGroundPool.ImageTransparency = 0.32 + gateIdle * 0.4
		godrayA.ImageTransparency = 0.38 + gateIdle * 0.5
		godrayB.ImageTransparency = 0.50 + gateIdle * 0.5
	end

	-- V8.3 living light pools, valley mist drift, shimmering water reflections & dusk fireflies
	hearthGroundPool.ImageTransparency = (heated and 0.12 or 0.26) + math.sin(t * 6.5) * 0.04
	hearthCorePool.ImageTransparency = (heated and 0.06 or 0.20) + math.sin(t * 8.0) * 0.05
	forgeGroundPool.ImageTransparency = (forged and 0.08 or 0.24) + math.sin(t * 5.2) * 0.04
	waterfallPool.ImageTransparency = 0.22 + math.sin(t * 2.4) * 0.06
	for _, sp in ipairs(stairPools) do
		sp.im.ImageTransparency = sp.baseAlpha + math.sin(t * 4.2 + sp.phase) * 0.04
	end
	for _, mr in ipairs(mistRibbons) do
		mr.a.Position =
			Vector3.new(mr.baseX + math.sin(t * mr.speed * 0.35 + mr.phase) * 4.5, mr.y, mr.z)
		mr.im.ImageTransparency = mr.baseAlpha + math.sin(t * 0.5 + mr.phase) * 0.06
	end
	for _, wr in ipairs(waterReflects) do
		local wScale = 1.0 + math.sin(t * 2.3 + wr.phase) * 0.08
		wr.part.Size = Vector3.new(wr.baseW * wScale, 0.02, wr.baseD)
		wr.im.ImageTransparency = wr.baseAlpha + math.sin(t * 2.8 + wr.phase) * 0.08
	end
	for _, ff in ipairs(fireflies) do
		ff.a.Position = Vector3.new(
			ff.bx + math.sin(t * 0.72 + ff.phase) * ff.rad,
			ff.by + math.sin(t * 1.35 + ff.phase * 1.4) * 0.55,
			ff.bz + math.cos(t * 0.64 + ff.phase) * (ff.rad * 0.7)
		)
		ff.im.ImageTransparency = 0.20 + math.abs(math.sin(t * 2.1 + ff.phase)) * 0.55
	end

	-- 4-Rune Ready Circle floor indicators
	readyCircle.ImageTransparency = if deadline > 0
		then 0.08 + math.abs(gatePulse)
		elseif n > 0 then 0.22 + gateIdle * 0.5
		else 0.60
	for i, runeImg in ipairs(gateRunes) do
		local isLit = i <= n
		if isLit then
			runeImg.ImageTransparency = if deadline > 0 then math.abs(gatePulse) * 0.5 else 0.04
			runeImg.ImageColor3 = Color3.fromRGB(255, 224, 126)
		else
			runeImg.ImageTransparency = 0.68
			runeImg.ImageColor3 = Color3.fromRGB(165, 178, 204)
		end
	end

	-- Diegetic Sun Gate sign shown when on stairs/GateCourt or when someone is ready
	gateSignGui.Enabled = not arena and (v.Z < -12 or n > 0 or deadline > 0 or start > 0)
	if deadline > 0 then
		gateSignText.Text = string.format("ENTERING IN %ds", math.max(0, math.ceil(deadline - t)))
	elseif start > 0 then
		gateSignText.Text = "RELAY IN PROGRESS"
	else
		gateSignText.Text = string.format("SUN GATE  READY %d/%d", n, total)
	end

	-- Dawn breach motes inside Sun Gate arch
	for _, gm in ipairs(gateMotes) do
		local speed = if deadline > 0 then 0.95 elseif n > 0 then 0.62 else 0.34
		local u = (t * speed + gm.idx * 0.31) % 1
		gm.a.Position = Vector3.new(
			(gm.idx - 3.5) * 0.82 + math.sin(t * 2 + gm.idx) * 0.35,
			4.6 + u * 6.8,
			-29.88
		)
		gm.im.ImageTransparency = if n > 0 or deadline > 0 then u * 0.75 else 0.35 + u * 0.65
	end

	-- Water shimmer & atmospheric PointLights
	water.Parent.Parent.Brightness = 0.87 + 0.1 * math.sin(t * 0.9)
	for _, a in lamps do
		a[1].ImageTransparency = (forged and 0.19 or 0.5) + 0.08 * math.sin(t * 5 + a[2])
	end
	for _, wl in ipairs(worldLights) do
		local boost = if (wl.group == "forge" or wl.group == "lamp") and forged then 1.55 else 1.0
		wl.light.Brightness = wl.base * boost + math.sin(t * 4.5 + wl.phase) * 0.18
	end
	hearthLight.Brightness = (heated and 3.4 or 2.1) + math.sin(t * 7.5) * 0.25
	hearthLight.Range = heated and 30 or 24
	firelight.ImageTransparency = (heated and 0.08 or 0.39) + 0.07 * math.sin(t * 8)
	flame.Size = UDim2.fromScale(1, heated and 1.4 or 1)

	-- Gentle breeze sway on canopies and banners
	for _, sw in ipairs(breezeSway) do
		sw.im.Rotation = math.sin(t * sw.freq + sw.phase) * sw.amp
	end

	-- Hearth & stair brazier ember motes
	for i, m in motes do
		local u = (t * 0.48 + i * 0.618) % 1
		local x = i % 3 == 0 and 0 or i % 2 == 0 and -6 or 6
		local z = x == 0 and -4 or -10
		if x == 0 then
			x = -11
		end
		m[2].Position = Vector3.new(
			x + math.sin(i + u * 4) * 1.35,
			(x == -11 and 3 or 5) + u * (heated and 7 or 4),
			z + 0.25
		)
		m[1].ImageTransparency = u
	end

	-- Forge ember motes
	for _, fm in ipairs(forgeMotes) do
		local u = (t * (forged and 0.85 or 0.45) + fm.idx * 0.29) % 1
		fm.a.Position = Vector3.new(
			-33 + math.sin(t * 2.5 + fm.idx * 1.7) * 2.2,
			3.2 + u * (forged and 6.2 or 3.8),
			-14.0
		)
		fm.im.ImageTransparency = if forged then u * 0.8 else 0.25 + u * 0.75
	end

	-- Waterfall foam & spray animation
	for _, wf in ipairs(waterfallFoam) do
		local u = (t * 1.15 + wf.idx * 0.33) % 1
		wf.a.Position =
			Vector3.new(wf.baseX + math.sin(t * 2.2 + wf.idx) * 0.45, -3.35 + u * 0.85, -10.2)
		wf.im.ImageTransparency = 0.28 + u * 0.55
	end

	-- Dock bell swing & water ripple ring
	if dockElapsed >= 0 and dockElapsed < 3.0 then
		local decay = 1 - dockElapsed / 3.0
		dockBellIm.Rotation = decay * math.sin(t * 9) * 8
		local ru = (dockElapsed / 1.5) % 1
		local sz = 4.0 + ru * 10.5
		bellRipplePart.Size = Vector3.new(sz, 0.02, sz)
		bellRippleIm.ImageTransparency = 0.25 + ru * 0.75
	else
		dockBellIm.Rotation = 0
		bellRippleIm.ImageTransparency = 1
	end

	-- Training dummy hit shake, warm flash & sparks
	if t < hitUntil then
		dummyIm.Rotation = math.sin(t * 55) * 11
		dummyIm.ImageColor3 = Color3.fromRGB(255, 224, 150)
		local p = 1 - (hitUntil - t) / 0.18
		for _, ds in ipairs(dummySparks) do
			local ang = ds.idx * 2.1
			ds.a.Position = Vector3.new(
				-34 + math.cos(ang) * (1.2 + p * 2.6),
				2.1 + math.sin(ang) * (0.8 + p * 1.8),
				6.2
			)
			ds.im.ImageTransparency = p
		end
	else
		dummyIm.Rotation = 0
		dummyIm.ImageColor3 = Color3.new(1, 1, 1)
		for _, ds in ipairs(dummySparks) do
			ds.im.ImageTransparency = 1
		end
	end

	nearby = L.closest(root.Position)
	local count = 0
	for i, a in pads do
		local lit = bit32.band(world:GetAttribute("Mask") or 0, 2 ^ (i - 1)) ~= 0
		a[1].Visible = not lit
		a[2].Visible = lit
		a[3].ImageTransparency = lit and 0 or 0.64
		if lit then
			count += 1
		end
	end
	heading.Visible = arena or ready or n > 0 or nearby == "Gate" or v.Z > -10
	guide.Visible = not arena and not nearby and math.abs(v.X) < 16 and v.Z < 14 and v.Z > -8
	heading.Text = if arena
		then string.format(
			"BEACONS  %d / 4   |   %02ds",
			count,
			math.max(0, math.ceil(45 - t + start))
		)
		elseif deadline > 0 then "SUN GATE   /   " .. math.max(0, math.ceil(deadline - t))
		elseif start > 0 then "RELAY IN PROGRESS"
		elseif n > 0 or nearby == "Gate" then string.format(
			"SUN GATE   /   READY %d OF %d",
			n,
			total
		)
		elseif v.X < -24 then "WEST   /   TRAINING YARD"
		elseif v.X > 15 then "EAST   /   GUILD HALL"
		elseif v.Z > 17 then "SOUTH   /   EMBER DOCK"
		else "EMBERFALL   /   GATE NORTH"
	note.Visible = noticeUntil > t
	use.Visible = arena or ready or nearby ~= nil and (nearby ~= "Gate" or start == 0)
	extra.Visible = nearby == "Range" and not arena
	extra.Text = "[R]  Switch weapon"
	use.Text = "[E]  "
		.. (
			arena and "Return to camp"
			or ready and "Cancel ready"
			or nearby == "Gate" and "Ready for relay"
			or nearby == "Range" and "Fire at dummy"
			or nearby and L.Sites[nearby].Name
			or ""
		)
end)
