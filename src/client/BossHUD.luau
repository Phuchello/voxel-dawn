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
local innerStroke: UIStroke
local titleLabel: TextLabel
local hpFill: Frame
local hpTrail: Frame
local hpValueLabel: TextLabel
local quoteLabel: TextLabel

local letterboxTop: Frame
local letterboxBottom: Frame
local vignetteEdges: { Frame } = {}
local introBanner: Frame
local introDivider: Frame
local introTitle: TextLabel
local introSubtitle: TextLabel
local introQuote: TextLabel
local dawnBanner: Frame

local targetHpRatio = 1
local trailHpRatio = 1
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

local function addPixelBevel(
	frame: Frame,
	outerColor: Color3,
	innerColor: Color3,
	pipColor: Color3?
): UIStroke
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

	if pipColor then
		for _, spec in ipairs({
			{ Vector2.new(0, 0), UDim2.fromOffset(0, 0) },
			{ Vector2.new(1, 0), UDim2.fromScale(1, 0) },
			{ Vector2.new(0, 1), UDim2.fromScale(0, 1) },
			{ Vector2.new(1, 1), UDim2.fromScale(1, 1) },
		}) do
			local pip = Instance.new("Frame")
			pip.Size = UDim2.fromOffset(4, 4)
			pip.AnchorPoint = spec[1]
			pip.Position = spec[2]
			pip.BackgroundColor3 = pipColor
			pip.BorderSizePixel = 0
			pip.Active = false
			pip.ZIndex = frame.ZIndex + 1
			pip.Parent = frame
		end
	end

	return inner
end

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

local function setVignetteAlpha(alpha: number)
	for _, edge in ipairs(vignetteEdges) do
		edge.BackgroundTransparency = alpha
		edge.Visible = alpha < 0.99
	end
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
	setVignetteAlpha(1)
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
		local reduceFlashes = localPlayer:GetAttribute("ReduceFlashes") ~= false

		-- Ease 8% letterbox in (0..0.20) and out (0.86..1.0)
		local barScale = 1
		if progress < 0.20 then
			barScale = progress / 0.20
		elseif progress > 0.86 then
			barScale = (1 - progress) / 0.14
		end
		local barHeight = 0.08 * math.clamp(barScale, 0, 1)
		letterboxTop.Size = UDim2.new(1, 0, barHeight, 0)
		letterboxBottom.Size = UDim2.new(1, 0, barHeight, 0)

		-- Subtle crimson edge vignette pulse during pillar drop (softer when ReduceFlashes = true)
		local minAlpha = if reduceFlashes then 0.78 else 0.56
		local vig = 1
		if progress >= 0.10 and progress <= 0.65 then
			local pulse = math.sin(((progress - 0.10) / 0.55) * math.pi)
			vig = 1 - pulse * (1 - minAlpha)
		end
		setVignetteAlpha(vig)

		-- Show Boss Title Card during 1.00-1.80s (progress >= 0.55), clear of crosshair
		local showBanner = progress >= 0.55 and progress < 1
		introBanner.Visible = showBanner
		if showBanner then
			local fadeT = math.clamp((progress - 0.55) / 0.10, 0, 1)
			local fadeOut = math.clamp((1 - progress) / 0.10, 0, 1)
			local vis = math.min(fadeT, fadeOut)
			local alpha = 1 - vis
			introTitle.TextTransparency = alpha
			introSubtitle.TextTransparency = alpha
			introQuote.TextTransparency = alpha
			introDivider.Size = UDim2.new(math.max(0.05, fadeT * 0.92), 0, 0, 2)
			introDivider.BackgroundTransparency = alpha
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
	btn.Size = UDim2.fromOffset(142, 24)
	btn.Position = pos
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
	btn.BackgroundTransparency = 0.08
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.Font = Enum.Font.RobotoMono
	btn.TextSize = 11
	btn.Parent = parent

	local st = Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Thickness = 2
	st.Parent = btn

	local function refresh()
		local enabled = localPlayer:GetAttribute(attrName) == true
		btn.Text = `{labelPrefix}: {if enabled then "BẬT" else "TẮT"}`
		btn.TextColor3 = if enabled
			then Color3.fromRGB(164, 244, 172)
			else Color3.fromRGB(210, 214, 228)
		st.Color = if enabled then Color3.fromRGB(98, 206, 122) else Color3.fromRGB(78, 88, 114)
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

	-- Independent accessibility toggles (shared attributes for Gói B)
	makeToggleButton(
		screenGui,
		"ToggleReduceFlashes",
		UDim2.new(1, -18, 0, 16),
		"ReduceFlashes",
		"Giảm chớp",
		true
	)
	makeToggleButton(
		screenGui,
		"ToggleReduceShake",
		UDim2.new(1, -18, 0, 46),
		"ReduceCameraShake",
		"Giảm rung",
		false
	)

	-- 4-edge crimson vignette strips (intro accent)
	table.clear(vignetteEdges)
	local vigColor = Color3.fromRGB(186, 26, 44)
	for _, spec in ipairs({
		{ UDim2.new(1, 0, 0, 18), UDim2.fromScale(0, 0), Vector2.new(0, 0) },
		{ UDim2.new(1, 0, 0, 18), UDim2.fromScale(0, 1), Vector2.new(0, 1) },
		{ UDim2.new(0, 18, 1, 0), UDim2.fromScale(0, 0), Vector2.new(0, 0) },
		{ UDim2.new(0, 18, 1, 0), UDim2.fromScale(1, 0), Vector2.new(1, 0) },
	}) do
		local edge = Instance.new("Frame")
		edge.Size = spec[1]
		edge.Position = spec[2]
		edge.AnchorPoint = spec[3]
		edge.BackgroundColor3 = vigColor
		edge.BackgroundTransparency = 1
		edge.BorderSizePixel = 0
		edge.Active = false
		edge.Visible = false
		edge.ZIndex = 1
		edge.Parent = screenGui
		table.insert(vignetteEdges, edge)
	end

	-- Sharp 8% Letterbox bars with crimson inner trim
	letterboxTop = Instance.new("Frame")
	letterboxTop.Name = "IntroLetterboxTop"
	letterboxTop.Size = UDim2.new(1, 0, 0, 0)
	letterboxTop.Position = UDim2.fromScale(0, 0)
	letterboxTop.BackgroundColor3 = Color3.fromRGB(10, 6, 14)
	letterboxTop.BorderSizePixel = 0
	letterboxTop.Active = false
	letterboxTop.Visible = false
	letterboxTop.ZIndex = 2
	letterboxTop.Parent = screenGui

	local topTrim = Instance.new("Frame")
	topTrim.Size = UDim2.new(1, 0, 0, 2)
	topTrim.AnchorPoint = Vector2.new(0, 1)
	topTrim.Position = UDim2.fromScale(0, 1)
	topTrim.BackgroundColor3 = Color3.fromRGB(224, 52, 66)
	topTrim.BorderSizePixel = 0
	topTrim.Parent = letterboxTop

	letterboxBottom = Instance.new("Frame")
	letterboxBottom.Name = "IntroLetterboxBottom"
	letterboxBottom.Size = UDim2.new(1, 0, 0, 0)
	letterboxBottom.AnchorPoint = Vector2.new(0, 1)
	letterboxBottom.Position = UDim2.fromScale(0, 1)
	letterboxBottom.BackgroundColor3 = Color3.fromRGB(10, 6, 14)
	letterboxBottom.BorderSizePixel = 0
	letterboxBottom.Active = false
	letterboxBottom.Visible = false
	letterboxBottom.ZIndex = 2
	letterboxBottom.Parent = screenGui

	local botTrim = Instance.new("Frame")
	botTrim.Size = UDim2.new(1, 0, 0, 2)
	botTrim.Position = UDim2.fromScale(0, 0)
	botTrim.BackgroundColor3 = Color3.fromRGB(224, 52, 66)
	botTrim.BorderSizePixel = 0
	botTrim.Parent = letterboxBottom

	-- Modern Pixel RPG Boss Intro Title Card (lower-third, clears crosshair +)
	introBanner = Instance.new("Frame")
	introBanner.Name = "BossIntroBanner"
	introBanner.Size = UDim2.fromOffset(540, 102)
	introBanner.AnchorPoint = Vector2.new(0.5, 1)
	introBanner.Position = UDim2.new(0.5, 0, 0.87, 0)
	introBanner.BackgroundColor3 = Color3.fromRGB(18, 10, 16)
	introBanner.BackgroundTransparency = 0.14
	introBanner.Active = false
	introBanner.Visible = false
	introBanner.ZIndex = 3
	introBanner.Parent = screenGui
	addPixelBevel(
		introBanner,
		Color3.fromRGB(12, 6, 10),
		Color3.fromRGB(236, 62, 74),
		Color3.fromRGB(255, 204, 112)
	)

	introTitle = Instance.new("TextLabel")
	introTitle.Size = UDim2.new(1, -24, 0, 32)
	introTitle.Position = UDim2.fromOffset(12, 8)
	introTitle.BackgroundTransparency = 1
	introTitle.Text = "CRIMSON WARDEN"
	introTitle.TextColor3 = Color3.fromRGB(255, 104, 112)
	introTitle.Font = Enum.Font.RobotoMono
	introTitle.TextSize = 25
	introTitle.ZIndex = 4
	introTitle.Parent = introBanner

	introSubtitle = Instance.new("TextLabel")
	introSubtitle.Size = UDim2.new(1, -24, 0, 18)
	introSubtitle.Position = UDim2.fromOffset(12, 41)
	introSubtitle.BackgroundTransparency = 1
	introSubtitle.Text = "❖ KẺ GÁC NGƯỠNG HUYẾT THỰC ❖"
	introSubtitle.TextColor3 = Color3.fromRGB(248, 204, 126)
	introSubtitle.Font = Enum.Font.RobotoMono
	introSubtitle.TextSize = 13
	introSubtitle.ZIndex = 4
	introSubtitle.Parent = introBanner

	introDivider = Instance.new("Frame")
	introDivider.Size = UDim2.new(0.92, 0, 0, 2)
	introDivider.AnchorPoint = Vector2.new(0.5, 0)
	introDivider.Position = UDim2.new(0.5, 0, 0, 64)
	introDivider.BackgroundColor3 = Color3.fromRGB(236, 62, 74)
	introDivider.BorderSizePixel = 0
	introDivider.ZIndex = 4
	introDivider.Parent = introBanner

	introQuote = Instance.new("TextLabel")
	introQuote.Size = UDim2.new(1, -24, 0, 24)
	introQuote.Position = UDim2.fromOffset(12, 70)
	introQuote.BackgroundTransparency = 1
	introQuote.Text = `“{QUOTE_INTRO}”`
	introQuote.TextColor3 = Color3.fromRGB(244, 246, 252)
	introQuote.Font = Enum.Font.RobotoMono
	introQuote.TextSize = 14
	introQuote.ZIndex = 4
	introQuote.Parent = introBanner

	-- Modern Pixel RPG Boss HP Bar w/ delayed white-gold damage trail & 50% Phase tick
	container = Instance.new("Frame")
	container.Name = "BossBarContainer"
	container.Size = UDim2.fromOffset(452, 54)
	container.Position = UDim2.new(0.5, 0, 0, 80)
	container.AnchorPoint = Vector2.new(0.5, 0)
	container.BackgroundColor3 = Color3.fromRGB(20, 10, 16)
	container.BackgroundTransparency = 0.06
	container.Visible = false
	container.Parent = screenGui
	innerStroke = addPixelBevel(
		container,
		Color3.fromRGB(10, 6, 10),
		Color3.fromRGB(236, 62, 74),
		Color3.fromRGB(255, 198, 104)
	)

	titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -24, 0, 20)
	titleLabel.Position = UDim2.fromOffset(12, 4)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = "☠ CRIMSON WARDEN  •  KẺ GÁC NGƯỠNG"
	titleLabel.TextColor3 = Color3.fromRGB(255, 122, 126)
	titleLabel.Font = Enum.Font.RobotoMono
	titleLabel.TextSize = 13
	titleLabel.Parent = container

	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(1, -24, 0, 18)
	hpBg.Position = UDim2.fromOffset(12, 27)
	hpBg.BackgroundColor3 = Color3.fromRGB(40, 14, 22)
	hpBg.BorderSizePixel = 0
	hpBg.Parent = container

	local bgStroke = Instance.new("UIStroke")
	bgStroke.Color = Color3.fromRGB(12, 6, 10)
	bgStroke.Thickness = 2
	bgStroke.Parent = hpBg

	-- Delayed damage trail (lerps down smoothly)
	hpTrail = Instance.new("Frame")
	hpTrail.Name = "HpTrail"
	hpTrail.Size = UDim2.fromScale(1, 1)
	hpTrail.BackgroundColor3 = Color3.fromRGB(255, 226, 168)
	hpTrail.BorderSizePixel = 0
	hpTrail.ZIndex = 1
	hpTrail.Parent = hpBg

	hpFill = Instance.new("Frame")
	hpFill.Name = "HpFill"
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(224, 42, 58)
	hpFill.BorderSizePixel = 0
	hpFill.ZIndex = 2
	hpFill.Parent = hpBg

	-- Segment ticks (25%, 50% Phase 2 mark, 75%)
	for _, frac in ipairs({ 0.25, 0.50, 0.75 }) do
		local tick = Instance.new("Frame")
		tick.Size = UDim2.new(0, if frac == 0.5 then 2 else 1, 1, 0)
		tick.AnchorPoint = Vector2.new(0.5, 0)
		tick.Position = UDim2.fromScale(frac, 0)
		tick.BackgroundColor3 = if frac == 0.5
			then Color3.fromRGB(255, 214, 96)
			else Color3.fromRGB(18, 8, 12)
		tick.BackgroundTransparency = if frac == 0.5 then 0.1 else 0.45
		tick.BorderSizePixel = 0
		tick.ZIndex = 3
		tick.Parent = hpBg
	end

	hpValueLabel = Instance.new("TextLabel")
	hpValueLabel.Size = UDim2.fromScale(1, 1)
	hpValueLabel.BackgroundTransparency = 1
	hpValueLabel.Text = "2400 / 2400"
	hpValueLabel.TextColor3 = Color3.new(1, 1, 1)
	hpValueLabel.TextStrokeTransparency = 0.15
	hpValueLabel.Font = Enum.Font.RobotoMono
	hpValueLabel.TextSize = 11
	hpValueLabel.ZIndex = 4
	hpValueLabel.Parent = hpBg

	-- Smooth delayed HP trail animation
	RunService.RenderStepped:Connect(function(dt: number)
		if container.Visible and math.abs(trailHpRatio - targetHpRatio) > 0.001 then
			trailHpRatio = if trailHpRatio > targetHpRatio
				then math.max(targetHpRatio, trailHpRatio - dt * 0.42)
				else targetHpRatio
			hpTrail.Size = UDim2.fromScale(trailHpRatio, 1)
		end
	end)

	-- Short Boss narrative quote strip (below Boss bar, clear of crosshair)
	quoteLabel = Instance.new("TextLabel")
	quoteLabel.Name = "BossQuoteLabel"
	quoteLabel.Size = UDim2.fromOffset(500, 24)
	quoteLabel.AnchorPoint = Vector2.new(0.5, 0)
	quoteLabel.Position = UDim2.new(0.5, 0, 0, 140)
	quoteLabel.BackgroundTransparency = 1
	quoteLabel.Text = ""
	quoteLabel.TextColor3 = Color3.fromRGB(255, 224, 112)
	quoteLabel.TextStrokeTransparency = 0.15
	quoteLabel.Font = Enum.Font.RobotoMono
	quoteLabel.TextSize = 13
	quoteLabel.Visible = false
	quoteLabel.Parent = screenGui

	-- Queued DAWN RECLAIMED banner (plays strictly AFTER Boss 1.3s death animation!)
	dawnBanner = Instance.new("Frame")
	dawnBanner.Name = "DawnReclaimedBanner"
	dawnBanner.Size = UDim2.fromOffset(490, 74)
	dawnBanner.AnchorPoint = Vector2.new(0.5, 0)
	dawnBanner.Position = UDim2.new(0.5, 0, 0, 174)
	dawnBanner.BackgroundColor3 = Color3.fromRGB(30, 22, 12)
	dawnBanner.BackgroundTransparency = 0.14
	dawnBanner.Active = false
	dawnBanner.Visible = false
	dawnBanner.Parent = screenGui
	addPixelBevel(
		dawnBanner,
		Color3.fromRGB(16, 12, 8),
		Color3.fromRGB(255, 210, 96),
		Color3.fromRGB(255, 240, 176)
	)

	local dawnText = Instance.new("TextLabel")
	dawnText.Size = UDim2.new(1, -20, 0, 34)
	dawnText.Position = UDim2.fromOffset(10, 8)
	dawnText.BackgroundTransparency = 1
	dawnText.Text = "❖ DAWN RECLAIMED ❖"
	dawnText.TextColor3 = Color3.fromRGB(255, 226, 124)
	dawnText.Font = Enum.Font.RobotoMono
	dawnText.TextSize = 23
	dawnText.Parent = dawnBanner

	local crackHint = Instance.new("TextLabel")
	crackHint.Size = UDim2.new(1, -20, 0, 20)
	crackHint.Position = UDim2.fromOffset(10, 44)
	crackHint.BackgroundTransparency = 1
	crackHint.Text = "— ...một vết nứt mảnh thoáng hiện trên vầng sáng... —"
	crackHint.TextColor3 = Color3.fromRGB(246, 176, 168)
	crackHint.Font = Enum.Font.RobotoMono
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
			targetHpRatio = 1
			trailHpRatio = 1
			hpTrail.Size = UDim2.fromScale(1, 1)
			return
		end

		if state.IntroActive == true or activeIntro ~= nil then
			container.Visible = false
			return
		end

		container.Visible = true
		local maxHp = math.max(1, state.MaxHP or 1)
		local hp = math.clamp(state.HP or 0, 0, maxHp)
		targetHpRatio = hp / maxHp
		if trailHpRatio < targetHpRatio then
			trailHpRatio = targetHpRatio
			hpTrail.Size = UDim2.fromScale(trailHpRatio, 1)
		end
		hpFill.Size = UDim2.fromScale(targetHpRatio, 1)
		hpValueLabel.Text = string.format("%d / %d", hp, maxHp)

		if state.Phase == 2 then
			if lastPhaseSeen < 2 then
				showBossQuote(`“{QUOTE_PHASE2}”`, 2.4, Color3.fromRGB(255, 224, 78))
			end
			lastPhaseSeen = 2
			titleLabel.Text = `☠ {state.Name or "CRIMSON WARDEN"} — PHASE 2`
			titleLabel.TextColor3 = Color3.fromRGB(255, 222, 82)
			innerStroke.Color = Color3.fromRGB(255, 198, 62)
			hpFill.BackgroundColor3 = Color3.fromRGB(255, 120, 44)
		else
			lastPhaseSeen = 1
			titleLabel.Text = `☠ {state.Name or "CRIMSON WARDEN"}  •  KẺ GÁC NGƯỠNG`
			titleLabel.TextColor3 = Color3.fromRGB(255, 122, 126)
			innerStroke.Color = Color3.fromRGB(236, 62, 74)
			hpFill.BackgroundColor3 = Color3.fromRGB(224, 42, 58)
		end
	end)

	Remotes.GetEvent("BossTelegraph").OnClientEvent:Connect(function(payload: any)
		if payload.AttackType == "BossDefeat" then
			bossDefeatEndsAt = Workspace:GetServerTimeNow()
				+ (payload.Duration or BOSS_DEATH_DURATION)
			showBossQuote(`“{QUOTE_DEFEAT}”`, 2.0, Color3.fromRGB(255, 198, 178))
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "GameOver" then
			clearIntroUI()
			victoryToken += 1
			dawnBanner.Visible = false
		elseif waveState.Phase == "Intermission" or waveState.Phase == "Active" then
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
