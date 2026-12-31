--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HudLayout = require(ReplicatedStorage.Shared.HudLayout)
local addIcon = require(script.Parent:WaitForChild("PlayerIcons"))
local iconVisibility: { [string]: (boolean) -> () } = {}
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local WeaponsConfig = require(ReplicatedStorage.Shared.Config.Weapons)

local CombatHUD = {}

local localPlayer = Players.LocalPlayer

local screenGui: ScreenGui
local crosshairTicks: { Frame } = {}
local autoMode = false
local tracked: BasePart? = nil

function CombatHUD.SetAutoTarget(enabled: boolean, target: BasePart?)
	if autoMode ~= enabled then
		local color = if enabled then Color3.fromRGB(83, 239, 255) else Color3.new(1, 1, 1)
		for _, tick in crosshairTicks do
			tick.BackgroundColor3 = color
		end
	end
	autoMode = enabled
	tracked = target
end

local crosshairRoot: Frame
local hitmarkerLines: { Frame } = {}
local hitmarkerRemaining = 0
local bloomAmount = 0

local banner: Frame
local bannerStroke: UIStroke
local bannerTitle: TextLabel
local aliveLabel: TextLabel
local skipWaveBtn: TextButton
local downedBanner: Frame
local damageVignette: Frame
local damageFlashRemaining = 0

local killsLabel: TextLabel
local comboBadge: Frame
local comboLabel: TextLabel
local diamondsLabel: TextLabel
local classPanel: Frame
local fatePanel: Frame
local classButtons: { [string]: TextButton } = {}
local lockLabel: BillboardGui
local markExpiry = 0
local classOffers = {
	{ Id = "Marksman", Label = "[3] Marksman", Hint = "Default - Crit" },
	{ Id = "Engineer", Label = "[4] Engineer", Hint = "+20 HP" },
	{ Id = "MechGunner", Label = "[5] Mech Gunner", Hint = "+10 HP - Lock" },
}
local buyPanel: Frame
local buyTitle: TextLabel
local shortBuy = false
local lastLevels = { HP = 0, Damage = 0, Boost = 0 }
local buyButtons: { [string]: TextButton } = {}
local onBuy: (string) -> ()
local offers = {
	{ Id = "HP", Label = `[C] HP +{Upgrades.HealthPerLevel}` },
	{ Id = "Damage", Label = `[V] DMG +{Upgrades.DamagePercent}%` },
	{ Id = "Boost", Label = `[Z] LOOT +{Upgrades.BoostPercent}%` },
}

local hpFill: Frame
local hpText: TextLabel
local weaponNameLabel: TextLabel
local ammoLabel: TextLabel
local reloadBg: Frame
local reloadFill: Frame
local slot1Btn: TextButton
local slot2Btn: TextButton

local dashFill: Frame
local dashLabel: TextLabel
local autoFireBtn: TextButton

local fitResult: () -> ()
local endModalBackdrop: Frame
local endModalTitle: TextLabel
local endModalStats: TextLabel
local endModalStroke: UIStroke

local onAutoFireToggle: (() -> ())? = nil
local onWeaponSelect: ((string) -> ())? = nil
local onSkipWave: (() -> ())? = nil
local onRestart: (() -> ())? = nil
local getDashAlphaFn: (() -> number?)? = nil

local reloadActive = false
local reloadStartTime = 0
local reloadDuration = 1

local currentPhase = "Intermission"
local currentWave = 1
local currentMaxWaves = 5
local lastKills = 0
local lastDiamonds = 0
local canSkipCurrent = false

local function addCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
	return stroke
end

local function makeFrame(
	name: string,
	size: UDim2,
	pos: UDim2,
	bgColor: Color3,
	bgTrans: number,
	parent: Instance
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = bgColor
	f.BackgroundTransparency = bgTrans
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function buildCrosshair()
	crosshairRoot = Instance.new("Frame")
	crosshairRoot.Name = "Crosshair"
	crosshairRoot.Size = UDim2.fromOffset(40, 40)
	crosshairRoot.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshairRoot.BackgroundTransparency = 1
	crosshairRoot.ZIndex = 40
	crosshairRoot.Parent = screenGui

	local dot = makeFrame(
		"Dot",
		UDim2.fromOffset(4, 4),
		UDim2.fromScale(0.5, 0.5),
		Color3.new(1, 1, 1),
		0,
		crosshairRoot
	)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.ZIndex = 40
	addStroke(dot, Color3.new(0, 0, 0), 1)

	local tickSizes = {
		UDim2.fromOffset(3, 9),
		UDim2.fromOffset(3, 9),
		UDim2.fromOffset(9, 3),
		UDim2.fromOffset(9, 3),
	}
	for i, sz in ipairs(tickSizes) do
		local tick = makeFrame(
			`Tick_{i}`,
			sz,
			UDim2.fromScale(0.5, 0.5),
			Color3.new(1, 1, 1),
			0,
			crosshairRoot
		)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.ZIndex = 40
		addStroke(tick, Color3.new(0, 0, 0), 1)
		table.insert(crosshairTicks, tick)
	end

	local angles = { 45, -45, 135, -135 }
	for i, deg in ipairs(angles) do
		local line = makeFrame(
			`HitLine_{i}`,
			UDim2.fromOffset(3, 12),
			UDim2.fromScale(0.5, 0.5),
			Color3.new(1, 1, 1),
			1,
			crosshairRoot
		)
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Rotation = deg
		line.ZIndex = 40
		table.insert(hitmarkerLines, line)
	end
end

local function buildEndModal()
	endModalBackdrop = makeFrame(
		"EndModalBackdrop",
		UDim2.fromScale(1, 1),
		UDim2.new(),
		Color3.fromRGB(8, 10, 16),
		0.35,
		screenGui
	)
	endModalBackdrop.Visible = false
	endModalBackdrop.Active = true
	endModalBackdrop.ZIndex = 30

	local card = makeFrame(
		"Card",
		UDim2.fromOffset(420, 230),
		UDim2.fromScale(0.5, 0.5),
		Color3.fromRGB(18, 22, 32),
		0.05,
		endModalBackdrop
	)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.ZIndex = 31
	fitResult = function()
		local width = screenGui.AbsoluteSize.X
		if width > 0 then
			local height = screenGui.AbsoluteSize.Y
			local top = (height - 230) / 2
			local cardHeight = 230
			if currentPhase == "Victory" then
				-- Reserve the delayed DAWN RECLAIMED banner in BossHUD.
				local edge = math.ceil(height * 0.24 + (if width < 480 then 34 else 38))
				top = math.max(top, edge + 6)
				cardHeight = math.clamp(height - top - 6, 184, 230)
				top = math.min(top, height - cardHeight - 6)
			end
			card.Position = UDim2.new(0.5, 0, 0, math.floor(top + cardHeight / 2))
			card.Size = UDim2.fromOffset(math.min(420, width - 24), cardHeight)
			if endModalStats then
				local tight = cardHeight < 216
				endModalTitle.Position = UDim2.fromOffset(16, if tight then 5 else 20)
				endModalStats.Position = UDim2.fromOffset(16, if tight then 51 else 74)
			end
		end
	end
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitResult)
	fitResult()
	addCorner(card, 12)
	endModalStroke = addStroke(card, Color3.fromRGB(240, 82, 82), 3)

	endModalTitle = Instance.new("TextLabel")
	endModalTitle.Name = "ResultTitle"
	endModalTitle.Size = UDim2.new(1, -32, 0, 46)
	endModalTitle.Position = UDim2.fromOffset(16, 20)
	endModalTitle.BackgroundTransparency = 1
	endModalTitle.Text = "GAME OVER"
	endModalTitle.TextColor3 = Color3.fromRGB(255, 92, 92)
	endModalTitle.Font = Enum.Font.GothamBlack
	endModalTitle.TextScaled = true
	local maxTitle = Instance.new("UITextSizeConstraint")
	maxTitle.MaxTextSize = 30
	maxTitle.Parent = endModalTitle
	endModalTitle.ZIndex = 32
	endModalTitle.Parent = card

	endModalStats = Instance.new("TextLabel")
	endModalStats.Name = "ResultStats"
	endModalStats.Size = UDim2.new(1, -32, 0, 62)
	endModalStats.Position = UDim2.fromOffset(16, 74)
	endModalStats.BackgroundTransparency = 1
	endModalStats.Text = "Wave 1 / 5\nKills: 0  -  0 Diamonds"
	endModalStats.TextColor3 = Color3.fromRGB(224, 232, 245)
	endModalStats.Font = Enum.Font.GothamBold
	endModalStats.TextSize = 18
	endModalStats.TextWrapped = true
	endModalStats.ZIndex = 32
	endModalStats.Parent = card

	local restartBtn = Instance.new("TextButton")
	restartBtn.Name = "RestartBtn"
	restartBtn.Size = UDim2.fromOffset(220, 46)
	restartBtn.Position = UDim2.new(0.5, 0, 1, -24)
	restartBtn.AnchorPoint = Vector2.new(0.5, 1)
	restartBtn.BackgroundColor3 = Color3.fromRGB(52, 168, 96)
	restartBtn.Text = "PLAY AGAIN"
	restartBtn.TextColor3 = Color3.new(1, 1, 1)
	restartBtn.Font = Enum.Font.GothamBlack
	restartBtn.TextSize = 18
	restartBtn.BorderSizePixel = 0
	restartBtn.ZIndex = 32
	restartBtn.Parent = card
	addCorner(restartBtn, 8)
	addStroke(restartBtn, Color3.fromRGB(168, 255, 198), 2)
	restartBtn.Activated:Connect(function()
		if onRestart then
			onRestart()
		end
	end)
end

function CombatHUD.RequestUpgrade(id: string)
	local button = buyButtons[id]
	if button and button.Active and buyPanel.Visible then
		onBuy(id)
	end
end

-- Disabled buttons and the gaps between offers also belong to the shop.
local function contains(panel: Frame, point: Vector3): boolean
	if not panel.Visible then
		return false
	end
	local offset = panel.AbsolutePosition
	local size = panel.AbsoluteSize
	return point.X >= offset.X
		and point.X < offset.X + size.X
		and point.Y >= offset.Y
		and point.Y < offset.Y + size.Y
end

function CombatHUD.IsOverPurchaseOrClass(point: Vector3): boolean
	return contains(buyPanel, point) or contains(classPanel, point) or contains(fatePanel, point)
end

local function buildClasses(playerGui: Instance, choose: (string) -> ())
	classPanel = makeFrame(
		"ClassPicker",
		UDim2.fromOffset(360, 58),
		UDim2.new(0.5, 0, 0, 78),
		Color3.fromRGB(16, 20, 30),
		0.08,
		screenGui
	)
	classPanel.AnchorPoint = Vector2.new(0.5, 0)
	classPanel.Active = true
	classPanel.Visible = false
	addCorner(classPanel, 8)
	for index, offer in ipairs(classOffers) do
		local button = Instance.new("TextButton")
		button.Name = offer.Id
		button.Position = UDim2.new((index - 1) / 3, 3, 0, 4)
		button.Size = UDim2.new(1 / 3, -6, 1, -8)
		button.BackgroundColor3 = Color3.fromRGB(35, 80, 108)
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.Text = offer.Label .. "\n" .. offer.Hint
		button.TextSize = 12
		button.Parent = classPanel
		iconVisibility[offer.Id] = addIcon(button, offer.Id)
		addCorner(button, 5)
		classButtons[offer.Id] = button
		button.Activated:Connect(function()
			choose(offer.Id)
		end)
	end
	lockLabel = Instance.new("BillboardGui")
	lockLabel.Name = "PersonalLock"
	lockLabel.ResetOnSpawn = false
	lockLabel.Size = UDim2.fromOffset(82, 18)
	lockLabel.AlwaysOnTop = true
	lockLabel.Enabled = false
	lockLabel.Parent = playerGui
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "[ LOCKED ]"
	label.TextColor3 = Color3.fromRGB(255, 220, 100)
	label.TextStrokeTransparency = 0.1
	label.TextSize = 13
	label.Font = Enum.Font.GothamBlack
	label.Parent = lockLabel
end

local function buildFatePicker(choose: (string, number) -> ())
	fatePanel = makeFrame(
		"FatePicker",
		UDim2.fromOffset(360, 48),
		UDim2.new(0.5, 0, 0, 138),
		Color3.fromRGB(16, 20, 30),
		0.08,
		screenGui
	)
	fatePanel.AnchorPoint = Vector2.new(0.5, 0)
	fatePanel.Visible = false
	fatePanel.Active = true
	addCorner(fatePanel, 8)
	for index, option in ipairs({
		{ Id = "Split", Tier = 2 },
		{ Id = "Split", Tier = 3 },
		{ Id = "Blast", Tier = 2 },
		{ Id = "Blast", Tier = 3 },
	}) do
		local button = Instance.new("TextButton")
		button.Name = `{option.Id}{option.Tier}`
		button.Position = UDim2.new((index - 1) / 4, 2, 0, 3)
		button.Size = UDim2.new(0.25, -4, 1, -6)
		button.BackgroundColor3 = if option.Id == "Split"
			then Color3.fromRGB(48, 83, 121)
			else Color3.fromRGB(130, 69, 35)
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 12
		button.Text = `[{index + 5}] {option.Id}\nTier {option.Tier}`
		button.Parent = fatePanel
		iconVisibility[button.Name] = addIcon(button, option.Id)
		addCorner(button, 5)
		button.Activated:Connect(function()
			choose(option.Id, option.Tier)
		end)
	end
end

local function buildBuyPanel()
	buyPanel = makeFrame(
		"Buy",
		UDim2.fromOffset(170, 158),
		UDim2.new(0, 18, 1, -72),
		Color3.fromRGB(16, 20, 30),
		0.12,
		screenGui
	)
	buyPanel.AnchorPoint = Vector2.new(0, 1)
	buyPanel.Active = true
	addCorner(buyPanel, 8)

	buyTitle = Instance.new("TextLabel")
	buyTitle.BackgroundTransparency = 1
	buyTitle.Size = UDim2.new(1, 0, 0, 24)
	buyTitle.Font = Enum.Font.GothamBlack
	buyTitle.TextSize = 13
	buyTitle.TextColor3 = Color3.fromRGB(120, 224, 255)
	buyTitle.Text = "BUY"
	buyTitle.Parent = buyPanel

	for _, offer in ipairs(offers) do
		local button = Instance.new("TextButton")
		button.Name = offer.Id
		button.BackgroundColor3 = Color3.fromRGB(36, 42, 56)
		button.TextColor3 = Color3.fromRGB(195, 205, 219)
		button.Font = Enum.Font.GothamBold
		button.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MinTextSize = 9
		limit.MaxTextSize = 13
		limit.Parent = button
		button.Text = offer.Label
		button.Active = false
		button.Parent = buyPanel
		iconVisibility[offer.Id] = addIcon(button, offer.Id)
		addCorner(button, 5)
		buyButtons[offer.Id] = button
		button.Activated:Connect(function()
			CombatHUD.RequestUpgrade(offer.Id)
		end)
	end
end

local function updateBuyPanel(levels: { [string]: number }, balance: number)
	lastLevels = levels
	for _, offer in ipairs(offers) do
		local button = buyButtons[offer.Id]
		local level = levels[offer.Id]
		local price = Upgrades.NextPrice(offer.Id, level)
		local cost = if price then `{price} Diamonds` else "MAX"
		if shortBuy then
			local vertical = string.gsub(offer.Label, " ", "\n")
			local amount = if price then tostring(price) else "MAX"
			button.Text = `{vertical}\nLv {level}\n{amount}`
		else
			button.Text = `{offer.Label}\nLv {level} | {cost}`
		end
		local affordable = price ~= nil and balance >= price
		button.Active = affordable
		button.AutoButtonColor = affordable
		button.BackgroundColor3 = if affordable
			then Color3.fromRGB(35, 101, 133)
			else Color3.fromRGB(36, 42, 56)
		button.TextColor3 = if affordable
			then Color3.new(1, 1, 1)
			else Color3.fromRGB(195, 205, 219)
	end
end

function CombatHUD.Init(
	autoFireToggleCb: () -> (),
	weaponSelectCb: (string) -> (),
	dashAlphaGetter: () -> number?,
	skipWaveCb: () -> (),
	restartCb: () -> (),
	buyCb: (string) -> (),
	classCb: (string) -> (),
	fateCb: (string, number) -> (),
	dashCb: () -> ()
)
	onAutoFireToggle = autoFireToggleCb
	onWeaponSelect = weaponSelectCb
	getDashAlphaFn = dashAlphaGetter
	onSkipWave = skipWaveCb
	onRestart = restartCb
	onBuy = buyCb

	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("VoxelDawnHUD")
	if existing then
		existing:Destroy()
	end

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "VoxelDawnHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = playerGui

	UserInputService.MouseIconEnabled = false

	-- Damage flash border overlay
	damageVignette = makeFrame(
		"DamageVignette",
		UDim2.fromScale(1, 1),
		UDim2.new(),
		Color3.fromRGB(220, 32, 32),
		1,
		screenGui
	)
	damageVignette.ZIndex = 10

	buildCrosshair()

	-- Top-center Wave banner
	banner = makeFrame(
		"TopBanner",
		UDim2.fromOffset(320, 58),
		UDim2.new(0.5, 0, 0, 14),
		Color3.fromRGB(20, 24, 34),
		0.14,
		screenGui
	)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	addCorner(banner, 8)
	bannerStroke = addStroke(banner, Color3.fromRGB(92, 200, 255), 2)

	bannerTitle = Instance.new("TextLabel")
	bannerTitle.Size = UDim2.new(1, -16, 0, 26)
	bannerTitle.Position = UDim2.fromOffset(8, 5)
	bannerTitle.BackgroundTransparency = 1
	bannerTitle.Text = "WAVE 1 / 5"
	bannerTitle.TextColor3 = Color3.fromRGB(255, 224, 110)
	bannerTitle.Font = Enum.Font.GothamBlack
	bannerTitle.TextSize = 19
	bannerTitle.Parent = banner

	aliveLabel = Instance.new("TextLabel")
	aliveLabel.Size = UDim2.new(1, -16, 0, 20)
	aliveLabel.Position = UDim2.fromOffset(8, 32)
	aliveLabel.BackgroundTransparency = 1
	aliveLabel.Text = "Preparing..."
	aliveLabel.TextColor3 = Color3.fromRGB(205, 218, 236)
	aliveLabel.Font = Enum.Font.GothamBold
	aliveLabel.TextSize = 13
	aliveLabel.Parent = banner

	-- Yellow Skip Wave (+20% Diamonds) button next to Wave Banner
	skipWaveBtn = Instance.new("TextButton")
	skipWaveBtn.Name = "SkipWaveBtn"
	skipWaveBtn.Size = UDim2.fromOffset(146, 46)
	skipWaveBtn.Position = UDim2.new(0.5, 174, 0, 20)
	skipWaveBtn.BackgroundColor3 = Color3.fromRGB(242, 188, 48)
	skipWaveBtn.Text = "[G] SKIP\n+20% Diamonds"
	skipWaveBtn.TextColor3 = Color3.fromRGB(28, 20, 8)
	skipWaveBtn.Font = Enum.Font.GothamBlack
	skipWaveBtn.TextSize = 13
	skipWaveBtn.BorderSizePixel = 0
	skipWaveBtn.Visible = false
	skipWaveBtn.Parent = screenGui
	addCorner(skipWaveBtn, 8)
	addStroke(skipWaveBtn, Color3.fromRGB(64, 42, 8), 2)
	skipWaveBtn.Activated:Connect(function()
		if onSkipWave then
			onSkipWave()
		end
	end)

	-- Co-op downed banner
	downedBanner = makeFrame(
		"DownedBanner",
		UDim2.fromOffset(360, 38),
		UDim2.new(0.5, 0, 0, 82),
		Color3.fromRGB(142, 32, 38),
		0.1,
		screenGui
	)
	downedBanner.AnchorPoint = Vector2.new(0.5, 0)
	downedBanner.Visible = false
	addCorner(downedBanner, 7)
	addStroke(downedBanner, Color3.fromRGB(255, 148, 148), 2)

	local downedLabel = Instance.new("TextLabel")
	downedLabel.Size = UDim2.fromScale(1, 1)
	downedLabel.BackgroundTransparency = 1
	downedLabel.Text = "YOU ARE DOWN - Respawning next wave..."
	downedLabel.TextColor3 = Color3.new(1, 1, 1)
	downedLabel.Font = Enum.Font.GothamBlack
	downedLabel.TextSize = 14
	downedLabel.Parent = downedBanner

	-- Top-right Kills & Combo
	local killsCard = makeFrame(
		"KillsCard",
		UDim2.fromOffset(140, 42),
		UDim2.new(1, -16, 0, 14),
		Color3.fromRGB(20, 24, 34),
		0.15,
		screenGui
	)
	killsCard.AnchorPoint = Vector2.new(1, 0)
	addCorner(killsCard, 8)
	addStroke(killsCard, Color3.fromRGB(240, 96, 86), 2)

	killsLabel = Instance.new("TextLabel")
	killsLabel.Size = UDim2.fromScale(1, 1)
	killsLabel.BackgroundTransparency = 1
	killsLabel.Text = "KILLS: 0"
	killsLabel.TextColor3 = Color3.fromRGB(255, 240, 240)
	killsLabel.Font = Enum.Font.GothamBlack
	killsLabel.TextSize = 16
	killsLabel.Parent = killsCard

	comboBadge = makeFrame(
		"ComboBadge",
		UDim2.fromOffset(140, 34),
		UDim2.new(1, -16, 0, 64),
		Color3.fromRGB(255, 168, 42),
		0.1,
		screenGui
	)
	comboBadge.AnchorPoint = Vector2.new(1, 0)
	comboBadge.Visible = false
	addCorner(comboBadge, 8)
	addStroke(comboBadge, Color3.fromRGB(36, 20, 8), 2)

	comboLabel = Instance.new("TextLabel")
	comboLabel.Size = UDim2.fromScale(1, 1)
	comboLabel.BackgroundTransparency = 1
	comboLabel.Text = "COMBO x2"
	comboLabel.TextColor3 = Color3.fromRGB(24, 16, 8)
	comboLabel.Font = Enum.Font.GothamBlack
	comboLabel.TextSize = 16
	comboLabel.Parent = comboBadge

	-- Bottom-left Diamonds counter
	local diamondCard = makeFrame(
		"DiamondCard",
		UDim2.fromOffset(170, 44),
		UDim2.new(0, 18, 1, -18),
		Color3.fromRGB(20, 24, 34),
		0.15,
		screenGui
	)
	diamondCard.AnchorPoint = Vector2.new(0, 1)
	addCorner(diamondCard, 8)
	addStroke(diamondCard, Color3.fromRGB(80, 198, 255), 2)

	diamondsLabel = Instance.new("TextLabel")
	diamondsLabel.Size = UDim2.fromScale(1, 1)
	diamondsLabel.BackgroundTransparency = 1
	diamondsLabel.Text = "0 Diamonds"
	diamondsLabel.TextColor3 = Color3.fromRGB(120, 224, 255)
	diamondsLabel.Font = Enum.Font.GothamBlack
	diamondsLabel.TextSize = 14
	diamondsLabel.Parent = diamondCard
	buildBuyPanel()
	buildClasses(playerGui, classCb)
	buildFatePicker(fateCb)

	-- Bottom-center HP + Weapon & Ammo + Weapon Slots
	local centerPanel = makeFrame(
		"CenterPanel",
		UDim2.fromOffset(320, 102),
		UDim2.new(0.5, 0, 1, -16),
		Color3.fromRGB(16, 20, 30),
		0.18,
		screenGui
	)
	centerPanel.AnchorPoint = Vector2.new(0.5, 1)
	addCorner(centerPanel, 10)
	addStroke(centerPanel, Color3.fromRGB(70, 82, 104), 2)

	local hpBg = makeFrame(
		"HpBg",
		UDim2.new(1, -20, 0, 20),
		UDim2.fromOffset(10, 10),
		Color3.fromRGB(36, 22, 26),
		0,
		centerPanel
	)
	addCorner(hpBg, 5)
	hpFill = makeFrame(
		"HpFill",
		UDim2.fromScale(1, 1),
		UDim2.new(),
		Color3.fromRGB(76, 222, 114),
		0,
		hpBg
	)
	addCorner(hpFill, 5)
	hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.BackgroundTransparency = 1
	hpText.Text = "HP 100 / 100"
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.TextStrokeTransparency = 0.2
	hpText.Font = Enum.Font.GothamBold
	hpText.TextSize = 12
	hpText.Parent = hpBg

	weaponNameLabel = Instance.new("TextLabel")
	weaponNameLabel.Size = UDim2.new(0.55, -10, 0, 22)
	weaponNameLabel.Position = UDim2.fromOffset(12, 34)
	weaponNameLabel.BackgroundTransparency = 1
	weaponNameLabel.Text = "Voxel Rifle"
	weaponNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	weaponNameLabel.TextColor3 = Color3.fromRGB(240, 246, 255)
	weaponNameLabel.Font = Enum.Font.GothamBlack
	weaponNameLabel.TextSize = 12
	weaponNameLabel.Parent = centerPanel

	ammoLabel = Instance.new("TextLabel")
	ammoLabel.Size = UDim2.new(0.45, -12, 0, 22)
	ammoLabel.Position = UDim2.new(0.55, 0, 0, 34)
	ammoLabel.BackgroundTransparency = 1
	ammoLabel.Text = "30 / 30"
	ammoLabel.TextXAlignment = Enum.TextXAlignment.Right
	ammoLabel.TextColor3 = Color3.fromRGB(255, 224, 96)
	ammoLabel.Font = Enum.Font.GothamBlack
	ammoLabel.TextSize = 15
	ammoLabel.Parent = centerPanel

	reloadBg = makeFrame(
		"ReloadBg",
		UDim2.new(1, -24, 0, 5),
		UDim2.fromOffset(12, 58),
		Color3.fromRGB(40, 44, 58),
		0,
		centerPanel
	)
	reloadBg.Visible = false
	reloadFill = makeFrame(
		"ReloadFill",
		UDim2.fromScale(0, 1),
		UDim2.new(),
		Color3.fromRGB(255, 224, 96),
		0,
		reloadBg
	)

	local function makeSlotButton(labelText: string, weaponId: string, xPos: number): TextButton
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(145, 26)
		btn.Position = UDim2.fromOffset(xPos, 68)
		btn.BackgroundColor3 = Color3.fromRGB(40, 48, 66)
		btn.Text = labelText
		btn.TextColor3 = Color3.fromRGB(220, 232, 248)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = true
		btn.Parent = centerPanel
		addCorner(btn, 5)
		addStroke(btn, Color3.fromRGB(92, 112, 146), 1.5)
		btn.Activated:Connect(function()
			if onWeaponSelect then
				onWeaponSelect(weaponId)
			end
		end)
		return btn
	end

	slot1Btn = makeSlotButton("[1] Voxel Rifle", "VoxelRifle", 10)
	slot2Btn = makeSlotButton("[2] Pixel Shotgun", "PixelShotgun", 165)

	-- Bottom-right Dash pill + Auto-Fire toggle
	local dashBg = makeFrame(
		"DashBg",
		UDim2.fromOffset(170, 34),
		UDim2.new(1, -18, 1, -68),
		Color3.fromRGB(24, 28, 40),
		0.1,
		screenGui
	)
	dashBg.AnchorPoint = Vector2.new(1, 1)
	addCorner(dashBg, 7)
	addStroke(dashBg, Color3.fromRGB(116, 178, 255), 1.5)

	dashFill = makeFrame(
		"DashFill",
		UDim2.fromScale(1, 1),
		UDim2.new(),
		Color3.fromRGB(58, 128, 224),
		0.35,
		dashBg
	)
	addCorner(dashFill, 7)
	dashLabel = Instance.new("TextLabel")
	dashLabel.Size = UDim2.fromScale(1, 1)
	dashLabel.BackgroundTransparency = 1
	local dashHint = if UserInputService.TouchEnabled then "" else "[Shift] "
	dashLabel.Text = dashHint .. "DASH READY"
	dashLabel.TextColor3 = Color3.new(1, 1, 1)
	dashLabel.Font = Enum.Font.GothamBlack
	dashLabel.TextSize = 12
	dashLabel.Parent = dashBg
	if UserInputService.TouchEnabled then
		local tap = Instance.new("TextButton")
		tap.Name = "DashTouch"
		tap.Size = UDim2.fromScale(1, 1)
		tap.Text = ""
		tap.BackgroundTransparency = 1
		tap.Active = true
		tap.Parent = dashBg
		tap.Activated:Connect(dashCb)
	end

	autoFireBtn = Instance.new("TextButton")
	autoFireBtn.Name = "AutoFireBtn"
	autoFireBtn.Size = UDim2.fromOffset(170, 42)
	autoFireBtn.Position = UDim2.new(1, -18, 1, -18)
	autoFireBtn.AnchorPoint = Vector2.new(1, 1)
	autoFireBtn.BackgroundColor3 = Color3.fromRGB(68, 42, 48)
	autoFireBtn.Text = "[X] MANUAL"
	autoFireBtn.TextColor3 = Color3.fromRGB(255, 220, 220)
	autoFireBtn.Font = Enum.Font.GothamBlack
	autoFireBtn.TextSize = 13
	autoFireBtn.BorderSizePixel = 0
	autoFireBtn.Parent = screenGui
	addCorner(autoFireBtn, 8)
	addStroke(autoFireBtn, Color3.fromRGB(220, 96, 108), 2)
	autoFireBtn.Activated:Connect(function()
		if onAutoFireToggle then
			onAutoFireToggle()
		end
	end)

	-- Fit the two side columns around the weapon panel using the actual GUI
	-- bounds. On narrow portrait screens put both columns above the weapons.
	local centerScale = Instance.new("UIScale")
	centerScale.Parent = centerPanel
	local function layoutBottom()
		local size = screenGui.AbsoluteSize
		local width = size.X
		if width <= 0 then
			return
		end
		classPanel.Size = UDim2.fromOffset(math.min(width - 12, 360), 58)
		fatePanel.Size = UDim2.fromOffset(math.min(width - 12, 360), 48)
		for _, button in pairs(classButtons) do
			button.TextSize = if width < 380 then 10 else 12
		end
		local bounds = HudLayout.Bottom(width, size.Y)
		local margin, lift, side, compact = bounds.Margin, bounds.Lift, bounds.Side, bounds.Compact
		centerScale.Scale = bounds.CenterWidth / centerPanel.Size.X.Offset
		-- In landscape reserve the strip 134-180 px above the bottom for #19.
		shortBuy = bounds.Short
		for id, show in iconVisibility do
			show(if buyButtons[id] then not shortBuy else width >= 380)
		end
		buyTitle.Visible = not compact and not shortBuy
		for index, offer in ipairs(offers) do
			local button = buyButtons[offer.Id]
			if shortBuy then
				button.Position = UDim2.new((index - 1) / 3, 1, 0, 2)
				button.Size = UDim2.new(1 / 3, -2, 0, 84)
			else
				local top = if compact then 2 + (index - 1) * 40 else 24 + (index - 1) * 44
				button.Position = UDim2.fromOffset(5, top)
				button.Size = UDim2.new(1, -10, 0, if compact then 38 else 40)
			end
		end
		local small = compact or shortBuy
		buyPanel.Size = UDim2.fromOffset(side, if shortBuy then 88 elseif compact then 122 else 158)
		buyPanel.Position =
			UDim2.new(0, margin, 1, (if shortBuy then -40 elseif compact then -42 else -72) - lift)
		diamondCard.Size = UDim2.fromOffset(side, if small then 30 else 44)
		diamondCard.Position = UDim2.new(0, margin, 1, (if small then -6 else -18) - lift)
		diamondsLabel.TextSize = if side < 140 then 11 else 14
		updateBuyPanel(lastLevels, lastDiamonds)
		dashBg.Size = UDim2.fromOffset(side, bounds.DashHeight)
		dashBg.Position = UDim2.new(1, -margin, 1, -bounds.DashBottom)
		autoFireBtn.Size = UDim2.fromOffset(side, 42)
		autoFireBtn.Position = UDim2.new(1, -margin, 1, -bounds.AutoBottom)
		autoFireBtn.TextSize = if side < 140 then 10 else 13
		dashLabel.TextSize = if side < 140 then 10 else 12
	end
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutBottom)
	layoutBottom()

	buildEndModal()

	RunService.RenderStepped:Connect(function(dt: number)
		local mousePos = UserInputService:GetMouseLocation()
		crosshairRoot.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)

		local modalOpen = currentPhase == "GameOver" or currentPhase == "Victory"
		crosshairRoot.Visible = not modalOpen and not autoMode
		UserInputService.MouseIconEnabled = modalOpen or autoMode
		local target = tracked
		local camera = workspace.CurrentCamera
		if autoMode and target and target.Parent and camera and not modalOpen then
			local screen, visible = camera:WorldToViewportPoint(target.Position)
			crosshairRoot.Position = UDim2.fromOffset(screen.X, screen.Y)
			crosshairRoot.Visible = visible
		end

		bloomAmount = math.max(0, bloomAmount - dt * 28)
		local spread = (if autoMode then 6 else 9) + bloomAmount
		crosshairTicks[1].Position = UDim2.new(0.5, 0, 0.5, -spread)
		crosshairTicks[2].Position = UDim2.new(0.5, 0, 0.5, spread)
		crosshairTicks[3].Position = UDim2.new(0.5, -spread, 0.5, 0)
		crosshairTicks[4].Position = UDim2.new(0.5, spread, 0.5, 0)

		if hitmarkerRemaining > 0 then
			hitmarkerRemaining -= dt
			local trans = math.clamp(1 - (hitmarkerRemaining / 0.16), 0, 1)
			for _, line in ipairs(hitmarkerLines) do
				line.BackgroundTransparency = trans
			end
		end

		if damageFlashRemaining > 0 then
			damageFlashRemaining -= dt
			local ratio = math.clamp(damageFlashRemaining / 0.24, 0, 1)
			damageVignette.BackgroundTransparency = 1 - ratio * 0.36
		else
			damageVignette.BackgroundTransparency = 1
		end

		if reloadActive then
			local progress = math.clamp((os.clock() - reloadStartTime) / reloadDuration, 0, 1)
			reloadFill.Size = UDim2.fromScale(progress, 1)
		end

		if getDashAlphaFn then
			local alpha = getDashAlphaFn()
			dashFill.Size = UDim2.fromScale(alpha or 0, 1)
			dashLabel.Text = if alpha == nil
				then "DASH LOCKED"
				elseif alpha >= 1 then dashHint .. "DASH READY"
				else dashHint .. "DASH COOLDOWN"
		end

		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local isDowned = false
		if humanoid then
			local ratio = if humanoid.MaxHealth > 0
				then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
				else 0
			hpFill.Size = UDim2.fromScale(ratio, 1)
			hpFill.BackgroundColor3 = if ratio < 0.35
				then Color3.fromRGB(240, 74, 74)
				else Color3.fromRGB(76, 222, 114)
			hpText.Text = string.format(
				"HP %d / %d",
				math.floor(humanoid.Health + 0.5),
				math.floor(humanoid.MaxHealth + 0.5)
			)
			isDowned = humanoid.Health <= 0
		end
		buyPanel.Visible = humanoid ~= nil
			and not isDowned
			and (currentPhase == "Active" or currentPhase == "Intermission")
		if isDowned or os.clock() >= markExpiry then
			lockLabel.Enabled = false
		end
		downedBanner.Visible = isDowned
			and (currentPhase == "Active" or currentPhase == "Intermission")
	end)
end

function CombatHUD.CanSkipWave(): boolean
	return canSkipCurrent
end

function CombatHUD.FlashDamage()
	damageFlashRemaining = 0.24
end

function CombatHUD.AddCrosshairBloom(amount: number)
	bloomAmount = math.min(bloomAmount + amount, 16)
end

function CombatHUD.TriggerHitmarker(isCrit: boolean, isKill: boolean)
	hitmarkerRemaining = if isKill then 0.22 else 0.15
	local color = if isKill or isCrit then Color3.fromRGB(255, 224, 64) else Color3.new(1, 1, 1)
	for _, line in ipairs(hitmarkerLines) do
		line.BackgroundColor3 = color
		line.BackgroundTransparency = 0
	end
end

function CombatHUD.SetAutoFire(mode: string)
	if mode ~= "MANUAL" then
		autoFireBtn.Text = "[X] " .. mode
		autoFireBtn.BackgroundColor3 = Color3.fromRGB(36, 118, 72)
		autoFireBtn.TextColor3 = Color3.fromRGB(224, 255, 232)
	else
		autoFireBtn.Text = "[X] MANUAL"
		autoFireBtn.BackgroundColor3 = Color3.fromRGB(68, 42, 48)
		autoFireBtn.TextColor3 = Color3.fromRGB(255, 220, 220)
	end
end

-- Unknown until the first server wave. Only buffer early grants during startup.
local choiceWindowOpen: boolean? = nil
local classGranted = false
local fateGranted = false

function CombatHUD.CanChooseClass(): boolean
	return choiceWindowOpen == true and classGranted
end

function CombatHUD.CanChooseFate(): boolean
	return choiceWindowOpen == true and fateGranted
end

local function refreshChoices()
	classPanel.Visible = CombatHUD.CanChooseClass()
	fatePanel.Visible = CombatHUD.CanChooseFate()
end

function CombatHUD.UpdateWaveState(waveState: any)
	currentPhase = waveState.Phase or "Intermission"
	fitResult()
	currentWave = waveState.Wave or 1
	choiceWindowOpen = waveState.Phase == "Intermission" and waveState.Wave == 1
	if not choiceWindowOpen then
		classGranted = false
		fateGranted = false
	end
	refreshChoices()
	currentMaxWaves = waveState.MaxWaves or 5
	local finished = currentPhase == "GameOver" or currentPhase == "Victory"
	banner.Visible = not finished
	endModalBackdrop.Visible = finished
	canSkipCurrent = currentPhase == "Intermission" and waveState.CanSkip == true
	local isBloodMoon = waveState.IsBloodMoon == true

	skipWaveBtn.Visible = canSkipCurrent

	if currentPhase == "Intermission" then
		bannerStroke.Color = if isBloodMoon
			then Color3.fromRGB(240, 68, 82)
			else Color3.fromRGB(92, 200, 255)
		bannerTitle.Text = if isBloodMoon
			then string.format("BLOOD MOON - WAVE %d / %d", currentWave, currentMaxWaves)
			else string.format("WAVE %d / %d INCOMING", currentWave, currentMaxWaves)
		bannerTitle.TextColor3 = if isBloodMoon
			then Color3.fromRGB(255, 110, 110)
			else Color3.fromRGB(255, 224, 110)
		aliveLabel.Text = if waveState.WaitingForPlayers
			then "Waiting for players..."
			else string.format("Starting in %ds...", waveState.IntermissionLeft or 0)
	elseif currentPhase == "Active" then
		bannerStroke.Color = if isBloodMoon
			then Color3.fromRGB(255, 58, 72)
			else Color3.fromRGB(255, 184, 72)
		bannerTitle.Text = if isBloodMoon
			then string.format("BLOOD MOON - WAVE %d / %d", currentWave, currentMaxWaves)
			else string.format("WAVE %d / %d", currentWave, currentMaxWaves)
		bannerTitle.TextColor3 = if isBloodMoon
			then Color3.fromRGB(255, 92, 92)
			else Color3.fromRGB(255, 224, 110)
		aliveLabel.Text = string.format("%d enemies left", waveState.EnemiesRemaining or 0)
	elseif currentPhase == "Victory" then
		endModalTitle.Text = "DAWN REACHED - VICTORY!"
		endModalTitle.TextColor3 = Color3.fromRGB(255, 218, 96)
		endModalStroke.Color = Color3.fromRGB(255, 206, 82)
		endModalStats.Text = string.format(
			"Waves Cleared: %d / %d\nKills: %d  -  %d Diamonds",
			currentWave,
			currentMaxWaves,
			lastKills,
			lastDiamonds
		)
	elseif currentPhase == "GameOver" then
		endModalTitle.Text = "GAME OVER"
		endModalTitle.TextColor3 = Color3.fromRGB(255, 92, 92)
		endModalStroke.Color = Color3.fromRGB(240, 82, 82)
		endModalStats.Text = string.format(
			"Reached Wave: %d / %d\nKills: %d  -  %d Diamonds",
			currentWave,
			currentMaxWaves,
			lastKills,
			lastDiamonds
		)
	end
end

function CombatHUD.UpdatePlayerState(state: any)
	classGranted = choiceWindowOpen ~= false and state.CanChooseClass == true
	fateGranted = choiceWindowOpen ~= false and state.CanChooseFate == true
	refreshChoices()
	local target = state.MarkedTarget
	lockLabel.Adornee = if target
		then target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
		else nil
	if target then
		local bar = target:FindFirstChild("HpBar", true)
		local top = if bar and bar:IsA("BillboardGui") then bar.StudsOffset.Y else 4
		lockLabel.StudsOffset = Vector3.new(0, top + 1, 0)
	end
	lockLabel.Enabled = lockLabel.Adornee ~= nil
	markExpiry = os.clock() + (state.MarkRemaining or 0)
	buyTitle.Text = "BUY - " .. (state.ClassId or "Marksman")
	local def = WeaponsConfig[state.WeaponId]
	local name = if def then def.DisplayName else state.WeaponId
	weaponNameLabel.Text = `{name} | {state.FateId or "Split"} {state.FateTier or 2}`

	if state.IsReloading then
		ammoLabel.Text = "RELOADING..."
		if not reloadActive then
			reloadActive = true
			reloadStartTime = os.clock()
			reloadDuration = state.ReloadDuration or 1.2
			reloadBg.Visible = true
		end
	else
		reloadActive = false
		reloadBg.Visible = false
		ammoLabel.Text = string.format("%d / %d", state.Ammo, state.MaxAmmo)
	end

	slot1Btn.BackgroundColor3 = if state.WeaponId == "VoxelRifle"
		then Color3.fromRGB(48, 108, 164)
		else Color3.fromRGB(36, 42, 56)
	slot2Btn.BackgroundColor3 = if state.WeaponId == "PixelShotgun"
		then Color3.fromRGB(168, 92, 48)
		else Color3.fromRGB(36, 42, 56)

	lastDiamonds = state.Diamonds or 0
	updateBuyPanel(state.Levels, lastDiamonds)
	lastKills = state.Kills or 0
	diamondsLabel.Text = string.format("%d Diamonds", lastDiamonds)
	killsLabel.Text = string.format("KILLS: %d", lastKills)

	local combo = state.Combo or 0
	if combo >= 2 then
		comboBadge.Visible = true
		comboLabel.Text = string.format("COMBO x%d", combo)
	else
		comboBadge.Visible = false
	end

	if endModalBackdrop.Visible then
		local prefix = if currentPhase == "Victory" then "Waves Cleared" else "Reached Wave"
		endModalStats.Text = string.format(
			"%s: %d / %d\nKills: %d  -  %d Diamonds",
			prefix,
			currentWave,
			currentMaxWaves,
			lastKills,
			lastDiamonds
		)
	end
end

return table.freeze(CombatHUD)
