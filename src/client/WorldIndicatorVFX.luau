--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local WorldIndicatorVFX = {}

local localPlayer = Players.LocalPlayer

local SIDE_ANCHORS: { [string]: Vector3 } = {
	North = Vector3.new(0, 5.2, -45),
	South = Vector3.new(0, 5.2, 45),
	West = Vector3.new(-45, 5.2, 0),
	East = Vector3.new(45, 5.2, 0),
}

type Badge = { root: Frame, count: TextLabel, arrow: TextLabel }
local badges: { [string]: Badge } = {}
local bossActive = false

local function addPixelBorder(frame: GuiObject, outerColor: Color3, innerColor: Color3)
	frame.BorderSizePixel = 0
	local outer = Instance.new("UIStroke")
	outer.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outer.Color = outerColor
	outer.Thickness = 2
	outer.Parent = frame

	local inset = Instance.new("Frame")
	inset.Name = "PixelInset"
	inset.Size = UDim2.new(1, -4, 1, -4)
	inset.Position = UDim2.fromOffset(2, 2)
	inset.BackgroundTransparency = 1
	inset.BorderSizePixel = 0
	inset.Active = false
	inset.Parent = frame

	local inner = Instance.new("UIStroke")
	inner.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	inner.Color = innerColor
	inner.Thickness = 1
	inner.Parent = inset
end

local function makeBadge(gui: ScreenGui, side: string): Badge
	local root = Instance.new("Frame")
	root.Name = "SpawnBadge_" .. side
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Size = UDim2.fromOffset(40, 40)
	root.BackgroundColor3 = Color3.fromRGB(58, 14, 24)
	root.BackgroundTransparency = 0.08
	root.Visible = false
	root.Parent = gui

	addPixelBorder(root, Color3.fromRGB(16, 8, 12), Color3.fromRGB(242, 92, 96))

	local count = Instance.new("TextLabel")
	count.BackgroundTransparency = 1
	count.Size = UDim2.fromScale(1, 1)
	count.Font = Enum.Font.RobotoMono
	count.TextSize = 18
	count.TextColor3 = Color3.fromRGB(255, 240, 224)
	count.TextStrokeTransparency = 0.3
	count.Parent = root

	local arrow = Instance.new("TextLabel")
	arrow.BackgroundTransparency = 1
	arrow.Size = UDim2.fromOffset(18, 18)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Font = Enum.Font.RobotoMono
	arrow.Text = "^"
	arrow.TextSize = 16
	arrow.TextColor3 = Color3.fromRGB(255, 178, 124)
	arrow.TextStrokeTransparency = 0.15
	arrow.Parent = root

	return { root = root, count = count, arrow = arrow }
end

-- Keep arrows clear of the top wave banner and bottom combat cards (CenterPanel).
local function projectBadge(
	px: number,
	py: number,
	depth: number,
	w: number,
	h: number
): (number, number, boolean)
	local cx, cy = w / 2, h / 2
	local dx, dy = px - cx, py - cy
	if depth <= 0 then
		dx, dy = -dx, -dy
	end
	if depth <= 0 and dx == 0 and dy == 0 then
		dy = 1
	end
	local compact = h < 420
	local minX = if compact then 38 else 48
	local maxX = math.max(minX + 1, w - minX)
	local minY = math.min(cy - 16, if compact then 86 else 114)
	local bottomClear = if compact then 154 else 172
	local maxY = math.max(cy + 16, h - bottomClear)
	local tx = if dx > 0 then (maxX - cx) / dx elseif dx < 0 then (minX - cx) / dx else math.huge
	local ty = if dy > 0 then (maxY - cy) / dy elseif dy < 0 then (minY - cy) / dy else math.huge
	local t = math.min(tx, ty)
	if depth > 0 and t >= 1 then
		return px, py, false
	end
	return cx + dx * t, cy + dy * t, true
end

local function updateBadges()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local size = camera.ViewportSize
	local compact = size.Y < 420
	local badgeSz = if compact then UDim2.fromOffset(30, 30) else UDim2.fromOffset(40, 40)
	local countSz = if compact then 14 else 18
	local arrowDist = if compact then 23 else 32
	for side, badge in pairs(badges) do
		if not badge.root.Visible then
			continue
		end
		badge.root.Size = badgeSz
		badge.count.TextSize = countSz
		local point = camera:WorldToViewportPoint(SIDE_ANCHORS[side])
		local x, y, edge = projectBadge(point.X, point.Y, point.Z, size.X, size.Y)
		badge.root.Position = UDim2.fromOffset(x, y)
		badge.arrow.Visible = edge
		if edge then
			local direction = Vector2.new(x - size.X / 2, y - size.Y / 2).Unit
			badge.arrow.Position =
				UDim2.new(0.5, direction.X * arrowDist, 0.5, direction.Y * arrowDist)
			badge.arrow.Rotation = math.deg(math.atan2(direction.Y, direction.X)) + 90
		end
	end
end

function WorldIndicatorVFX.Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existingGui = playerGui:FindFirstChild("VoxelDawnWorldHUD")
	if existingGui then
		existingGui:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "VoxelDawnWorldHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = playerGui

	local mutatorPill = Instance.new("Frame")
	mutatorPill.Name = "MutatorPill"
	mutatorPill.Size = UDim2.fromOffset(300, 26)
	mutatorPill.AnchorPoint = Vector2.new(0.5, 0)
	mutatorPill.Position = UDim2.new(0.5, 0, 0, 76)
	mutatorPill.BackgroundColor3 = Color3.fromRGB(48, 12, 22)
	mutatorPill.BackgroundTransparency = 0.08
	mutatorPill.Visible = false
	mutatorPill.Parent = screenGui

	addPixelBorder(mutatorPill, Color3.fromRGB(16, 8, 12), Color3.fromRGB(238, 88, 92))

	local mutatorLabel = Instance.new("TextLabel")
	mutatorLabel.Size = UDim2.fromScale(1, 1)
	mutatorLabel.BackgroundTransparency = 1
	mutatorLabel.Text = "BLOOD MOON | +15% Speed | +30% Diamonds"
	mutatorLabel.TextColor3 = Color3.fromRGB(255, 226, 200)
	mutatorLabel.Font = Enum.Font.RobotoMono
	mutatorLabel.TextSize = 11
	mutatorLabel.TextStrokeTransparency = 0.35
	mutatorLabel.TextScaled = false
	mutatorLabel.TextWrapped = true
	mutatorLabel.Parent = mutatorPill

	local function computeHudClearance(w: number, h: number): (boolean, number)
		local stacked = (w < 480 and h >= 340) or (w < 600 and h >= 512)
		local lift = if stacked then (if h >= 512 then 184 else 120) else 0
		local short = not stacked and w < 780
		local compact = (h - lift) < 390
		local buyH = if short then 88 elseif compact then 122 else 158
		local buyBot = (if short then 40 elseif compact then 42 else 72) + lift
		return stacked, h - buyBot - buyH
	end

	local function syncTopBannerCompact(compactTop: boolean)
		local hud = playerGui:FindFirstChild("VoxelDawnHUD")
		local topBanner = hud and hud:FindFirstChild("TopBanner")
		if not topBanner or not topBanner:IsA("Frame") then
			return
		end
		local scaleObj = topBanner:FindFirstChild("BossCompactScale")
		local uiScale: UIScale
		if scaleObj and scaleObj:IsA("UIScale") then
			uiScale = scaleObj
		else
			uiScale = Instance.new("UIScale")
			uiScale.Name = "BossCompactScale"
			uiScale.Parent = topBanner
		end
		if compactTop then
			uiScale.Scale = 0.72
			topBanner.Position = UDim2.new(0.5, 0, 0, 6)
		else
			uiScale.Scale = 1
			topBanner.Position = UDim2.new(0.5, 0, 0, 14)
		end
	end

	local function updateHudLayout()
		local abs = screenGui.AbsoluteSize
		local w, h = abs.X, abs.Y
		if w <= 0 or h <= 0 then
			return
		end
		local stacked, buyTop = computeHudClearance(w, h)
		syncTopBannerCompact(bossActive and not stacked)
		if not stacked and bossActive then
			local pillW = math.clamp(w - 328, 170, 224)
			mutatorPill.Size = UDim2.fromOffset(pillW, 18)
			mutatorPill.AnchorPoint = Vector2.new(0.5, 0)
			mutatorPill.Position = UDim2.new(0.5, 0, 0, 50)
			mutatorLabel.Text = "BLOOD MOON +15% SPD +30% DIA"
			mutatorLabel.TextSize = 9
		elseif not stacked and w >= 780 then
			mutatorPill.Size = UDim2.fromOffset(300, 26)
			mutatorPill.AnchorPoint = Vector2.new(0.5, 0)
			mutatorPill.Position = UDim2.new(0.5, 0, 0, 76)
			mutatorLabel.Text = "BLOOD MOON | +15% Speed | +30% Diamonds"
			mutatorLabel.TextSize = 11
		elseif not stacked then
			local pillW = math.clamp(w - 328, 140, 280)
			mutatorPill.Size = UDim2.fromOffset(pillW, 24)
			mutatorPill.AnchorPoint = Vector2.new(0.5, 0)
			mutatorPill.Position = UDim2.new(0.5, 0, 0, 76)
			mutatorLabel.Text = if pillW < 230
				then "BLOOD MOON +15% SPD +30% DIA"
				else "BLOOD MOON | +15% Speed | +30% Diamonds"
			mutatorLabel.TextSize = if pillW < 230 then 9 else 10
		elseif buyTop >= 224 then
			-- Tall stacked portrait (e.g. 360x640): left column beside right toggles, above BossBar (154)
			local mW = math.min(w - 172, 188)
			mutatorPill.Size = UDim2.fromOffset(mW, 38)
			mutatorPill.AnchorPoint = Vector2.new(0, 0)
			mutatorPill.Position = UDim2.fromOffset(8, 104)
			mutatorLabel.Text = "BLOOD MOON\n+15% SPD | +30% DIA"
			mutatorLabel.TextSize = 10
		elseif buyTop >= 156 then
			-- Mid stacked portrait (360x511, 360x512, 360x568, 360x574, 500x512, 500x574)
			local leftW = math.min(w - 170, 190)
			mutatorPill.Size = UDim2.fromOffset(leftW, 22)
			mutatorPill.AnchorPoint = Vector2.new(0, 0)
			mutatorPill.Position = UDim2.fromOffset(8, 76)
			mutatorLabel.Text = "BLOOD MOON +15% SPD +30% DIA"
			mutatorLabel.TextSize = 9
		else
			-- Compact 360x400: below TopBanner (72), above BossBar (94), left of ComboBadge (204)
			local leftW = math.min(w - 170, 190)
			mutatorPill.Size = UDim2.fromOffset(leftW, 18)
			mutatorPill.AnchorPoint = Vector2.new(0, 0)
			mutatorPill.Position = UDim2.fromOffset(8, 75)
			mutatorLabel.Text = "BLOOD MOON +15% SPD +30% DIA"
			mutatorLabel.TextSize = 9
		end
	end
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateHudLayout)
	task.defer(updateHudLayout)

	for side in pairs(SIDE_ANCHORS) do
		badges[side] = makeBadge(screenGui, side)
	end
	RunService:BindToRenderStep(
		"VoxelDawnSpawnBadges",
		Enum.RenderPriority.Last.Value,
		updateBadges
	)

	local notice = Instance.new("TextLabel")
	notice.Name = "BeaconNotice"
	notice.Size = UDim2.new(1, 0, 0, 30)
	notice.Position = UDim2.fromScale(0, 0.68)
	notice.BackgroundTransparency = 1
	notice.Font = Enum.Font.RobotoMono
	notice.TextSize = 15
	notice.TextColor3 = Color3.fromRGB(255, 228, 134)
	notice.TextStrokeTransparency = 0.1
	notice.Visible = false
	notice.Parent = screenGui

	local noticeId = 0
	Remotes.GetEvent("BeaconNotice").OnClientEvent:Connect(function(message: string)
		noticeId += 1
		local id = noticeId
		notice.Text = message
		notice.Visible = true
		task.delay(2, function()
			if noticeId == id then
				notice.Visible = false
			end
		end)
	end)

	local bossEvent = Remotes.GetEvent("BossStateChanged")
	bossEvent.OnClientEvent:Connect(function(state: any)
		local active = state ~= nil and state.Active == true
		if active ~= bossActive then
			bossActive = active
			updateHudLayout()
		end
	end)

	local waveEvent = Remotes.GetEvent("WaveStateChanged")
	waveEvent.OnClientEvent:Connect(function(waveState: any)
		for _, badge in pairs(badges) do
			badge.root.Visible = false
		end
		if
			waveState.Phase == "Intermission"
			or waveState.Phase == "Victory"
			or waveState.Phase == "GameOver"
		then
			if bossActive then
				bossActive = false
				updateHudLayout()
			end
		end
		if waveState.Phase == "Intermission" and typeof(waveState.SpawnDirections) == "table" then
			for _, entry in ipairs(waveState.SpawnDirections) do
				local badge = badges[entry.Side]
				if badge then
					badge.count.Text = tostring(entry.Count)
					badge.root.Visible = true
				end
			end
			updateBadges()
		end
		mutatorPill.Visible = waveState.Phase == "Active" and waveState.MutatorName == "Crimson Fog"
	end)
end

return table.freeze(WorldIndicatorVFX)
