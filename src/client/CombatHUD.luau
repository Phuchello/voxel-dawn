--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local WeaponsConfig = require(ReplicatedStorage.Shared.Config.Weapons)

local CombatHUD = {}

local localPlayer = Players.LocalPlayer

local screenGui: ScreenGui
local crosshairRoot: Frame
local crosshairTicks: { Frame } = {}
local hitmarkerLines: { Frame } = {}
local hitmarkerRemaining = 0
local bloomAmount = 0

local aliveLabel: TextLabel
local killsLabel: TextLabel
local comboBadge: Frame
local comboLabel: TextLabel
local diamondsLabel: TextLabel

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

local onAutoFireToggle: (() -> ())? = nil
local onWeaponSelect: ((string) -> ())? = nil
local getDashAlphaFn: (() -> number)? = nil

local reloadActive = false
local reloadStartTime = 0
local reloadDuration = 1

local function addCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = parent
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
	crosshairRoot.ZIndex = 20
	crosshairRoot.Parent = screenGui

	-- Center dot
	local dot = makeFrame(
		"Dot",
		UDim2.fromOffset(4, 4),
		UDim2.fromScale(0.5, 0.5),
		Color3.new(1, 1, 1),
		0,
		crosshairRoot
	)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	addStroke(dot, Color3.new(0, 0, 0), 1)

	-- 4 outer pixel ticks
	local tickSizes = {
		UDim2.fromOffset(3, 9), -- top
		UDim2.fromOffset(3, 9), -- bottom
		UDim2.fromOffset(9, 3), -- left
		UDim2.fromOffset(9, 3), -- right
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
		addStroke(tick, Color3.new(0, 0, 0), 1)
		table.insert(crosshairTicks, tick)
	end

	-- Diagonal hitmarker X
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
		table.insert(hitmarkerLines, line)
	end
end

function CombatHUD.Init(
	autoFireToggleCb: () -> (),
	weaponSelectCb: (string) -> (),
	dashAlphaGetter: () -> number
)
	onAutoFireToggle = autoFireToggleCb
	onWeaponSelect = weaponSelectCb
	getDashAlphaFn = dashAlphaGetter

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

	buildCrosshair()

	-- Top-center banner (Wave / Sandbox)
	local banner = makeFrame(
		"TopBanner",
		UDim2.fromOffset(330, 56),
		UDim2.new(0.5, 0, 0, 14),
		Color3.fromRGB(20, 24, 34),
		0.15,
		screenGui
	)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	addCorner(banner, 8)
	addStroke(banner, Color3.fromRGB(92, 200, 255), 2)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 26)
	title.Position = UDim2.fromOffset(8, 5)
	title.BackgroundTransparency = 1
	title.Text = "VOXEL DAWN • SANDBOX"
	title.TextColor3 = Color3.fromRGB(255, 224, 110)
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 18
	title.Parent = banner

	aliveLabel = Instance.new("TextLabel")
	aliveLabel.Size = UDim2.new(1, -16, 0, 20)
	aliveLabel.Position = UDim2.fromOffset(8, 30)
	aliveLabel.BackgroundTransparency = 1
	aliveLabel.Text = "Targets: 10  |  [1/2] Guns  [R] Reload  [Shift] Dash"
	aliveLabel.TextColor3 = Color3.fromRGB(205, 218, 236)
	aliveLabel.Font = Enum.Font.GothamMedium
	aliveLabel.TextSize = 12
	aliveLabel.Parent = banner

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
	diamondsLabel.Text = "◆  0"
	diamondsLabel.TextColor3 = Color3.fromRGB(120, 224, 255)
	diamondsLabel.Font = Enum.Font.GothamBlack
	diamondsLabel.TextSize = 20
	diamondsLabel.Parent = diamondCard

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

	-- HP bar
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

	-- Active weapon & ammo
	weaponNameLabel = Instance.new("TextLabel")
	weaponNameLabel.Size = UDim2.new(0.55, -10, 0, 22)
	weaponNameLabel.Position = UDim2.fromOffset(12, 34)
	weaponNameLabel.BackgroundTransparency = 1
	weaponNameLabel.Text = "Voxel Rifle"
	weaponNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	weaponNameLabel.TextColor3 = Color3.fromRGB(240, 246, 255)
	weaponNameLabel.Font = Enum.Font.GothamBlack
	weaponNameLabel.TextSize = 15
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
	dashLabel.Text = "[Shift] DASH READY"
	dashLabel.TextColor3 = Color3.new(1, 1, 1)
	dashLabel.Font = Enum.Font.GothamBlack
	dashLabel.TextSize = 12
	dashLabel.Parent = dashBg

	autoFireBtn = Instance.new("TextButton")
	autoFireBtn.Name = "AutoFireBtn"
	autoFireBtn.Size = UDim2.fromOffset(170, 42)
	autoFireBtn.Position = UDim2.new(1, -18, 1, -18)
	autoFireBtn.AnchorPoint = Vector2.new(1, 1)
	autoFireBtn.BackgroundColor3 = Color3.fromRGB(68, 42, 48)
	autoFireBtn.Text = "[X] AUTO FIRE: OFF"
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

	RunService.RenderStepped:Connect(function(dt: number)
		local mousePos = UserInputService:GetMouseLocation()
		crosshairRoot.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)

		bloomAmount = math.max(0, bloomAmount - dt * 28)
		local spread = 9 + bloomAmount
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

		if reloadActive then
			local progress = math.clamp((os.clock() - reloadStartTime) / reloadDuration, 0, 1)
			reloadFill.Size = UDim2.fromScale(progress, 1)
		end

		if getDashAlphaFn then
			local alpha = getDashAlphaFn()
			dashFill.Size = UDim2.fromScale(alpha, 1)
			dashLabel.Text = if alpha >= 1 then "[Shift] DASH READY" else "[Shift] DASHING..."
		end

		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local ratio = if humanoid.MaxHealth > 0
				then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
				else 0
			hpFill.Size = UDim2.fromScale(ratio, 1)
			hpText.Text = string.format(
				"HP %d / %d",
				math.floor(humanoid.Health + 0.5),
				math.floor(humanoid.MaxHealth + 0.5)
			)
		end
	end)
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

function CombatHUD.SetAutoFire(enabled: boolean)
	if enabled then
		autoFireBtn.Text = "[X] AUTO FIRE: ON"
		autoFireBtn.BackgroundColor3 = Color3.fromRGB(36, 118, 72)
		autoFireBtn.TextColor3 = Color3.fromRGB(224, 255, 232)
	else
		autoFireBtn.Text = "[X] AUTO FIRE: OFF"
		autoFireBtn.BackgroundColor3 = Color3.fromRGB(68, 42, 48)
		autoFireBtn.TextColor3 = Color3.fromRGB(255, 220, 220)
	end
end

function CombatHUD.UpdatePlayerState(state: any)
	local def = WeaponsConfig[state.WeaponId]
	weaponNameLabel.Text = if def then def.DisplayName else state.WeaponId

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

	diamondsLabel.Text = string.format("◆  %d", state.Diamonds or 0)
	killsLabel.Text = string.format("KILLS: %d", state.Kills or 0)
	aliveLabel.Text = string.format(
		"Targets: %d  |  [1/2] Guns  [R] Reload  [Shift] Dash",
		state.AliveEnemies or 0
	)

	local combo = state.Combo or 0
	if combo >= 2 then
		comboBadge.Visible = true
		comboLabel.Text = string.format("COMBO x%d", combo)
	else
		comboBadge.Visible = false
	end
end

return table.freeze(CombatHUD)
