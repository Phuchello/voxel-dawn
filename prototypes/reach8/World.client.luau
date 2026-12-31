local P = game:GetService("Players")
local R = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local me = P.LocalPlayer

-- Adaptive Graphics #62 (M-001 contract from origin/main @ 55065e1):
-- READ ONLY LocalPlayer:GetAttribute("VDGraphicsTier") or "Medium".
-- Never write VDGraphicsTier here, never send it to the server, zero parallel FPS monitors.
local TIER_PROFILES = {
	Low = {
		maxLights = 3,
		lightRange = 36,
		particles = 0.20,
		cullDist = 52,
		hideSecondary = true,
		loopScale = 0.50,
	},
	Medium = {
		maxLights = 6,
		lightRange = 48,
		particles = 0.55,
		cullDist = 70,
		hideSecondary = false,
		loopScale = 0.75,
	},
	High = {
		maxLights = 10,
		lightRange = 68,
		particles = 1.00,
		cullDist = 96,
		hideSecondary = false,
		loopScale = 1.00,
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

-- V9 moody twilight lighting: warm sanctuary in the endless night (NO Bloom)
Lighting.ClockTime = 0
Lighting.FogColor = Color3.fromRGB(28, 38, 66)
Lighting.FogStart = 115
Lighting.FogEnd = 340
Lighting.Ambient = Color3.fromRGB(68, 78, 114)
Lighting.OutdoorAmbient = Color3.fromRGB(58, 70, 104)
Lighting.Brightness = 1

for _, oldFx in Lighting:GetChildren() do
	if oldFx.Name == "EmberfallCC" or oldFx.Name == "EmberfallBloom" then
		oldFx:Destroy()
	end
end
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "EmberfallCC"
cc.Contrast = 0.06
cc.Saturation = 0.06
cc.Brightness = 0.00
cc.TintColor = Color3.fromRGB(250, 246, 255)
cc.Parent = Lighting

local world = workspace:WaitForChild("EmberReach")
local event = R:WaitForChild("CampAction")
local L = require(R:WaitForChild("Layout"))
local pos = L.pos

local rawTiles = HttpService:JSONDecode(script:WaitForChild("Rects").Value)
local atlasMap = rawTiles.__atlas or {}
rawTiles.__atlas = nil
local tiles = rawTiles

local textures = require(script:WaitForChild("Atlas"))
local atlasContents = {}
for name, imgObj in pairs(textures) do
	atlasContents[name] = Content.fromObject(imgObj)
end

local function clock()
	return workspace:GetServerTimeNow()
end

local function frame(im, key, n)
	local list = tiles[key]
	if not list then
		return
	end
	local r = list[n or 1]
	im.ImageRectOffset = Vector2.new(r[1], r[2])
	im.ImageRectSize = Vector2.new(r[3], r[4])
end

local function image(parent, key)
	local im = Instance.new("ImageLabel")
	im.Size = UDim2.fromScale(1, 1)
	im.BackgroundTransparency = 1
	im.ResampleMode = Enum.ResamplerMode.Pixelated
	local atlasName = atlasMap[key] or "world"
	im.ImageContent = atlasContents[atlasName] or atlasContents.world
	frame(im, key)
	im.Parent = parent
	return im
end

local motion, occluders, lamps, pads = {}, {}, {}, {}
local loopMotion = {}
local breezeSway = {}
local managedLights = {}
local brookWaterImgs = {}

local function partRibbon(name, x, y, z, w, h, d, yawDeg, color, material, zBias)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(w, h, d)
	p.CFrame = CFrame.new(pos(x, y + (zBias or 0), z)) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = world
	return p
end

local function floorArt(p, key, repeatTile, stepOverride, zOffOverride, tintOverride)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.ZOffset = zOffOverride or (if p:GetAttribute("Floor") then -12 else -9)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(
		math.max(16, math.min(512, math.round(p.Size.Z * 16))),
		math.max(16, math.min(512, math.round(p.Size.X * 16)))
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
	local floorTint = tintOverride or Color3.new(1, 1, 1)
	local im = image(canvas, key)
	im.ImageColor3 = floorTint
	if repeatTile then
		local step = stepOverride or (if key == "camp_step" then 2.5 else 6)
		local cols = math.min(6, math.max(1, math.ceil(p.Size.X / step)))
		local rows = math.min(6, math.max(1, math.ceil(p.Size.Z / step)))
		for i = 0, cols - 1 do
			for j = 0, rows - 1 do
				local cell = if i + j == 0 then im else image(canvas, key)
				cell.ImageColor3 = floorTint
				cell.Size = UDim2.new(1 / cols, 1, 1 / rows, 1)
				cell.Position = UDim2.fromScale(i / cols, j / rows)
				if #tiles[key] > 1 then
					table.insert(motion, {
						im = cell,
						key = key,
						phase = (i + j) % #tiles[key],
						x = p.Position.X - L.Origin.X,
						z = p.Position.Z - L.Origin.Z,
					})
				end
			end
		end
	elseif tiles[key] and #tiles[key] > 1 then
		table.insert(motion, {
			im = im,
			key = key,
			phase = 0,
			x = p.Position.X - L.Origin.X,
			z = p.Position.Z - L.Origin.Z,
		})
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
	return floorArt(p, k, false), p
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
	gui.CanvasSize = Vector2.new(
		math.max(16, math.min(256, math.round(d * 16))),
		math.max(16, math.min(256, math.round(w * 16)))
	)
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
	if k == "valley_grass" then
		-- Lean Gate 1 greybox meadow surface (zero giant 200-tile ImageLabel bloat!)
		p.Material = Enum.Material.Grass
		p.Color = Color3.fromRGB(48, 70, 58)
		return
	end
	if k == "r_slate" then
		floorArt(p, k, true, 7, -12, Color3.fromRGB(224, 226, 238))
	elseif k == "r_brick" then
		floorArt(p, k, true, 6, -12, Color3.fromRGB(232, 214, 200))
	elseif k == "camp_step" then
		floorArt(p, k, true, 2.5, -10, Color3.fromRGB(232, 230, 228))
	end
end

for _, p in world:GetChildren() do
	dress(p)
end
world.ChildAdded:Connect(dress)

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
	gui.CanvasSize = Vector2.new(
		math.max(16, math.min(256, math.round(w * 16))),
		math.max(16, math.min(256, math.round((y1 - y0) * 16)))
	)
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
		math.max(16, math.min(256, math.round((z1 - z0) * 16))),
		math.max(16, math.min(256, math.round((y1 - y0) * 16)))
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

-- Every Camp PointLight is strictly registered & capped by M-001 tier (Low<=3, Med<=6, High<=10, Arena=0).
local function addLight(x, y, z, color, brightness, range, group, priority)
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(x, y, z)
	a.Parent = anchors
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Shadows = false
	l.Enabled = false
	l.Parent = a
	local entry = {
		light = l,
		base = brightness,
		group = group or "lamp",
		priority = priority or 3,
		phase = x * 0.7 + z * 0.3,
		x = x,
		z = z,
	}
	table.insert(managedLights, entry)
	return l, entry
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
	gui.MaxDistance = 240
	gui.Parent = a
	local im = image(gui, k)
	im.ImageTransparency = alpha or 0
	if #tiles[k] > 1 then
		table.insert(motion, { im = im, key = k, phase = x, x = x, z = z })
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
	local sx, sz = x + w * 0.06, z + w * 0.05
	floorFx("v85_cast_shadow", sx, y + 0.04, sz, w * 0.96, w * 0.30, -8, 0.24)
	local im, a, gui = sprite(k, x, y, z, w, true, 0, nil, fadeAlpha)
	if k == "a16_w2_pine" or k == "pine" then
		table.insert(
			breezeSway,
			{ im = im, amp = 0.85, freq = 1.0, phase = x * 0.37 + z * 0.23, x = x, z = z, y = y }
		)
	elseif k == "camp_banner" or k == "v86_hanging_lantern" then
		table.insert(
			breezeSway,
			{ im = im, amp = 2.4, freq = 2.1, phase = x * 0.5, x = x, z = z, y = y }
		)
	end
	return im, a, gui
end

local function addLoopSprite(k, x, y, z, w, h, fps, fade, alpha, fadeAlpha)
	local im, a, gui = sprite(k, x, y, z, w, fade, alpha, h, fadeAlpha)
	for i = #motion, 1, -1 do
		if motion[i].im == im then
			table.remove(motion, i)
		end
	end
	if #tiles[k] > 1 then
		table.insert(loopMotion, { im = im, key = k, fps = fps, last = -1, x = x, z = z, y = y })
	end
	return im, a, gui
end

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
	floorArt(p, "v85_stone_curb_h", true, 5, -5, Color3.fromRGB(224, 228, 238))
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
	floorArt(p, "v85_stone_curb_v", true, 5, -5, Color3.fromRGB(224, 228, 238))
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

local function softGlow(x, y, z, w, alpha)
	local im = sprite("v84_soft_glow", x, y - w * 0.32, z + 0.25, w, false, alpha or 0.58)
	table.insert(lamps, { im = im, base = alpha or 0.58, phase = x, x = x, z = z, y = y })
	return im
end

local function flatDisc(name, x, y, z, diameter, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(0.05, diameter, diameter)
	p.CFrame = CFrame.new(pos(x, y, z)) * CFrame.Angles(0, 0, math.pi / 2)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = world
	return p
end

-- Smooth organic rounded path builder connecting waypoints with tangent ribbons + cylinder joints.
local function smoothPath(name, pts, width, y, color, material)
	for i, pt in ipairs(pts) do
		flatDisc(name .. "_J" .. i, pt[1], y, pt[2], width, color, material)
		if i < #pts then
			local nx, nz = pts[i + 1][1], pts[i + 1][2]
			local dx, dz = nx - pt[1], nz - pt[2]
			local len = math.sqrt(dx * dx + dz * dz)
			if len > 0.05 then
				local yaw = math.atan2(dx, dz)
				local seg = Instance.new("Part")
				seg.Name = name .. "_S" .. i
				seg.Anchored = true
				seg.CanCollide = false
				seg.CanQuery = false
				seg.CanTouch = false
				seg.CastShadow = false
				seg.Size = Vector3.new(width, 0.05, len)
				seg.CFrame = CFrame.new(pos((pt[1] + nx) / 2, y, (pt[2] + nz) / 2))
					* CFrame.Angles(0, yaw, 0)
				seg.Color = color
				seg.Material = material or Enum.Material.SmoothPlastic
				seg.Parent = world
			end
		end
	end
end

-- === 1. TONAL VALLEY CONTOURS & ORGANIC MEADOW VARIATION (ZERO exposed map edges!) ===
local meadowToneA = Color3.fromRGB(40, 62, 54)
local meadowToneB = Color3.fromRGB(56, 80, 66)
local earthCol = Color3.fromRGB(98, 84, 68)
local cobbleCol = Color3.fromRGB(108, 106, 104)
local kerbCol = Color3.fromRGB(78, 84, 98)

for _, mp in
	{
		{ -28, 28, 38, meadowToneA },
		{ 62, 20, 44, meadowToneB },
		{ 68, -14, 38, meadowToneA },
		{ -62, 12, 42, meadowToneA },
		{ -2, 54, 44, meadowToneB },
		{ 14, -22, 18, meadowToneB },
		{ -14, -20, 16, meadowToneA },
	}
do
	flatDisc("MeadowPatch", mp[1], 0.005, mp[2], mp[3], mp[4], Enum.Material.Grass)
end

-- === 2. ASYMMETRICAL ORGANIC PLAZA & SMOOTH CURVING ROADS (NO boxy protruding corners!) ===
-- Organic overlapping stone-yard discs around Hearth (-10.5,-4.5) & Spawn (-2.5,5.5)
for _, pl in
	{
		{ -10.5, -4.5, 14.0, cobbleCol },
		{ -3.5, 2.5, 13.5, cobbleCol },
		{ -1.5, -6.5, 10.5, cobbleCol },
		{ 4.5, 3.5, 9.5, earthCol },
		{ -13.0, 1.0, 9.5, earthCol },
	}
do
	flatDisc("PlazaLobe", pl[1], 0.025, pl[2], pl[3], pl[4], Enum.Material.SmoothPlastic)
end

-- Old South Village Road winding smoothly south into outer forest (z = +5 -> +74 off-screen!)
smoothPath(
	"SouthRoad",
	{ { -2.5, 5.5 }, { -3.8, 15.0 }, { -3.5, 25.0 }, { -0.8, 38.0 }, { 4.2, 54.0 }, { 10.5, 72.0 } },
	6.0,
	0.035,
	earthCol,
	Enum.Material.SmoothPlastic
)
-- Subtle warm curb stones & lantern marking the South Road entry
for _, kb in { { -6.8, 16.5, 1.3 }, { 0.3, 17.5, 1.2 }, { -7.0, 26.5, 1.4 }, { 1.4, 29.0, 1.2 } } do
	partRibbon("RoadStone", kb[1], 0.14, kb[2], kb[3], 0.28, kb[3] * 0.8, kb[1] * 7, kerbCol)
end
prop("lamp_light", 1.2, 0, 14.5, 1.8, 0.65)
softGlow(1.2, 2.0, 14.5, 4.0, 0.56)
addLight(1.2, 2.4, 14.5, Color3.fromRGB(255, 202, 126), 0.72, 13, "lamp", 3)

-- East Bridge & Meadow Road split cleanly around the brook bridge basin!
smoothPath(
	"EastRoadW",
	{ { 1.5, 4.5 }, { 11.5, 6.2 }, { 22.0, 4.8 }, { 24.6, 4.5 } },
	4.8,
	0.035,
	earthCol,
	Enum.Material.SmoothPlastic
)
smoothPath(
	"EastRoadE",
	{ { 37.0, 4.5 }, { 45.0, 4.8 }, { 56.0, 7.5 }, { 73.0, 11.5 }, { 94.0, 16.0 } },
	4.8,
	0.035,
	earthCol,
	Enum.Material.SmoothPlastic
)

-- West Haul Path linking Forge south ramp -> Training Yard -> Spawn/Hearth + Forge East approach
smoothPath(
	"WestPath",
	{ { -29.0, -3.5 }, { -29.5, 3.0 }, { -23.0, 5.8 }, { -12.0, 4.2 }, { -3.5, 5.0 } },
	4.8,
	0.035,
	earthCol,
	Enum.Material.SmoothPlastic
)
smoothPath(
	"ForgeEastPath",
	{ { -17.0, -12.0 }, { -13.0, -10.0 }, { -10.5, -5.5 } },
	4.4,
	0.035,
	earthCol,
	Enum.Material.SmoothPlastic
)

-- Guild curved northeast trail
smoothPath(
	"GuildTrail",
	{ { -0.5, -6.5 }, { 7.5, -5.0 }, { 14.5, -8.5 }, { 18.0, -11.5 } },
	4.4,
	0.035,
	earthCol,
	Enum.Material.SmoothPlastic
)

-- === 3. WINDING VARIABLE-WIDTH EAST BROOK (3.4 -> 7.8 studs, VISIBLE 3-layer depth + rapids!) ===
-- No blocking BrookShoulder parts! Brook cuts visibly between ValleyWest (x=26.2) & ValleyEast (x=36.5).
local bankMossCol = Color3.fromRGB(54, 78, 62)
local shallowCol = Color3.fromRGB(48, 102, 122)
local deepCol = Color3.fromRGB(26, 62, 86)
local rapidCol = Color3.fromRGB(162, 214, 228)

local brookSegments = {
	-- { x, z, length, width, yawDeg, hasRapids }
	{ 33.0, -20.5, 11.5, 3.4, -14, true }, -- Upper gorge chute (narrow!)
	{ 31.2, -12.5, 11.5, 6.6, -16, false }, -- Upper bend calm pool
	{ 29.0, -4.5, 11.5, 4.2, 8, true }, -- Mid-stream rocky rapids pinch
	{ 30.2, 4.5, 12.5, 7.8, 7, false }, -- East Stone Bridge widened basin!
	{ 31.4, 14.5, 13.0, 5.0, -10, false }, -- South bend past SE cottages
	{ 29.8, 26.5, 15.0, 3.8, 12, true }, -- Lower narrows riffle
	{ 33.8, 48.0, 38.0, 6.5, 14, false }, -- Continues SE off-screen!
}
for i, seg in ipairs(brookSegments) do
	local sx, sz, slen, sw, syaw, rapids = seg[1], seg[2], seg[3], seg[4], seg[5], seg[6]
	-- Stack strictly bottom-to-top so NO opaque Part sits above water at any camera angle!
	-- Layer 1: mossy outer transitional bank (top y = -0.10)
	partRibbon(
		"BrookBank_" .. i,
		sx,
		-0.14,
		sz,
		sw + 3.4,
		0.08,
		slen + 1.4,
		syaw,
		bankMossCol,
		Enum.Material.Grass
	)
	-- Layer 2: clearly readable shallow shelf (top y = -0.06)
	partRibbon("BrookShallow_" .. i, sx, -0.09, sz, sw + 1.5, 0.06, slen + 1.0, syaw, shallowCol)
	-- Layer 3: deep animated twilight core channel (top y = -0.01, ZOffset = 0!)
	local core = partRibbon("BrookDeep_" .. i, sx, -0.04, sz, sw, 0.06, slen + 0.8, syaw, deepCol)
	local wim = floorArt(core, "v9_brook_water", true, 5, -2, Color3.fromRGB(235, 245, 255))
	table.insert(brookWaterImgs, { im = wim, x = sx, z = sz })
	-- Rounded water & bank transition discs at segment centers eliminate sharp sawtooth corners!
	if i < #brookSegments then
		local nx, nz, nw = brookSegments[i + 1][1], brookSegments[i + 1][2], brookSegments[i + 1][4]
		local mx, mz, mw = (sx + nx) / 2, (sz + nz) / 2, math.min(sw, nw)
		flatDisc("BrookBendBank_" .. i, mx, -0.10, mz, mw + 3.0, bankMossCol, Enum.Material.Grass)
		flatDisc("BrookBendShal_" .. i, mx, -0.06, mz, mw + 1.4, shallowCol)
		flatDisc("BrookBendDeep_" .. i, mx, -0.015, mz, mw, deepCol)
	end
	-- Mossy boulders & whitewater foam bars on narrow rapid chutes
	if rapids then
		partRibbon(
			"BrookBoulderL_" .. i,
			sx - sw * 0.48,
			0.22,
			sz - 1.6,
			1.5,
			0.65,
			1.3,
			syaw + 20,
			Color3.fromRGB(74, 86, 96)
		)
		partRibbon(
			"BrookBoulderR_" .. i,
			sx + sw * 0.46,
			0.20,
			sz + 1.5,
			1.2,
			0.60,
			1.2,
			syaw - 18,
			Color3.fromRGB(78, 90, 100)
		)
		partRibbon("BrookRapid_" .. i, sx, 0.01, sz, sw * 0.72, 0.03, 0.48, syaw, rapidCol)
		partRibbon(
			"BrookRapidB_" .. i,
			sx + 0.15,
			0.01,
			sz + 2.2,
			sw * 0.54,
			0.03,
			0.38,
			syaw,
			rapidCol
		)
	end
end
-- Bridge stone abutments anchoring East Stone Bridge cleanly into both brook banks
partRibbon("BridgeAbutW", 24.9, 0.05, 4.5, 2.0, 0.9, 5.2, 0, Color3.fromRGB(82, 90, 104))
partRibbon("BridgeAbutE", 36.7, 0.05, 4.5, 2.0, 0.9, 5.2, 0, Color3.fromRGB(82, 90, 104))

-- === 4. GROUPED RESIDENTIAL COTTAGE CLUSTERS (storytelling only, ZERO extra stations!) ===
-- SW Residential Cluster (shared dirt courtyard + 3 0-deg front-facing cottages + fence + woodpile)
flatDisc("SWClusterYardA", -19.5, 0.02, 20.5, 16.5, earthCol, Enum.Material.SmoothPlastic)
flatDisc("SWClusterYardB", -14.5, 0.02, 24.0, 12.5, earthCol, Enum.Material.SmoothPlastic)
for _, c in
	{
		{ -17.5, 0, 17.5, 8.6, 7.2 },
		{ -25.8, 0, 20.2, 8.2, 6.8 },
		{ -13.8, 0, 25.8, 8.0, 6.6 },
	}
do
	floorFx("v85_cast_shadow", c[1] + 0.5, 0.05, c[3] + 0.7, c[4] + 0.4, 2.6, -8, 0.24)
	sprite("v86_distant_cottage", c[1], c[2] - 0.15, c[3], c[4], false, 0, c[5])
	softGlow(c[1] + 1.0, c[2] + 1.8, c[3] + 1.2, 3.0, 0.56)
end
prop("v86_fence", -22.5, 0, 25.4, 3.8)
prop("v86_firewood", -21.0, 0, 16.5, 2.6)
prop("barrel", -14.2, 0, 18.8, 1.7)

-- SE Brookside Cluster (2 cottages framing South Road & East Brook)
flatDisc("SEClusterYardA", 14.5, 0.02, 21.0, 13.5, earthCol, Enum.Material.SmoothPlastic)
for _, c in { { 11.8, 0, 19.6, 8.2, 6.8 }, { 19.8, 0, 23.0, 8.0, 6.6 } } do
	floorFx("v85_cast_shadow", c[1] + 0.5, 0.05, c[3] + 0.7, c[4] + 0.4, 2.6, -8, 0.24)
	sprite("v86_distant_cottage", c[1], c[2] - 0.15, c[3], c[4], false, 0, c[5])
	softGlow(c[1] + 1.0, c[2] + 1.8, c[3] + 1.2, 3.0, 0.56)
end
prop("v86_fence", 15.6, 0, 25.2, 3.6)

-- Distant East Meadow farmstead pair peeking through trees (sense of wider living world!)
floorFx("v85_cast_shadow", 50.0, 0.04, 17.2, 8.4, 2.4, -8, 0.24)
sprite("v86_distant_cottage", 49.5, -0.15, 16.5, 8.0, false, 0, 6.6)
floorFx("v85_cast_shadow", 52.5, 0.04, -3.3, 8.4, 2.4, -8, 0.24)
sprite("v86_distant_cottage", 52.0, -0.15, -4.0, 8.0, false, 0, 6.6)

-- Abandoned Mine NW Backdrop (pure lore & visual link to Forge foothill — ZERO interactive station!)
partRibbon("MineFrameL", -41.5, 3.6, -21.0, 0.9, 3.6, 0.9, 12, Color3.fromRGB(64, 46, 36))
partRibbon("MineFrameR", -37.8, 3.6, -22.0, 0.9, 3.6, 0.9, 12, Color3.fromRGB(64, 46, 36))
partRibbon("MineBeam", -39.65, 5.4, -21.5, 4.9, 0.85, 1.1, 12, Color3.fromRGB(58, 42, 32))
partRibbon("MineMouth", -39.65, 3.5, -22.1, 3.0, 3.2, 0.8, 12, Color3.fromRGB(16, 18, 28))
partRibbon("MineTrack", -37.4, 2.06, -18.0, 1.2, 0.08, 7.6, 26, Color3.fromRGB(72, 76, 86))

-- === 5. FAR TWILIGHT HORIZON & SUN GATE CANYON VISTA ===
for i = -6, 6 do
	local rd = sprite("r_ridge", i * 24, -1, -66, 28)
	rd.ImageColor3 = Color3.fromRGB(94, 106, 152)
	local sk = sprite("r_skyline", i * 22, 0, -56, 24)
	sk.ImageColor3 = Color3.fromRGB(112, 124, 168)
end
local gateVista = sprite("v86_valley_vista", 1.5, -1.0, -49.5, 34, false, 0.08, 14)
gateVista.ImageColor3 = Color3.fromRGB(218, 226, 246)

-- === 6. ARCHITECTURAL CURBS, CLIFFS & GROUNDING ===
stoneCurbV(-38.7, 2.0, -14.0, 13.2)
stoneCurbV(-20.2, 2.0, -18.2, 5.2)
stoneCurbH(-29.5, 2.0, -20.7, 18.4)
stoneCurbH(-36.0, 2.0, -7.25, 5.8)
stoneCurbH(-22.5, 2.0, -7.25, 4.6)
stairCheek(-33.2, 0.0, 2.05, -3.0, -7.0)
stairCheek(-24.8, 0.0, 2.05, -3.0, -7.0)

stoneCurbV(-12.2, 4.0, -31.0, 14.0)
stoneCurbV(18.8, 4.0, -33.5, 9.0)
stoneCurbH(2.0, 4.0, -37.7, 29.0)
stoneCurbH(-8.0, 4.0, -24.25, 9.2)
stoneCurbH(11.6, 4.0, -24.25, 10.6)
stairCheek(-6.7, 0.0, 2.05, -10.5, -14.5)
stairCheek(3.7, 0.0, 2.05, -10.5, -14.5)
stairCheek(-3.7, 2.0, 4.05, -20.5, -24.5)
stairCheek(6.7, 2.0, 4.05, -20.5, -24.5)

-- Cliff faces wrapping stairs, GateCourt & Forge foothill cleanly
for _, cf in
	{
		{ "a16_cliff_stair_l", -11.0, -0.05, 4.08, -23.95, 3.2 },
		{ "a16_cliff_stair_s", -7.8, -0.05, 4.08, -23.95, 3.2 },
		{ "a16_cliff_stair_r", -4.8, -0.05, 4.08, -23.95, 2.8 },
		{ "a16_cliff_stair_l", 7.8, -0.05, 4.08, -23.95, 3.2 },
		{ "a16_cliff_stair_s", 11.2, -0.05, 4.08, -23.95, 3.6 },
		{ "a16_cliff_stair_r", 14.8, -0.05, 4.08, -23.95, 3.6 },
		{ "a16_cliff_forge_l", -37.5, -0.05, 2.08, -6.95, 3.0 },
		{ "a16_cliff_forge_s", -34.5, -0.05, 2.08, -6.95, 3.0 },
		{ "a16_cliff_forge_s", -23.6, -0.05, 2.08, -6.95, 2.8 },
		{ "a16_cliff_forge_r", -21.0, -0.05, 2.08, -6.95, 2.6 },
	}
do
	cliffFace(cf[1], cf[2], cf[3], cf[4], cf[5], cf[6])
end
cliffSideFace("a16_w2_cliff_east", -19.96, -0.05, 2.08, -21.0, -15.5, Enum.NormalId.Right)
cliffSideFace("a16_w2_cliff_east", 16.54, -0.05, 4.08, -38.0, -24.0, Enum.NormalId.Right)
cliffSideFace("a16_w2_cliff_east", -12.54, -0.05, 4.08, -38.0, -24.0, Enum.NormalId.Left)
floorFx("v85_ao_east", -18.8, 0.04, -18.0, 2.2, 6.2, -9, 0.18)
floorFx("v85_ao_east", 17.8, 0.04, -31.0, 2.8, 14.0, -9, 0.16)

-- === 7. STAGGERED 3-SIZE PINE CLUSTERS FRAMING THE VALLEY (leaving roads & vista OPEN!) ===
local function pineCluster(cx, cz, yBase, seed, skipFn)
	local offsets = {
		{ 0.0, 0.0, 11.4 + (seed % 3) * 0.5 },
		{ 3.8, 1.9, 8.2 + ((seed + 1) % 3) * 0.45 },
		{ -3.2, 2.4, 5.4 + ((seed + 2) % 3) * 0.35 },
	}
	for k, off in ipairs(offsets) do
		local jx = cx + off[1] + math.sin(seed * 1.7 + k * 2.1) * 0.9
		local jz = cz + off[2] + math.cos(seed * 1.3 + k * 1.9) * 0.8
		if not (skipFn and skipFn(jx, jz)) then
			prop("a16_w2_pine", jx, yBase, jz, off[3], 0.55)
		end
	end
end

-- West, NW & NE valley shoulders
for i, pt in ipairs({
	{ -50, -26 },
	{ -46, -12 },
	{ -48, 4 },
	{ -46, 18 },
	{ -40, 32 },
	{ -24, 36 },
	{ 16, 36 },
	{ 26, -34 },
	{ 46, -20 },
	{ 48, -6 },
	{ 58, 18 },
	{ 46, 30 },
	{ 64, 2 },
	{ -17, -36 },
	{ 21, -36 },
	{ -32, -38 },
}) do
	pineCluster(pt[1], pt[2], 0, i * 5, function(x, z)
		-- Keep South Road, East Meadow Road, and Sun Gate canyon vista wide open!
		local onSouthRoad = (math.abs(x - 1) < 9 and z > 20)
		local onEastRoad = (z > -2 and z < 14 and x > 36 and x < 95)
		local onVista = (x > -6 and x < 9 and z < -30)
		local nearCottage = (math.abs(x - 19.8) < 6 and math.abs(z - 23.0) < 7)
			or (math.abs(x - 52.0) < 6 and math.abs(z + 4.0) < 7)
			or (math.abs(x + 17.5) < 7 and math.abs(z - 20.5) < 7)
		return onSouthRoad or onEastRoad or onVista or nearCottage
	end)
end

-- === 8. SUN GATE (embedded in Northern Mountain Ridge + Veo Loop + Ready Cascade) ===
local stairBrazierLights = {}
local landingLampLights = {}
for _, side in { -1, 1 } do
	local bx = if side == -1 then -7.0 else 4.2
	prop("burning_bowl", bx, 0, -10.5, 2.8, 0.65)
	softGlow(bx, 2.8, -10.5, 5.6, 0.54)
	local bl = addLight(bx, 2.6, -10.5, Color3.fromRGB(255, 184, 108), 1.0, 18, "brazier", 3)
	table.insert(stairBrazierLights, bl)
	local lx = if side == -1 then -5.2 else 6.2
	prop("lamp_light", lx, 2, -17.5, 1.8, 0.65)
	softGlow(lx, 3.8, -17.5, 4.0, 0.56)
	local ll = addLight(lx, 4.2, -17.5, Color3.fromRGB(255, 206, 134), 0.8, 15, "lamp", 3)
	table.insert(landingLampLights, ll)
	prop("camp_banner", 1.5 + side * 7.8, 4, -27.5, 2.5, 0.65)
end
floorFx("v85_cast_shadow", -10.5, 4.05, -30.5, 6.2, 2.2, -8, 0.24)
sprite("v86_ruin_arch_l", -11.0, 3.8, -31.2, 6.0, false, 0, 7.0)
floorFx("v85_cast_shadow", 14.8, 4.05, -30.5, 6.2, 2.2, -8, 0.24)
sprite("v86_ruin_arch_r", 14.2, 3.8, -31.2, 6.0, false, 0, 7.0)
prop("rubble", 11.4, 4.0, -29.8, 2.4)
prop("moss", -9.6, 4.0, -29.6, 1.8)
for _, side in { -1, 1 } do
	floorFx("v85_cast_shadow", 1.5 + side * 5.0 + 0.25, 4.05, -25.2, 2.8, 1.2, -8, 0.24)
	addLoopSprite("v86_gate_guard", 1.5 + side * 5.0, 3.9, -25.5, 3.6, 4.6, 1.5, true, 0, 0.55)
end

floorFx("v85_cast_shadow", 2.0, 4.05, -30.4, 14.0, 3.8, -8, 0.22)
local gateGlow = addLoopSprite("v85_loop_sun_gate", 1.5, 3.75, -31.05, 14, 15, 10, false, 0.58)
sprite("a16_gate_stone", 1.5, 3.75, -31.0, 14, false, 0, 15)
local ring = sprite("a16_gate_gold", 1.5, 3.75, -30.95, 14, false, 0, 15)
local gateWash = softGlow(1.5, 7.2, -30.2, 9.0, 0.62)
local gatePointLight = addLight(1.5, 7.6, -29.8, Color3.fromRGB(255, 222, 140), 1.0, 26, "gate", 2)

local _lowerGlyphDim = floorFx("v86_stair_glyph_dim", -1.5, 0.05, -9.8, 6.4, 1.8, -7, 0.14)
local lowerGlyphLit = floorFx("v86_stair_glyph_lit", -1.5, 0.06, -9.8, 6.4, 1.8, -6, 1.0)
local _landingSunDim = floorFx("v86_cracked_sun_inlay", 0.5, 2.04, -17.5, 9.5, 4.8, -7, 0.10)
local landingSunLit = floorFx("v86_cracked_sun_lit", 0.5, 2.05, -17.5, 9.5, 4.8, -6, 1.0)
local _upperGlyphDim = floorFx("v86_stair_glyph_dim", 1.5, 4.04, -24.8, 6.4, 1.8, -7, 0.14)
local upperGlyphLit = floorFx("v86_stair_glyph_lit", 1.5, 4.05, -24.8, 6.4, 1.8, -6, 1.0)
local _ = { _lowerGlyphDim, _landingSunDim, _upperGlyphDim }

local readyCircle = flat("ready_ring", 1.5, 4.05, -27.8, 9.0, 9.0)
readyCircle.ImageTransparency = 0.55
readyCircle.ImageColor3 = Color3.fromRGB(244, 206, 126)
local gateRunes = {}
for i, rc in ipairs({ { -2.3, -27.3 }, { 0.1, -28.8 }, { 2.9, -28.8 }, { 5.3, -27.3 } }) do
	local runeImg = flat("ready_lit", rc[1], 4.06, rc[2], 1.9, 1.9)
	runeImg.ImageTransparency = 0.72
	runeImg.ImageColor3 = Color3.fromRGB(165, 178, 204)
	gateRunes[i] = runeImg
end

local gateSignAnchor = Instance.new("Attachment")
gateSignAnchor.Position = Vector3.new(1.5, 20.5, -30.9)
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

local gateMotes = {}
for i = 1, 6 do
	local im, a = sprite("ember_spark", 1.5 + (i - 3.5) * 0.85, 5, -30.92, 0.30, false, 0.55)
	im.ImageColor3 = Color3.fromRGB(255, 232, 164)
	gateMotes[i] = { im = im, a = a, idx = i }
end

-- === 9. HEARTH, AMBER TREE & TRAVELER (Central Village Focal Point) ===
flat("sun_mosaic", -10.5, 0.04, -5.8, 8.6, 8.6)
prop("hearth_base", -10.5, 0, -4.5, 4)
local flame = sprite("fire", -10.5, 1.4, -4.35, 3)
local firelight = softGlow(-10.5, 2.2, -4.5, 8.6, 0.42)
local hearthLight = addLight(-10.5, 2.3, -4.5, Color3.fromRGB(255, 184, 104), 1.65, 26, "hearth", 1)
floorFx("v86_warm_bounce", -10.8, 0.05, -5.0, 10.0, 8.0, -5, 0.34)
floorFx("v85_cast_shadow", -14.8, 0.05, -8.0, 11.2, 3.6, -8, 0.22)
sprite("a16_tree_trunk", -15.5, -0.25, -8.5, 12, false, 0, 11)
addLoopSprite("v85_loop_amber_tree", -15.5, -0.25, -8.45, 12, 11, 8, true, 0, 0.45)
for _, hl in { { -18.0, 2.8, -7.7 }, { -12.7, 2.6, -7.8 } } do
	local lim = sprite("v86_hanging_lantern", hl[1], hl[2], hl[3], 1.1, false, 0, 2.2)
	table.insert(
		breezeSway,
		{ im = lim, amp = 3.0, freq = 1.9, phase = hl[1] * 0.6, x = hl[1], z = hl[3], y = hl[2] }
	)
	addLight(hl[1], hl[2] + 0.5, hl[3], Color3.fromRGB(255, 202, 112), 0.72, 12, "lamp", 3)
end
floorFx("v85_cast_shadow", -12.8, 0.05, -5.2, 5.4, 2.2, -8, 0.24)
addLoopSprite("v86_traveler", -13.1, -0.05, -5.5, 6.0, 4.5, 2.2, true, 0, 0.50)
floorFx("v84_leaf_carpet", -15.5, 0.07, -8.3, 8.8, 6.0, -6, 0.10)
prop("barrel", -17.8, 0, -6.4, 2)

-- === 10. FORGE (West Foothill Shelf +2) & TRAINING YARD ===
floorFx("v85_cast_shadow", -27.7, 2.05, -14.8, 16.5, 4.6, -8, 0.24)
sprite("a16_w2_forge_pavilion", -28.5, 1.85, -15.6, 16.5, true, 0, 13.6, 0.58)
floorFx("v86_warm_bounce", -28.5, 2.04, -13.1, 9.0, 6.0, -5, 0.34)
softGlow(-28.5, 4.2, -14.6, 7.2, 0.48)
addLight(-28.5, 4.5, -14.4, Color3.fromRGB(255, 166, 92), 1.35, 20, "forge", 2)
floorFx("v85_cast_shadow", -28.0, 2.05, -12.8, 4.4, 1.8, -8, 0.26)
local smithIm = sprite("v86_blacksmith", -28.3, 1.95, -13.1, 6.0, true, 0, 5.0, 0.52)
for i = #motion, 1, -1 do
	if motion[i].im == smithIm then
		table.remove(motion, i)
	end
end
local forgeImpactLight =
	addLight(-28.3, 3.1, -12.6, Color3.fromRGB(255, 214, 128), 0.1, 14, "forge_impact", 3)
local anvilSoundPart = Instance.new("Part")
anvilSoundPart.Name = "AnvilAudioAnchor"
anvilSoundPart.Anchored = true
anvilSoundPart.Transparency = 1
anvilSoundPart.CanCollide = false
anvilSoundPart.CanQuery = false
anvilSoundPart.CanTouch = false
anvilSoundPart.Position = pos(-28.3, 3.0, -13.1)
anvilSoundPart.Parent = world
local anvilClang = Instance.new("Sound")
anvilClang.SoundId = "rbxasset://sounds/volume_slider.ogg"
anvilClang.PlaybackSpeed = 2.15
anvilClang.Volume = 0.24
anvilClang.RollOffMaxDistance = 26
anvilClang.RollOffMinDistance = 4
anvilClang.Parent = anvilSoundPart
local anvilSparks = {}
for i = 1, 6 do
	local im, a = sprite("ember_spark", -28.3, 3.0, -12.8, 0.34, false, 1)
	im.ImageColor3 = Color3.fromRGB(255, 232, 142)
	anvilSparks[i] = { im = im, a = a, idx = i }
end
prop("tool_rack", -35.2, 2, -14.4, 3.4)
sprite("v86_coal_cart", -35.0, 1.9, -11.0, 4.2, true, 0, 3.1, 0.56)
sprite("v86_firewood", -36.5, 1.95, -12.8, 3.2, true, 0, 2.1, 0.56)
prop("sack", -33.0, 2, -10.5, 2.2)

local forgeMotes = {}
for i = 1, 6 do
	local im, a = sprite("ember_spark", -28.5, 3.6, -14.6, 0.28, false, 0.6)
	im.ImageColor3 = Color3.fromRGB(255, 198, 108)
	forgeMotes[i] = { im = im, a = a, idx = i }
end

local dummyIm = prop("v86_target_dummy", -30.5, 0, 6.0, 3.4)
sprite("v86_backstop", -34.0, -0.05, 6.0, 4.2, true, 0, 3.1, 0.56)
for _, fx in { -33.0, -29.2, -25.4 } do
	prop("v86_fence", fx, 0, 11.2, 3.6)
end
prop("tool_rack", -35.5, 0, 5.2, 3.8)
prop("supply_crate", -36.5, 0, 8.8, 3.0)
local traineeIm, traineeAnchor = sprite("v86_trainee", -27.2, -0.05, 6.0, 4.0, true, 0, 4.5, 0.55)
for i = #motion, 1, -1 do
	if motion[i].im == traineeIm then
		table.remove(motion, i)
	end
end
local dummySparks = {}
for i = 1, 3 do
	local im, a = sprite("ember_spark", -30.5, 2.2, 6.2, 0.42, false, 1)
	im.ImageColor3 = Color3.fromRGB(255, 226, 130)
	dummySparks[i] = { im = im, a = a, idx = i }
end

-- === 11. GUILD HALL, OUTFITTER SHOP, EAST STONE BRIDGE & WATERFALL GORGE ===
floorFx("v85_cast_shadow", 18.8, 0.05, -13.5, 17.5, 4.8, -8, 0.24)
sprite("a16_w2_guild_hall", 18.0, -0.2, -14.8, 17.5, true, 0, 13.8, 0.58)
addLight(18.0, 3.2, -12.6, Color3.fromRGB(255, 206, 138), 0.85, 16, "lamp", 3)
prop("r_records", 13.8, 0, -11.6, 3.4)
prop("r_desk", 22.8, 0, -11.4, 5.6)
prop("camp_banner", 10.6, 0, -12.4, 2, 0.65)

floorFx("v85_cast_shadow", 14.1, 0.05, 6.8, 11.4, 3.4, -8, 0.24)
sprite("v86_outfitter_shop", 13.5, -0.25, 6.2, 10.8, true, 0, 8.8, 0.58)
sprite("wardrobe", 16.2, -0.05, 6.6, 2.6, false, 0)
softGlow(13.2, 2.2, 6.6, 4.0, 0.52)
prop("lamp_light", 9.6, 0, 7.0, 1.8, 0.65)
addLight(9.6, 2.5, 7.0, Color3.fromRGB(255, 206, 138), 0.85, 14, "lamp", 3)
prop("books", 11.8, 0, 6.8, 2)

-- East Stone Bridge over the widened 7.8-stud brook basin (anchor above water y=-0.01 so arch never clips!)
floorFx("v85_cast_shadow", 31.1, 0.01, 5.1, 12.2, 5.2, -1, 0.22)
local _bridgeIm, _bridgeAnchor, bridgeGui =
	sprite("a16_w2_footbridge", 30.8, 0.25, 4.4, 13.8, false, 0, 7.8)
bridgeGui.SizeOffset = Vector2.new(0, 0.26)
softGlow(25.9, 2.2, 4.2, 3.4, 0.58)
softGlow(35.7, 2.2, 4.2, 3.4, 0.58)
addLight(25.9, 2.6, 4.2, Color3.fromRGB(255, 206, 138), 0.72, 12, "lamp", 3)

-- NE Mountain Waterfall cascading cleanly down south cliff face into UpperGorgeChute
addLoopSprite("v85_loop_waterfall", 33.2, -0.5, -19.8, 7.8, 13.5, 10, false, 0)

-- Subtle warm fireflies (smooth dt motion, culled by tier & distance)
local fireflies = {}
for i = 1, 10 do
	local pts = {
		{ -15.5, 1.8, -7.5 },
		{ -9.0, 1.4, 12.5 },
		{ 12.0, 1.5, 11.5 },
		{ 25.0, 1.5, 6.5 },
		{ 40.5, 1.6, 5.0 },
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

-- === 12. RELAY TRIAL ARENA (preserved contract, zero ocean) ===
flat("r_dial", 0, 0.04, -110, 16, 16)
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
end

local motes = {}
for i = 1, 16 do
	local im, a = sprite("ember_spark", -10.5, 3, -4.5, 0.26)
	motes[i] = { im, a }
end

-- === 13. HERO SCALE (A-017: 80x80 = 5.0 studs default, toggleable to 4.65 reference!) ===
local HERO_SCALE_DEFAULT = 5.0
local HERO_SCALE_REF = 4.65
local currentHeroScale = HERO_SCALE_DEFAULT

local heroes = {}
local function hero(p, _root)
	local art, a, gui = sprite("front", 0, 0, 0, currentHeroScale)
	gui.AlwaysOnTop = false
	local shadow = flat("shade", 0, 0, 0, 3.2, 1.4)
	local footRing, footRingPart = flat("v86_hero_ring", 0, 0, 0, 2.9, 1.45)
	footRing.ImageColor3 = if p == me
		then Color3.fromRGB(140, 232, 255)
		else Color3.fromRGB(255, 234, 178)
	footRing.ImageTransparency = 0.24
	local info = {
		art = art,
		gui = gui,
		anchor = a,
		shadow = shadow.Parent.Parent.Parent,
		footRing = footRingPart,
		face = "front",
		walk = 0,
		scale = currentHeroScale,
	}
	heroes[p] = info
	return info
end
local function clearHero(p)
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
P.PlayerRemoving:Connect(clearHero)
local function hide(b)
	if b:IsA("BasePart") or b:IsA("Decal") then
		b.Transparency = 1
	end
end
local function connect(p)
	local function onChar(c)
		clearHero(p)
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

-- === 14. HUD ===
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
local heading = label("Area", 290, 10)
heading.AnchorPoint = Vector2.new(0, 0)
heading.Position = UDim2.new(0, 14, 0, 10)
heading.Size = UDim2.fromOffset(290, 28)
local use = label("Use", 234, -30, true)
local extra = label("Extra", 202, -71, true)
local note = label("Notice", 344, 44)
note.AnchorPoint = Vector2.new(0, 0)
note.Position = UDim2.new(0, 14, 0, 44)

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

-- Distance + camera frustum culling helper
local function isNearAndVisible(cam, playerX, playerZ, x, y, z, maxDist)
	local dx = playerX - x
	local dz = playerZ - z
	if (dx * dx + dz * dz) > maxDist * maxDist then
		return false
	end
	local sp = cam:WorldToViewportPoint(pos(x, y, z))
	return sp.Z > 0 and sp.X >= -0.2 and sp.X <= 1.2 and sp.Y >= -0.2 and sp.Y <= 1.2
end

local lastGenericTick = -1
local camAt = nil
local camNorthBias = -3.2
local readyWave = 0
local lastSmithPhase = -1
local logicAccum = 0
local cachedHeated, cachedForged = false, false

Run:BindToRenderStep("ReachCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local cam = workspace.CurrentCamera
	local t = clock()
	local v = root.Position - L.Origin
	local arena = me:GetAttribute("LocationZone") == "Arena"
	local profile = activeProfile

	-- Support instant camera override for Gate 1 overview captures (no effect during normal play)
	local camOverridePos = world:GetAttribute("DebugCamPos")
	local camOverrideLook = world:GetAttribute("DebugCamLook")
	if typeof(camOverridePos) == "Vector3" and typeof(camOverrideLook) == "Vector3" then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = world:GetAttribute("DebugCamFov") or 36
		cam.CFrame = CFrame.lookAt(camOverridePos, camOverrideLook)
	else
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = arena and 26 or 23
		local disableBias = world:GetAttribute("DisableSpawnBias") == true
		local myVel = root.AssemblyLinearVelocity
		local mySpeed = Vector3.new(myVel.X, 0, myVel.Z).Magnitude
		local distFromSpawn = Vector2.new(v.X + 2.5, v.Z - 5.5).Magnitude
		local biasTarget = (not disableBias and not arena and distFromSpawn < 5.0 and mySpeed < 1.0)
				and -4.0
			or 0
		camNorthBias += (biasTarget - camNorthBias) * (1 - math.exp(-dt * 4.5))
		if disableBias then
			camNorthBias = 0
		end
		local gateShift = v.Z < -18 and -2.5 or 0
		-- Tightened inside valley terrain buffer [-115..+115] x [-95..+95] => ZERO map edges!
		local focus = arena and pos(0, 0, -110)
			or pos(
				math.clamp(v.X, -32, 34),
				math.clamp(v.Y - 3, -2, 4),
				math.clamp(v.Z - 6 + gateShift + camNorthBias, -28, 19)
			)
		if not camAt or (camAt - focus).Magnitude > 42 then
			camAt = focus
		end
		camAt = camAt:Lerp(focus, 1 - math.exp(-dt * 8))
		local zoom = math.max(1, 1.26 * cam.ViewportSize.Y / cam.ViewportSize.X)
		cam.CFrame = CFrame.lookAt(camAt + Vector3.new(0, 68, 62) * zoom, camAt)
	end

	-- Hero scale A/B mode (default 5.0 studs per A-017, "4.65" for reference check)
	local targetHeroScale = if world:GetAttribute("HeroScaleMode") == "4.65"
		then HERO_SCALE_REF
		else HERO_SCALE_DEFAULT
	currentHeroScale = targetHeroScale

	for _, p in P:GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r then
			local h = heroes[p] or hero(p, r)
			if h.scale ~= currentHeroScale then
				h.scale = currentHeroScale
				h.gui.Size = UDim2.fromScale(currentHeroScale, currentHeroScale)
			end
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
			clearHero(p)
		end
	end

	-- Smooth occluder fade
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

	-- === CONTINUOUS SMOOTH dt MOTION (60 FPS — ZERO 4/6/8 Hz stutter!) ===
	if not arena then
		for _, sw in ipairs(breezeSway) do
			if isNearAndVisible(cam, v.X, v.Z, sw.x, sw.y, sw.z, profile.cullDist) then
				sw.im.Rotation = math.sin(t * sw.freq + sw.phase) * sw.amp
			end
		end

		local maxFireflies = if profile.hideSecondary
			then 0
			else math.ceil(#fireflies * profile.particles)
		for i, ff in ipairs(fireflies) do
			if
				i <= maxFireflies
				and isNearAndVisible(cam, v.X, v.Z, ff.bx, ff.by, ff.bz, profile.cullDist)
			then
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
				local x = i % 3 == 0 and -10.5 or (i % 2 == 0 and -7.0 or 4.2)
				local z = x == -10.5 and -4.5 or -10.5
				if isNearAndVisible(cam, v.X, v.Z, x, 3.0, z, profile.cullDist) then
					m[2].Position = Vector3.new(
						x + math.sin(i + u * 4) * 1.2,
						(x == -10.5 and 3 or 5) + u * (cachedHeated and 6.2 or 3.6),
						z + 0.25
					)
					m[1].ImageTransparency = u
				else
					m[1].ImageTransparency = 1
				end
			else
				m[1].ImageTransparency = 1
			end
		end

		local maxFm = math.ceil(#forgeMotes * profile.particles)
		local forgeVis = isNearAndVisible(cam, v.X, v.Z, -28.5, 3.5, -14.5, profile.cullDist)
		for i, fm in ipairs(forgeMotes) do
			if i <= maxFm and forgeVis then
				local u = (t * (cachedForged and 0.8 or 0.42) + fm.idx * 0.29) % 1
				fm.a.Position = Vector3.new(
					-28.5 + math.sin(t * 2.4 + fm.idx * 1.7) * 1.8,
					3.2 + u * (cachedForged and 5.6 or 3.4),
					-14.5
				)
				fm.im.ImageTransparency = if cachedForged then u * 0.8 else 0.32 + u * 0.68
			else
				fm.im.ImageTransparency = 1
			end
		end

		if isNearAndVisible(cam, v.X, v.Z, 1.5, 7.5, -31.0, profile.cullDist + 16) then
			local nReady = world:GetAttribute("Count") or 0
			local dl = world:GetAttribute("Deadline") or 0
			local maxGm = math.ceil(#gateMotes * profile.particles)
			for i, gm in ipairs(gateMotes) do
				if i <= maxGm then
					local speed = if dl > 0 then 0.9 elseif nReady > 0 then 0.58 else 0.32
					local u = (t * speed + gm.idx * 0.31) % 1
					gm.a.Position = Vector3.new(
						1.5 + (gm.idx - 3.5) * 0.82 + math.sin(t * 2 + gm.idx) * 0.35,
						4.6 + u * 6.8,
						-30.88
					)
					gm.im.ImageTransparency = if nReady > 0 or dl > 0
						then u * 0.75
						else 0.40 + u * 0.60
				else
					gm.im.ImageTransparency = 1
				end
			end
		end

		-- Discrete pixel sprite animation (distance + frustum culled!)
		local tickId = math.floor(t * 6)
		if tickId ~= lastGenericTick then
			lastGenericTick = tickId
			for _, a in motion do
				if isNearAndVisible(cam, v.X, v.Z, a.x, 1.0, a.z, profile.cullDist) then
					frame(a.im, a.key, 1 + math.floor(tickId + a.phase) % #tiles[a.key])
				end
			end
		end
		for _, lp in ipairs(loopMotion) do
			if isNearAndVisible(cam, v.X, v.Z, lp.x, lp.y + 4, lp.z, profile.cullDist + 12) then
				local scaledFps = math.max(2, math.round(lp.fps * profile.loopScale))
				local lt = math.floor(t * scaledFps)
				if lt ~= lp.last then
					lp.last = lt
					frame(lp.im, lp.key, 1 + lt % #tiles[lp.key])
				end
			end
		end

		-- Blacksmith synchronized 2.0s cycle (culled when far away!)
		if isNearAndVisible(cam, v.X, v.Z, -28.3, 2.5, -13.1, profile.cullDist) then
			local sPhase = (t % 2.0) / 2.0
			local sIdx = if sPhase < 0.45
				then 1
				elseif sPhase < 0.60 then 2
				elseif sPhase < 0.78 then 3
				else 4
			if sIdx ~= lastSmithPhase then
				frame(smithIm, "v86_blacksmith", sIdx)
				if sIdx == 3 then
					anvilClang:Play()
				end
				lastSmithPhase = sIdx
			end
			if sIdx == 3 then
				local sp = (sPhase - 0.60) / 0.18
				forgeImpactLight.Brightness = (1 - sp) * 2.4
				local maxAsp = math.ceil(#anvilSparks * profile.particles)
				for i, asp in ipairs(anvilSparks) do
					if i <= maxAsp then
						local ang = asp.idx * 1.05 - 0.4
						asp.a.Position = Vector3.new(
							-28.3 + math.cos(ang) * (0.4 + sp * 2.4),
							3.0 + math.sin(ang) * (0.5 + sp * 1.8) - sp * sp * 1.2,
							-12.8
						)
						asp.im.ImageTransparency = sp * 0.9
					else
						asp.im.ImageTransparency = 1
					end
				end
			elseif sIdx == 4 then
				local cool = 1 - (sPhase - 0.78) / 0.22
				forgeImpactLight.Brightness = cool * 0.7
				for _, asp in ipairs(anvilSparks) do
					asp.im.ImageTransparency = 1
				end
			else
				forgeImpactLight.Brightness = 0.08
				for _, asp in ipairs(anvilSparks) do
					asp.im.ImageTransparency = 1
				end
			end
		else
			for _, asp in ipairs(anvilSparks) do
				asp.im.ImageTransparency = 1
			end
		end

		-- Trainee smooth step-back when Hero enters Range
		local heroInRange = math.abs(v.X + 30.5) < 5.5 and math.abs(v.Z - 6.0) < 4.5
		local targetX = heroInRange and -24.2 or -27.2
		traineeAnchor.Position =
			traineeAnchor.Position:Lerp(Vector3.new(targetX, 0.14, 6.0), 1 - math.exp(-dt * 8))
		if heroInRange then
			frame(traineeIm, "v86_trainee", 4)
		else
			local tp = (t % 2.8) / 2.8
			local tf = if tp < 0.35 then 1 elseif tp < 0.65 then 2 elseif tp < 0.82 then 3 else 4
			frame(traineeIm, "v86_trainee", tf)
		end

		-- Gentle lantern glow pulse (smooth dt!)
		for _, a in lamps do
			if isNearAndVisible(cam, v.X, v.Z, a.x, a.y, a.z, profile.cullDist) then
				local boost = cachedForged and -0.14 or 0
				a.im.ImageTransparency =
					math.clamp(a.base + boost + 0.06 * math.sin(t * 4.5 + a.phase), 0.15, 0.9)
			end
		end
	end

	-- Dummy hit shake & sparks (smooth dt)
	if t < hitUntil then
		dummyIm.Rotation = math.sin(t * 55) * 11
		dummyIm.ImageColor3 = Color3.fromRGB(255, 224, 150)
		local p = 1 - (hitUntil - t) / 0.18
		for _, ds in ipairs(dummySparks) do
			local ang = ds.idx * 2.1
			ds.a.Position = Vector3.new(
				-30.5 + math.cos(ang) * (1.2 + p * 2.6),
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

	-- === LOW-FREQUENCY TICK (~10 Hz): HARD POINTLIGHT CAPS + HUD + READY CASCADE ===
	logicAccum += dt
	if logicAccum < 0.10 then
		return
	end
	logicAccum = 0

	cachedHeated = t - (world:GetAttribute("Fire") or 0) < 15
	cachedForged = t - (world:GetAttribute("Workshop") or 0) < 20
	local start = world:GetAttribute("Start") or 0
	local deadline = world:GetAttribute("Deadline") or 0
	local n = world:GetAttribute("Count") or 0
	local total = world:GetAttribute("Total") or 1
	local ready = me:GetAttribute("Ready")
	local hideHud = world:GetAttribute("HideHud") == true

	-- Hard M-001 PointLight Cap Enforcement (Low <= 3, Med <= 6, High <= 10, Arena = 0)
	if arena then
		for _, wl in ipairs(managedLights) do
			wl.light.Enabled = false
		end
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
		local candidates = {}
		for _, wl in ipairs(managedLights) do
			local dist = math.sqrt((v.X - wl.x) ^ 2 + (v.Z - wl.z) ^ 2)
			local maxR = if wl.priority <= 2 then 95 else profile.lightRange
			if dist <= maxR then
				table.insert(candidates, { entry = wl, dist = dist })
			else
				wl.light.Enabled = false
			end
		end
		table.sort(candidates, function(a, b)
			if a.entry.priority ~= b.entry.priority then
				return a.entry.priority < b.entry.priority
			end
			return a.dist < b.dist
		end)
		for idx, item in ipairs(candidates) do
			local wl = item.entry
			if idx <= profile.maxLights then
				wl.light.Enabled = true
				local boost = if (wl.group == "forge" or wl.group == "lamp") and cachedForged
					then 1.32
					else 1.0
				if wl.group == "hearth" then
					wl.light.Brightness = (cachedHeated and 2.1 or 1.35) + math.sin(t * 7.2) * 0.14
					wl.light.Range = cachedHeated and 28 or 24
				elseif wl.group == "gate" then
					wl.light.Brightness = if deadline > 0
						then 2.1 + math.sin(t * 7) * 0.3
						else 1.0 + math.sin(t * 2.2) * 0.12
				elseif wl.group ~= "forge_impact" then
					wl.light.Brightness = wl.base * boost + math.sin(t * 4.2 + wl.phase) * 0.10
				end
			else
				wl.light.Enabled = false
			end
		end
		firelight.ImageTransparency = (cachedHeated and 0.28 or 0.48) + 0.06 * math.sin(t * 7.5)
		flame.Size = UDim2.fromScale(1, cachedHeated and 1.35 or 1)
	end

	-- Sequential Ready light cascade
	local readyTarget = (n > 0 or deadline > 0) and 1 or 0
	local waveRate = if readyTarget > readyWave then 0.85 else -1.0
	readyWave = math.clamp(readyWave + waveRate * 0.10, 0, 1)
	local seg1 = math.clamp(readyWave / 0.30, 0, 1)
	local seg2 = math.clamp((readyWave - 0.25) / 0.30, 0, 1)
	local seg3 = math.clamp((readyWave - 0.50) / 0.30, 0, 1)
	local seg4 = math.clamp((readyWave - 0.72) / 0.28, 0, 1)
	lowerGlyphLit.ImageTransparency = 1 - seg1 * 0.92
	landingSunLit.ImageTransparency = 1 - seg2 * 0.92
	upperGlyphLit.ImageTransparency = 1 - seg3 * 0.92
	for _, bl in ipairs(stairBrazierLights) do
		if bl.Enabled then
			bl.Brightness = 1.0 + seg1 * 0.70
		end
	end
	for _, ll in ipairs(landingLampLights) do
		if ll.Enabled then
			ll.Brightness = 0.8 + seg2 * 0.65
		end
	end

	local gateIdle = math.sin(t * 1.8) * 0.05
	local gatePulse = math.sin(t * 6.5) * 0.07
	ring.ImageTransparency = 0
	if deadline > 0 then
		gateGlow.ImageTransparency = math.clamp(0.02 + math.abs(gatePulse), 0, 0.22)
		gateWash.ImageTransparency = 0.32 + math.abs(gatePulse)
	else
		gateGlow.ImageTransparency = math.clamp(0.62 - seg4 * 0.56 + gateIdle, 0.04, 0.72)
		gateWash.ImageTransparency = math.clamp(0.68 - seg4 * 0.30 + gateIdle * 0.5, 0.28, 0.80)
	end
	readyCircle.ImageTransparency = if deadline > 0
		then 0.12 + math.abs(gatePulse)
		else math.clamp(0.58 - seg3 * 0.38, 0.14, 0.65)
	for i, runeImg in ipairs(gateRunes) do
		if i <= n then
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
	heading.Visible = not hideHud and (arena or ready or n > 0 or nearby == "Gate" or v.Z > -14)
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
		elseif v.X > 36 then "EAST   /   MEADOW & BRIDGE"
		elseif v.X < -21 and v.Z < -6 then "WEST   /   FOOTHILL FORGE"
		elseif v.X < -22 then "WEST   /   TRAINING YARD"
		elseif v.X > 12 and v.Z < -2 then "EAST   /   GUILD HALL"
		elseif v.Z > 14 then "SOUTH   /   OLD VILLAGE ROAD"
		else "EMBERFALL VALLEY   /   GATE NORTH"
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
