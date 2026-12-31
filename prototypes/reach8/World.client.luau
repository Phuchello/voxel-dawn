local P = game:GetService("Players")
local R = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local me = P.LocalPlayer

-- Adaptive Graphics #62 (M-001 contract from origin/main @ 55065e1):
-- READ ONLY LocalPlayer:GetAttribute("VDGraphicsTier") or "Medium".
-- Never write VDGraphicsTier here, never send it to the server, zero parallel FPS monitors.
local TIER_PROFILES = {
	Low = {
		particles = 0.20,
		envHz = 4,
		loopScale = 0.45,
		lightCull = 42,
		hideSecondary = true,
	},
	Medium = {
		particles = 0.55,
		envHz = 6,
		loopScale = 0.75,
		lightCull = 55,
		hideSecondary = false,
	},
	High = {
		particles = 1.00,
		envHz = 8,
		loopScale = 1.00,
		lightCull = 999,
		hideSecondary = false,
	},
}
local function currentTierProfile()
	local name = me:GetAttribute("VDGraphicsTier") or "Medium"
	return TIER_PROFILES[name] or TIER_PROFILES.Medium
end
local activeProfile = currentTierProfile()
me:GetAttributeChangedSignal("VDGraphicsTier"):Connect(function()
	activeProfile = currentTierProfile()
end)

-- V8.6 moody twilight emberfall.png lighting: warm village sanctuary in the endless night (NO Bloom)
Lighting.ClockTime = 0
Lighting.FogColor = Color3.fromRGB(32, 42, 74)
Lighting.FogStart = 120
Lighting.FogEnd = 380
Lighting.Ambient = Color3.fromRGB(66, 76, 114)
Lighting.OutdoorAmbient = Color3.fromRGB(56, 68, 104)
Lighting.Brightness = 1

for _, oldFx in Lighting:GetChildren() do
	if oldFx.Name == "EmberfallCC" or oldFx.Name == "EmberfallBloom" then
		oldFx:Destroy()
	end
end
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "EmberfallCC"
cc.Contrast = 0.06
cc.Saturation = 0.08
cc.Brightness = 0.00
cc.TintColor = Color3.fromRGB(252, 246, 255)
cc.Parent = Lighting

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
local a16v86Texture = Content.fromObject(textures.a16_v86)
local a16LoopsEnv = Content.fromObject(textures.a16_loops_env)
local a16LoopsGate = Content.fromObject(textures.a16_loops_gate)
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
	im.ImageContent = if string.sub(key, 1, 14) == "v85_loop_sun_g"
		then a16LoopsGate
		elseif string.sub(key, 1, 9) == "v85_loop_" then a16LoopsEnv
		elseif string.sub(key, 1, 7) == "a16_w2_" then a16w2Texture
		elseif string.sub(key, 1, 4) == "v86_" then a16v86Texture
		elseif string.sub(key, 1, 4) == "v83_" or string.sub(key, 1, 4) == "v84_" or string.sub(
			key,
			1,
			4
		) == "v85_" then a16v83Texture
		elseif string.sub(key, 1, 4) == "a16_" then a16Texture
		else texture
	frame(im, key)
	im.Parent = parent
	return im
end

local motion, occluders, lamps, pads = {}, {}, {}, {}
local loopMotion = {}
local breezeSway = {}
local worldLights = {}

local function floorArt(p, key, repeatTile, stepOverride, zOffOverride, tintOverride)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.ZOffset = zOffOverride
		or (
			if key == "v84_creek_water" or key == "r_water"
				then -60
				elseif p:GetAttribute("Floor") then -12
				else -9
		)
	if key == "v84_creek_water" or key == "r_water" then
		p.Transparency = 0
		p.Color = Color3.fromRGB(40, 110, 150)
	end
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(
		math.max(16, math.round(p.Size.Z * 16)),
		math.max(16, math.round(p.Size.X * 16))
	)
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
			-- Natural emberfall.png sandstone cobbles & lush meadow moss
			im.ImageColor3 = Color3.fromRGB(224, 226, 238)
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
	local floorTint = tintOverride
		or (
			if p.Name == "GateCourt"
				then Color3.fromRGB(236, 232, 228)
				elseif p.Name == "Forge" then Color3.fromRGB(236, 220, 206)
				else Color3.new(1, 1, 1)
		)
	local im = image(canvas, key)
	im.ImageColor3 = floorTint
	if repeatTile then
		local step = stepOverride
			or (
				if key == "v84_creek_water" or key == "v84_meadow_tile"
					then 8
					elseif key == "r_water" then 13
					elseif key == "camp_step" then 2.5
					else 5
			)
		local cols, rows = math.ceil(p.Size.X / step), math.ceil(p.Size.Z / step)
		for i = 0, cols - 1 do
			for j = 0, rows - 1 do
				local part = if i + j == 0 then im else image(canvas, key)
				part.ImageColor3 = floorTint
				part.Size = UDim2.new(1 / cols, 1, 1 / rows, 1)
				part.Position = UDim2.fromScale(i / cols, j / rows)
				if #tiles[key] > 1 then
					table.insert(motion, { part, key, (i + j) % #tiles[key] })
				end
			end
		end
	elseif #tiles[key] > 1 then
		table.insert(motion, { im, key, 0 })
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
	return floorArt(p, k, k == "v84_creek_water" or k == "r_water"), p
end

-- Exact 16 px/stud tiled meadow bank enclosing all 4 sides of the village valley
local function meadowBank(name, x0, x1, z0, z1, y, tint)
	local w, d = x1 - x0, z1 - z0
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = Vector3.new(w, 2, d)
	p.Position = pos((x0 + x1) / 2, y - 1, (z0 + z1) / 2)
	p.Color = Color3.fromRGB(48, 72, 62)
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = world
	floorArt(p, "v84_meadow_tile", true, 8, -14, tint or Color3.fromRGB(224, 226, 238))
	return p
end

local function floorFx(k, x, y, z, w, d, zOff, alpha, tint)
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

-- Solid cerulean bed under the narrow winding turquoise creek (no black void anywhere!)
local creekBed = Instance.new("Part")
creekBed.Name = "CreekBed"
creekBed.Anchored = true
creekBed.Size = Vector3.new(200, 0.2, 160)
creekBed.Position = pos(0, -3.55, -10)
creekBed.Color = Color3.fromRGB(40, 110, 150)
creekBed.Material = Enum.Material.SmoothPlastic
creekBed.CanCollide = false
creekBed.CanQuery = false
creekBed.CanTouch = false
creekBed.CastShadow = false
creekBed.Parent = world

-- 4-frame animated turquoise-cerulean creek water surface (toned gently so warm Hearth & Forge lead)
local water = flat("v84_creek_water", 0, -3.4, 8, 176, 104)
water.ImageColor3 = Color3.fromRGB(184, 208, 224)
-- Keep relay arena water subtle below the northern trial island
flat("v84_creek_water", 0, -3.4, -110, 160, 88)
flat("sun_mosaic", -11, 0.04, -5.3, 9, 9)
flat("r_dial", 0, 0.04, -110, 16, 16)

-- 100% ENCLOSED VALLEY SURROUND (zero exposed map edges or empty ocean voids!)
-- 1) North forested hillside behind GateCourt, Forge & Guild (eliminates north water gap!)
meadowBank("NorthHillside", -80, 86, -64, -22, 0.0, Color3.fromRGB(204, 210, 228))
-- 2) West forest shelf past Forge & Training Yard
meadowBank("WestForestShelf", -80, -40, -22, 20, 0.0, Color3.fromRGB(212, 216, 232))
-- 3) East opposite bank across narrow turquoise creek (Footbridge now lands on real solid ground!)
meadowBank("EastBank", 45.2, 86, -22, 34, 0.0, Color3.fromRGB(218, 222, 236))
-- 4) South opposite creek bank framing the brook channel cleanly
meadowBank("SouthBank", -80, 86, 31.5, 68, -1.2, Color3.fromRGB(210, 214, 230))

local function cliffFace(k, x, y0, y1, z, w, normalId)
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
	gui.Face = normalId or Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize =
		Vector2.new(math.max(16, math.round(w * 16)), math.max(16, math.round((y1 - y0) * 16)))
	gui.LightInfluence = 0
	gui.ZOffset = 2
	gui.Parent = p
	return image(gui, k)
end

local function cliffSideFace(k, xWall, y0, y1, z0, z1, normalId)
	local p = Instance.new("Part")
	p.Name = "CliffSide_" .. k
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.04, y1 - y0, z1 - z0)
	p.Position = pos(xWall, (y0 + y1) / 2, (z0 + z1) / 2)
	p.Parent = world
	local gui = Instance.new("SurfaceGui")
	gui.Face = normalId or Enum.NormalId.Right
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
		table.insert(
			worldLights,
			{ light = l, base = brightness, group = group, phase = x, x = x, z = z }
		)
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
	-- Consistent directional south-east cast shadow beneath every standing prop/tree
	local sx, sz = x + w * 0.06, z + w * 0.05
	floorFx("v85_cast_shadow", sx, y + 0.04, sz, w * 0.96, w * 0.30, -8, 0.24)
	local im, a, gui = sprite(k, x, y, z, w, true, 0, nil, fadeAlpha)
	if k == "a16_w2_pine" or k == "pine" then
		table.insert(breezeSway, { im = im, amp = 0.85, freq = 1.0, phase = x * 0.37 + z * 0.23 })
	elseif k == "camp_banner" or k == "v86_hanging_lantern" then
		table.insert(breezeSway, { im = im, amp = 2.4, freq = 2.1, phase = x * 0.5 })
	end
	return im, a, gui
end

local function addLoopSprite(k, x, y, z, w, h, fps, fade, alpha, fadeAlpha)
	local im, a, gui = sprite(k, x, y, z, w, fade, alpha, h, fadeAlpha)
	-- Remove from generic 6-FPS motion list and drive at exact dedicated video-loop FPS
	for i = #motion, 1, -1 do
		if motion[i][1] == im then
			table.remove(motion, i)
		end
	end
	if #tiles[k] > 1 then
		table.insert(loopMotion, { im = im, key = k, fps = fps, last = -1 })
	end
	return im, a, gui
end

-- Helper to stamp a repeating architectural stone coping curb flush onto a terrace rim
local function stoneCurbH(x, y, z, w)
	local p = Instance.new("Part")
	p.Name = "CurbH"
	p.Anchored = true
	p.Size = Vector3.new(w, 0.02, 0.65)
	p.Transparency = 1
	p.Position = pos(x, y + 0.03, z)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = world
	floorArt(p, "v85_stone_curb_h", true, 4, -5, Color3.fromRGB(224, 228, 238))
end

local function stoneCurbV(x, y, z, d)
	local p = Instance.new("Part")
	p.Name = "CurbV"
	p.Anchored = true
	p.Size = Vector3.new(0.65, 0.02, d)
	p.Transparency = 1
	p.Position = pos(x, y + 0.03, z)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = world
	floorArt(p, "v85_stone_curb_v", true, 4, -5, Color3.fromRGB(224, 228, 238))
end

local function stairCheek(x, yBottom, yTop, zSouth, zNorth)
	local p = Instance.new("Part")
	p.Name = "StairCheek"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = Color3.fromRGB(82, 92, 114)
	p.Material = Enum.Material.Slate
	p.Size = Vector3.new(0.55, yTop - yBottom + 0.12, math.abs(zSouth - zNorth) + 0.1)
	p.Position = pos(x, (yBottom + yTop) / 2, (zSouth + zNorth) / 2)
	p.Parent = world
end

-- Subtle tight warm glow (replaces giant V8.3 neon floor puddles!)
local function softGlow(x, y, z, w, alpha)
	local im = sprite("v84_soft_glow", x, y - w * 0.32, z + 0.25, w, false, alpha or 0.58)
	table.insert(lamps, { im = im, base = alpha or 0.58, phase = x })
	return im
end

-- Far twilight periwinkle mountain & treeline backdrop (toned down so warm village lights dominate)
for i = -7, 7 do
	local rd = sprite("r_ridge", i * 22, -1, -56, 26)
	rd.ImageColor3 = Color3.fromRGB(100, 112, 162)
	local sk = sprite("r_skyline", i * 20, 0, -47, 23)
	sk.ImageColor3 = Color3.fromRGB(120, 132, 178)
	local pn = sprite("r_pine", i * 15, 0, -39, 18)
	pn.ImageColor3 = Color3.fromRGB(142, 152, 194)
end

-- Layer 5: Atmospheric misty valley vista visible THROUGH the Sun Gate archway
local gateVista = sprite("v86_valley_vista", 0, -1.2, -48.5, 34, false, 0.08, 14)
gateVista.ImageColor3 = Color3.fromRGB(220, 228, 248)
for _, vx in { -6.2, 6.2 } do
	sprite("r_post", vx, 2.0, -40.5, 3.0)
end

-- Subtle grounding AO shadows beneath raised terraces & cliffs (south + east directional drop!)
for _, a in
	{
		{ -11.2, 0.04, -22.0, 9.0, 2.2, -10, 0.20 },
		{ 11.2, 0.04, -22.0, 9.0, 2.2, -10, 0.20 },
		{ 0.0, 0.04, -13.1, 14.0, 2.0, -10, 0.24 },
		{ -40.2, 0.04, -7.0, 5.4, 2.2, -10, 0.20 },
		{ -25.8, 0.04, -7.0, 5.4, 2.2, -10, 0.20 },
		{ -17.5, -3.36, 19.0, 21.0, 2.2, -55, 0.24 },
		{ 9.5, -3.36, 19.0, 16.0, 2.2, -55, 0.24 },
		{ -3.0, -3.36, 30.8, 14.0, 2.2, -55, 0.22 },
	}
do
	floorFx("v84_soft_ao", a[1], a[2], a[3], a[4], a[5], a[6], a[7])
end

-- Directional eastward elevation drop-shadows cast by +2 Forge, +2 Landing & +4 GateCourt onto y=0 grass
for _, ae in
	{
		{ -22.3, 0.04, -14.0, 2.4, 12.6, 0.16 },
		{ 17.0, 0.04, -30.0, 3.0, 14.4, 0.14 },
		{ 8.5, 0.04, -16.5, 2.2, 5.4, 0.18 },
	}
do
	floorFx("v85_ao_east", ae[1], ae[2], ae[3], ae[4], ae[5], -9, ae[6])
end

-- Delicate non-glowing waterline foam hugging south creek cliffs, dock pilings & east creek edges
for _, wf in
	{
		{ -21.0, -3.34, 18.25, 10.0, 1.4 },
		{ -12.0, -3.34, 18.25, 9.0, 1.4 },
		{ 6.0, -3.34, 18.25, 9.0, 1.4 },
		{ 14.0, -3.34, 18.25, 8.0, 1.4 },
		{ -32.5, -3.34, 16.25, 9.0, 1.4 },
		{ 22.5, -3.34, 16.25, 10.0, 1.4 },
		{ -40.0, -3.34, 13.25, 6.0, 1.3 },
		{ 31.0, -3.34, 13.25, 6.0, 1.3 },
		{ -3.0, -3.34, 30.25, 13.2, 1.5 },
		{ 45.4, -3.33, -8.8, 8.2, 1.8 },
	}
do
	floorFx("v85_waterline", wf[1], wf[2], wf[3], wf[4], wf[5], -50, 0.34)
end

-- Architectural bevelled stone coping curbs framing EVERY raised terrace cleanly (zero raw cut edges!)
-- Forge (+2, x in [-42.5,-23.5], z in [-20,-8], ForgeStep mouth [-37.5,-28.5])
stoneCurbV(-42.2, 2.0, -14.0, 12.2)
stoneCurbV(-23.8, 2.0, -14.0, 12.2)
stoneCurbH(-33.0, 2.0, -19.7, 19.2)
stoneCurbH(-40.15, 2.0, -8.25, 4.9)
stoneCurbH(-25.85, 2.0, -8.25, 4.9)
stairCheek(-37.72, 0.0, 2.05, -4.0, -8.0)
stairCheek(-28.28, 0.0, 2.05, -4.0, -8.0)
-- GateCourt (+4, x in [-15.5,15.5], z in [-37,-23], Upper mouth [-6.5,6.5])
stoneCurbV(-15.2, 4.0, -30.0, 14.2)
stoneCurbV(15.2, 4.0, -30.0, 14.2)
stoneCurbH(0.0, 4.0, -36.7, 31.2)
stoneCurbH(-11.1, 4.0, -23.25, 9.0)
stoneCurbH(11.1, 4.0, -23.25, 9.0)
-- Landing (+2, x in [-7.5,7.5], z in [-19,-14]) + flanking stair cheeks on Lower & Upper
stoneCurbV(-7.22, 2.0, -16.5, 5.2)
stoneCurbV(7.22, 2.0, -16.5, 5.2)
stairCheek(-6.72, 0.0, 2.05, -10.0, -14.0)
stairCheek(6.72, 0.0, 2.05, -10.0, -14.0)
stairCheek(-6.72, 2.0, 4.05, -19.0, -23.0)
stairCheek(6.72, 2.0, 4.05, -19.0, -23.0)
-- Ground-hugging moss tufts along Forge east retaining wall foot for natural transition
for _, mz in { -9.2, -13.6, -17.8 } do
	prop("moss", -22.9, 0, mz, 1.8)
end

-- Organic 3-size pine forest clusters (Giant 11.5-13.0, Mid 8.0-9.5, Sapling 4.8-6.0)
local function pineCluster(cx, cz, yBase, seed, skipFn)
	local offsets = {
		{ 0.0, 0.0, 11.8 + (seed % 3) * 0.5 },
		{ 3.6, 1.8, 8.4 + ((seed + 1) % 3) * 0.45 },
		{ -3.1, 2.5, 5.2 + ((seed + 2) % 3) * 0.35 },
	}
	for k, off in ipairs(offsets) do
		local jx = cx + off[1] + math.sin(seed * 1.7 + k * 2.1) * 0.9
		local jz = cz + off[2] + math.cos(seed * 1.3 + k * 1.9) * 0.8
		if not (skipFn and skipFn(jx, jz)) then
			prop("a16_w2_pine", jx, yBase, jz, off[3], 0.55)
		end
	end
end

-- North Hillside organic clustered pine forest (open sightlines for Sun Gate & 0-deg cottages!)
for i, pt in ipairs({
	{ -56, -30 },
	{ -46, -27 },
	{ -36, -33 },
	{ -32, -26 },
	{ -19, -36 },
	{ 19, -36 },
	{ 24, -27 },
	{ 38, -34 },
	{ 44, -28 },
	{ 54, -31 },
	{ -50, -39 },
	{ -39, -41 },
	{ -28, -42 },
	{ 28, -41 },
	{ 40, -40 },
	{ 52, -39 },
}) do
	pineCluster(pt[1], pt[2], 0, i * 3, function(x, z)
		local skipGate = (math.abs(x) < 16 and z > -39) or (math.abs(x) < 12 and z > -46)
		local skipNW = (x > -31 and x < -20 and z > -36 and z < -27)
		local skipNE = (x > 26 and x < 37 and z > -33 and z < -24)
		return skipGate or skipNW or skipNE
	end)
end
-- Layer 4: Distant inhabited village cottages (STRICT 0-deg front-facing!) + Grounding Kit seam-breakers
floorFx("v85_cast_shadow", -25.0, 2.04, -30.8, 8.6, 2.6, -8, 0.24)
sprite("v86_distant_cottage", -25.5, 1.85, -31.5, 8.2, false, 0, 7.0)
softGlow(-24.4, 3.6, -30.2, 3.2, 0.54)
prop("moss", -28.0, 2.0, -30.6, 1.7)
prop("grass", -22.6, 2.0, -30.6, 1.5)
floorFx("v85_cast_shadow", 32.0, 0.04, -27.3, 8.6, 2.6, -8, 0.24)
sprite("v86_distant_cottage", 31.5, -0.15, -28.0, 8.2, false, 0, 7.0)
softGlow(32.6, 1.6, -26.7, 3.2, 0.54)
prop("moss", 29.0, 0.0, -27.0, 1.7)
prop("grass", 34.4, 0.0, -27.0, 1.5)
-- Ancient stone pillars flanking North Hillside (ties Sun Gate lore into forest ridge)
for _, rx in { -21.5, 21.5 } do
	sprite("r_post", rx, 0, -29.0, 3.0)
	prop("moss", rx + 1.0, 0, -28.5, 1.6)
end

-- West Forest Shelf organic 3-size clusters (zero fence-like uniform spacing!)
for i, pt in ipairs({
	{ -49, -18 },
	{ -55, -8 },
	{ -48, 2 },
	{ -54, 12 },
	{ -47, 19 },
	{ -62, -14 },
	{ -61, 4 },
	{ -60, 18 },
}) do
	pineCluster(pt[1], pt[2], 0, 100 + i * 5)
end

-- East Opposite Bank organic 3-size clusters framing Waterfall gorge & Footbridge landing!
for i, pt in ipairs({
	{ 52, -17 },
	{ 58, -6 },
	{ 54, 16 },
	{ 58, 24 },
	{ 65, -10 },
	{ 65, 6 },
	{ 66, 20 },
}) do
	pineCluster(pt[1], pt[2], 0, 200 + i * 7, function(x, z)
		return x < 51.5 and z > 3 and z < 12.5
	end)
end

-- Foreground South Opposite Creek Bank rocks & staggered 3-size framing pines
for sx = -58, 64, 10 do
	if math.abs(sx + 3) > 8 then
		cliffFace("a16_cliff_creek_s", sx, -3.45, -1.1, 31.55, 10.2)
	end
end
for i, pt in ipairs({
	{ -50, 34.5 },
	{ -37, 35.8 },
	{ -22, 34.2 },
	{ 12, 34.4 },
	{ 25, 35.6 },
	{ 39, 34.8 },
	{ 54, 35.2 },
}) do
	pineCluster(pt[1], pt[2], -1.2, 300 + i * 4, function(x, _z)
		return math.abs(x + 3) < 9.5
	end)
end
-- Staggered shoreline seam-breaker rocks/moss flanking South Dock approach
for _, sm in
	{
		{ -10.4, 0, 17.6, 2.2 },
		{ -8.6, 0, 18.0, 1.7 },
		{ 2.6, 0, 17.8, 2.1 },
		{ 4.8, 0, 17.4, 1.6 },
		{ -11.6, -1.2, 31.8, 2.3 },
		{ 5.4, -1.2, 31.9, 2.2 },
	}
do
	prop("moss", sm[1], sm[2], sm[3], sm[4])
end
for _, fl in
	{
		{ "v84_flowers_gold", -18, -1.12, 33.0, 4.0, 2.6 },
		{ "v84_flowers_lavender", 12, -1.12, 33.2, 4.2, 2.6 },
		{ "v84_flowers_gold", 49.5, 0.07, 13.5, 4.0, 2.6 },
		{ "v84_flowers_lavender", 50.2, 0.07, 2.5, 3.8, 2.5 },
	}
do
	floorFx(fl[1], fl[2], fl[3], fl[4], fl[5], fl[6], -6, 0.04)
end

-- Wrap exposed East & West vertical faces of Meadow steps, Forge, Landing, and GateCourt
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
		{ 7.52, -0.05, 2.08, -19, -14 },
	}
do
	cliffSideFace("a16_w2_cliff_east", ef[1], ef[2], ef[3], ef[4], ef[5], Enum.NormalId.Right)
end
for _, wf in
	{
		{ -15.54, -0.05, 4.08, -37, -23 },
		{ -7.52, -0.05, 2.08, -19, -14 },
		{ -42.54, -0.05, 2.08, -20, -8 },
	}
do
	cliffSideFace("a16_w2_cliff_east", wf[1], wf[2], wf[3], wf[4], wf[5], Enum.NormalId.Left)
end
-- West-facing mossy cliff along East opposite bank tiled in 4-stud segments (zero horizontal stretch!)
for _, zseg in { { -10.0, 5.2 }, { 10.6, 34.6 } } do
	local z0 = zseg[1]
	while z0 < zseg[2] - 0.1 do
		local z1 = math.min(zseg[2], z0 + 4.0)
		cliffSideFace("a16_w2_cliff_east", 45.18, -3.45, 0.08, z0, z1, Enum.NormalId.Left)
		z0 = z1
	end
end
-- Mossy cliff framing north creek edge under EastBank where waterfall emerges + seal NE gap behind Guild
meadowBank("NorthEastGorgeCover", 35.0, 45.4, -22.0, -15.95, 0.0, Color3.fromRGB(212, 216, 232))
cliffFace("a16_cliff_creek_s", 40.2, -3.45, 0.08, -15.92, 10.6)
cliffFace("a16_cliff_creek_s", 48.0, -3.45, 0.08, -21.95, 6.2)
prop("a16_w2_pine", 42.4, 0, -17.6, 8.0, 0.55)
prop("a16_w2_pine", 46.2, 0, -17.0, 8.6, 0.55)
-- Seal south-facing Meadow east step corners so zero dark gray notches face the camera
for _, stepFace in
	{
		{ 42.0, -9.95, 2.2 },
		{ 39.5, -3.95, 3.2 },
		{ 37.5, 3.05, 1.4 },
		{ 35.5, 9.05, 3.2 },
	}
do
	cliffFace("a16_cliff_creek_s", stepFace[1], -3.45, 0.08, stepFace[2], stepFace[3])
end

-- Soft mossy rock edge bushes along Meadow east shoreline steps so corners blend organically
for _, pt in
	{
		{ 39.8, -6.5, 2.1 },
		{ 37.4, 2.2, 2.0 },
		{ 36.2, 4.2, 1.9 },
		{ 33.4, 12.2, 2.2 },
		{ 27.6, 15.4, 2.0 },
	}
do
	prop("moss", pt[1], 0, pt[2], pt[3])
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
local stairBrazierLights = {}
local landingLampLights = {}
for _, side in { -1, 1 } do
	for i = 1, 5 do
		prop(
			"a16_w2_pine",
			side * (14.5 + i * 2.8),
			0,
			-25 + math.sin(i * 3) * 3,
			5.5 + i % 3,
			0.55
		)
	end
	local base = side == -1 and -14.0 or 8.0
	cliffFace("a16_cliff_stair_l", base, -0.05, 4.08, -22.95, 3.0)
	cliffFace("a16_cliff_stair_s", base + 3.0, -0.05, 4.08, -22.95, 3.0)
	cliffFace("a16_cliff_stair_r", base + 6.0, -0.05, 4.08, -22.95, 3.0)
	prop("moss", side * 8.4, 0, -21.8, 2.0)
	prop("camp_banner", side * 8, 4, -27, 2.5, 0.65)
	prop("burning_bowl", side * 6, 0, -10, 2.8, 0.65)
	softGlow(side * 6, 2.8, -10, 6.2, 0.52)
	table.insert(
		stairBrazierLights,
		addLight(side * 6, 2.6, -10, Color3.fromRGB(255, 184, 108), 1.0, 16, "brazier")
	)
	prop("lamp_light", side * 6, 2, -17, 1.8, 0.65)
	softGlow(side * 6, 3.8, -17, 4.4, 0.54)
	table.insert(
		landingLampLights,
		addLight(side * 6, 4.2, -17, Color3.fromRGB(255, 206, 134), 0.8, 13, "lamp")
	)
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

-- Ancient ruined arches & ASYMMETRIC GateCourt details (break rigid symmetry!)
floorFx("v85_cast_shadow", -14.2, 4.05, -29.8, 6.6, 2.4, -8, 0.24)
sprite("v86_ruin_arch_l", -14.8, 3.8, -30.5, 6.4, false, 0, 7.4)
prop("moss", -13.0, 4.0, -29.6, 1.9)
prop("ivy", -11.4, 4.0, -23.1, 2.6)
prop("rubble", -12.6, 4.0, -27.2, 2.2)
floorFx("v85_cast_shadow", 15.4, 4.05, -29.8, 6.6, 2.4, -8, 0.24)
sprite("v86_ruin_arch_r", 14.8, 3.8, -30.5, 6.4, false, 0, 7.4)
prop("rubble", 12.2, 4.0, -29.4, 2.6)
prop("moss", 13.0, 4.0, -29.6, 1.6)
prop("moss", 10.6, 4.0, -24.4, 1.5)
-- Differentiated Dawn Sentinels: left holds halberd watch; right keeps warm lantern watch over approaching players
for _, side in { -1, 1 } do
	floorFx("v85_cast_shadow", side * 5.2 + 0.25, 4.05, -24.3, 3.0, 1.2, -8, 0.24)
	addLoopSprite("v86_gate_guard", side * 5.2, 3.9, -24.6, 3.6, 4.6, 1.5, true, 0, 0.55)
end
-- Ceremonial lantern glow beside right sentinel differentiates silhouettes cleanly
local guardLantern = sprite("v86_hanging_lantern", 6.5, 5.1, -24.5, 0.95, false, 0, 1.9)
table.insert(breezeSway, { im = guardLantern, amp = 2.5, freq = 2.0, phase = 1.4 })
softGlow(6.5, 5.6, -24.4, 3.6, 0.52)
addLight(6.5, 5.5, -24.2, Color3.fromRGB(255, 206, 128), 0.72, 12, "lamp")
-- Optional Batch 2 Gate Ruins Kit auto-loader (when art/v88/ef_prop_gate_ruins_kit_v01 exists)
if tiles.v86_ruin_ivy then
	sprite("v86_ruin_ivy", -11.8, 0.8, -22.8, 2.2, false, 0, 4.4)
end
if tiles.v86_ruin_blocks then
	prop("v86_ruin_blocks", 12.6, 4.0, -28.0, 4.0)
end
if tiles.v86_ruin_stele then
	prop("v86_ruin_stele", 11.2, 4.0, -25.4, 2.6)
	addLight(11.2, 4.8, -25.2, Color3.fromRGB(255, 196, 112), 0.55, 10, "lamp")
end
if tiles.v86_ruin_moss then
	prop("v86_ruin_moss", -9.8, 4.0, -23.8, 2.5)
end

-- A-016 intact Sun Gate (14x15 studs) with live Gemini Veo 8-frame portal glow behind crisp stone & gold
floorFx("v85_cast_shadow", 0.5, 4.05, -29.4, 14.0, 3.8, -8, 0.22)
local gateGlow = addLoopSprite("v85_loop_sun_gate", 0, 3.75, -30.05, 14, 15, 10, false, 0.58)
sprite("a16_gate_stone", 0, 3.75, -30.0, 14, false, 0, 15)
local ring = sprite("a16_gate_gold", 0, 3.75, -29.95, 14, false, 0, 15)
local gateWash = softGlow(0, 7.2, -29.2, 9.0, 0.62)
local gatePointLight = addLight(0, 7.6, -28.8, Color3.fromRGB(255, 222, 140), 0.85, 22)

-- Cracked-sun stone inlays driving the sequential Ready light cascade (Foot -> Landing -> Upper -> Gate)
local lowerGlyphDim = floorFx("v86_stair_glyph_dim", 0, 0.05, -9.2, 7.0, 2.0, -7, 0.14)
local lowerGlyphLit = floorFx("v86_stair_glyph_lit", 0, 0.06, -9.2, 7.0, 2.0, -6, 1.0)
local landingSunDim = floorFx("v86_cracked_sun_inlay", 0, 2.04, -16.5, 10.0, 5.0, -7, 0.10)
local landingSunLit = floorFx("v86_cracked_sun_lit", 0, 2.05, -16.5, 10.0, 5.0, -6, 1.0)
local upperGlyphDim = floorFx("v86_stair_glyph_dim", 0, 4.04, -23.6, 7.0, 2.0, -7, 0.14)
local upperGlyphLit = floorFx("v86_stair_glyph_lit", 0, 4.05, -23.6, 7.0, 2.0, -6, 1.0)
local _keepDims = { lowerGlyphDim, landingSunDim, upperGlyphDim }
local _ = _keepDims

-- 4-Rune Ready Circle on GateCourt directly before the Sun Gate (pure visual read of Count/Total/Deadline)
local readyCircle = flat("ready_ring", 0, 4.05, -26.8, 9.4, 9.4)
readyCircle.ImageTransparency = 0.55
readyCircle.ImageColor3 = Color3.fromRGB(244, 206, 126)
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
gateSignFrame.BackgroundColor3 = Color3.fromRGB(20, 28, 48)
gateSignFrame.BackgroundTransparency = 0.16
gateSignFrame.BorderColor3 = Color3.fromRGB(218, 178, 102)
gateSignFrame.BorderSizePixel = 2
gateSignFrame.Parent = gateSignGui
local gateSignText = Instance.new("TextLabel")
gateSignText.Size = UDim2.fromScale(1, 1)
gateSignText.BackgroundTransparency = 1
gateSignText.Font = Enum.Font.RobotoMono
gateSignText.TextScaled = true
gateSignText.TextColor3 = Color3.fromRGB(255, 228, 162)
gateSignText.Text = "SUN GATE  READY 0/1"
gateSignText.Parent = gateSignFrame

-- Subtle dawn motes rising inside Sun Gate arch
local gateMotes = {}
for i = 1, 6 do
	local im, a = sprite("ember_spark", (i - 3.5) * 0.85, 5, -29.92, 0.30, false, 0.55)
	im.ImageColor3 = Color3.fromRGB(255, 232, 164)
	gateMotes[i] = { im = im, a = a, idx = i }
end

-- Hearth, Amber Tree (live Gemini Veo 8-frame swaying canopy!) & Cozy Traveler Gathering Spot
prop("hearth_base", -11, 0, -4, 4)
local flame = sprite("fire", -11, 1.4, -3.85, 3)
local firelight = softGlow(-11, 2.2, -4, 8.8, 0.42)
local hearthLight = addLight(-11, 2.3, -4, Color3.fromRGB(255, 184, 104), 1.55, 23)
-- Motivated warm amber ground bounce onto sun mosaic, log bench, traveler boots & Amber Tree roots
floorFx("v86_warm_bounce", -11.2, 0.05, -4.5, 10.5, 8.5, -5, 0.34)
floorFx("v86_warm_bounce", -13.3, 0.05, -6.0, 6.4, 4.6, -5, 0.42)
floorFx("v86_warm_bounce", -15.4, 0.05, -7.4, 5.8, 4.2, -5, 0.46)
floorFx("v85_cast_shadow", -15.3, 0.05, -7.5, 11.2, 3.6, -8, 0.22)
sprite("a16_tree_trunk", -16, -0.25, -8.0, 12, false, 0, 11)
addLoopSprite("v85_loop_amber_tree", -16, -0.25, -7.95, 12, 11, 8, true, 0, 0.45)
-- Swaying warm lanterns hanging from Amber Tree boughs
for _, hl in { { -18.5, 2.8, -7.2 }, { -13.2, 2.6, -7.3 } } do
	local lim = sprite("v86_hanging_lantern", hl[1], hl[2], hl[3], 1.1, false, 0, 2.2)
	table.insert(breezeSway, { im = lim, amp = 3.0, freq = 1.9, phase = hl[1] * 0.6 })
	addLight(hl[1], hl[2] + 0.5, hl[3], Color3.fromRGB(255, 202, 112), 0.72, 12, "lamp")
end
-- Animated hooded village traveler warming hands on mossy log bench beside Hearth (clear of trunk)
floorFx("v85_cast_shadow", -13.3, 0.05, -4.7, 5.4, 2.2, -8, 0.24)
addLoopSprite("v86_traveler", -13.6, -0.05, -5.0, 6.0, 4.5, 2.2, true, 0, 0.50)
prop("moss", -15.5, 0.0, -4.8, 1.4)
-- Relocated camp tent cleanly into west forest meadow pocket (zero clash with Forge stairs/wall)
floorFx("v85_cast_shadow", -40.8, 0.05, -2.0, 6.8, 2.4, -8, 0.24)
sprite("a16_w2_camp_tent", -41.4, -0.15, -2.4, 6.8, true, 0, 5.8, 0.58)
prop("barrel", -18, 0, -6, 2)

-- Autumn leaf carpets matching the amber tree palette
for _, lc in
	{
		{ -16.0, 0.07, -7.8, 8.8, 6.0, 0.08 },
		{ -19.5, 0.07, -5.2, 5.8, 4.2, 0.16 },
		{ -13.2, 0.07, -6.2, 5.2, 3.8, 0.20 },
		{ -23.6, 0.07, -1.8, 5.6, 4.0, 0.20 },
	}
do
	floorFx("v84_leaf_carpet", lc[1], lc[2], lc[3], lc[4], lc[5], -6, lc[6])
end

-- Muted pastel wildflower tufts matching emberfall.png (keep main cobble corridor open!)
for _, fl in
	{
		{ "v84_flowers_gold", -19.5, 0.07, 12.2, 4.2, 2.8 },
		{ "v84_flowers_lavender", -12.5, 0.07, 14.0, 4.0, 2.6 },
		{ "v84_flowers_gold", -26.5, 0.07, 12.5, 4.4, 2.9 },
		{ "v84_flowers_lavender", 10.5, 0.07, 12.0, 4.2, 2.7 },
		{ "v84_flowers_gold", 15.8, 0.07, 13.6, 4.0, 2.6 },
		{ "v84_flowers_lavender", 24.5, 0.07, 11.4, 4.4, 2.8 },
		{ "v84_flowers_gold", 31.2, 0.07, -2.5, 4.0, 2.6 },
		{ "v84_flowers_lavender", 35.8, 0.07, -7.8, 4.2, 2.8 },
		{ "v84_flowers_gold", 14.5, 0.07, -6.5, 3.8, 2.5 },
		{ "v84_flowers_lavender", 18.2, 0.07, -3.0, 3.8, 2.5 },
		{ "v84_flowers_gold", -25.2, 0.07, 2.6, 4.0, 2.6 },
		{ "v84_flowers_lavender", -10.8, 0.07, 10.2, 3.6, 2.4 },
	}
do
	floorFx(fl[1], fl[2], fl[3], fl[4], fl[5], fl[6], -6, 0.04)
end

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

-- Wave 2 Forge Pavilion (consistent directional SE cast shadow + living Blacksmith activity)
floorFx("v85_cast_shadow", -32.2, 2.05, -14.3, 16.8, 4.8, -8, 0.24)
sprite("a16_w2_forge_pavilion", -33, 1.85, -15.2, 17, true, 0, 14, 0.58)
floorFx("v86_warm_bounce", -33.0, 2.04, -12.6, 9.2, 6.4, -5, 0.34)
softGlow(-33, 4.2, -14.2, 7.6, 0.48)
addLight(-33, 4.5, -14.0, Color3.fromRGB(255, 166, 92), 1.35, 19, "forge")
-- Animated Blacksmith hammering glowing ingot right inside the furnace glow
floorFx("v85_cast_shadow", -32.5, 2.05, -12.3, 4.4, 1.8, -8, 0.26)
local smithIm = sprite("v86_blacksmith", -32.8, 1.95, -12.6, 6.0, true, 0, 5.0, 0.52)
for i = #motion, 1, -1 do
	if motion[i][1] == smithIm then
		table.remove(motion, i)
	end
end
local forgeImpactLight = addLight(-32.8, 3.1, -12.1, Color3.fromRGB(255, 214, 128), 0.1, 14)
-- 3D spatial metallic hammer clang synced strictly to strike frame 3 (verified local engine sound)
local anvilSoundPart = Instance.new("Part")
anvilSoundPart.Name = "AnvilAudioAnchor"
anvilSoundPart.Anchored = true
anvilSoundPart.Transparency = 1
anvilSoundPart.CanCollide = false
anvilSoundPart.CanQuery = false
anvilSoundPart.CanTouch = false
anvilSoundPart.Position = pos(-32.8, 3.0, -12.6)
anvilSoundPart.Parent = world
local anvilClang = Instance.new("Sound")
anvilClang.SoundId = "rbxasset://sounds/volume_slider.ogg"
anvilClang.PlaybackSpeed = 2.15
anvilClang.Volume = 0.28
anvilClang.RollOffMaxDistance = 26
anvilClang.RollOffMinDistance = 4
anvilClang.Parent = anvilSoundPart
local anvilSparks = {}
for i = 1, 6 do
	local im, a = sprite("ember_spark", -32.8, 3.0, -12.3, 0.34, false, 1)
	im.ImageColor3 = Color3.fromRGB(255, 232, 142)
	anvilSparks[i] = { im = im, a = a, idx = i }
end
-- Organized Forge west supply lane (coal cart, firewood, tool rack, sack)
prop("tool_rack", -39.6, 2, -14.0, 3.6)
floorFx("v85_cast_shadow", -39.0, 2.04, -10.3, 4.4, 1.8, -8, 0.24)
sprite("v86_coal_cart", -39.4, 1.9, -10.6, 4.2, true, 0, 3.1, 0.56)
floorFx("v85_cast_shadow", -40.5, 2.04, -12.2, 3.2, 1.2, -8, 0.22)
sprite("v86_firewood", -40.8, 1.95, -12.4, 3.2, true, 0, 2.1, 0.56)
prop("sack", -37.2, 2, -10.0, 2.4)

local forgeMotes = {}
for i = 1, 6 do
	local im, a = sprite("ember_spark", -33, 3.6, -14.1, 0.28, false, 0.6)
	im.ImageColor3 = Color3.fromRGB(255, 198, 108)
	forgeMotes[i] = { im = im, a = a, idx = i }
end

-- Training yard (upgraded cleanly with Batch 2 harmonized kit & living Trainee NPC when packed!)
local dummyIm
if tiles.v86_target_dummy then
	dummyIm = prop("v86_target_dummy", -34.2, 0, 6.0, 3.4)
else
	dummyIm = prop("training_dummy", -34, 0, 6, 4)
end
if tiles.v86_backstop then
	floorFx("v85_cast_shadow", -37.2, 0.04, 6.2, 4.6, 1.8, -8, 0.24)
	sprite("v86_backstop", -37.5, -0.05, 6.0, 4.2, true, 0, 3.1, 0.56)
end
if tiles.v86_fence then
	for _, fx in { -36.5, -32.8, -29.0 } do
		prop("v86_fence", fx, 0, 11.4, 3.6)
	end
else
	for i = 1, 4 do
		prop("camp_parapet", -43 + i * 4, 0, 12, 4)
	end
end
-- Haul-track storytelling props linking Forge stairs (-33,-4) directly to Training Yard (-34,6)
prop("barrel", -30.2, 0, -2.0, 1.9)
prop("sack", -30.6, 0, -0.4, 1.9)
prop("moss", -36.8, 0, -4.6, 1.8)
prop("moss", -29.4, 0, -4.4, 1.7)
prop("tool_rack", -39, 0, 5, 4)
prop("supply_crate", -40, 0, 9, 3.2)
-- Living Village Trainee practicing bow left toward target; steps cleanly aside when Hero enters Range!
local traineeIm, traineeAnchor = nil, nil
if tiles.v86_trainee then
	floorFx("v85_cast_shadow", -30.6, 0.04, 6.2, 2.8, 1.2, -8, 0.24)
	traineeIm, traineeAnchor = sprite("v86_trainee", -30.8, -0.05, 6.0, 4.0, true, 0, 4.5, 0.55)
	for i = #motion, 1, -1 do
		if motion[i][1] == traineeIm then
			table.remove(motion, i)
		end
	end
end
local dummySparks = {}
for i = 1, 3 do
	local im, a = sprite("ember_spark", -34, 2.2, 6.2, 0.42, false, 1)
	im.ImageColor3 = Color3.fromRGB(255, 226, 130)
	dummySparks[i] = { im = im, a = a, idx = i }
end

-- Wave 2 Guild Hall (consistent directional SE cast shadow + seam-breaker foundation tufts)
floorFx("v85_cast_shadow", 26.8, 0.05, -14.4, 18.8, 5.2, -8, 0.24)
sprite("a16_w2_guild_hall", 26, -0.2, -15.5, 19, true, 0, 15, 0.58)
prop("moss", 19.2, 0.0, -14.2, 1.6)
prop("grass", 33.4, 0.0, -14.2, 1.5)
softGlow(23.5, 3.2, -14.2, 3.8, 0.58)
softGlow(28.5, 3.2, -14.2, 3.8, 0.58)
addLight(26, 3.2, -13.6, Color3.fromRGB(255, 206, 138), 0.85, 15, "lamp")
prop("r_records", 21.0, 0, -12.6, 3.6)
prop("r_desk", 31, 0, -12, 6)
prop("camp_banner", 18, 0, -13, 2, 0.65)

-- Outfitter Shop (upgraded to full Batch 2 back-room tailor shop + warm window + seam-breakers!)
floorFx("v85_cast_shadow", 20.6, 0.05, 6.4, 11.8, 3.6, -8, 0.24)
if tiles.v86_outfitter_shop then
	sprite("v86_outfitter_shop", 20, -0.25, 5.8, 11.2, true, 0, 9.2, 0.58)
	sprite("wardrobe", 22.8, -0.05, 6.25, 2.6, false, 0)
	softGlow(19.6, 2.2, 6.2, 4.2, 0.52)
else
	sprite("a16_outfitter_posts", 20, -0.25, 6.0, 11, false, 0, 9)
	sprite("wardrobe", 22.4, -0.05, 5.78, 3.3, false, 0)
	sprite("a16_outfitter_awning", 20, -0.25, 6.20, 11, true, 0, 9, 0.58)
end
prop("lamp_light", 16.0, 0, 6.6, 1.8, 0.65)
softGlow(16.0, 2.0, 6.6, 4.4, 0.54)
addLight(16.0, 2.5, 6.6, Color3.fromRGB(255, 206, 138), 0.85, 13, "lamp")
prop("books", 18, 0, 6.4, 2)
prop("barrel", 14.8, 0, 7.1, 2)
prop("moss", 17.2, 0, 7.8, 1.6)
prop("grass", 24.4, 0, 7.2, 1.6)
prop("moss", 21.0, 0, 8.2, 1.5)
-- Auto-load Merchant NPC when ef_npc_merchant_v01 is packed
local merchantIm = nil
if tiles.v86_merchant then
	floorFx("v85_cast_shadow", 18.6, 0.04, 7.8, 2.8, 1.2, -8, 0.24)
	merchantIm = addLoopSprite("v86_merchant", 18.4, -0.05, 7.6, 4.0, 4.5, 2.0, true, 0, 0.55)
end
-- Auto-load Plaza Emblem medallion when ef_floor_plaza_emblem_v01 is packed
local plazaEmblemLit = nil
if tiles.v86_plaza_emblem_dim and tiles.v86_plaza_emblem_lit then
	floorFx("v86_plaza_emblem_dim", -1.5, 0.045, -1.2, 12.0, 7.0, -7, 0.26)
	plazaEmblemLit = floorFx("v86_plaza_emblem_lit", -1.5, 0.05, -1.2, 12.0, 7.0, -6, 1.0)
end
-- Auto-load moored Dock Rowboat when ef_prop_rowboat_v01 is packed
local rowboatIm, rowboatAnchor = nil, nil
if tiles.v86_rowboat then
	rowboatIm, rowboatAnchor = sprite("v86_rowboat", 2.2, -3.25, 29.0, 5.2, false, 0, 3.1)
end

-- Wave 2 Dock Bell post + Dock pier shadow cast onto turquoise creek water
floorFx("v85_cast_shadow", -2.4, -3.34, 27.0, 14.2, 9.2, -52, 0.26)
floorFx("v85_cast_shadow", -4.2, -1.95, 24.3, 4.6, 1.8, -8, 0.24)
local dockBellIm = sprite("a16_w2_dock_bell", -4.6, -2.1, 24.0, 5.2, false, 0, 6.1)
local bellRippleIm, bellRipplePart = flat("ready_ring", -3, -3.32, 28.4, 4.0, 4.0)
bellRippleIm.ImageTransparency = 1
bellRippleIm.ImageColor3 = Color3.fromRGB(196, 242, 250)

-- Wave 2 Arched Footbridge bridging solid land <-> EastBank + crisp arch shadow on turquoise water
floorFx("v85_cast_shadow", 40.3, -3.34, 8.6, 12.2, 5.4, -52, 0.26)
sprite("a16_w2_footbridge", 40, -1.65, 7.4, 13.8, false, 0, 8.0)
softGlow(35.1, 2.1, 7.6, 3.6, 0.58)
softGlow(44.9, 2.1, 7.6, 3.6, 0.58)
addLight(35.1, 2.5, 7.6, Color3.fromRGB(255, 206, 138), 0.7, 11, "lamp")
addLight(44.9, 2.5, 7.6, Color3.fromRGB(255, 206, 138), 0.7, 11, "lamp")

-- Live Gemini Veo 8-frame East Waterfall nestled cleanly into EastBank cliff gorge
addLoopSprite("v85_loop_waterfall", 45.4, -3.4, -10.8, 8.8, 15.0, 10, false, 0)
-- Subtle cohesive pine flank covering the east side of the waterfall cliff
prop("a16_w2_pine", 48.8, 0, -13.8, 8.4, 0.55)
prop("a16_w2_pine", 48.5, 0, -7.8, 7.6, 0.55)

-- Tiny gentle warm fireflies (subtle storybook atmosphere)
local fireflies = {}
for i = 1, 10 do
	local pts = {
		{ -16, 1.8, -7 },
		{ -12, 1.4, 12 },
		{ 12, 1.5, 11 },
		{ 25, 1.5, 10 },
		{ 34, 1.7, -4 },
	}
	local pt = pts[((i - 1) % #pts) + 1]
	local fim, fa = sprite("v84_firefly", pt[1], pt[2], pt[3], 0.42, false, 0.35)
	table.insert(fireflies, {
		im = fim,
		a = fa,
		bx = pt[1],
		by = pt[2],
		bz = pt[3],
		phase = i * 1.91,
		rad = 1.5 + (i % 3) * 0.5,
	})
end

-- Relay trial island props (kept intact)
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
for i = 1, 18 do
	local im, a = sprite("ember_spark", 0, 0, 0, 0.26)
	motes[i] = { im, a }
end

local heroes = {}
local function hero(p, root)
	local art, a, gui = sprite("front", 0, 0, 0, 4.65)
	gui.AlwaysOnTop = false
	local shadow = flat("shade", 0, 0, 0, 3.1, 1.35)
	local footRing, footRingPart = flat("v86_hero_ring", 0, 0, 0, 2.8, 1.4)
	footRing.ImageColor3 = if p == me
		then Color3.fromRGB(140, 232, 255)
		else Color3.fromRGB(255, 234, 178)
	footRing.ImageTransparency = 0.24
	local info = {
		art = art,
		anchor = a,
		shadow = shadow.Parent.Parent.Parent,
		footRing = footRingPart,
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
		if h.footRing then
			h.footRing:Destroy()
		end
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
	f.TextColor3 = Color3.fromRGB(255, 224, 158)
	f.BackgroundColor3 = Color3.fromRGB(20, 28, 48)
	f.BackgroundTransparency = 0.14
	f.BorderColor3 = Color3.fromRGB(168, 128, 74)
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
local camNorthBias = -3.8
local readyWave = 0
local lastSmithPhase = -1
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
	cam.FieldOfView = arena and 26 or 23
	local disableBias = world:GetAttribute("DisableSpawnBias") == true
	local myVel = root.AssemblyLinearVelocity
	local mySpeed = Vector3.new(myVel.X, 0, myVel.Z).Magnitude
	local distFromSpawn = Vector2.new(v.X + 1.5, v.Z - 3.2).Magnitude
	local biasTarget = (not disableBias and not arena and distFromSpawn < 5.0 and mySpeed < 1.0)
			and -4.8
		or 0
	camNorthBias += (biasTarget - camNorthBias) * (1 - math.exp(-dt * 4.5))
	if disableBias then
		camNorthBias = 0
	end
	local gateShift = v.Z < -18 and -2.5 or 0
	-- Tightened camera bounds guarantee zero exposed map border from any walkable tile
	local focus = arena and pos(0, 0, -110)
		or pos(
			math.clamp(v.X, -20, 20),
			math.clamp(v.Y - 3, -2, 4),
			math.clamp(v.Z - 6 + gateShift + camNorthBias, -26.5, 10)
		)
	if not camAt or (camAt - focus).Magnitude > 42 then
		camAt = focus
	end
	camAt = camAt:Lerp(focus, 1 - math.exp(-dt * 8))
	local zoom = math.max(1, 1.26 * cam.ViewportSize.Y / cam.ViewportSize.X)
	cam.CFrame = CFrame.lookAt(camAt + Vector3.new(0, 68, 62) * zoom, camAt)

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
			local groundPos = floor and floor.Position + Vector3.new(0, 0.1, 0) or foot
			h.shadow.CFrame = CFrame.new(groundPos)
			if h.footRing then
				h.footRing.CFrame = CFrame.new(groundPos + Vector3.new(0, 0.03, 0))
			end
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

	local profile = activeProfile
	local heated = t - (world:GetAttribute("Fire") or 0) < 15
	local forged = t - (world:GetAttribute("Workshop") or 0) < 20
	local dockElapsed = t - (world:GetAttribute("Dock") or -10)
	local start = world:GetAttribute("Start") or 0
	local deadline = world:GetAttribute("Deadline") or 0
	local n = world:GetAttribute("Count") or 0
	local total = world:GetAttribute("Total") or 1
	local ready = me:GetAttribute("Ready")

	-- Adaptive Graphics #62 (M-001): PAUSE all decorative Camp loops when player is outside Camp!
	if not arena then
		local tickId = math.floor(t * profile.envHz)
		if tickId ~= lastFrame then
			lastFrame = tickId
			for _, a in motion do
				frame(a[1], a[2], 1 + math.floor(tickId + a[3]) % #tiles[a[2]])
			end
		end
		for _, lp in ipairs(loopMotion) do
			local scaledFps = math.max(2, math.round(lp.fps * profile.loopScale))
			local lt = math.floor(t * scaledFps)
			if lt ~= lp.last then
				lp.last = lt
				frame(lp.im, lp.key, 1 + lt % #tiles[lp.key])
			end
		end
	end

	local hideHud = world:GetAttribute("HideHud") == true
	ring.ImageTransparency = 0
	local gateIdle = math.sin(t * 1.8) * 0.05
	local gatePulse = math.sin(t * 6.5) * 0.07

	-- Sequential Ready light cascade: Foot -> Landing cracked-sun -> Upper -> Sun Gate (reverses cleanly on Cancel!)
	local readyTarget = (n > 0 or deadline > 0) and 1 or 0
	local waveRate = if readyTarget > readyWave then 0.85 else -1.0
	readyWave = math.clamp(readyWave + waveRate * math.max(dt, 1 / 24), 0, 1)
	local seg1 = math.clamp(readyWave / 0.30, 0, 1)
	local seg2 = math.clamp((readyWave - 0.25) / 0.30, 0, 1)
	local seg3 = math.clamp((readyWave - 0.50) / 0.30, 0, 1)
	local seg4 = math.clamp((readyWave - 0.72) / 0.28, 0, 1)

	lowerGlyphLit.ImageTransparency = 1 - seg1 * 0.92
	landingSunLit.ImageTransparency = 1 - seg2 * 0.92
	upperGlyphLit.ImageTransparency = 1 - seg3 * 0.92
	for _, bl in ipairs(stairBrazierLights) do
		bl.Brightness = 1.0 + seg1 * 0.75 + math.sin(t * 4.5) * 0.1
	end
	for _, ll in ipairs(landingLampLights) do
		ll.Brightness = 0.8 + seg2 * 0.70 + math.sin(t * 4.0) * 0.08
	end

	if deadline > 0 then
		gateGlow.ImageTransparency = math.clamp(0.02 + math.abs(gatePulse), 0, 0.22)
		gateWash.ImageTransparency = 0.32 + math.abs(gatePulse)
		gatePointLight.Brightness = 2.1 + math.sin(t * 7) * 0.35
	else
		gateGlow.ImageTransparency = math.clamp(0.62 - seg4 * 0.56 + gateIdle, 0.04, 0.72)
		gateWash.ImageTransparency = math.clamp(0.68 - seg4 * 0.30 + gateIdle * 0.5, 0.28, 0.80)
		gatePointLight.Brightness = 0.85 + seg4 * 1.25 + math.sin(t * 2.2) * 0.12
	end

	readyCircle.ImageTransparency = if deadline > 0
		then 0.12 + math.abs(gatePulse)
		else math.clamp(0.58 - seg3 * 0.38, 0.14, 0.65)
	for i, runeImg in ipairs(gateRunes) do
		local isLit = i <= n
		if isLit then
			runeImg.ImageTransparency = math.clamp(
				(if deadline > 0 then math.abs(gatePulse) * 0.35 else 0.04) + (1 - seg3) * 0.5,
				0,
				0.9
			)
			runeImg.ImageColor3 = Color3.fromRGB(255, 224, 126)
		else
			runeImg.ImageTransparency = 0.70
			runeImg.ImageColor3 = Color3.fromRGB(165, 178, 204)
		end
	end

	gateSignGui.Enabled = not hideHud
		and not arena
		and (v.Z < -12 or n > 0 or deadline > 0 or start > 0)
	if deadline > 0 then
		gateSignText.Text = string.format("ENTERING IN %ds", math.max(0, math.ceil(deadline - t)))
	elseif start > 0 then
		gateSignText.Text = "RELAY IN PROGRESS"
	else
		gateSignText.Text = string.format("SUN GATE  READY %d/%d", n, total)
	end

	if not arena then
		for _, gm in ipairs(gateMotes) do
			local speed = if deadline > 0 then 0.9 elseif n > 0 then 0.58 else 0.32
			local u = (t * speed + gm.idx * 0.31) % 1
			gm.a.Position = Vector3.new(
				(gm.idx - 3.5) * 0.82 + math.sin(t * 2 + gm.idx) * 0.35,
				4.6 + u * 6.8,
				-29.88
			)
			gm.im.ImageTransparency = if n > 0 or deadline > 0 then u * 0.75 else 0.40 + u * 0.60
		end
	end

	if arena then
		-- M-001: keep Camp lights & decorative particles off while fighting in Arena
		for _, wl in ipairs(worldLights) do
			wl.light.Enabled = false
		end
		hearthLight.Enabled = false
		gatePointLight.Enabled = false
		forgeImpactLight.Enabled = false
		for _, ff in ipairs(fireflies) do
			ff.im.ImageTransparency = 1
		end
		for _, m in motes do
			m[1].ImageTransparency = 1
		end
		for _, fm in ipairs(forgeMotes) do
			fm.im.ImageTransparency = 1
		end
		for _, asp in ipairs(anvilSparks) do
			asp.im.ImageTransparency = 1
		end
		for _, gm in ipairs(gateMotes) do
			gm.im.ImageTransparency = 1
		end
	else
		hearthLight.Enabled = true
		gatePointLight.Enabled = true
		forgeImpactLight.Enabled = true
		water.Parent.Parent.Brightness = 0.96 + 0.04 * math.sin(t * 0.9)
		for _, a in lamps do
			local boost = forged and -0.14 or 0
			a.im.ImageTransparency =
				math.clamp(a.base + boost + 0.06 * math.sin(t * 4.5 + a.phase), 0.15, 0.9)
		end
		for _, wl in ipairs(worldLights) do
			local dist = math.sqrt((v.X - wl.x) ^ 2 + (v.Z - wl.z) ^ 2)
			local inRange = dist <= profile.lightCull
			wl.light.Enabled = inRange
			if inRange then
				local boost = if (wl.group == "forge" or wl.group == "lamp") and forged
					then 1.35
					else 1.0
				wl.light.Brightness = wl.base * boost + math.sin(t * 4.2 + wl.phase) * 0.12
			end
		end
		hearthLight.Brightness = (heated and 2.1 or 1.25) + math.sin(t * 7.2) * 0.15
		hearthLight.Range = heated and 24 or 20
		firelight.ImageTransparency = (heated and 0.28 or 0.48) + 0.06 * math.sin(t * 7.5)
		flame.Size = UDim2.fromScale(1, heated and 1.35 or 1)

		for _, sw in ipairs(breezeSway) do
			sw.im.Rotation = math.sin(t * sw.freq + sw.phase) * sw.amp
		end

		local maxFireflies = if profile.hideSecondary
			then 0
			else math.ceil(#fireflies * profile.particles)
		for i, ff in ipairs(fireflies) do
			if i <= maxFireflies then
				ff.a.Position = Vector3.new(
					ff.bx + math.sin(t * 0.68 + ff.phase) * ff.rad,
					ff.by + math.sin(t * 1.25 + ff.phase * 1.4) * 0.45,
					ff.bz + math.cos(t * 0.60 + ff.phase) * (ff.rad * 0.7)
				)
				ff.im.ImageTransparency = 0.30 + math.abs(math.sin(t * 1.8 + ff.phase)) * 0.55
			else
				ff.im.ImageTransparency = 1
			end
		end

		local maxMotes = math.ceil(#motes * profile.particles)
		for i, m in motes do
			if i <= maxMotes then
				local u = (t * 0.46 + i * 0.618) % 1
				local x = i % 3 == 0 and 0 or i % 2 == 0 and -6 or 6
				local z = x == 0 and -4 or -10
				if x == 0 then
					x = -11
				end
				m[2].Position = Vector3.new(
					x + math.sin(i + u * 4) * 1.25,
					(x == -11 and 3 or 5) + u * (heated and 6.5 or 3.8),
					z + 0.25
				)
				m[1].ImageTransparency = u
			else
				m[1].ImageTransparency = 1
			end
		end

		-- Synchronized 2.0s Blacksmith hammer cycle: raise -> strike -> sparks+flash+clang -> cool
		local sPhase = (t % 2.0) / 2.0
		local sIdx = if sPhase < 0.45
			then 1
			elseif sPhase < 0.60 then 2
			elseif sPhase < 0.78 then 3
			else 4
		frame(smithIm, "v86_blacksmith", sIdx)
		if sIdx == 3 and lastSmithPhase ~= 3 then
			anvilClang:Play()
		end
		lastSmithPhase = sIdx
		if sIdx == 3 then
			local sp = (sPhase - 0.60) / 0.18
			forgeImpactLight.Brightness = (1 - sp) * 2.6
			local maxAsp = math.ceil(#anvilSparks * profile.particles)
			for i, asp in ipairs(anvilSparks) do
				if i <= maxAsp then
					local ang = asp.idx * 1.05 - 0.4
					asp.a.Position = Vector3.new(
						-32.8 + math.cos(ang) * (0.4 + sp * 2.5),
						3.0 + math.sin(ang) * (0.5 + sp * 1.9) - sp * sp * 1.2,
						-12.3
					)
					asp.im.ImageTransparency = sp * 0.9
				else
					asp.im.ImageTransparency = 1
				end
			end
		elseif sIdx == 4 then
			local cool = 1 - (sPhase - 0.78) / 0.22
			forgeImpactLight.Brightness = cool * 0.75
			for _, asp in ipairs(anvilSparks) do
				asp.im.ImageTransparency = 1
			end
		else
			forgeImpactLight.Brightness = 0.08
			for _, asp in ipairs(anvilSparks) do
				asp.im.ImageTransparency = 1
			end
		end

		local maxFm = math.ceil(#forgeMotes * profile.particles)
		for i, fm in ipairs(forgeMotes) do
			if i <= maxFm then
				local u = (t * (forged and 0.8 or 0.42) + fm.idx * 0.29) % 1
				fm.a.Position = Vector3.new(
					-33 + math.sin(t * 2.4 + fm.idx * 1.7) * 2.0,
					3.2 + u * (forged and 5.8 or 3.6),
					-14.0
				)
				fm.im.ImageTransparency = if forged then u * 0.8 else 0.32 + u * 0.68
			else
				fm.im.ImageTransparency = 1
			end
		end

		-- Trainee recruit practices left toward target and cleanly steps back when Hero enters Range!
		if traineeIm and traineeAnchor then
			local heroInRange = math.abs(v.X + 34) < 5.5 and math.abs(v.Z - 6) < 4.5
			local targetX = heroInRange and -27.2 or -30.8
			traineeAnchor.Position =
				traineeAnchor.Position:Lerp(Vector3.new(targetX, 0.14, 6.0), 0.18)
			if heroInRange then
				frame(traineeIm, "v86_trainee", 4)
			else
				local tp = (t % 2.8) / 2.8
				local tf = if tp < 0.35 then 1 elseif tp < 0.65 then 2 elseif tp < 0.82 then 3 else 4
				frame(traineeIm, "v86_trainee", tf)
			end
		end
		if merchantIm and math.abs(v.X - 20) < 6 and math.abs(v.Z - 6) < 6 then
			frame(merchantIm, "v86_merchant", 4)
		end
		if plazaEmblemLit then
			local progressLit = if n > 0 or deadline > 0 or heated then 0.32 else 0.92
			plazaEmblemLit.ImageTransparency = progressLit
		end
		if rowboatIm and rowboatAnchor then
			local bellBoost = (dockElapsed >= 0 and dockElapsed < 3.0)
					and (1 - dockElapsed / 3.0) * 0.32
				or 0
			rowboatAnchor.Position =
				Vector3.new(2.2, -3.06 + math.sin(t * 2.1) * (0.08 + bellBoost), 29.0)
			rowboatIm.Rotation = math.sin(t * 1.6) * (2.2 + bellBoost * 10)
		end
	end

	if dockElapsed >= 0 and dockElapsed < 3.0 then
		local decay = 1 - dockElapsed / 3.0
		dockBellIm.Rotation = decay * math.sin(t * 9) * 8
		local ru = (dockElapsed / 1.5) % 1
		local sz = 4.0 + ru * 9.5
		bellRipplePart.Size = Vector3.new(sz, 0.02, sz)
		bellRippleIm.ImageTransparency = 0.25 + ru * 0.75
	else
		dockBellIm.Rotation = 0
		bellRippleIm.ImageTransparency = 1
	end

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
	heading.Visible = not hideHud and (arena or ready or n > 0 or nearby == "Gate" or v.Z > -10)
	guide.Visible = false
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
	note.Visible = not hideHud and noticeUntil > t
	use.Visible = not hideHud
		and (arena or ready or nearby ~= nil and (nearby ~= "Gate" or start == 0))
	extra.Visible = not hideHud and (nearby == "Range" and not arena)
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
