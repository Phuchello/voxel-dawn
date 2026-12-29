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

local function makeBadge(gui: ScreenGui, side: string): Badge
	local root = Instance.new("Frame")
	root.Name = "SpawnBadge_" .. side
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Size = UDim2.fromOffset(42, 42)
	root.BackgroundColor3 = Color3.fromRGB(151, 28, 38)
	root.Visible = false
	root.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = root
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 173, 132)
	stroke.Thickness = 2
	stroke.Parent = root
	local count = Instance.new("TextLabel")
	count.BackgroundTransparency = 1
	count.Size = UDim2.fromScale(1, 1)
	count.Font = Enum.Font.GothamBlack
	count.TextSize = 18
	count.TextColor3 = Color3.new(1, 1, 1)
	count.Parent = root
	local arrow = count:Clone()
	arrow.Text = "▲"
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.TextColor3 = stroke.Color
	arrow.TextStrokeTransparency = 0.2
	arrow.Parent = root
	return { root = root, count = count, arrow = arrow }
end

-- Keep arrows clear of the wave banner and bottom combat cards.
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
	local boundX = math.max(1, cx - 48)
	local boundY = math.max(1, cy - math.min(135, cy * 0.55))
	local ratio = math.max(math.abs(dx) / boundX, math.abs(dy) / boundY)
	if depth > 0 and ratio <= 1 then
		return px, py, false
	end
	return cx + dx / ratio, cy + dy / ratio, true
end

local function updateBadges()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local size = camera.ViewportSize
	for side, badge in pairs(badges) do
		if not badge.root.Visible then
			continue
		end
		local point = camera:WorldToViewportPoint(SIDE_ANCHORS[side])
		local x, y, edge = projectBadge(point.X, point.Y, point.Z, size.X, size.Y)
		badge.root.Position = UDim2.fromOffset(x, y)
		badge.arrow.Visible = edge
		if edge then
			local direction = Vector2.new(x - size.X / 2, y - size.Y / 2).Unit
			badge.arrow.Position = UDim2.new(0.5, direction.X * 32, 0.5, direction.Y * 32)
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
	mutatorPill.Size = UDim2.fromOffset(300, 34)
	mutatorPill.Position = UDim2.fromOffset(18, 16)
	mutatorPill.BackgroundColor3 = Color3.fromRGB(72, 16, 26)
	mutatorPill.BackgroundTransparency = 0.12
	mutatorPill.BorderSizePixel = 0
	mutatorPill.Visible = false
	mutatorPill.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = mutatorPill

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 110, 96)
	stroke.Thickness = 2
	stroke.Parent = mutatorPill

	local mutatorLabel = Instance.new("TextLabel")
	mutatorLabel.Size = UDim2.fromScale(1, 1)
	mutatorLabel.BackgroundTransparency = 1
	mutatorLabel.Text = "☄ CRIMSON FOG  •  +15% Speed  •  +30% ◆"
	mutatorLabel.TextColor3 = Color3.fromRGB(255, 224, 198)
	mutatorLabel.Font = Enum.Font.GothamBlack
	mutatorLabel.TextSize = 12
	mutatorLabel.Parent = mutatorPill

	for side in pairs(SIDE_ANCHORS) do
		badges[side] = makeBadge(screenGui, side)
	end
	RunService:BindToRenderStep(
		"VoxelDawnSpawnBadges",
		Enum.RenderPriority.Last.Value,
		updateBadges
	)

	local notice = mutatorLabel:Clone()
	notice.Name = "BeaconNotice"
	notice.Size = UDim2.new(1, 0, 0, 30)
	notice.Position = UDim2.fromScale(0, 0.68)
	notice.TextSize = 16
	notice.TextStrokeTransparency = 0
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

	local waveEvent = Remotes.GetEvent("WaveStateChanged")
	waveEvent.OnClientEvent:Connect(function(waveState: any)
		for _, badge in pairs(badges) do
			badge.root.Visible = false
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
