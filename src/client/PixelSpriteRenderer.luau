--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PixelAtlasData = require(ReplicatedStorage.Shared.Config.PixelAtlasData)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

type SpriteEntry = {
	Model: Model,
	Root: BasePart,
	EntityId: string,
	Billboard: BillboardGui,
	Image: ImageLabel,
	LastAtlas: string,
	LastClip: string,
	LastFrame: number,
	LastFlip: boolean,
	LastPos: Vector3,
	AnimTime: number,
	HiddenParts: { [BasePart]: number },
	PartConn: RBXScriptConnection?,
	IsBoss: boolean,
	IsBeacon: boolean,
	BeaconActivated: boolean,
}

type GhostVFX = {
	Anchor: Part,
	Billboard: BillboardGui,
	Image: ImageLabel,
	EntityId: string,
	ClipName: string,
	Elapsed: number,
	Duration: number,
	Fps: number,
	FlipX: boolean,
	LastAtlas: string,
	LastFrame: number,
}

local PixelSpriteRenderer = {}

local localPlayer = Players.LocalPlayer
local sprites: { [Model]: SpriteEntry } = {}
local ghosts: { GhostVFX } = {}
local vfxAnchorFolder: Folder? = nil

local KIND_TO_ENTITY: { [string]: string } = {
	Walker = "mob_walker",
	Runner = "mob_runner",
	CrimsonWarden = "mob_boss_crimson_warden",
}

local bossState = {
	Active = false,
	IntroActive = false,
	IntroStartedAt = 0,
	IntroEndsAt = 0,
	Phase = 1,
	ActionClip = nil :: string?,
	ActionStartedAt = 0,
	ActionDuration = 0,
	LastPos = Vector3.new(0, 1.06, -34),
	LastFlip = false,
	DefeatEndsAt = 0,
}
local victoryToken = 0

local function getAssetId(atlasName: string): string
	return PixelAtlasData.AssetIds[atlasName] or ""
end

local function hasAnyAtlasIdForEntity(entityId: string): boolean
	local def = PixelAtlasData.Entities[entityId]
	if not def then
		return false
	end
	for _, clip in pairs(def.Clips) do
		if getAssetId(clip.Atlas) ~= "" then
			return true
		end
	end
	return false
end

local function getDisplayScale(entityId: string): number
	if entityId == "mob_boss_crimson_warden" then
		local override = Workspace:GetAttribute("BossDisplayScale")
		if typeof(override) == "number" and override > 0.2 and override < 5 then
			return override
		end
	end
	local def = PixelAtlasData.Entities[entityId]
	return (def and def.RecommendedDisplayScale) or 1.0
end

local function applyFrame(
	image: ImageLabel,
	entityId: string,
	clipName: string,
	frameIdx1: number,
	flipX: boolean,
	prevAtlas: string?,
	prevClip: string?,
	prevFrame: number?,
	prevFlip: boolean?
): (string, string, number, boolean)
	local def = PixelAtlasData.Entities[entityId]
	if not def then
		return "", clipName, 0, flipX
	end
	local clip = def.Clips[clipName] or def.Clips["idle"]
	if not clip then
		return "", clipName, 0, flipX
	end
	local assetId = getAssetId(clip.Atlas)
	if assetId == "" then
		return "", clipName, 0, flipX
	end

	local count = #clip.Frames
	local clampedIdx = math.clamp(frameIdx1, 1, count)
	if
		prevAtlas == clip.Atlas
		and prevClip == clipName
		and prevFrame == clampedIdx
		and prevFlip == flipX
	then
		return clip.Atlas, clipName, clampedIdx, flipX
	end

	if prevAtlas ~= clip.Atlas then
		image.Image = assetId
	end

	local rect = clip.Frames[clampedIdx]
	local ox, oy, fw, fh = rect[1], rect[2], rect[3], rect[4]
	if flipX and clip.FlipXAllowed then
		image.ImageRectOffset = Vector2.new(ox + fw, oy)
		image.ImageRectSize = Vector2.new(-fw, fh)
	else
		image.ImageRectOffset = Vector2.new(ox, oy)
		image.ImageRectSize = Vector2.new(fw, fh)
	end
	return clip.Atlas, clipName, clampedIdx, flipX
end

local function hidePart(entry: SpriteEntry, inst: Instance)
	if inst:IsA("BasePart") and entry.HiddenParts[inst] == nil then
		entry.HiddenParts[inst] = inst.LocalTransparencyModifier
		inst.LocalTransparencyModifier = 1
	end
end

local function detachSprite(model: Model)
	local entry = sprites[model]
	if not entry then
		return
	end
	if entry.PartConn then
		entry.PartConn:Disconnect()
	end
	for part, saved in pairs(entry.HiddenParts) do
		if part.Parent then
			part.LocalTransparencyModifier = saved
		end
	end
	entry.Billboard:Destroy()
	sprites[model] = nil
end

local function attachSprite(model: Model, root: BasePart, entityId: string)
	if sprites[model] or not hasAnyAtlasIdForEntity(entityId) then
		return
	end
	local def = PixelAtlasData.Entities[entityId]
	if not def or not def.CellSize then
		return
	end

	local pxPerStud = PixelAtlasData.Metadata.TargetTexelDensity
	local dispScale = getDisplayScale(entityId)
	local cw, ch = def.CellSize[1], def.CellSize[2]
	local worldW = (cw * dispScale) / pxPerStud
	local worldH = (ch * dispScale) / pxPerStud
	local feetY = if def.FeetAnchorPx then def.FeetAnchorPx[2] else ch
	local offsetY = ((feetY / ch) - 0.5) * worldH

	local bb = Instance.new("BillboardGui")
	bb.Name = "PixelSpriteBB"
	bb.Adornee = root
	bb.Size = UDim2.fromScale(worldW, worldH)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Parent = root

	local img = Instance.new("ImageLabel")
	img.Name = "Sprite"
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResampleMode.Pixelated
	img.ScaleType = Enum.ScaleType.Stretch
	img.Parent = bb

	local entry: SpriteEntry = {
		Model = model,
		Root = root,
		EntityId = entityId,
		Billboard = bb,
		Image = img,
		LastAtlas = "",
		LastClip = "",
		LastFrame = 0,
		LastFlip = false,
		LastPos = root.Position,
		AnimTime = 0,
		HiddenParts = {},
		PartConn = nil,
		IsBoss = entityId == "mob_boss_crimson_warden",
		IsBeacon = entityId == "dawn_beacon",
		BeaconActivated = false,
	}

	for _, desc in ipairs(model:GetDescendants()) do
		hidePart(entry, desc)
	end
	entry.PartConn = model.DescendantAdded:Connect(function(inst: Instance)
		hidePart(entry, inst)
	end)

	sprites[model] = entry
end

local function spawnGhostClip(
	pos: Vector3,
	entityId: string,
	clipName: string,
	flipX: boolean,
	scaleOverride: number?,
	fpsOverride: number?
)
	if not vfxAnchorFolder or not hasAnyAtlasIdForEntity(entityId) then
		return
	end
	local def = PixelAtlasData.Entities[entityId]
	if not def then
		return
	end
	local clip = def.Clips[clipName]
	if not clip or getAssetId(clip.Atlas) == "" then
		return
	end

	local cell = clip.CellSize or def.CellSize
	if not cell then
		return
	end
	local pxPerStud = PixelAtlasData.Metadata.TargetTexelDensity
	local dispScale = scaleOverride or getDisplayScale(entityId)
	local worldW = (cell[1] * dispScale) / pxPerStud
	local worldH = (cell[2] * dispScale) / pxPerStud
	local fps = fpsOverride or clip.Fps
	local duration = #clip.Frames / math.max(1, fps)

	local anchor = Instance.new("Part")
	anchor.Name = "SpriteGhostAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Parent = vfxAnchorFolder

	local bb = Instance.new("BillboardGui")
	bb.Adornee = anchor
	bb.Size = UDim2.fromScale(worldW, worldH)
	bb.StudsOffset = Vector3.new(0, worldH * 0.45, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = anchor

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ResampleMode = Enum.ResampleMode.Pixelated
	img.Parent = bb

	table.insert(ghosts, {
		Anchor = anchor,
		Billboard = bb,
		Image = img,
		EntityId = entityId,
		ClipName = clipName,
		Elapsed = 0,
		Duration = duration,
		Fps = fps,
		FlipX = flipX,
		LastAtlas = "",
		LastFrame = 0,
	})
end

local function watchEnemiesFolder(folder: Instance)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") then
			local kind = child:GetAttribute("EnemyKind")
			local entityId = if typeof(kind) == "string" then KIND_TO_ENTITY[kind] else nil
			local root = child.PrimaryPart or child:FindFirstChild("Root")
			if entityId and root and root:IsA("BasePart") then
				attachSprite(child, root, entityId)
			end
		end
	end
	folder.ChildAdded:Connect(function(child: Instance)
		if child:IsA("Model") then
			task.defer(function()
				if not child.Parent then
					return
				end
				local kind = child:GetAttribute("EnemyKind")
				local entityId = if typeof(kind) == "string" then KIND_TO_ENTITY[kind] else nil
				local root = child.PrimaryPart or child:FindFirstChild("Root")
				if entityId and root and root:IsA("BasePart") then
					attachSprite(child, root, entityId)
				end
			end)
		end
	end)
	folder.ChildRemoved:Connect(function(child: Instance)
		if child:IsA("Model") then
			detachSprite(child)
		end
	end)
end

local function stepSprites(dt: number)
	local now = Workspace:GetServerTimeNow()
	local reduceFlashes = localPlayer:GetAttribute("ReduceFlashes") ~= false

	for model, entry in pairs(sprites) do
		if not model.Parent or not entry.Root.Parent then
			detachSprite(model)
			continue
		end

		local pos = entry.Root.Position
		local delta = Vector3.new(pos.X - entry.LastPos.X, 0, pos.Z - entry.LastPos.Z)
		local moving = delta.Magnitude > 0.04
		if math.abs(delta.X) > 0.03 then
			entry.LastFlip = delta.X < 0
		end
		entry.LastPos = pos
		entry.AnimTime += dt

		local clipName = "idle"
		local frameIdx1 = 1

		if entry.IsBoss then
			bossState.LastPos = pos
			bossState.LastFlip = entry.LastFlip
			-- Allow live Studio A/B switching of BossDisplayScale (1.53 vs 1.85)
			local def = PixelAtlasData.Entities[entry.EntityId]
			if def and def.CellSize then
				local pxPerStud = PixelAtlasData.Metadata.TargetTexelDensity
				local ds = getDisplayScale(entry.EntityId)
				entry.Billboard.Size = UDim2.fromScale(
					(def.CellSize[1] * ds) / pxPerStud,
					(def.CellSize[2] * ds) / pxPerStud
				)
			end
			-- Phase 2 2D tint aura (replaces voxel IsEye part color)
			entry.Image.ImageColor3 = if bossState.Phase == 2
				then Color3.fromRGB(255, 224, 148)
				else Color3.new(1, 1, 1)

			if bossState.IntroActive and now < bossState.IntroEndsAt then
				local dur = math.max(0.001, bossState.IntroEndsAt - bossState.IntroStartedAt)
				local p = math.clamp((now - bossState.IntroStartedAt) / dur, 0, 1)
				if p >= 0.22 and p <= 0.52 then
					clipName = "attack"
					if reduceFlashes then
						local safe = { 30, 33, 36, 37 } -- 1-based for 0-based [29,32,35,36]
						local pick =
							math.clamp(math.floor(((p - 0.22) / 0.30) * #safe) + 1, 1, #safe)
						frameIdx1 = safe[pick]
					else
						local f = math.floor(((p - 0.22) / 0.30) * 9)
						frameIdx1 = 28 + math.clamp(f, 0, 9) -- 1-based for 0-based 27..36
					end
				else
					clipName = "idle"
					frameIdx1 = (math.floor(entry.AnimTime * 8) % 8) + 1
				end
			elseif bossState.ActionClip == "Slam" then
				local elapsed = now - bossState.ActionStartedAt
				clipName = "attack"
				if elapsed < bossState.ActionDuration then
					local t = elapsed / math.max(0.05, bossState.ActionDuration)
					frameIdx1 = 1 + math.clamp(math.floor(t * 18), 0, 17)
				else
					local after = elapsed - bossState.ActionDuration
					if after < 0.8 then
						frameIdx1 = 20 + math.clamp(math.floor((after / 0.8) * 19), 0, 18)
					else
						bossState.ActionClip = nil
					end
				end
			else
				clipName = if moving then "run" else "idle"
				local clip = PixelAtlasData.Entities[entry.EntityId].Clips[clipName]
				if clip then
					frameIdx1 = (math.floor(entry.AnimTime * clip.Fps) % #clip.Frames) + 1
				end
			end
		elseif entry.IsBeacon then
			clipName = if entry.BeaconActivated then "activate" else "idle"
			local clip = PixelAtlasData.Entities[entry.EntityId].Clips[clipName]
			if clip then
				if clip.Loop then
					frameIdx1 = (math.floor(entry.AnimTime * clip.Fps) % #clip.Frames) + 1
				else
					frameIdx1 =
						math.clamp(math.floor(entry.AnimTime * clip.Fps) + 1, 1, #clip.Frames)
				end
			end
		else
			clipName = if moving then "run" else "idle"
			local clip = PixelAtlasData.Entities[entry.EntityId].Clips[clipName]
			if clip then
				frameIdx1 = (math.floor(entry.AnimTime * clip.Fps) % #clip.Frames) + 1
			end
		end

		entry.LastAtlas, entry.LastClip, entry.LastFrame, entry.LastFlip = applyFrame(
			entry.Image,
			entry.EntityId,
			clipName,
			frameIdx1,
			entry.LastFlip,
			entry.LastAtlas,
			entry.LastClip,
			entry.LastFrame,
			entry.LastFlip
		)
	end

	for i = #ghosts, 1, -1 do
		local g = ghosts[i]
		g.Elapsed += dt
		local idx = math.floor(g.Elapsed * g.Fps) + 1
		if g.Elapsed >= g.Duration then
			g.Anchor:Destroy()
			table.remove(ghosts, i)
		else
			local appliedAtlas, _, applied = applyFrame(
				g.Image,
				g.EntityId,
				g.ClipName,
				idx,
				g.FlipX,
				g.LastAtlas,
				g.ClipName,
				g.LastFrame,
				g.FlipX
			)
			g.LastAtlas = appliedAtlas
			g.LastFrame = applied
		end
	end
end

function PixelSpriteRenderer.Init()
	local existing = Workspace:FindFirstChild("VoxelDawnPixelGhosts")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnPixelGhosts"
	folder.Parent = Workspace
	vfxAnchorFolder = folder

	local enemiesFolder = Workspace:FindFirstChild("VoxelDawnEnemies")
	if enemiesFolder then
		watchEnemiesFolder(enemiesFolder)
	end
	Workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == "VoxelDawnEnemies" then
			watchEnemiesFolder(child)
		end
	end)

	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		bossState.IntroActive = state.IntroActive == true
		bossState.IntroStartedAt = state.IntroStartedAt or 0
		bossState.IntroEndsAt = state.IntroEndsAt or 0
		if state.IntroActive == true then
			bossState.Phase = 1
			bossState.ActionClip = nil
		end
	end)

	Remotes.GetEvent("BossStateChanged").OnClientEvent:Connect(function(state: any)
		bossState.Active = state.Active == true
		if typeof(state.Phase) == "number" then
			bossState.Phase = state.Phase
		end
	end)

	Remotes.GetEvent("BossTelegraph").OnClientEvent:Connect(function(payload: any)
		local atk = payload.AttackType
		if atk == "Slam" then
			bossState.ActionClip = "Slam"
			bossState.ActionStartedAt = Workspace:GetServerTimeNow()
			bossState.ActionDuration = payload.Duration or 1.1
		elseif atk == "Charge" then
			spawnGhostClip(payload.Origin, "vfx_package_a", "fire_slash", bossState.LastFlip, 1.3)
		elseif atk == "Rain" then
			local positions = payload.Positions
			local stagger = payload.Stagger or 0.18
			local dur = payload.Duration or 1.05
			if typeof(positions) == "table" then
				for i, spot in ipairs(positions) do
					task.delay(dur + (i - 1) * stagger, function()
						spawnGhostClip(spot, "vfx_package_a", "blood_burst_big", false, 1.4)
					end)
				end
			end
		elseif atk == "BossDefeat" then
			-- Standalone 1.3s death ghost plays even after DummyTargetService destroys the Boss model!
			local dur = payload.Duration or 1.30
			bossState.DefeatEndsAt = Workspace:GetServerTimeNow() + dur
			bossState.ActionClip = nil
			spawnGhostClip(
				payload.Center or bossState.LastPos,
				"mob_boss_crimson_warden",
				"death",
				bossState.LastFlip,
				getDisplayScale("mob_boss_crimson_warden"),
				10
			)
			spawnGhostClip(
				payload.Center or bossState.LastPos,
				"vfx_package_a",
				"impact_red_big",
				false,
				2.0
			)
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "Victory" then
			victoryToken += 1
			local myToken = victoryToken
			local waitLeft = math.max(0, bossState.DefeatEndsAt - Workspace:GetServerTimeNow())
			task.delay(waitLeft, function()
				if victoryToken ~= myToken then
					return
				end
				for _, entry in pairs(sprites) do
					if entry.IsBeacon then
						entry.BeaconActivated = true
						entry.AnimTime = 0
					end
				end
			end)
		elseif waveState.Phase == "Intermission" or waveState.Phase == "GameOver" then
			victoryToken += 1
			bossState.ActionClip = nil
			bossState.IntroActive = false
		end
	end)

	RunService.RenderStepped:Connect(stepSprites)
end

return table.freeze(PixelSpriteRenderer)
