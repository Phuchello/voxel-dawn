--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

local indicatorFolder: Folder? = nil
local mutatorPill: Frame
local mutatorLabel: TextLabel

local function clearDirectionBadges()
	if not indicatorFolder then
		return
	end
	for _, child in ipairs(indicatorFolder:GetChildren()) do
		child:Destroy()
	end
end

local function showDirectionBadges(directions: { any })
	clearDirectionBadges()
	if not indicatorFolder then
		return
	end

	for _, entry in ipairs(directions) do
		local side = entry.Side
		local count = entry.Count
		local anchorPos = SIDE_ANCHORS[side]
		if typeof(side) == "string" and typeof(count) == "number" and anchorPos then
			local anchor = Instance.new("Part")
			anchor.Name = `SpawnBadge_{side}`
			anchor.Size = Vector3.new(0.5, 0.5, 0.5)
			anchor.Position = anchorPos
			anchor.Transparency = 1
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			anchor.Parent = indicatorFolder

			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(72, 72)
			bb.AlwaysOnTop = true
			bb.Adornee = anchor
			bb.Parent = anchor

			local circle = Instance.new("Frame")
			circle.Size = UDim2.fromScale(1, 1)
			circle.BackgroundColor3 = Color3.fromRGB(168, 28, 38)
			circle.BackgroundTransparency = 0.12
			circle.BorderSizePixel = 0
			circle.Parent = bb

			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = circle

			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.fromRGB(255, 168, 120)
			stroke.Thickness = 2.5
			stroke.Parent = circle

			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = string.format("⚠\n%d", count)
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.2
			label.Font = Enum.Font.GothamBlack
			label.TextSize = 18
			label.Parent = circle
		end
	end
end

function WorldIndicatorVFX.Init()
	local existingFolder = Workspace:FindFirstChild("VoxelDawnWorldIndicators")
	if existingFolder then
		existingFolder:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnWorldIndicators"
	folder.Parent = Workspace
	indicatorFolder = folder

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

	mutatorPill = Instance.new("Frame")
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

	mutatorLabel = Instance.new("TextLabel")
	mutatorLabel.Size = UDim2.fromScale(1, 1)
	mutatorLabel.BackgroundTransparency = 1
	mutatorLabel.Text = "☄ CRIMSON FOG  •  +15% Speed  •  +30% ◆"
	mutatorLabel.TextColor3 = Color3.fromRGB(255, 224, 198)
	mutatorLabel.Font = Enum.Font.GothamBlack
	mutatorLabel.TextSize = 12
	mutatorLabel.Parent = mutatorPill

	local waveEvent = Remotes.GetEvent("WaveStateChanged")
	waveEvent.OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "Intermission" and typeof(waveState.SpawnDirections) == "table" then
			showDirectionBadges(waveState.SpawnDirections)
		else
			clearDirectionBadges()
		end

		if waveState.Phase == "Active" and waveState.MutatorName == "Crimson Fog" then
			mutatorLabel.Text = "☄ CRIMSON FOG  •  +15% Speed  •  +30% ◆"
			mutatorPill.Visible = true
		else
			mutatorPill.Visible = false
		end
	end)
end

return table.freeze(WorldIndicatorVFX)
