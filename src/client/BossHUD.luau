--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local BossHUD = {}

local localPlayer = Players.LocalPlayer

local container: Frame
local stroke: UIStroke
local titleLabel: TextLabel
local hpFill: Frame
local hpValueLabel: TextLabel

function BossHUD.Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("VoxelDawnBossHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "VoxelDawnBossHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = playerGui

	container = Instance.new("Frame")
	container.Name = "BossBarContainer"
	container.Size = UDim2.fromOffset(420, 48)
	container.Position = UDim2.new(0.5, 0, 0, 82)
	container.AnchorPoint = Vector2.new(0.5, 0)
	container.BackgroundColor3 = Color3.fromRGB(28, 12, 18)
	container.BackgroundTransparency = 0.08
	container.BorderSizePixel = 0
	container.Visible = false
	container.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = container

	stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(240, 62, 74)
	stroke.Thickness = 2
	stroke.Parent = container

	titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -20, 0, 20)
	titleLabel.Position = UDim2.fromOffset(10, 3)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = "☠ CRIMSON WARDEN"
	titleLabel.TextColor3 = Color3.fromRGB(255, 118, 118)
	titleLabel.Font = Enum.Font.GothamBlack
	titleLabel.TextSize = 14
	titleLabel.Parent = container

	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(1, -20, 0, 16)
	hpBg.Position = UDim2.fromOffset(10, 25)
	hpBg.BackgroundColor3 = Color3.fromRGB(48, 18, 24)
	hpBg.BorderSizePixel = 0
	hpBg.Parent = container

	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 4)
	bgCorner.Parent = hpBg

	hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(228, 46, 62)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = hpFill

	hpValueLabel = Instance.new("TextLabel")
	hpValueLabel.Size = UDim2.fromScale(1, 1)
	hpValueLabel.BackgroundTransparency = 1
	hpValueLabel.Text = "2400 / 2400"
	hpValueLabel.TextColor3 = Color3.new(1, 1, 1)
	hpValueLabel.TextStrokeTransparency = 0.2
	hpValueLabel.Font = Enum.Font.GothamBold
	hpValueLabel.TextSize = 11
	hpValueLabel.Parent = hpBg

	local bossEvent = Remotes.GetEvent("BossStateChanged")
	bossEvent.OnClientEvent:Connect(function(state: any)
		if state.Active ~= true then
			container.Visible = false
			return
		end

		container.Visible = true
		local maxHp = math.max(1, state.MaxHP or 1)
		local hp = math.clamp(state.HP or 0, 0, maxHp)
		hpFill.Size = UDim2.fromScale(hp / maxHp, 1)
		hpValueLabel.Text = string.format("%d / %d", hp, maxHp)

		if state.Phase == 2 then
			titleLabel.Text = `☠ {state.Name or "CRIMSON WARDEN"} — PHASE 2`
			titleLabel.TextColor3 = Color3.fromRGB(255, 220, 76)
			stroke.Color = Color3.fromRGB(255, 192, 56)
			hpFill.BackgroundColor3 = Color3.fromRGB(255, 118, 42)
		else
			titleLabel.Text = `☠ {state.Name or "CRIMSON WARDEN"}`
			titleLabel.TextColor3 = Color3.fromRGB(255, 118, 118)
			stroke.Color = Color3.fromRGB(240, 62, 74)
			hpFill.BackgroundColor3 = Color3.fromRGB(228, 46, 62)
		end
	end)
end

return table.freeze(BossHUD)
