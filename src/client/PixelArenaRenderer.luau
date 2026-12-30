--!strict
-- Renders Voxel Dawn's cohesive dark-fantasy pixel art temple arena directly over
-- ArenaBootstrap's exact server colliders using the project environment atlas.
-- Zero changes to physics, collision, or raycast geometry.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local PixelAtlasData = require(ReplicatedStorage.Shared.Config.PixelAtlasData)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local assets = require(script.Parent.PixelSpriteAssets)

local PixelArenaRenderer = {}

local ATLAS_NAME = "atlas_env_package_a.png"
local FLOOR_TOP_Y = 1.0
local SEAL_SIZE_STUDS = 16

type Phase = "Night" | "BloodMoon" | "Dawn"

local hiddenParts: { [BasePart]: number } = {}
local floorTileImages: { ImageLabel } = {}
local seenGlowPositions: { [string]: boolean } = {}
local sealImage: ImageLabel? = nil
local sealSurface: SurfaceGui? = nil
local glowImages: { ImageLabel } = {}
local currentPhase: Phase = "Night"
local visualFolder: Folder? = nil
local animConn: RBXScriptConnection? = nil

local function getClipRect(entityId: string, clipName: string): { number }?
	local entity = PixelAtlasData.Entities[entityId]
	local clip = entity and entity.Clips[clipName]
	if not clip or #clip.Frames == 0 then
		return nil
	end
	return clip.Frames[1]
end

local function makeEnvImage(
	parent: Instance,
	entityId: string,
	clipName: string,
	zIndex: number
): ImageLabel?
	local rect = getClipRect(entityId, clipName)
	if not rect then
		return nil
	end
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ImageRectOffset = Vector2.new(rect[1], rect[2])
	img.ImageRectSize = Vector2.new(rect[3], rect[4])
	img.ZIndex = zIndex
	assets.assign(img, ATLAS_NAME)
	img.Parent = parent
	return img
end

local function hideLocally(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	if hiddenParts[part] == nil then
		hiddenParts[part] = part.LocalTransparencyModifier
	end
	part.LocalTransparencyModifier = 1
end

local function shouldHideWireframe(part: BasePart): boolean
	local n = part.Name
	return n:match("^SundialRing") ~= nil
		or n:match("^SundialSpoke") ~= nil
		or n:match("^GridLine") ~= nil
		or n:match("^CoverCrate") ~= nil
		or n == "ArenaSpawn"
		or n == "DawnEmblem"
end

local function applyPhaseTint(phase: Phase)
	currentPhase = phase
	local sealCol: Color3
	local sealAlpha: number
	local glowCol: Color3
	local glowAlpha: number
	local floorTint: Color3

	if phase == "BloodMoon" then
		sealCol = Color3.fromRGB(215, 149, 152)
		sealAlpha = 0.48
		glowCol = Color3.fromRGB(246, 68, 78)
		glowAlpha = 0.45
		floorTint = Color3.fromRGB(242, 194, 206)
	elseif phase == "Dawn" then
		sealCol = Color3.fromRGB(255, 218, 108)
		sealAlpha = 0.24
		glowCol = Color3.fromRGB(255, 218, 112)
		glowAlpha = 0.36
		floorTint = Color3.fromRGB(255, 238, 206)
	else
		sealCol = Color3.fromRGB(204, 211, 243)
		sealAlpha = 0.50
		glowCol = Color3.fromRGB(255, 168, 82)
		glowAlpha = 0.54
		floorTint = Color3.fromRGB(226, 232, 255)
	end

	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, t in ipairs(floorTileImages) do
		if t.Parent then
			t.ImageColor3 = floorTint
		end
	end
	if sealImage then
		TweenService:Create(sealImage, info, {
			ImageColor3 = sealCol,
			ImageTransparency = sealAlpha,
		}):Play()
	end
	for _, g in ipairs(glowImages) do
		if g.Parent then
			TweenService:Create(g, info, {
				ImageColor3 = glowCol,
				ImageTransparency = glowAlpha,
			}):Play()
		end
	end
end

local function buildTiledFloor(deck: BasePart, outFolder: Folder)
	-- Mount flat invisible anchor plate just above ArenaFloor so SurfaceGui stays flush & clean
	local plate = Instance.new("Part")
	plate.Name = "PixelFloorSurface"
	plate.Size = Vector3.new(deck.Size.X, 0.04, deck.Size.Z)
	plate.CFrame = CFrame.new(deck.Position.X, FLOOR_TOP_Y + 0.015, deck.Position.Z)
	plate.Transparency = 1
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CanTouch = false
	plate.CastShadow = false
	plate.Parent = outFolder

	-- Four 48px paving tiles per label at 12 px/stud.
	local gridCount = 12
	local tilePx = 96
	local canvasPx = gridCount * tilePx -- 1152x1152 virtual SurfaceGui canvas

	local sg = Instance.new("SurfaceGui")
	sg.Name = "TempleFloorTiles"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(canvasPx, canvasPx)
	sg.LightInfluence = 0
	sg.Brightness = 1.08
	sg.ZOffset = -200 -- Always sort floor well behind sprites, crates, enemies, and Boss
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = plate
	sg.Parent = outFolder

	local rng = Random.new(2026)
	for gy = 0, gridCount - 1 do
		for gx = 0, gridCount - 1 do
			local isBorder = gx == 0 or gx == gridCount - 1 or gy == 0 or gy == gridCount - 1
			local clipName = if isBorder then "border" else `stone_{rng:NextInteger(0, 3)}`
			local img = makeEnvImage(sg, "env_arena_pack", clipName, 1)
			if img then
				img.Size = UDim2.fromOffset(tilePx + 1, tilePx + 1) -- +1px eliminates sub-pixel gaps
				img.Position = UDim2.fromOffset(gx * tilePx, gy * tilePx)
				table.insert(floorTileImages, img)
			end
		end
	end

	-- Hide underlying Slate deck visually while leaving CanCollide/CanQuery untouched
	hideLocally(deck)
	-- Also clean up any legacy PixelFloor study folder if present
	local legacy = Workspace:FindFirstChild("PixelFloor")
	if legacy then
		for _, d in ipairs(legacy:GetDescendants()) do
			hideLocally(d)
		end
	end
end

local function buildSundialSeal(outFolder: Folder)
	local plate = Instance.new("Part")
	plate.Name = "PixelSundialSeal"
	plate.Size = Vector3.new(SEAL_SIZE_STUDS, 0.04, SEAL_SIZE_STUDS)
	plate.CFrame = CFrame.new(0, FLOOR_TOP_Y + 0.032, 0)
	plate.Transparency = 1
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CanTouch = false
	plate.CastShadow = false
	plate.Parent = outFolder

	local sg = Instance.new("SurfaceGui")
	sg.Name = "SundialSealGui"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(192, 192)
	sg.LightInfluence = 0
	sg.Brightness = 1.32
	sg.ZOffset = -150
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = plate
	sg.Parent = outFolder
	sealSurface = sg

	local img = makeEnvImage(sg, "env_arena_pack", "sundial_seal", 2)
	if img then
		img.Size = UDim2.fromScale(1, 1)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.ImageColor3 = Color3.fromRGB(112, 122, 166)
		img.ImageTransparency = 0.50
		sealImage = img
	end
end

local function addGlowPoolAt(outFolder: Folder, pos: Vector3, diameter: number)
	local key = string.format("%d,%d", math.round(pos.X), math.round(pos.Z))
	if seenGlowPositions[key] then
		return
	end
	seenGlowPositions[key] = true

	local plate = Instance.new("Part")
	plate.Name = "PixelGlowPool"
	plate.Size = Vector3.new(diameter, 0.03, diameter)
	plate.CFrame = CFrame.new(pos.X, FLOOR_TOP_Y + 0.026, pos.Z)
	plate.Transparency = 1
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CanTouch = false
	plate.CastShadow = false
	plate.Parent = outFolder

	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(64, 64)
	sg.LightInfluence = 0
	sg.Brightness = 1.15
	sg.ZOffset = -160
	sg.AlwaysOnTop = false
	sg.ResetOnSpawn = false
	sg.Adornee = plate
	sg.Parent = outFolder

	local img = makeEnvImage(sg, "env_arena_pack", "glow_pool", 1)
	if img then
		img.Size = UDim2.fromScale(1, 1)
		img.ImageColor3 = Color3.fromRGB(255, 168, 82)
		img.ImageTransparency = 0.54
		table.insert(glowImages, img)
	end
end

local function attachCrateSprite(cratePart: BasePart, outFolder: Folder)
	local rect = getClipRect("env_prop_crate", "idle")
	if not rect then
		return
	end
	hideLocally(cratePart)

	-- Contact shadow decal on floor beneath crate
	local shadow = Instance.new("Part")
	shadow.Name = `CrateShadow_{cratePart.Name}`
	shadow.Size = Vector3.new(6.1, 0.03, 5.2)
	shadow.CFrame =
		CFrame.new(cratePart.Position.X, FLOOR_TOP_Y + 0.028, cratePart.Position.Z + 0.45)
	shadow.Color = Color3.fromRGB(6, 8, 14)
	shadow.Material = Enum.Material.SmoothPlastic
	shadow.Transparency = 0.48
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Parent = outFolder

	-- Native 12 px/stud billboard sprite (66x48 px -> 5.5 x 4.0 studs exact collider match!)
	local existingBb = cratePart:FindFirstChild("Sprite_Crate")
	if existingBb then
		existingBb:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sprite_Crate"
	bb.Adornee = cratePart
	bb.Size = UDim2.fromScale(rect[3] / 12, rect[4] / 12)
	bb.StudsOffsetWorldSpace = Vector3.new(0, FLOOR_TOP_Y + rect[4] / 24 - cratePart.Position.Y, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 0 -- Never distance-cull under high-altitude FOV=9 2D cameras (~330 studs)
	bb.ResetOnSpawn = false
	bb.Parent = cratePart

	local img = makeEnvImage(bb, "env_prop_crate", "idle", 2)
	if img then
		img.Size = UDim2.fromScale(1, 1)
	end
end

-- Keep the original lights and colliders. The bowl and shaft are separate
-- layers so only the burning coals need to change frames.
local function attachBrazier(base: BasePart, folder: Folder, flames: { ImageLabel })
	local prefix = base.Name:gsub("_Base$", "")
	local tall = prefix:match("^Pillar") ~= nil
	local shaftHeight = if tall then 72 else 36
	local height = shaftHeight + 99
	local bb = Instance.new("BillboardGui")
	bb.Name = prefix .. "_Pixel"
	bb.Adornee = base
	bb.Size = UDim2.fromScale(4, height / 12)
	bb.StudsOffsetWorldSpace = Vector3.new(0, FLOOR_TOP_Y + height / 24 - base.Position.Y, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 0
	bb.Parent = folder
	local shaft = makeEnvImage(bb, "env_arena_pack", "sun_pillar", 1)
	local flame = makeEnvImage(bb, "env_arena_pack", "burning_bowl", 2)
	if not shaft or not flame then
		bb:Destroy()
		return
	end
	shaft.AnchorPoint = Vector2.new(0.5, 1)
	shaft.Position = UDim2.fromScale(0.5, 1)
	shaft.Size = UDim2.fromScale(0.75, (shaftHeight + 4) / height)
	flame.Size = UDim2.fromScale(1, 99 / height)
	table.insert(flames, flame)
	local parent = base.Parent
	if parent then
		for _, suffix in ipairs({ "_Base", "_Shaft", "_Bowl", "_Flame" }) do
			local part = parent:FindFirstChild(prefix .. suffix)
			if part then
				hideLocally(part)
			end
		end
	end
end

function PixelArenaRenderer.Init()
	if not assets.ready(ATLAS_NAME) then
		-- Wait briefly if PixelSpriteAssets.load() is still finishing
		local deadline = os.clock() + 4
		while not assets.ready(ATLAS_NAME) and os.clock() < deadline do
			task.wait(0.05)
		end
	end
	if not assets.ready(ATLAS_NAME) then
		return
	end

	local arena = Workspace:WaitForChild("VoxelDawnArena", 10)
	if not arena or not arena:IsA("Folder") then
		return
	end
	local deck = arena:FindFirstChild("ArenaFloor")
	if not deck or not deck:IsA("BasePart") then
		return
	end

	if visualFolder then
		visualFolder:Destroy()
	end
	table.clear(floorTileImages)
	table.clear(seenGlowPositions)
	table.clear(glowImages)
	if animConn then
		animConn:Disconnect()
		animConn = nil
	end

	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnPixelArena"
	folder.Parent = Workspace
	visualFolder = folder
	local flames: { ImageLabel } = {}

	-- 1. Hide raw 3D wireframe rings, grid lines, and box crates locally
	for _, child in ipairs(arena:GetChildren()) do
		if child:IsA("BasePart") then
			if shouldHideWireframe(child) then
				hideLocally(child)
			end
			if child.Name:match("^CoverCrate_%d+$") then
				attachCrateSprite(child, folder)
			end
			if child.Name:match("^Pillar.*_Base$") or child.Name:match("^Brazier.*_Base$") then
				attachBrazier(child, folder, flames)
				addGlowPoolAt(folder, child.Position, 12)
			end
		end
	end

	-- 2. Mount seamless hand-crafted pixel stone temple floor + ritual sundial seal
	buildTiledFloor(deck, folder)
	buildSundialSeal(folder)

	-- 3. Add soft pixel ground glow under Dawn Beacon pads when they appear
	task.spawn(function()
		local beacons = Workspace:WaitForChild("VoxelDawnBeacons", 10)
		if not beacons then
			return
		end
		for _, pad in ipairs(beacons:GetChildren()) do
			local ped = pad:FindFirstChild("Pedestal")
			if ped and ped:IsA("BasePart") then
				addGlowPoolAt(folder, ped.Position, 9)
			end
		end
	end)

	-- 4. One shared clock, staggered flames and a low-contrast solar inlay.
	local fire = PixelAtlasData.Entities.env_arena_pack.Clips.burning_bowl
	local lastTick = -1
	local t0 = os.clock()
	animConn = RunService.RenderStepped:Connect(function()
		if not sealImage or not sealImage.Parent then
			return
		end
		local elapsed = os.clock() - t0
		local tickIndex = math.floor(elapsed * fire.Fps)
		if lastTick ~= tickIndex then
			lastTick = tickIndex
			for i, img in ipairs(flames) do
				local rect = fire.Frames[1 + (tickIndex + i * 3) % #fire.Frames]
				img.ImageRectOffset = Vector2.new(rect[1], rect[2])
			end
		end
		local rotSpeed = if currentPhase == "BloodMoon"
			then 2.8
			elseif currentPhase == "Dawn" then 1.6
			else 0.6
		sealImage.Rotation = (elapsed * rotSpeed) % 360
		if sealSurface then
			local baseBright = if currentPhase == "BloodMoon"
				then 1.32
				elseif currentPhase == "Dawn" then 1.38
				else 1.05
			sealSurface.Brightness = baseBright + math.sin(elapsed * 2.0) * 0.08
		end
	end)

	-- 5. Sync seal & glow palette cleanly with wave phase transitions
	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			applyPhaseTint("BloodMoon")
		end
	end)
	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "Victory" then
			applyPhaseTint("Dawn")
		elseif waveState.Wave == 5 and waveState.Phase == "Active" then
			applyPhaseTint("BloodMoon")
		elseif waveState.Phase == "Intermission" then
			applyPhaseTint("Night")
		end
	end)

	local Lighting = game:GetService("Lighting")
	applyPhaseTint(if Lighting.ClockTime < 0.25 then "BloodMoon" else "Night")
end

return table.freeze(PixelArenaRenderer)
