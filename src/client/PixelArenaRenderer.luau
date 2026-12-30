--!strict
-- Renders Voxel Dawn's cohesive dark-fantasy pixel art temple arena directly over
-- ArenaBootstrap's exact server colliders using atlas_env_package_a.png (CC0-1.0).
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
local SEAL_SIZE_STUDS = 36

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
	return n:match("^Sundial") ~= nil
		or n:match("^GridLine") ~= nil
		or n:match("^CoverCrate") ~= nil
		or n:match("^BossAltar") ~= nil
		or n == "StoneTile"
		or n == "EclipseMedallion"
		or n == "EclipseCrack"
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
		sealCol = Color3.fromRGB(224, 52, 72)
		sealAlpha = 0.28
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
		sealCol = Color3.fromRGB(112, 122, 166)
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
	-- Mount flat invisible anchor plate just below ArenaFloor top so SurfaceGui stays flush & strictly behind sprites
	local plate = Instance.new("Part")
	plate.Name = "PixelFloorSurface"
	plate.Size = Vector3.new(deck.Size.X, 0.04, deck.Size.Z)
	plate.CFrame = CFrame.new(deck.Position.X, FLOOR_TOP_Y - 0.006, deck.Position.Z)
	plate.Transparency = 1
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = false
	plate.CanTouch = false
	plate.CastShadow = false
	plate.Parent = outFolder

	-- 12 px/stud matches Boss/Walker native density; 64px tile -> 5.333 studs per tile
	-- For clean 18x18 grid across 96x96 studs, 96 / 18 = 5.3333 studs exactly!
	local gridCount = 18
	local tilePx = 64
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
	plate.CFrame = CFrame.new(0, 1.010, 0)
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
	plate.CFrame = CFrame.new(pos.X, 1.004, pos.Z)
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

	-- Directional 2.5D SurfaceGui drop shadow (never Z-clips billboards or floor decals)
	local shadow = Instance.new("Part")
	shadow.Name = `CrateShadow_{cratePart.Name}`
	shadow.Size = Vector3.new(6.8, 0.03, 5.2)
	shadow.CFrame = CFrame.new(cratePart.Position.X + 0.65, 1.016, cratePart.Position.Z + 0.55)
	shadow.Transparency = 1
	shadow.Anchored = true
	shadow.CanCollide = false
	shadow.CanQuery = false
	shadow.CanTouch = false
	shadow.CastShadow = false
	shadow.Parent = outFolder
	local shGui = Instance.new("SurfaceGui")
	shGui.Face = Enum.NormalId.Top
	shGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	shGui.CanvasSize = Vector2.new(64, 64)
	shGui.LightInfluence = 0
	shGui.ZOffset = -108
	shGui.AlwaysOnTop = false
	shGui.ResetOnSpawn = false
	shGui.Adornee = shadow
	shGui.Parent = shadow
	local shImg = makeEnvImage(shGui, "env_arena_pack", "glow_pool", 1)
	if shImg then
		shImg.Size = UDim2.fromScale(1, 1)
		shImg.ImageColor3 = Color3.fromRGB(4, 5, 10)
		shImg.ImageTransparency = 0.36
	end

	-- Native 12 px/stud billboard sprite (66x48 px -> 5.5 x 4.0 studs exact collider match!)
	local existingBb = cratePart:FindFirstChild("Sprite_Crate")
	if existingBb then
		existingBb:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sprite_Crate"
	bb.Adornee = cratePart
	bb.Size = UDim2.fromScale(5.5, 4.0)
	bb.StudsOffset = Vector3.new(0, 0.35, 0)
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
				addGlowPoolAt(folder, child.Position, 12)
				-- Cast soft inward directional ground shadow for 2.5D perimeter depth
				local inDir = Vector3.new(-child.Position.X, 0, -child.Position.Z)
				if inDir.Magnitude > 0.1 then
					inDir = inDir.Unit
					local pSh = Instance.new("Part")
					pSh.Name = `PillarShadow_{child.Name}`
					pSh.Size = Vector3.new(6.2, 0.03, 6.2)
					pSh.CFrame = CFrame.new(
						child.Position.X + inDir.X * 2.2,
						1.012,
						child.Position.Z + inDir.Z * 2.2
					)
					pSh.Transparency = 1
					pSh.Anchored = true
					pSh.CanCollide = false
					pSh.CanQuery = false
					pSh.CanTouch = false
					pSh.CastShadow = false
					pSh.Parent = folder
					local psg = Instance.new("SurfaceGui")
					psg.Face = Enum.NormalId.Top
					psg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
					psg.CanvasSize = Vector2.new(64, 64)
					psg.LightInfluence = 0
					psg.ZOffset = -140
					psg.AlwaysOnTop = false
					psg.ResetOnSpawn = false
					psg.Adornee = pSh
					psg.Parent = pSh
					local pImg = makeEnvImage(psg, "env_arena_pack", "glow_pool", 1)
					if pImg then
						pImg.Size = UDim2.fromScale(1, 1)
						pImg.ImageColor3 = Color3.fromRGB(4, 5, 10)
						pImg.ImageTransparency = 0.42
					end
				end
			end
		end
	end

	-- 1b. Elevated parallax ash/ember field for multi-plane 2.5D camera depth
	local parallaxPart = Instance.new("Part")
	parallaxPart.Name = "ArenaParallaxEmbers"
	parallaxPart.Size = Vector3.new(88, 10, 88)
	parallaxPart.Position = Vector3.new(0, 12, 0)
	parallaxPart.Transparency = 1
	parallaxPart.Anchored = true
	parallaxPart.CanCollide = false
	parallaxPart.CanQuery = false
	parallaxPart.CanTouch = false
	parallaxPart.CastShadow = false
	parallaxPart.Parent = folder
	local pEm = Instance.new("ParticleEmitter")
	pEm.Name = "ParallaxMotes"
	pEm.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pEm.Color = ColorSequence.new(Color3.fromRGB(255, 128, 86), Color3.fromRGB(255, 214, 122))
	pEm.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.25, 0.34),
		NumberSequenceKeypoint.new(0.75, 0.28),
		NumberSequenceKeypoint.new(1, 0),
	})
	pEm.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.35),
		NumberSequenceKeypoint.new(0.8, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	pEm.Lifetime = NumberRange.new(3.0, 5.2)
	pEm.Rate = 18
	pEm.Speed = NumberRange.new(1.0, 2.6)
	pEm.Acceleration = Vector3.new(0.4, 0.8, -0.3)
	pEm.SpreadAngle = Vector2.new(180, 180)
	pEm.LightEmission = 0.72
	pEm.Enabled = Workspace:GetAttribute("HideSecondaryVFX") ~= true
	pEm.Parent = parallaxPart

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

	-- 4. Subtle ambient rotation & pulse on the Dong Son x Duelyst rune seal
	local t0 = os.clock()
	animConn = RunService.RenderStepped:Connect(function()
		if not sealImage or not sealImage.Parent then
			return
		end
		local elapsed = os.clock() - t0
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
