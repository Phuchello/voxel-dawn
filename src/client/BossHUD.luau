--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local BossHUD = {}

local localPlayer = Players.LocalPlayer

local QUOTE_INTRO = "Đừng đánh thức Bình Minh."
local QUOTE_PHASE2 = "Thấy chưa? Ánh sáng đang chảy máu."
local QUOTE_DEFEAT = "Ta đã cố giữ ngươi lại..."
local BOSS_DEATH_DURATION = 1.30

local container: Frame
local stroke: UIStroke
local titleLabel: TextLabel
local hpFill: Frame
local hpValueLabel: TextLabel
local quoteLabel: TextLabel

local letterboxTop: Frame
local letterboxBottom: Frame
local introBanner: Frame
local introTitle: TextLabel
local introSubtitle: TextLabel
local introQuote: TextLabel
local dawnBanner: Frame

local activeIntro: {
	MatchId: number,
	BossId: number,
	IntroActive: boolean,
	IntroStartedAt: number,
	IntroEndsAt: number,
}? =
	nil
local introConn: RBXScriptConnection? = nil
local lastPhaseSeen = 1
local quoteToken = 0
local victoryToken = 0
local bossDefeatEndsAt = 0

local function showBossQuote(text: string, duration: number, color: Color3)
	quoteToken += 1
	local myToken = quoteToken
	quoteLabel.Text = text
	quoteLabel.TextColor3 = color
	quoteLabel.Visible = true
	task.delay(duration, function()
		if quoteToken == myToken then
			quoteLabel.Visible = false
		end
	end)
end

local function clearIntroUI()
	activeIntro = nil
	if introConn then
		introConn:Disconnect()
		introConn = nil
	end
	letterboxTop.Visible = false
	letterboxBottom.Visible = false
	introBanner.Visible = false
end

local function startIntroUI(state: any)
	clearIntroUI()
	if state.IntroActive ~= true then
		return
	end
	local startedAt = state.IntroStartedAt
	local endsAt = state.IntroEndsAt
	if typeof(startedAt) ~= "number" or typeof(endsAt) ~= "number" or endsAt <= startedAt then
		return
	end
	if Workspace:GetServerTimeNow() >= endsAt then
		return
	end

	activeIntro = {
		MatchId = state.MatchId or 0,
		BossId = state.BossId or 0,
		IntroActive = true,
		IntroStartedAt = startedAt,
		IntroEndsAt = endsAt,
	}
	container.Visible = false
	letterboxTop.Visible = true
	letterboxBottom.Visible = true
	introBanner.Visible = false

	introConn = RunService.RenderStepped:Connect(function()
		local st = activeIntro
		if not st then
			clearIntroUI()
			return
		end
		local duration = math.max(0.001, st.IntroEndsAt - st.IntroStartedAt)
		local progress =
			math.clamp((Workspace:GetServerTimeNow() - st.IntroStartedAt) / duration, 0, 1)

		-- Ease letterbox in (0..0.22) and back out (0.85..1.0)
		local barScale = 1
		if progress < 0.22 then
			barScale = progress / 0.22
		elseif progress > 0.85 then
			barScale = (1 - progress) / 0.15
		end
		local camera = Workspace.CurrentCamera
		local height = if camera then camera.ViewportSize.Y else 720
		local barHeight = math.min(0.08, 12 / math.max(1, height)) * math.clamp(barScale, 0, 1)
		letterboxTop.Size = UDim2.new(1, 0, barHeight, 0)
		letterboxBottom.Size = UDim2.new(1, 0, barHeight, 0)

		-- Show Boss title & 5-word quote during 1.00-1.80s (progress >= 0.55), clear of crosshair
		local showBanner = progress >= 0.55 and progress < 1
		introBanner.Visible = showBanner
		if showBanner then
			local fadeT = math.clamp((progress - 0.55) / 0.12, 0, 1)
			local fadeOut = math.clamp((1 - progress) / 0.12, 0, 1)
			local alpha = 1 - math.min(fadeT, fadeOut)
			introTitle.TextTransparency = alpha
			introSubtitle.TextTransparency = alpha
			introQuote.TextTransparency = alpha
		end

		if progress >= 1 then
			clearIntroUI()
		end
	end)
end

local function makeToggleButton(
	parent: Instance,
	name: string,
	pos: UDim2,
	attrName: string,
	labelPrefix: string,
	defaultVal: boolean
)
	if localPlayer:GetAttribute(attrName) == nil then
		localPlayer:SetAttribute(attrName, defaultVal)
	end

	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.fromOffset(132, 24)
	btn.Position = pos
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
	btn.BackgroundTransparency = 0.15
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.Parent = parent

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn

	local st = Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Thickness = 1.5
	st.Parent = btn

	local function refresh()
		local enabled = localPlayer:GetAttribute(attrName) == true
		btn.Text = `{labelPrefix}: {if enabled then "BẬT" else "TẮT"}`
		btn.TextColor3 = if enabled
			then Color3.fromRGB(162, 240, 174)
			else Color3.fromRGB(210, 214, 226)
		st.Color = if enabled then Color3.fromRGB(108, 214, 130) else Color3.fromRGB(92, 102, 128)
	end

	refresh()
	btn.MouseButton1Click:Connect(function()
		local cur = localPlayer:GetAttribute(attrName) == true
		localPlayer:SetAttribute(attrName, not cur)
		refresh()
	end)
	localPlayer:GetAttributeChangedSignal(attrName):Connect(refresh)
end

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

	-- Independent accessibility toggles (read by BossTelegraphVFX & PixelSpriteRenderer)
	makeToggleButton(
		screenGui,
		"ToggleReduceFlashes",
		UDim2.new(1, -18, 0, 142),
		"ReduceFlashes",
		"Giảm chớp",
		true
	)
	makeToggleButton(
		screenGui,
		"ToggleReduceShake",
		UDim2.new(1, -18, 0, 172),
		"ReduceCameraShake",
		"Giảm rung",
		false
	)

	-- Limit bars to the free margin above and below the combat HUD.
	letterboxTop = Instance.new("Frame")
	letterboxTop.Name = "IntroLetterboxTop"
	letterboxTop.Size = UDim2.new(1, 0, 0, 0)
	letterboxTop.Position = UDim2.fromScale(0, 0)
	letterboxTop.BackgroundColor3 = Color3.fromRGB(8, 6, 12)
	letterboxTop.BorderSizePixel = 0
	letterboxTop.Active = false
	letterboxTop.Visible = false
	letterboxTop.ZIndex = 2
	letterboxTop.Parent = screenGui

	letterboxBottom = Instance.new("Frame")
	letterboxBottom.Name = "IntroLetterboxBottom"
	letterboxBottom.Size = UDim2.new(1, 0, 0, 0)
	letterboxBottom.AnchorPoint = Vector2.new(0, 1)
	letterboxBottom.Position = UDim2.fromScale(0, 1)
	letterboxBottom.BackgroundColor3 = Color3.fromRGB(8, 6, 12)
	letterboxBottom.BorderSizePixel = 0
	letterboxBottom.Active = false
	letterboxBottom.Visible = false
	letterboxBottom.ZIndex = 2
	letterboxBottom.Parent = screenGui

	-- Boss Intro Banner positioned in lower-third (avoids center crosshair +)
	introBanner = Instance.new("Frame")
	introBanner.Name = "BossIntroBanner"
	introBanner.Size = UDim2.fromOffset(520, 92)
	introBanner.AnchorPoint = Vector2.new(0.5, 1)
	introBanner.Position = UDim2.new(0.5, 0, 1, -135)
	introBanner.BackgroundColor3 = Color3.fromRGB(24, 10, 16)
	introBanner.BackgroundTransparency = 0.25
	introBanner.BorderSizePixel = 0
	introBanner.Active = false
	introBanner.Visible = false
	introBanner.ZIndex = 3
	introBanner.Parent = screenGui

	local introStroke = Instance.new("UIStroke")
	introStroke.Color = Color3.fromRGB(232, 62, 74)
	introStroke.Thickness = 2
	introStroke.Parent = introBanner

	local introCorner = Instance.new("UICorner")
	introCorner.CornerRadius = UDim.new(0, 6)
	introCorner.Parent = introBanner

	introTitle = Instance.new("TextLabel")
	introTitle.Size = UDim2.new(1, -24, 0, 32)
	introTitle.Position = UDim2.fromOffset(12, 8)
	introTitle.BackgroundTransparency = 1
	introTitle.Text = "CRIMSON WARDEN"
	introTitle.TextColor3 = Color3.fromRGB(255, 106, 112)
	introTitle.Font = Enum.Font.GothamBlack
	introTitle.TextSize = 24
	introTitle.ZIndex = 4
	introTitle.Parent = introBanner

	introSubtitle = Instance.new("TextLabel")
	introSubtitle.Size = UDim2.new(1, -24, 0, 18)
	introSubtitle.Position = UDim2.fromOffset(12, 38)
	introSubtitle.BackgroundTransparency = 1
	introSubtitle.Text = "Kẻ Gác Ngưỡng Huyết Thực"
	introSubtitle.TextColor3 = Color3.fromRGB(244, 198, 128)
	introSubtitle.Font = Enum.Font.GothamBold
	introSubtitle.TextSize = 13
	introSubtitle.ZIndex = 4
	introSubtitle.Parent = introBanner

	introQuote = Instance.new("TextLabel")
	introQuote.Size = UDim2.new(1, -24, 0, 24)
	introQuote.Position = UDim2.fromOffset(12, 60)
	introQuote.BackgroundTransparency = 1
	introQuote.Text = `"{QUOTE_INTRO}"`
	introQuote.TextColor3 = Color3.fromRGB(242, 244, 250)
	introQuote.Font = Enum.Font.GothamMedium
	introQuote.TextSize = 14
	introQuote.ZIndex = 4
	introQuote.Parent = introBanner

	-- Active Boss HP bar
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

	-- Short Boss narrative quote strip (below Boss bar, clear of center crosshair)
	quoteLabel = Instance.new("TextLabel")
	quoteLabel.Name = "BossQuoteLabel"
	quoteLabel.Size = UDim2.fromOffset(480, 24)
	quoteLabel.AnchorPoint = Vector2.new(0.5, 0)
	quoteLabel.Position = UDim2.new(0.5, 0, 0, 136)
	quoteLabel.BackgroundTransparency = 1
	quoteLabel.Text = ""
	quoteLabel.TextColor3 = Color3.fromRGB(255, 224, 112)
	quoteLabel.TextStrokeTransparency = 0.2
	quoteLabel.Font = Enum.Font.GothamBold
	quoteLabel.TextSize = 13
	quoteLabel.Visible = false
	quoteLabel.Parent = screenGui

	-- Queued DAWN RECLAIMED banner (plays strictly AFTER Boss 1.3s death animation!)
	dawnBanner = Instance.new("Frame")
	dawnBanner.Name = "DawnReclaimedBanner"
	dawnBanner.Size = UDim2.fromOffset(460, 68)
	dawnBanner.AnchorPoint = Vector2.new(0.5, 0)
	dawnBanner.Position = UDim2.new(0.5, 0, 0, 168)
	dawnBanner.BackgroundColor3 = Color3.fromRGB(36, 26, 12)
	dawnBanner.BackgroundTransparency = 0.2
	dawnBanner.BorderSizePixel = 0
	dawnBanner.Active = false
	dawnBanner.Visible = false
	dawnBanner.Parent = screenGui

	local dawnCorner = Instance.new("UICorner")
	dawnCorner.CornerRadius = UDim.new(0, 8)
	dawnCorner.Parent = dawnBanner

	local dawnStroke = Instance.new("UIStroke")
	dawnStroke.Color = Color3.fromRGB(255, 206, 92)
	dawnStroke.Thickness = 2
	dawnStroke.Parent = dawnBanner

	local dawnText = Instance.new("TextLabel")
	dawnText.Size = UDim2.new(1, -20, 0, 34)
	dawnText.Position = UDim2.fromOffset(10, 8)
	dawnText.BackgroundTransparency = 1
	dawnText.Text = "DAWN RECLAIMED"
	dawnText.TextColor3 = Color3.fromRGB(255, 224, 122)
	dawnText.Font = Enum.Font.GothamBlack
	dawnText.TextSize = 24
	dawnText.Parent = dawnBanner

	local crackHint = Instance.new("TextLabel")
	crackHint.Size = UDim2.new(1, -20, 0, 18)
	crackHint.Position = UDim2.fromOffset(10, 42)
	crackHint.BackgroundTransparency = 1
	crackHint.Text = "— ...một vết nứt mảnh thoáng hiện trên vầng sáng... —"
	crackHint.TextColor3 = Color3.fromRGB(242, 174, 168)
	crackHint.Font = Enum.Font.GothamMedium
	crackHint.TextSize = 11
	crackHint.Parent = dawnBanner

	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			victoryToken += 1
			dawnBanner.Visible = false
			startIntroUI(state)
		else
			clearIntroUI()
		end
	end)

	Remotes.GetEvent("BossStateChanged").OnClientEvent:Connect(function(state: any)
		if state.Active ~= true then
			container.Visible = false
			lastPhaseSeen = 1
			return
		end

		-- Hide HP bar while intro cinematic is actively playing
		if state.IntroActive == true or activeIntro ~= nil then
			container.Visible = false
			return
		end

		container.Visible = true
		local maxHp = math.max(1, state.MaxHP or 1)
		local hp = math.clamp(state.HP or 0, 0, maxHp)
		hpFill.Size = UDim2.fromScale(hp / maxHp, 1)
		hpValueLabel.Text = string.format("%d / %d", hp, maxHp)

		if state.Phase == 2 then
			if lastPhaseSeen < 2 then
				showBossQuote(`"{QUOTE_PHASE2}"`, 2.4, Color3.fromRGB(255, 224, 78))
			end
			lastPhaseSeen = 2
			titleLabel.Text = `☠ {state.Name or "CRIMSON WARDEN"} — PHASE 2`
			titleLabel.TextColor3 = Color3.fromRGB(255, 220, 76)
			stroke.Color = Color3.fromRGB(255, 192, 56)
			hpFill.BackgroundColor3 = Color3.fromRGB(255, 118, 42)
		else
			lastPhaseSeen = 1
			titleLabel.Text = `☠ {state.Name or "CRIMSON WARDEN"}`
			titleLabel.TextColor3 = Color3.fromRGB(255, 118, 118)
			stroke.Color = Color3.fromRGB(240, 62, 74)
			hpFill.BackgroundColor3 = Color3.fromRGB(228, 46, 62)
		end
	end)

	Remotes.GetEvent("BossTelegraph").OnClientEvent:Connect(function(payload: any)
		if payload.AttackType == "BossDefeat" then
			bossDefeatEndsAt = Workspace:GetServerTimeNow()
				+ (payload.Duration or BOSS_DEATH_DURATION)
			showBossQuote(`"{QUOTE_DEFEAT}"`, 2.0, Color3.fromRGB(255, 196, 176))
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "GameOver" or waveState.Phase == "Intermission" then
			bossDefeatEndsAt = 0
			clearIntroUI()
			victoryToken += 1
			dawnBanner.Visible = false
		elseif waveState.Phase == "Active" then
			victoryToken += 1
			dawnBanner.Visible = false
		elseif waveState.Phase == "Victory" then
			victoryToken += 1
			local myVictory = victoryToken
			local waitLeft = math.max(0, bossDefeatEndsAt - Workspace:GetServerTimeNow())
			task.delay(waitLeft, function()
				if victoryToken == myVictory then
					dawnBanner.Visible = true
				end
			end)
		end
	end)
end

return table.freeze(BossHUD)
