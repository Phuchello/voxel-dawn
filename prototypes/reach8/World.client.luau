local P = game:GetService("Players")
local R = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local me = P.LocalPlayer

local loadT0 = os.clock()
local persistentConns = {}
local playerConns = {}
local charConns = {}
local liveConns = 0
local dynamicConns = 0
local cleanedConns = 0

local function trackConn(c)
	liveConns += 1
	table.insert(persistentConns, c)
	return c
end

local function disconnectList(list)
	if not list then
		return
	end
	for i = #list, 1, -1 do
		local c = list[i]
		if c then
			c:Disconnect()
			cleanedConns += 1
			dynamicConns = math.max(0, dynamicConns - 1)
			liveConns = math.max(0, liveConns - 1)
		end
		list[i] = nil
	end
end

local function trackDynamicConn(bucket, key, c)
	local list = bucket[key]
	if not list then
		list = {}
		bucket[key] = list
	end
	table.insert(list, c)
	dynamicConns += 1
	liveConns += 1
	return c
end

-- Adaptive Graphics #62 (M-001 contract from origin/main @ 55065e1):
-- READ ONLY LocalPlayer:GetAttribute("VDGraphicsTier") or "Medium".
-- Never write VDGraphicsTier here, never send it to the server, zero parallel FPS monitors.
local TIER_PROFILES = {
	Low = {
		maxLights = 3,
		lightRange = 36,
		maxParticles = 8,
		particles = 0.20,
		waterFps = 6,
		foliageFps = 0,
		parallax = 0,
		cullDist = 48,
		hideSecondary = true,
		loopScale = 0.50,
	},
	Medium = {
		maxLights = 6,
		lightRange = 48,
		maxParticles = 20,
		particles = 0.55,
		waterFps = 8,
		foliageFps = 6,
		parallax = 1,
		cullDist = 68,
		hideSecondary = false,
		loopScale = 0.75,
	},
	High = {
		maxLights = 10,
		lightRange = 68,
		maxParticles = 40,
		particles = 1.00,
		waterFps = 12,
		foliageFps = 9,
		parallax = 2,
		cullDist = 92,
		hideSecondary = false,
		loopScale = 1.00,
	},
}
local function currentTierProfile()
	local name = me:GetAttribute("VDGraphicsTier") or "Medium"
	return TIER_PROFILES[name] or TIER_PROFILES.Medium
end
local activeProfile = currentTierProfile()
local reduceFlashes = me:GetAttribute("ReduceFlashes") == true
local reduceShake = me:GetAttribute("ReduceCameraShake") == true
trackConn(me:GetAttributeChangedSignal("VDGraphicsTier"):Connect(function()
	activeProfile = currentTierProfile()
end))
trackConn(me:GetAttributeChangedSignal("ReduceFlashes"):Connect(function()
	reduceFlashes = me:GetAttribute("ReduceFlashes") == true
end))
trackConn(me:GetAttributeChangedSignal("ReduceCameraShake"):Connect(function()
	reduceShake = me:GetAttribute("ReduceCameraShake") == true
end))

-- V9.1 atmospheric twilight lighting: warm living village sanctuary (zero pitch-black outer void!)
Lighting.ClockTime = 0
Lighting.FogColor = Color3.fromRGB(36, 48, 82)
Lighting.FogStart = 95
Lighting.FogEnd = 270
Lighting.Ambient = Color3.fromRGB(84, 96, 136)
Lighting.OutdoorAmbient = Color3.fromRGB(76, 90, 130)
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
local RiverShape = require(R:WaitForChild("RiverShape"))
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
local decodeElapsedMs = (os.clock() - loadT0) * 1000.0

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
	gui.ClipsDescendants = true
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
	gui.ClipsDescendants = true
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
		-- Seamless world-aligned 8 px/stud tiled meadow across all 4 split valley slabs!
		p.Color = Color3.fromRGB(36, 56, 50)
		p.Material = Enum.Material.SmoothPlastic
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		-- Push 230x190 valley floor SurfaceGui far back in Roblox 3D-GUI sort depth so north backdrop/vista/ruins render cleanly in front of it.
		gui.ZOffset = -120
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(
			math.max(16, math.round(p.Size.Z * 8)),
			math.max(16, math.round(p.Size.X * 8))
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
		local tileImg = Instance.new("ImageLabel")
		tileImg.BackgroundTransparency = 1
		tileImg.ResampleMode = Enum.ResamplerMode.Pixelated
		tileImg.ImageContent = atlasContents.meadow_tile
		tileImg.ScaleType = Enum.ScaleType.Tile
		tileImg.TileSize = UDim2.fromOffset(128, 128)
		tileImg.ImageColor3 = Color3.fromRGB(205, 214, 228)
		local minX = (p.Position.X - L.Origin.X) - p.Size.X * 0.5
		local minZ = (p.Position.Z - L.Origin.Z) - p.Size.Z * 0.5
		tileImg.Position = UDim2.fromOffset(-((minX * 8) % 128), -((minZ * 8) % 128))
		tileImg.Size = UDim2.new(1, 256, 1, 256)
		tileImg.Parent = canvas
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
trackConn(world.ChildAdded:Connect(dress))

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

local function sprite(k, x, y, z, w, fade, alpha, h, fadeAlpha, occKind)
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(x, y + 0.19, z)
	a.Parent = anchors
	local r = tiles[k][1]
	local finalH = h or w * r[4] / r[3]
	local gui = Instance.new("BillboardGui")
	gui.Name = k
	gui.Size = UDim2.fromScale(w, finalH)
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
			h = finalH,
			kind = occKind or "prop",
			fadeAlpha = fadeAlpha or 0.62,
			current = alpha or 0,
		})
	end
	return im, a, gui
end

local function prop(k, x, y, z, w, fadeAlpha)
	local sx, sz = x + w * 0.06, z + w * 0.05
	floorFx("v85_cast_shadow", sx, y + 0.04, sz, w * 0.96, w * 0.30, -8, 0.24)
	local im, a, gui = sprite(k, x, y, z, w, true, 0, nil, fadeAlpha)
	if k == "a16_w2_pine" or k == "pine" or k == "v92_pine_crooked" then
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

local function addLoopSprite(k, x, y, z, w, h, fps, fade, alpha, fadeAlpha, occKind)
	local im, a, gui = sprite(k, x, y, z, w, fade, alpha, h, fadeAlpha, occKind)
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
	p.Size = Vector3.new(w, 0.02, 1.0)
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
	p.Size = Vector3.new(1.0, 0.02, d)
	p.Transparency = 1
	p.Position = pos(x, y + 0.03, z)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = world
	floorArt(p, "v85_stone_curb_v", true, 5, -5, Color3.fromRGB(224, 228, 238))
end

local function stairCheek(x, yBottom, yTop, zSouth, zNorth)
	local p = Instance.new("WedgePart")
	p.Name = "StairCheek"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = Color3.fromRGB(82, 92, 114)
	p.Material = Enum.Material.Slate
	p.Size = Vector3.new(0.55, yTop - yBottom + 0.06, math.abs(zSouth - zNorth) + 0.06)
	p.CFrame = CFrame.new(pos(x, (yBottom + yTop) / 2, (zSouth + zNorth) / 2))
		* CFrame.Angles(0, math.pi, 0)
	p.Parent = world
end

local function softGlow(x, y, z, w, alpha)
	local im = sprite("v84_soft_glow", x, y - w * 0.32, z + 0.25, w, false, alpha or 0.58)
	table.insert(lamps, { im = im, base = alpha or 0.58, phase = x, x = x, z = z, y = y })
	return im
end

-- Roof-only selective occlusion helper using zero-byte atlas sub-rects (_base + _roof).
-- Both halves live inside ONE BillboardGui so zero vertical split can ever appear at any camera angle!
local function splitBuilding(key, x, y, z, w, h, roofFadeAlpha)
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(x, y + 0.19, z)
	a.Parent = anchors
	local gui = Instance.new("BillboardGui")
	gui.Name = key
	gui.Size = UDim2.fromScale(w, h)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.Adornee = a
	gui.LightInfluence = 0
	gui.MaxDistance = 240
	gui.Parent = a

	local roofIm = image(gui, key .. "_roof")
	roofIm.Position = UDim2.fromScale(0, 0)
	roofIm.Size = UDim2.fromScale(1, 0.52)
	roofIm.ImageTransparency = 0

	local baseIm = image(gui, key .. "_base")
	baseIm.Position = UDim2.fromScale(0, 0.52)
	baseIm.Size = UDim2.fromScale(1, 0.48)
	baseIm.ImageTransparency = 0

	table.insert(occluders, {
		im = roofIm,
		x = x,
		y = y,
		z = z + 0.2,
		w = w,
		h = h,
		topFrac = 0.52,
		kind = "roof",
		fadeAlpha = roofFadeAlpha or 0.72,
		current = 0,
		tag = key,
	})
	return baseIm, roofIm
end

-- Canopy-only selective occlusion & rooted sway helper using zero-byte atlas sub-rects (_canopy + _trunk).
-- Bottom 28% trunk stays firmly static & opaque; top 72% canopy pivots gently at trunk seam and fades on overlap!
local treeSwayCounter = 0
local function splitTree(key, x, y, z, w, tint, fadeAlpha)
	local r = tiles[key][1]
	local h = w * r[4] / r[3]
	local sx, sz = x + w * 0.06, z + w * 0.05
	floorFx("v85_cast_shadow", sx, y + 0.04, sz, w * 0.96, w * 0.30, -8, 0.24)
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(x, y + 0.19, z)
	a.Parent = anchors
	local gui = Instance.new("BillboardGui")
	gui.Name = key
	gui.Size = UDim2.fromScale(w, h)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.Adornee = a
	gui.LightInfluence = 0
	gui.MaxDistance = 240
	gui.Parent = a

	local trunkIm = image(gui, key .. "_trunk")
	trunkIm.Position = UDim2.fromScale(0, 0.72)
	trunkIm.Size = UDim2.fromScale(1, 0.28)
	trunkIm.ImageTransparency = 0

	local canopyIm = image(gui, key .. "_canopy")
	canopyIm.AnchorPoint = Vector2.new(0.5, 1.0)
	canopyIm.Position = UDim2.fromScale(0.5, 0.72)
	canopyIm.Size = UDim2.fromScale(1, 0.72)
	canopyIm.ImageTransparency = 0

	if tint then
		trunkIm.ImageColor3 = tint
		canopyIm.ImageColor3 = tint
	end

	treeSwayCounter += 1
	local freq = 0.71 + (treeSwayCounter % 5) * 0.17
	local phase = (x * 0.37 + z * 0.23) + treeSwayCounter * 1.13
	table.insert(breezeSway, {
		im = canopyIm,
		amp = 0.75,
		freq = freq,
		phase = phase,
		x = x,
		z = z,
		y = y,
	})
	table.insert(occluders, {
		im = canopyIm,
		trunkIm = trunkIm,
		trunkRatio = if key == "v93_pine_cluster" then 0.90 else 0.72,
		x = x,
		y = y,
		z = z + 0.15,
		w = w,
		h = h,
		topFrac = 1.0,
		kind = "canopy",
		fadeAlpha = fadeAlpha or 0.75,
		current = 0,
		trunkCurrent = 0,
		tag = key,
	})
	return canopyIm, trunkIm, a, gui
end

local function overlaySurface(name, key, x0, x1, z0, z1, y, zOff, tint)
	local w, d = x1 - x0, z1 - z0
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(w, 0.02, d)
	p.Position = pos((x0 + x1) / 2, y, (z0 + z1) / 2)
	p.Parent = world
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.ZOffset = zOff
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(math.round(d * 16), math.round(w * 16))
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	gui.Parent = p
	local canvas = Instance.new("Frame")
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromScale(w / d, d / w)
	canvas.BackgroundTransparency = 1
	canvas.Rotation = 90
	canvas.Parent = gui
	local im = image(canvas, key)
	if tint then
		im.ImageColor3 = tint
	end
	return im, p
end

-- === 1. V9.3.3 REAL-PIXEL OVERLAYS (CONTINUOUS RIVER & SOUTH ROAD PAST ALL CAMERA EDGES!) ===
overlaySurface("V92RiverWater", "v92_river_sheet", 20, 44, -20, 20, 0.022, -11)
overlaySurface("V93RiverWaterSouth", "v93_river_south_sheet", 20, 44, 20, 48, 0.022, -11)
overlaySurface("V93WestTrails", "v93_west_trails_overlay", -38, -16, -16, 12, 0.025, -10)
overlaySurface("V92PlazaOverlay", "v92_plaza_overlay", -24, 26, -12, 18, 0.026, -9)
overlaySurface("V93SouthRoadOverlay", "v93_south_road_overlay", -14, 10, 18, 48, 0.026, -9)
overlaySurface("V92EastYardOverlay", "v92_east_yard_overlay", 34, 54, 0, 20, 0.026, -9)

-- === 2. LIVE DIRECTIONAL N->S RIVER FLOW, SPRAY, REEDS, SMOKE, LEAF & BIRD POOLS ===
local brookShimmers = {}
for i = 1, 8 do
	local sz = -13.0 + (i - 1) * 4.0
	local xc = RiverShape.sampleFast(sz)
	local sim, sp = floorFx("v93_water_flow", xc, 0.045, sz, 2.2, 2.0, -6, 0.35)
	table.insert(brookShimmers, {
		im = sim,
		part = sp,
		phase = (i - 1) / 8.0,
		lastF = -1,
		lastAlpha = 0.35,
		lastX = xc,
		lastZ = sz,
	})
end

local waterfallSpray = {}
for i = 1, 2 do
	local sim =
		floorFx("v93_splash", 31.8 + i * 1.4, 0.046, -17.6 + (i % 2) * 0.45, 5.8, 3.2, -4, 0.24)
	table.insert(waterfallSpray, { im = sim, phase = i * 0.45, lastF = -1, lastAlpha = 0.24 })
end

-- Real-pixel riverbank reed clusters swaying at real throttled foliageFps (0 / 6 / 9 Hz!)
local reedsSway = {}
for i, rd in ipairs({
	{ 24.4, 2.0, 2.6 },
	{ 23.6, -4.4, 2.8 },
	{ 24.2, -10.8, 2.6 },
	{ 26.8, -16.8, 2.9 },
	{ 37.8, -14.0, 2.8 },
	{ 36.6, -7.8, 2.5 },
	{ 37.2, 7.6, 2.6 },
	{ 38.2, 13.8, 2.8 },
}) do
	local rim, ra = sprite("v93_reeds_sway", rd[1], 0, rd[2], rd[3], false, 0, rd[3])
	for mIdx = #motion, 1, -1 do
		if motion[mIdx].im == rim then
			table.remove(motion, mIdx)
		end
	end
	table.insert(reedsSway, { im = rim, a = ra, x = rd[1], z = rd[2], phase = i * 0.37, lastF = 1 })
end

-- Chimney smoke rising gently above Eastern Cottage roof
local smokePuffs = {}
for i = 1, 3 do
	local sim, sa = sprite("v92_smoke_puff", 48.2, 9.6, 9.0, 1.5, false, 0.75, 1.5)
	table.insert(smokePuffs, { im = sim, a = sa, phase = (i - 1) / 3.0 })
end

-- Sparse falling amber autumn leaves around Amber Tree (with resting pauses!)
local fallingLeaves = {}
for i = 1, 4 do
	local lim, la = sprite("v92_leaf_fall", -15.5, 4.0, -8.5, 0.52, false, 0.9, 0.52)
	table.insert(fallingLeaves, { im = lim, a = la, phase = i * 0.25 })
end

-- 2 distant gliding twilight birds across L0/L1 sky
local birds = {}
for i = 1, 2 do
	local bim, ba = sprite("v92_bird", -20, 17 + i * 2.5, -42, 1.6, false, 0.35, 0.9)
	table.insert(birds, { im = bim, a = ba, phase = i * 0.45, lastF = -1 })
end

-- Golden pulsing reflection glints directly beneath both East Bridge lanterns
local waterLanternGlows = {}
for _, gl in { { 26.8, 5.2 }, { 34.8, 5.2 } } do
	local gim = floorFx("v86_warm_bounce", gl[1], 0.038, gl[2], 3.2, 2.2, -5, 0.62)
	table.insert(waterLanternGlows, { im = gim, x = gl[1], z = gl[2], phase = gl[1] * 0.4 })
end

-- L0 Parallax cloud banks & atmospheric dusk mist ribbons (tier-scaled: Low 0, Med 1, High 2!)
local mistRibbons = {}
for i, mp in ipairs({
	{ -24, 3.2, -34, 28, 12, 0.66, 1 },
	{ 26, 3.0, -32, 30, 12, 0.66, 1 },
	{ 48, 2.2, -16, 24, 10, 0.72, 2 },
	{ 46, 1.8, 22, 26, 10, 0.74, 2 },
	{ -32, 2.0, 26, 26, 10, 0.74, 2 },
}) do
	local mim, ma = sprite("v91_valley_mist", mp[1], mp[2], mp[3], mp[4], false, mp[6], mp[5])
	table.insert(mistRibbons, {
		im = mim,
		a = ma,
		bx = mp[1],
		by = mp[2],
		bz = mp[3],
		phase = i * 1.4,
		layer = mp[7],
		baseA = mp[6],
	})
end
local cloudParallax = {}
for i, cp in ipairs({
	{ -26, 13, -52, 22, 7.5 },
	{ 14, 14, -55, 24, 8.0 },
	{ 44, 12, -50, 20, 7.0 },
}) do
	local cim, ca = sprite("cloud_bank", cp[1], cp[2], cp[3], cp[4], false, 0.72, cp[5])
	cim.ImageColor3 = Color3.fromRGB(110, 126, 174)
	table.insert(
		cloudParallax,
		{ im = cim, a = ca, bx = cp[1], by = cp[2], bz = cp[3], phase = i * 1.8 }
	)
end

-- === 3. PROPERLY SCALED INHABITED HOMESTEADS (13.0 x 11.2 studs vs 5.0-stud Hero, ROOF-ONLY OCCLUSION!) ===
-- 1) Eastern Cottage Compound across the arched stone bridge (REAL v93_cottage_garden!)
floorFx("v85_cast_shadow", 45.2, 0.05, 10.6, 13.6, 4.0, -8, 0.24)
splitBuilding("v86_distant_cottage", 44.5, -0.2, 9.5, 13.0, 11.2, 0.72)
softGlow(46.2, 2.8, 11.4, 4.2, 0.50)
addLight(46.2, 3.0, 11.4, Color3.fromRGB(255, 202, 126), 0.72, 14, "lamp", 3)
prop("v93_cottage_garden", 48.2, 0, 12.6, 6.2, 0.55)
prop("v86_fence", 39.2, 0, 13.0, 3.8)
prop("v86_fence", 51.8, 0, 13.0, 3.8)
prop("v86_firewood", 40.2, 0, 10.4, 2.8)
prop("barrel", 49.8, 0, 10.4, 2.0)
prop("supply_crate", 40.0, 0, 12.2, 2.2)
prop("rope", 41.6, 0, 11.8, 1.8)

-- 2) SW Village Homestead framing Old South Village Road
floorFx("v85_cast_shadow", -17.8, 0.05, 24.0, 13.6, 4.0, -8, 0.24)
splitBuilding("v86_distant_cottage", -18.5, -0.2, 23.0, 13.0, 11.2, 0.72)
softGlow(-16.8, 2.8, 24.8, 4.2, 0.50)
prop("v86_fence", -12.8, 0, 26.2, 4.0)
prop("v86_firewood", -23.4, 0, 24.0, 2.8)
prop("barrel", -13.6, 0, 24.4, 2.0)

-- === 4. L0/L1 REAL-PIXEL TWILIGHT VALLEY BACKDROP, DISTANT RUINS & SUN GATE CANYON VISTA ===
-- Vertical SurfaceGuis (ZOffset -25 / -18) sort cleanly ABOVE ValleyFloor (-120) and BELOW GateCourt (-12) / distant ruins.
local valleyBgs = {}
for _, bx in ipairs({ -64, 0, 64 }) do
	local bp = Instance.new("Part")
	bp.Name = "V93ValleyBackdrop"
	bp.Anchored = true
	bp.CanCollide = false
	bp.CanQuery = false
	bp.CanTouch = false
	bp.CastShadow = false
	bp.Transparency = 1
	bp.Size = Vector3.new(72, 22.5, 0.06)
	bp.Position = pos(bx, 11.25, -43.5)
	bp.Parent = world
	local bgGui = Instance.new("SurfaceGui")
	bgGui.Face = Enum.NormalId.Back
	bgGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	bgGui.CanvasSize = Vector2.new(512, 160)
	bgGui.LightInfluence = 0
	bgGui.ZOffset = -25
	bgGui.Parent = bp
	local bgIm = image(bgGui, "v93_valley_backdrop")
	bgIm.ImageColor3 = Color3.fromRGB(204, 214, 238)
	bgIm.ImageTransparency = 0.02
	table.insert(valleyBgs, { part = bp, im = bgIm, bx = bx, by = 11.25, bz = -43.5, lastX = bx })
end
-- L1 desaturated ancient civilization ruins anchored on waterfall cliff crest & NW Gate terrace shoulder
local dr1 = sprite("distant_ruin", 34.5, 7.0, -24.5, 13.5, false, 0.14, 8.6)
dr1.ImageColor3 = Color3.fromRGB(128, 142, 182)
local dr2 = sprite("distant_ruin", -15.5, 3.6, -37.2, 13.0, false, 0.16, 8.2)
dr2.ImageColor3 = Color3.fromRGB(124, 138, 178)
sprite("fallen_arch", 23.0, 0, -21.5, 5.8, false, 0.06, 4.0).ImageColor3 =
	Color3.fromRGB(156, 168, 198)
prop("broken_column", -14.8, 0, -14.2, 2.2)
-- Broken Dawn Beacon environmental storytelling lore site (zero new quest/station!)
prop("beacon_dark", -12.6, 0, -13.6, 3.4)
prop("rubble", -13.6, 0, -12.8, 2.0)
prop("moss", -11.4, 0, -13.2, 1.8)
local gateVista
do
	local vp = Instance.new("Part")
	vp.Name = "V86GateVista"
	vp.Anchored = true
	vp.CanCollide = false
	vp.CanQuery = false
	vp.CanTouch = false
	vp.CastShadow = false
	vp.Transparency = 1
	vp.Size = Vector3.new(30, 15, 0.06)
	vp.Position = pos(1.5, 7.5, -41.5)
	vp.Parent = world
	local vgui = Instance.new("SurfaceGui")
	vgui.Face = Enum.NormalId.Back
	vgui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	vgui.CanvasSize = Vector2.new(320, 160)
	vgui.LightInfluence = 0
	vgui.ZOffset = -18
	vgui.Parent = vp
	gateVista = image(vgui, "v86_valley_vista")
	gateVista.ImageColor3 = Color3.fromRGB(224, 232, 250)
	gateVista.ImageTransparency = 0.06
end

-- === 5. ARCHITECTURAL CURBS, TERRACED WATERFALL CLIFFS & GROUNDING ===
stoneCurbV(-38.5, 2.0, -14.0, 13.0)
stoneCurbV(-20.5, 2.0, -18.25, 5.5)
stoneCurbH(-29.5, 2.0, -20.5, 18.8)
stoneCurbH(-36.0, 2.0, -7.5, 5.8)
stoneCurbH(-22.5, 2.0, -7.5, 4.6)
stairCheek(-33.2, 0.0, 2.05, -3.0, -7.0)
stairCheek(-24.8, 0.0, 2.05, -3.0, -7.0)

stoneCurbV(-12.0, 4.0, -31.0, 13.8)
stoneCurbV(18.5, 4.0, -33.5, 8.8)
stoneCurbH(3.25, 4.0, -37.5, 31.2)
stoneCurbH(-8.0, 4.0, -24.5, 8.8)
stoneCurbH(11.5, 4.0, -24.5, 9.8)
stairCheek(-6.7, 0.0, 2.05, -10.5, -14.5)
stairCheek(3.7, 0.0, 2.05, -10.5, -14.5)
stairCheek(-3.7, 2.0, 4.05, -20.5, -24.5)
stairCheek(6.7, 2.0, 4.05, -20.5, -24.5)

-- === 5B. V9.3 IRREGULAR WATERFALL CLIFF, CONTINUOUS CASCADE & ORGANIC TERRAIN LEDGES ===
-- ZERO rectangular cliff boxes! Single cohesive mossy cliff with central cleft feeding waterfall into plunge pool.
floorFx("v85_cast_shadow", 33.2, 0.04, -19.2, 22.0, 4.8, -8, 0.26)
sprite("v93_waterfall_cliff", 33.2, -0.35, -20.8, 24.0, false, 0, 13.5)
-- Continuous cascading 2-tier real-pixel waterfall (vertical SurfaceGui ZOffset=5 so it always sorts cleanly ABOVE V92RiverWater ZOffset=-11!)
local wfAnimIm
do
	local wp = Instance.new("Part")
	wp.Name = "V93WaterfallCascade"
	wp.Anchored = true
	wp.CanCollide = false
	wp.CanQuery = false
	wp.CanTouch = false
	wp.CastShadow = false
	wp.Transparency = 1
	wp.Size = Vector3.new(8.4, 11.8, 0.06)
	wp.Position = pos(33.2, 5.96, -18.2)
	wp.Parent = world
	local wgui = Instance.new("SurfaceGui")
	wgui.Face = Enum.NormalId.Back
	wgui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	wgui.CanvasSize = Vector2.new(96, 144)
	wgui.LightInfluence = 0
	wgui.ZOffset = 5
	wgui.Parent = wp
	wfAnimIm = image(wgui, "v93_waterfall_anim")
end
table.insert(loopMotion, {
	im = wfAnimIm,
	key = "v93_waterfall_anim",
	fps = 8,
	last = -1,
	x = 33.2,
	z = -18.2,
	y = 4.0,
})
-- Natural grassy-lip terrain ledges flanking stairs (clear of brick Forge floor!)
sprite("v93_terrain_ledge", -36.4, -0.1, -6.9, 6.8, false, 0, 3.8)
sprite("v93_terrain_ledge", -22.2, -0.1, -6.9, 5.6, false, 0, 3.6)
sprite("v93_terrain_ledge", -9.2, -0.1, -24.1, 8.8, false, 0, 4.4)
sprite("v93_terrain_ledge", 12.2, -0.1, -24.1, 9.6, false, 0, 4.6)
-- Rocky shoulder linking GateCourt East Wing (X=16.5..19.0) seamlessly into Waterfall Cliff (X=21..45)
sprite("v93_terrain_ledge", 19.6, 1.4, -27.2, 8.6, false, 0, 4.4)
sprite("v93_terrain_ledge", 22.8, 0.2, -23.4, 7.4, false, 0, 3.8)
prop("v93_mossy_rocks", 19.2, 4.0, -32.2, 2.8)
prop("v93_mossy_rocks", 22.4, 0, -21.2, 3.4)
prop("rubble", 17.6, 4.0, -30.6, 2.2)

-- Real-pixel mossy rock clusters anchoring rapids, cliff rim & Training Yard trail mouth
prop("v93_mossy_rocks", 25.0, 0, -17.6, 3.4)
prop("v93_mossy_rocks", 39.2, 0, -16.8, 3.6)
prop("v93_mossy_rocks", 24.6, 0, -6.2, 2.8)
prop("v93_mossy_rocks", 36.8, 0, -1.2, 2.8)
prop("v93_river_reeds", -24.4, 0, 4.0, 2.4)
prop("v93_mossy_rocks", -24.0, 0, 8.2, 2.6)
-- Subtle cohesive V9.3 reeds tufts softening outer rapids-to-meadow transition & downstream banks
prop("v93_river_reeds", 24.0, 0, -8.4, 2.2)
prop("v93_river_reeds", 23.6, 0, -1.6, 2.1)
prop("v93_river_reeds", 37.2, 0, -3.5, 2.2)
prop("v93_river_reeds", 38.0, 0, 11.2, 2.1)
prop("v93_mossy_rocks", 37.8, 0, 21.6, 2.8)
prop("v93_river_reeds", 29.4, 0, 23.8, 2.4)
prop("v93_river_reeds", 36.8, 0, 28.4, 2.5)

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

-- === 6. V9.3.4 SPLIT-CANOPY ALPINE PINES (STATIC TRUNK + ROOTED SWAY + SCREEN-SPACE OCCLUSION!) ===
local coolPineTint = Color3.fromRGB(154, 168, 198)
for _, pc in ipairs({
	{ -48, -24, 14.5, true },
	{ -48, 0, 14.0, false },
	{ -44, 22, 13.5, false },
	{ -34, 30, 13.5, true },
	{ 16, 33, 13.0, true },
	{ 26, -34, 14.5, true },
	{ 46, -20, 14.0, true },
	{ 54, -4, 13.5, false },
	{ 58, 18, 14.0, true },
	{ 56, 28, 13.5, true },
	{ -22, -36, 14.5, true },
	{ 18, -36, 14.5, true },
	{ -36, -34, 14.0, true },
}) do
	splitTree("v93_pine_cluster", pc[1], 0, pc[2], pc[3], if pc[4] then coolPineTint else nil, 0.75)
end
-- Framing shoulder pines beside waterfall cliff (clearly behind, zero blocking!)
splitTree("v93_pine_cluster", 22.8, 0, -25.5, 12.5, nil, 0.75)
splitTree("v93_pine_cluster", 43.2, 0, -25.5, 13.0, nil, 0.75)
-- Crisp individual pines framing far clear of Tailor, East Bridge & Eastern Cottage doorway
splitTree("a16_w2_pine", 19.2, 0, 26.8, 7.6, nil, 0.75)
splitTree("v92_pine_crooked", 53.5, 0, 24.5, 8.2, nil, 0.75)

-- L4 subtle foreground framing boughs at bottom-left & bottom-right corners (clear of Eastern Cottage!)
splitTree("pine", -36, 0, 24.5, 9.2, nil, 0.75)
splitTree("v92_pine_crooked", 56.5, 0, 21.5, 8.4, nil, 0.75)

-- V9.3.4 Five purposeful village storytelling props (zero new lights/particles!)
prop("barrel", -24.0, 0, -2.6, 1.9)
prop("sack", -22.6, 0, -2.2, 1.8)
prop("v93_mossy_rocks", 25.2, 0, 7.2, 2.4)
prop("v93_mossy_rocks", 36.4, 0, 1.8, 2.4)
prop("guide_sign", 2.8, 0, 19.2, 2.6, 0.55)

-- === 8. SUN GATE (embedded in Northern Mountain Ridge + Veo Loop + Ready Cascade) ===
local stairBrazierLights = {}
local landingLampLights = {}
for _, side in { -1, 1 } do
	local bx = if side == -1 then -7.8 else 4.8
	prop("burning_bowl", bx, 0, -10.1, 2.8, 0.65)
	softGlow(bx, 2.8, -10.1, 5.6, 0.54)
	local bl = addLight(bx, 2.6, -10.1, Color3.fromRGB(255, 184, 108), 1.0, 18, "brazier", 3)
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
addLight(1.5, 7.6, -29.8, Color3.fromRGB(255, 222, 140), 1.0, 26, "gate", 2)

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
gateSignAnchor.Position = Vector3.new(1.5, 4.7, -26.8)
gateSignAnchor.Parent = anchors
local gateSignGui = Instance.new("BillboardGui")
gateSignGui.Name = "SunGateSign"
gateSignGui.Size = UDim2.fromScale(5.2, 0.90)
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
addLight(-10.5, 2.3, -4.5, Color3.fromRGB(255, 184, 104), 1.65, 26, "hearth", 1)
floorFx("v86_warm_bounce", -10.8, 0.05, -5.0, 10.0, 8.0, -5, 0.34)
floorFx("v85_cast_shadow", -14.8, 0.05, -8.0, 11.2, 3.6, -8, 0.22)
sprite("a16_tree_trunk", -15.5, -0.25, -8.5, 12, false, 0, 11)
addLoopSprite("v85_loop_amber_tree", -15.5, -0.25, -8.45, 12, 11, 8, true, 0, 0.75, "canopy")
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
-- Living Central Plaza: real pixel camp_bench, cracked sun inlay & off-path signpost!
floorFx("v86_cracked_sun_inlay", -3.0, 0.04, -3.0, 7.6, 4.0, -7, 0.24)
prop("camp_bench", -6.8, 0, -6.0, 3.6, 0.55)
prop("camp_bench", -7.2, 0, -1.5, 3.6, 0.55)
prop("v86_firewood", -14.8, 0, -3.2, 2.4, 0.55)
prop("ash", -10.5, 0, -3.9, 3.0, 0.55)
prop("guide_sign", 4.8, 0, -2.6, 2.8, 0.55)
-- Plaza lamp post shifted cleanly off the central walking lane beside the hearth bench!
prop("lamp_light", -4.2, 0, -7.6, 1.8, 0.65)
softGlow(-4.2, 2.0, -7.6, 4.2, 0.52)
addLight(-4.2, 2.4, -7.6, Color3.fromRGB(255, 204, 130), 0.78, 14, "lamp", 3)
floorFx("v84_leaf_carpet", -15.5, 0.07, -8.3, 8.8, 6.0, -6, 0.12)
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

-- === 11. GUILD HALL, TAILOR SHOP, ARCHED BRIDGE & TWO-TIER WATERFALL (ROOF-ONLY OCCLUSION!) ===
floorFx("v85_cast_shadow", 18.8, 0.05, -13.5, 17.5, 4.8, -8, 0.24)
splitBuilding("a16_w2_guild_hall", 18.0, -0.2, -14.8, 17.5, 13.8, 0.72)
addLight(18.0, 3.2, -12.6, Color3.fromRGB(255, 206, 138), 0.85, 16, "lamp", 3)
prop("r_records", 13.8, 0, -11.6, 3.4)
prop("r_desk", 22.8, 0, -11.4, 5.6)
prop("mode_board", 11.2, 0, -10.8, 3.4)
prop("banner_torn", 10.2, 0, -12.4, 2.0, 0.65)

floorFx("v85_cast_shadow", 14.1, 0.05, 6.8, 11.4, 3.4, -8, 0.24)
splitBuilding("v86_outfitter_shop", 13.5, -0.25, 6.2, 10.8, 8.8, 0.72)
sprite("wardrobe", 16.2, -0.05, 6.6, 2.6, false, 0)
softGlow(13.2, 2.2, 6.6, 4.0, 0.52)
-- Doorway lamp shifted clearly off the walking lane!
prop("lamp_light", 9.0, 0, 5.0, 1.8, 0.65)
addLight(9.0, 2.5, 5.0, Color3.fromRGB(255, 206, 138), 0.85, 14, "lamp", 3)
prop("books", 11.6, 0, 6.8, 2)
prop("candle_light", 11.0, 1.4, 6.6, 0.7)

-- Tailor cobblestone apron grounding seam-breakers
prop("moss", 10.2, 0, 7.8, 1.6)
prop("grass", 16.8, 0, 7.8, 1.5)
prop("barrel", 17.4, 0, 6.4, 1.8)

-- === 11B. ALIGNED ARCHED BRIDGE (DECK ON RAMPS 0->+0.75->0, SEPARATE BACK & LOW FRONT RAILS!) ===
do
	local function deckOverlay(name, x, y, z, w, d, yawRad, pitchRad)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = Vector3.new(w, 0.04, d)
		p.CFrame = CFrame.new(pos(x, y, z)) * CFrame.Angles(0, yawRad or 0, pitchRad or 0)
		p.Parent = world
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.ZOffset = -3
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(math.round(d * 16), math.round(w * 16))
		gui.LightInfluence = 0
		gui.Parent = p
		local canvas = Instance.new("Frame")
		canvas.AnchorPoint = Vector2.new(0.5, 0.5)
		canvas.Position = UDim2.fromScale(0.5, 0.5)
		canvas.Size = UDim2.fromScale(w / d, d / w)
		canvas.BackgroundTransparency = 1
		canvas.Rotation = 90
		canvas.Parent = gui
		local im = image(canvas, "v93_bridge_deck")
		im.ScaleType = Enum.ScaleType.Tile
		im.TileSize = UDim2.fromOffset(64, 32)
	end
	local slopeAng = math.atan2(0.75, 3.2)
	deckOverlay("V93BridgeDeckW", 26.4, 0.40, 4.5, 3.35, 4.4, 0, slopeAng)
	deckOverlay("V93BridgeDeckC", 30.8, 0.77, 4.5, 5.7, 4.4, 0, 0)
	deckOverlay("V93BridgeDeckE", 35.2, 0.40, 4.5, 3.35, 4.4, 0, -slopeAng)
end
-- Back parapet rail (north side, z=2.12 — strictly BEHIND Hero walking across bridge!)
local _, _, brBackGui = sprite("v93_bridge_rail_back", 30.8, 0.40, 2.12, 12.2, false, 0, 2.8)
brBackGui.SizeOffset = Vector2.new(0, 0.5)
-- Low front parapet rail (south side, z=6.88 — strictly IN FRONT of Hero's feet, low so torso/head stay crisp!)
do
	local fp = Instance.new("Part")
	fp.Name = "V93BridgeRailFront"
	fp.Anchored = true
	fp.CanCollide = false
	fp.CanQuery = false
	fp.CanTouch = false
	fp.CastShadow = false
	fp.Transparency = 1
	fp.Size = Vector3.new(12.2, 1.55, 0.06)
	fp.Position = pos(30.8, 0.90, 6.88)
	fp.Parent = world
	local fgui = Instance.new("SurfaceGui")
	fgui.Face = Enum.NormalId.Back
	fgui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	fgui.CanvasSize = Vector2.new(192, 32)
	fgui.LightInfluence = 0
	fgui.ZOffset = 4
	fgui.Parent = fp
	image(fgui, "v93_bridge_rail_front")
end
softGlow(25.9, 2.6, 4.2, 3.6, 0.56)
softGlow(35.7, 2.6, 4.2, 3.6, 0.56)
addLight(25.9, 2.8, 4.2, Color3.fromRGB(255, 206, 138), 0.78, 13, "lamp", 3)
addLight(35.7, 2.8, 4.2, Color3.fromRGB(255, 206, 138), 0.72, 12, "lamp", 3)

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
trackConn(P.PlayerRemoving:Connect(function(p)
	disconnectList(charConns[p])
	charConns[p] = nil
	disconnectList(playerConns[p])
	playerConns[p] = nil
	clearHero(p)
end))
local function hide(b)
	if b:IsA("BasePart") or b:IsA("Decal") then
		b.Transparency = 1
	end
end
local function connect(p)
	disconnectList(charConns[p])
	disconnectList(playerConns[p])
	local function onChar(c)
		disconnectList(charConns[p])
		clearHero(p)
		trackDynamicConn(charConns, p, c.DescendantAdded:Connect(hide))
		for _, b in c:GetDescendants() do
			hide(b)
		end
	end
	trackDynamicConn(playerConns, p, p.CharacterAdded:Connect(onChar))
	trackDynamicConn(
		playerConns,
		p,
		p.CharacterRemoving:Connect(function()
			disconnectList(charConns[p])
			clearHero(p)
		end)
	)
	if p.Character then
		onChar(p.Character)
	end
end
trackConn(P.PlayerAdded:Connect(connect))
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
trackConn(event.OnClientEvent:Connect(function(msg, hit)
	noticeUntil = clock() + 2.6
	note.Text = msg
	note.Size = UDim2.fromOffset(
		math.min(410, workspace.CurrentCamera.ViewportSize.X - 20),
		msg:find("\n") and 70 or 32
	)
	if hit then
		hitUntil = clock() + 0.18
	end
end))
local function interact()
	if me:GetAttribute("LocationZone") == "Arena" or me:GetAttribute("Ready") then
		send("back")
	elseif nearby then
		send("use")
	end
end
trackConn(use.Activated:Connect(interact))
trackConn(extra.Activated:Connect(function()
	send("swap")
end))
trackConn(UIS.InputBegan:Connect(function(key, handled)
	if handled then
		return
	end
	if key.KeyCode == Enum.KeyCode.E then
		interact()
	elseif key.KeyCode == Enum.KeyCode.R and nearby == "Range" then
		send("swap")
	end
end))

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
trackConn(world.ChildAdded:Connect(trackFloor))

-- Distance + camera frustum culling helper (WorldToViewportPoint returns PIXELS!)
local function isNearAndVisible(cam, playerX, playerZ, x, y, z, maxDist)
	local dx = playerX - x
	local dz = playerZ - z
	if (dx * dx + dz * dz) > maxDist * maxDist then
		return false
	end
	local sp = cam:WorldToViewportPoint(pos(x, y, z))
	local vs = cam.ViewportSize
	return sp.Z > 0
		and sp.X >= -vs.X * 0.2
		and sp.X <= vs.X * 1.2
		and sp.Y >= -vs.Y * 0.2
		and sp.Y <= vs.Y * 1.2
end

local lastGenericTick = -1
local camAt = nil
local camNorthBias = -3.2
local readyWave = 0
local lastSmithPhase = -1
local logicAccum = 0
local foliageAccum = 0
local foliageTicks = 0
local foliageResetDone = false
local waterAccum = 0
local waterTicks = 0
local inArenaPaused = false
local renderCpuUs = 0
local cachedHeated, cachedForged = false, false
local lastCamZoom, lastHitZMax, lastHitZMin, lastHitXMin, lastHitXMax = 1.0, 0, 0, 0, 0
local lastCamMode = "Camp"

-- Exact 3D frustum corner ray intersection with ground plane Y=0 for responsive Camp camera.
local CAM_BASE_OFFSET = Vector3.new(0, 68, 62)
local CAMP_FOV_RAD = math.rad(23)
local function solveCampCamBounds(aspect, zoom, focusY)
	local offset = CAM_BASE_OFFSET * zoom
	local camH = math.max(10, focusY + offset.Y)
	local fwd = (-offset).Unit
	local right = fwd:Cross(Vector3.yAxis).Unit
	local up = right:Cross(fwd).Unit
	local tanV = math.tan(CAMP_FOV_RAD * 0.5)
	local tanH = tanV * aspect
	local minRelX, maxRelX = 1e9, -1e9
	local minRelZ, maxRelZ = 1e9, -1e9
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			local dir = (fwd + right * (sx * tanH) + up * (sy * tanV)).Unit
			local dy = math.min(-0.08, dir.Y)
			local tHit = -camH / dy
			local rx = offset.X + dir.X * tHit
			local rz = offset.Z + dir.Z * tHit
			if rx < minRelX then
				minRelX = rx
			end
			if rx > maxRelX then
				maxRelX = rx
			end
			if rz < minRelZ then
				minRelZ = rz
			end
			if rz > maxRelZ then
				maxRelZ = rz
			end
		end
	end
	local southReach = maxRelZ
	local northReach = -minRelZ
	local sideReach = math.max(-minRelX, maxRelX)
	local minFX = math.max(-32, -108 + sideReach)
	local maxFX = math.min(34, 108 - sideReach)
	if minFX > maxFX then
		local m = (minFX + maxFX) * 0.5
		minFX, maxFX = m, m
	end
	local minFZ = math.max(-28, -88 + northReach)
	local maxFZ = math.min(18, 47.0 - southReach)
	if minFZ > maxFZ then
		local m = (minFZ + maxFZ) * 0.5
		minFZ, maxFZ = m, m
	end
	return minFX, maxFX, minFZ, maxFZ, minRelX, maxRelX, minRelZ, maxRelZ
end

local function pauseCampForArena()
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
	for _, bs in ipairs(brookShimmers) do
		bs.im.ImageTransparency = 1
	end
	for _, wg in ipairs(waterLanternGlows) do
		wg.im.ImageTransparency = 1
	end
	for _, ws in ipairs(waterfallSpray) do
		ws.im.ImageTransparency = 1
	end
	for _, sm in ipairs(smokePuffs) do
		sm.im.ImageTransparency = 1
	end
	for _, lv in ipairs(fallingLeaves) do
		lv.im.ImageTransparency = 1
	end
	for _, bd in ipairs(birds) do
		bd.im.ImageTransparency = 1
	end
	for _, ms in ipairs(mistRibbons) do
		ms.im.ImageTransparency = 1
	end
	for _, cl in ipairs(cloudParallax) do
		cl.im.ImageTransparency = 1
	end
	for _, bg in ipairs(valleyBgs) do
		bg.im.ImageTransparency = 1
	end
	gateVista.ImageTransparency = 1
	world:SetAttribute("V92ActiveParticles", 0)
end

local function resumeCampFromArena()
	for _, bg in ipairs(valleyBgs) do
		bg.im.ImageTransparency = 0.02
	end
	gateVista.ImageTransparency = 0.06
	foliageAccum = 0
	waterAccum = 0
end

Run:BindToRenderStep("ReachCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cpuT0 = os.clock()
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local cam = workspace.CurrentCamera
	local t = clock()
	local v = root.Position - L.Origin
	local arena = me:GetAttribute("LocationZone") == "Arena"
	local profile = activeProfile

	-- One-shot Arena pause/resume (TRUE zero Camp CPU loops while inside Arena!)
	if arena and not inArenaPaused then
		inArenaPaused = true
		pauseCampForArena()
	elseif not arena and inArenaPaused then
		inArenaPaused = false
		resumeCampFromArena()
	end

	-- Support instant camera override for Gate 1 overview captures (no effect during normal play)
	local camOverridePos = world:GetAttribute("DebugCamPos")
	local camOverrideLook = world:GetAttribute("DebugCamLook")
	local externalArenaCam = arena
		and (
			world:GetAttribute("ExternalArenaCamera") == true
			or me:GetAttribute("ArenaCameraOwner") == "B"
		)
	if externalArenaCam then
		-- Yield camera control cleanly to Package B / Claude when Arena camera ownership is handed off
		lastCamMode = "External"
	elseif typeof(camOverridePos) == "Vector3" and typeof(camOverrideLook) == "Vector3" then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = world:GetAttribute("DebugCamFov") or 36
		cam.CFrame = CFrame.lookAt(camOverridePos, camOverrideLook)
		lastCamMode = "Debug"
	elseif arena then
		-- Strictly preserve original pre-V9.3.4 Arena camera formula using REAL ViewportSize (zero 1.55 clamp, zero Camp solver!)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 26
		local arenaFocus = pos(0, 0, -110)
		if not camAt or (camAt - arenaFocus).Magnitude > 42 then
			camAt = arenaFocus
		end
		camAt = camAt:Lerp(arenaFocus, 1 - math.exp(-dt * 8))
		local realVp = cam.ViewportSize
		local arenaZoom = math.max(1, 1.26 * realVp.Y / math.max(1, realVp.X))
		lastCamZoom = arenaZoom
		lastCamMode = "Arena"
		cam.CFrame = CFrame.lookAt(camAt + CAM_BASE_OFFSET * arenaZoom, camAt)
	else
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 23
		local disableBias = world:GetAttribute("DisableSpawnBias") == true
		local myVel = root.AssemblyLinearVelocity
		local mySpeed = Vector3.new(myVel.X, 0, myVel.Z).Magnitude
		local distFromSpawn = Vector2.new(v.X + 2.5, v.Z - 5.5).Magnitude
		local biasTarget = (not disableBias and distFromSpawn < 5.0 and mySpeed < 1.0) and -4.0 or 0
		camNorthBias += (biasTarget - camNorthBias) * (1 - math.exp(-dt * 4.5))
		if disableBias then
			camNorthBias = 0
		end
		local vpOverride = world:GetAttribute("DebugViewportSize")
		local vp = if typeof(vpOverride) == "Vector2" then vpOverride else cam.ViewportSize
		local aspect = math.max(0.35, vp.X / math.max(1, vp.Y))
		local zoom = math.clamp(1.26 * vp.Y / math.max(1, vp.X), 1.0, 1.55)
		local focusY = math.clamp(v.Y - 3, -2, 4)
		local minFX, maxFX, minFZ, maxFZ, minRelX, maxRelX, minRelZ, maxRelZ =
			solveCampCamBounds(aspect, zoom, focusY)
		local gateShift = v.Z < -18 and -2.5 or 0
		-- Ray-ground-plane clamped inside Valley [-108..+108] x [-88..+47] => ZERO map edges on portrait & ultrawide!
		local focus = pos(
			math.clamp(v.X, minFX, maxFX),
			focusY,
			math.clamp(v.Z - 6 + gateShift + camNorthBias, minFZ, maxFZ)
		)
		if not camAt or (camAt - focus).Magnitude > 42 then
			camAt = focus
		end
		camAt = camAt:Lerp(focus, 1 - math.exp(-dt * 8))
		-- Re-clamp after lerp so camera lag, resize, or rotation never overshoots overlay bounds!
		local lx = math.clamp(camAt.X - L.Origin.X, minFX, maxFX)
		local lz = math.clamp(camAt.Z - L.Origin.Z, minFZ, maxFZ)
		camAt = Vector3.new(L.Origin.X + lx, camAt.Y, L.Origin.Z + lz)
		lastCamZoom = zoom
		lastCamMode = "Camp"
		lastHitXMin = lx + minRelX
		lastHitXMax = lx + maxRelX
		lastHitZMin = lz + minRelZ
		lastHitZMax = lz + maxRelZ
		cam.CFrame = CFrame.lookAt(camAt + CAM_BASE_OFFSET * zoom, camAt)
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

	-- Distance-gated 2D screen-space selective occlusion using TRUE BillboardGui UpVector/RightVector!
	if not arena then
		local occLerp = 1 - math.exp(-dt * 10)
		local vs = cam.ViewportSize
		local camUp = cam.CFrame.UpVector
		local camRight = cam.CFrame.RightVector
		local heroBaseW = pos(v.X, v.Y - 2.6, v.Z)
		local footSp = cam:WorldToViewportPoint(heroBaseW)
		local headSp = cam:WorldToViewportPoint(heroBaseW + camUp * currentHeroScale)
		local hHeight = math.max(18, math.abs(footSp.Y - headSp.Y))
		local hHalfW = hHeight * 0.28
		local hx0 = headSp.X - hHalfW
		local hx1 = headSp.X + hHalfW
		local hy0 = math.min(headSp.Y, footSp.Y)
		local hy1 = math.max(headSp.Y, footSp.Y)
		local heroOnScreen = headSp.Z > 0 and hx1 >= 0 and hx0 <= vs.X

		local testAlpha = world:GetAttribute("TestOcclusionAlpha")
		local useTest = typeof(testAlpha) == "number"
		local canopyHits = {}
		local hitSet = {}

		for _, a in occluders do
			local dx = v.X - a.x
			local dz = v.Z - a.z
			local hit = false
			if heroOnScreen and (dx * dx + dz * dz) < 576 and a.z > v.Z - 0.8 then
				local yBand = if a.kind == "roof" then 5.5 else 4.2
				if math.abs(v.Y - a.y) < yBand then
					local sprHVal = a.h or a.w
					local baseW = pos(a.x, a.y + 0.19, a.z)
					local spBot = cam:WorldToViewportPoint(baseW)
					local spTop = cam:WorldToViewportPoint(baseW + camUp * sprHVal)
					local spLeft = cam:WorldToViewportPoint(baseW - camRight * (a.w * 0.38))
					local spRight = cam:WorldToViewportPoint(baseW + camRight * (a.w * 0.38))
					if spBot.Z > 0 and spTop.Z > 0 then
						local sprH = math.max(8, math.abs(spBot.Y - spTop.Y))
						local ox0 = math.min(spLeft.X, spRight.X)
						local ox1 = math.max(spLeft.X, spRight.X)
						local topFrac = a.topFrac or 1.0
						local oy0 = math.min(spTop.Y, spBot.Y)
						local oy1 = oy0 + sprH * topFrac
						if ox1 >= hx0 and ox0 <= hx1 and oy1 >= hy0 and oy0 <= hy1 then
							hit = true
							hitSet[a] = true
							if a.kind == "canopy" then
								table.insert(canopyHits, a)
							end
						end
					end
				end
			end
			if not hit then
				if math.abs(a.current) > 0.002 then
					a.current += (0 - a.current) * occLerp
					a.im.ImageTransparency = a.current
				end
				if a.trunkIm and math.abs(a.trunkCurrent or 0) > 0.002 then
					a.trunkCurrent = (a.trunkCurrent or 0) + (0 - (a.trunkCurrent or 0)) * occLerp
					a.trunkIm.ImageTransparency = a.trunkCurrent
				end
			end
		end

		local stackedCanopy = #canopyHits >= 2
		for a in pairs(hitSet) do
			local target
			if a.kind == "canopy" then
				local baseA = if useTest then testAlpha else (a.fadeAlpha or 0.75)
				target = if stackedCanopy then math.min(0.90, baseA + 0.11) else baseA
			elseif a.kind == "roof" then
				target = if useTest then testAlpha else (a.fadeAlpha or 0.72)
			else
				target = a.fadeAlpha or 0.62
			end
			if math.abs(target - a.current) > 0.002 then
				a.current += (target - a.current) * occLerp
				a.im.ImageTransparency = a.current
			end
			if a.trunkIm then
				local tTarget = math.min(0.88, target * (a.trunkRatio or 0.78))
				if math.abs(tTarget - (a.trunkCurrent or 0)) > 0.002 then
					a.trunkCurrent = (a.trunkCurrent or 0)
						+ (tTarget - (a.trunkCurrent or 0)) * occLerp
					a.trunkIm.ImageTransparency = a.trunkCurrent
				end
			end
		end
	end

	-- === CONTINUOUS SMOOTH dt MOTION & SINGLE M-001 PARTICLE BUDGET (8 / 20 / 40, Arena=0!) ===
	if not arena then
		local pBudget = profile.maxParticles
		local pUsed = 0
		local function takeParticle()
			if pUsed < pBudget then
				pUsed += 1
				return true
			end
			return false
		end

		-- V9.3 Real Water VFX Throttling (6 / 8 / 12 Hz using pre-baked RiverShape LUT!)
		local wStep = 1 / profile.waterFps
		waterAccum += dt
		if waterAccum >= wStep then
			waterAccum %= wStep
			waterTicks += 1
			local wFrame = 1 + (math.floor(t * profile.waterFps) % 4)
			local maxRipples = if profile.hideSecondary then 4 else #brookShimmers
			for i, bs in ipairs(brookShimmers) do
				if i <= maxRipples then
					local u = (t * 0.075 + bs.phase) % 1
					local sz = -13.0 + u * 47.0
					local sx = RiverShape.sampleFast(sz)
					if isNearAndVisible(cam, v.X, v.Z, sx, 0.05, sz, profile.cullDist + 10) then
						if math.abs(sx - bs.lastX) > 0.03 or math.abs(sz - bs.lastZ) > 0.03 then
							bs.lastX, bs.lastZ = sx, sz
							bs.part.Position = pos(sx, 0.045, sz)
						end
						if bs.lastF ~= wFrame then
							bs.lastF = wFrame
							frame(bs.im, "v93_water_flow", wFrame)
						end
						local targetA = 1 - math.min(u / 0.12, (1 - u) / 0.12, 1) * 0.72
						if math.abs(targetA - bs.lastAlpha) > 0.02 then
							bs.lastAlpha = targetA
							bs.im.ImageTransparency = targetA
						end
					elseif bs.lastAlpha < 0.99 then
						bs.lastAlpha = 1
						bs.im.ImageTransparency = 1
					end
				elseif bs.lastAlpha < 0.99 then
					bs.lastAlpha = 1
					bs.im.ImageTransparency = 1
				end
			end

			local wfVis = isNearAndVisible(cam, v.X, v.Z, 33.2, 0.3, -16.4, profile.cullDist + 10)
			for _, ws in ipairs(waterfallSpray) do
				if wfVis then
					local wf = 1 + (math.floor(t * profile.waterFps + ws.phase * 4) % 4)
					if ws.lastF ~= wf then
						ws.lastF = wf
						frame(ws.im, "v93_splash", wf)
					end
					local targetA = 0.32 + math.abs(math.sin(t * 2.2 + ws.phase * 5)) * 0.22
					if math.abs(targetA - ws.lastAlpha) > 0.02 then
						ws.lastAlpha = targetA
						ws.im.ImageTransparency = targetA
					end
				elseif ws.lastAlpha < 0.99 then
					ws.lastAlpha = 1
					ws.im.ImageTransparency = 1
				end
			end

			local wgAmp = if reduceFlashes then 0.03 else 0.14
			for _, wg in ipairs(waterLanternGlows) do
				if isNearAndVisible(cam, v.X, v.Z, wg.x, 0.04, wg.z, profile.cullDist + 8) then
					wg.im.ImageTransparency = 0.56 + math.sin(t * 3.1 + wg.phase) * wgAmp
				end
			end
		end
		-- Count active water particles cleanly inside unified budget
		pUsed += if profile.hideSecondary then 2 else 6

		-- Chimney smoke gently drifting up above Eastern Cottage
		for _, sm in ipairs(smokePuffs) do
			local u = (t * 0.22 + sm.phase) % 1
			if
				isNearAndVisible(cam, v.X, v.Z, 48.2, 10.0, 9.0, profile.cullDist + 10)
				and takeParticle()
			then
				sm.a.Position = Vector3.new(
					48.2 + u * 2.4 + math.sin(t * 1.4 + sm.phase * 6) * 0.3,
					9.4 + u * 5.2,
					9.0
				)
				sm.im.ImageTransparency = 0.38 + u * 0.60
				frame(sm.im, "v92_smoke_puff", 1 + math.min(2, math.floor(u * 3)))
			else
				sm.im.ImageTransparency = 1
			end
		end

		-- Sparse falling amber leaves around Amber Tree with quiet pauses
		for _, lv in ipairs(fallingLeaves) do
			local cycle = (t * 0.16 + lv.phase) % 1
			if
				cycle < 0.72
				and isNearAndVisible(cam, v.X, v.Z, -15.5, 2.0, -8.5, profile.cullDist)
				and takeParticle()
			then
				local u = cycle / 0.72
				lv.a.Position = Vector3.new(
					-15.5 + math.sin(u * 8.0 + lv.phase * 12.0) * 3.8,
					5.8 - u * 5.4,
					-8.2 + u * 2.2
				)
				lv.im.Rotation = math.sin(t * 3.2 + lv.phase * 9.0) * 28
				lv.im.ImageTransparency = if u > 0.85 then (u - 0.85) / 0.15 else 0.15
			else
				lv.im.ImageTransparency = 1
			end
		end

		-- Distant gliding twilight birds across sky backdrop
		for _, bd in ipairs(birds) do
			if profile.parallax >= 1 then
				local u = (t * 0.045 + bd.phase) % 1
				bd.a.Position =
					Vector3.new(-46 + u * 96, 16.5 + math.sin(u * 6.2 + bd.phase * 8) * 1.4, -44)
				local bf = 1 + (math.floor(t * 4 + bd.phase * 3) % 2)
				if bd.lastF ~= bf then
					bd.lastF = bf
					frame(bd.im, "v92_bird", bf)
				end
				bd.im.ImageTransparency = 0.25
			else
				bd.im.ImageTransparency = 1
			end
		end

		-- Tier-scaled L0 valley backdrop parallax + dusk mist ribbons & cloud banks
		local camOffX = (camAt and (camAt.X - L.Origin.X) or 0)
		for _, bg in ipairs(valleyBgs) do
			local targetX = if profile.parallax >= 1 then bg.bx - camOffX * 0.08 else bg.bx
			if math.abs(targetX - bg.lastX) > 0.02 then
				bg.lastX = targetX
				bg.part.Position = pos(targetX, bg.by, bg.bz)
			end
		end
		for _, ms in ipairs(mistRibbons) do
			if ms.layer <= profile.parallax then
				local px = (if ms.layer == 1 then 0.12 else 0.06) * camOffX
				ms.a.Position =
					Vector3.new(ms.bx + math.sin(t * 0.18 + ms.phase) * 2.5 - px, ms.by, ms.bz)
				ms.im.ImageTransparency = ms.baseA
			else
				ms.im.ImageTransparency = 1
			end
		end
		for _, cl in ipairs(cloudParallax) do
			if profile.parallax >= 2 then
				cl.a.Position = Vector3.new(
					cl.bx + math.sin(t * 0.06 + cl.phase) * 4.5 - camOffX * 0.18,
					cl.by,
					cl.bz
				)
				cl.im.ImageTransparency = 0.72
			else
				cl.im.ImageTransparency = 1
			end
		end

		-- V9.3 Real Foliage FPS Throttling (Low=0 Hz reset, Med=6 Hz, High=9 Hz — measured ticks!)
		if profile.foliageFps <= 0 then
			if not foliageResetDone then
				foliageResetDone = true
				for _, sw in ipairs(breezeSway) do
					sw.im.Rotation = 0
				end
				for _, rd in ipairs(reedsSway) do
					if rd.lastF ~= 1 then
						rd.lastF = 1
						frame(rd.im, "v93_reeds_sway", 1)
					end
				end
			end
		else
			foliageResetDone = false
			local fStep = 1 / profile.foliageFps
			foliageAccum += dt
			if foliageAccum >= fStep then
				foliageAccum %= fStep
				foliageTicks += 1
				for _, sw in ipairs(breezeSway) do
					if isNearAndVisible(cam, v.X, v.Z, sw.x, sw.y, sw.z, profile.cullDist) then
						sw.im.Rotation = math.sin(t * sw.freq + sw.phase) * sw.amp
					end
				end
				for _, rd in ipairs(reedsSway) do
					if isNearAndVisible(cam, v.X, v.Z, rd.x, 0.5, rd.z, profile.cullDist) then
						local rf = 1 + (math.floor(t * profile.foliageFps * 0.5 + rd.phase * 4) % 4)
						if rd.lastF ~= rf then
							rd.lastF = rf
							frame(rd.im, "v93_reeds_sway", rf)
						end
					end
				end
			end
		end

		local maxFireflies = if profile.hideSecondary
			then 0
			else math.ceil(#fireflies * profile.particles)
		for i, ff in ipairs(fireflies) do
			if
				i <= maxFireflies
				and isNearAndVisible(cam, v.X, v.Z, ff.bx, ff.by, ff.bz, profile.cullDist)
				and takeParticle()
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
				if
					isNearAndVisible(cam, v.X, v.Z, x, 3.0, z, profile.cullDist) and takeParticle()
				then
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
			if i <= maxFm and forgeVis and takeParticle() then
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
				if i <= maxGm and takeParticle() then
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
		world:SetAttribute("V92ActiveParticles", pUsed)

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
				forgeImpactLight.Brightness = (1 - sp) * (if reduceFlashes then 0.45 else 2.4)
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

	-- Dummy hit shake & sparks (smooth dt, honors ReduceCameraShake/ReduceFlashes)
	if t < hitUntil then
		dummyIm.Rotation = if reduceShake then 0 else math.sin(t * 55) * 11
		dummyIm.ImageColor3 = if reduceFlashes
			then Color3.fromRGB(240, 228, 198)
			else Color3.fromRGB(255, 224, 150)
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

	-- Update rolling CPU microsecond telemetry before early return
	local cpuUs = (os.clock() - cpuT0) * 1e6
	renderCpuUs = if renderCpuUs == 0 then cpuUs else (renderCpuUs * 0.90 + cpuUs * 0.10)

	-- === LOW-FREQUENCY TICK (~10 Hz): HARD POINTLIGHT CAPS + HUD + READY CASCADE ===
	logicAccum += dt
	if logicAccum < 0.10 then
		return
	end
	logicAccum = 0
	world:SetAttribute("V93RenderCpuUs", math.round(renderCpuUs * 10) / 10)
	world:SetAttribute("V93FoliageTicks", foliageTicks)
	world:SetAttribute("V93WaterTicks", waterTicks)
	world:SetAttribute("V93LiveConnections", liveConns)
	world:SetAttribute("V93DynamicConnections", dynamicConns)
	world:SetAttribute("V93CleanedConnections", cleanedConns)
	world:SetAttribute("V934CamZoom", math.round(lastCamZoom * 1000) / 1000)
	world:SetAttribute("V934CamMode", lastCamMode)
	world:SetAttribute("V934CamHitZMax", math.round(lastHitZMax * 100) / 100)
	world:SetAttribute("V934CamHitZMin", math.round(lastHitZMin * 100) / 100)
	world:SetAttribute("V934CamHitXMin", math.round(lastHitXMin * 100) / 100)
	world:SetAttribute("V934CamHitXMax", math.round(lastHitXMax * 100) / 100)

	cachedHeated = t - (world:GetAttribute("Fire") or 0) < 15
	cachedForged = t - (world:GetAttribute("Workshop") or 0) < 20
	local start = world:GetAttribute("Start") or 0
	local deadline = world:GetAttribute("Deadline") or 0
	local n = world:GetAttribute("Count") or 0
	local total = world:GetAttribute("Total") or 1
	local ready = me:GetAttribute("Ready")
	local hideHud = world:GetAttribute("HideHud") == true

	-- Hard M-001 PointLight Cap Enforcement (Low <= 3, Med <= 6, High <= 10, Arena = 0)
	if not arena then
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
					local hAmp = if reduceFlashes then 0.02 else 0.14
					local newB = (cachedHeated and 2.1 or 1.35) + math.sin(t * 7.2) * hAmp
					if math.abs(newB - wl.light.Brightness) > 0.01 then
						wl.light.Brightness = newB
					end
					wl.light.Range = cachedHeated and 28 or 24
				elseif wl.group == "gate" then
					local gAmp = if reduceFlashes then 0.04 else 0.30
					local newB = if deadline > 0
						then 2.1 + math.sin(t * 7) * gAmp
						else 1.0 + math.sin(t * 2.2) * (gAmp * 0.4)
					if math.abs(newB - wl.light.Brightness) > 0.01 then
						wl.light.Brightness = newB
					end
				elseif wl.group ~= "forge_impact" then
					local lAmp = if reduceFlashes then 0.02 else 0.10
					local newB = wl.base * boost + math.sin(t * 4.2 + wl.phase) * lAmp
					if math.abs(newB - wl.light.Brightness) > 0.01 then
						wl.light.Brightness = newB
					end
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

	local gateIdle = math.sin(t * 1.8) * (if reduceFlashes then 0.015 else 0.05)
	local gatePulse = math.sin(t * 6.5) * (if reduceFlashes then 0.02 else 0.07)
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

	gateSignGui.Enabled = not hideHud and not arena and (n > 0 or deadline > 0 or start > 0)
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

-- Publish cold-start decode latency & full connection lifecycle telemetry (1 bound RenderStep included)
script.Destroying:Connect(function()
	disconnectList(persistentConns)
	for p, list in pairs(charConns) do
		disconnectList(list)
		charConns[p] = nil
	end
	for p, list in pairs(playerConns) do
		disconnectList(list)
		playerConns[p] = nil
	end
end)
liveConns += 1
world:SetAttribute("V92LoadDecodeMs", math.round(decodeElapsedMs * 10) / 10)
world:SetAttribute("V92ActiveConnections", liveConns)
world:SetAttribute("V93LiveConnections", liveConns)
world:SetAttribute("V93DynamicConnections", dynamicConns)
world:SetAttribute("V93CleanedConnections", cleanedConns)
