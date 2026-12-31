--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PixelAtlasData = require(ReplicatedStorage.Shared.Config.PixelAtlasData)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local assets = require(script.Parent.PixelSpriteAssets)

local BossHUD = {}

local UI_ATLAS = "atlas_ui_package_a.png"
local QUOTE_INTRO = "Do not wake the dawn."
local QUOTE_PHASE2 = "See? The light is bleeding."
local QUOTE_DEFEAT = "I tried to stop you..."
local BOSS_DEATH_DURATION = 1.30

-- Self-contained clearance helper mirroring Package B's HudLayout.Bottom geometry
-- so PR #19 runs cleanly standalone without hard-depending on Package B modules.
local function computeHudClearance(w: number, h: number): (boolean, number, number, number)
	local bMargin = if w >= 712 then 18 else 8
	local stacked = (w < 480 and h >= 340) or (w < 600 and h >= 512)
	local avail = if stacked then w - 2 * bMargin else w - 2 * (bMargin + 124 + 8)
	local centerW = math.clamp(avail, 1, 320)
	local gap = if stacked then 4 else 8
	local side =
		math.min(170, math.floor((w - (if stacked then 0 else centerW)) / 2) - bMargin - gap)
	local lift = if stacked then (if h >= 512 then 184 else 120) else 0
	local short = not stacked and w < 780
	local compact = (h - lift) < 390
	local buyH = if short then 88 elseif compact then 122 else 158
	local buyBot = (if short then 40 elseif compact then 42 else 72) + lift
	local buyTop = h - buyBot - buyH
	return stacked, bMargin, side, buyTop
end

export type BossHudHandle = {
	Root: Frame,
	SetBossState: (state: any) -> (),
	SetIntroVisible: (visible: boolean, progress: number?) -> (),
	SetDawnVisible: (visible: boolean) -> (),
	ShowQuote: (text: string, duration: number, color: Color3) -> (),
	Step: (dt: number) -> (),
	Destroy: () -> (),
}

local function attachUiSprite(
	parent: Instance,
	clipName: string,
	size: UDim2,
	pos: UDim2,
	anchor: Vector2,
	zIndex: number,
	rotation: number?
): ImageLabel?
	local entity = PixelAtlasData.Entities["ui_package_a"]
	local clip = entity and entity.Clips[clipName]
	if not clip or #clip.Frames == 0 then
		return nil
	end
	local r = clip.Frames[1]
	local img = Instance.new("ImageLabel")
	img.Name = `UI_{clipName}`
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Size = size
	img.Position = pos
	img.AnchorPoint = anchor
	img.Rotation = rotation or 0
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ImageRectOffset = Vector2.new(r[1], r[2])
	img.ImageRectSize = Vector2.new(r[3], r[4])
	img.ZIndex = zIndex
	img.Active = false
	img.Visible = false
	img.Parent = parent

	local function applyIfReady(): boolean
		if assets.ready(UI_ATLAS) and img.Parent then
			assets.assign(img, UI_ATLAS)
			img.Visible = img:GetAttribute("Allowed") ~= false
			return true
		end
		return false
	end

	if not applyIfReady() then
		task.spawn(function()
			local deadline = os.clock() + 14
			while img.Parent and os.clock() < deadline do
				if applyIfReady() then
					return
				end
				task.wait(0.1)
			end
		end)
	end
	return img
end

local function addPixelBevel(
	frame: Frame,
	outerColor: Color3,
	innerColor: Color3,
	pipColor: Color3?,
	useAtlasCorners: boolean?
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

	if useAtlasCorners then
		local specs = {
			{ UDim2.fromOffset(-2, -2), Vector2.new(0, 0), 0 },
			{ UDim2.new(1, 2, 0, -2), Vector2.new(1, 0), 90 },
			{ UDim2.new(1, 2, 1, 2), Vector2.new(1, 1), 180 },
			{ UDim2.new(0, -2, 1, 2), Vector2.new(0, 1), 270 },
		}
		for _, s in ipairs(specs) do
			attachUiSprite(
				frame,
				"frame_corner",
				UDim2.fromOffset(14, 14),
				s[1],
				s[2],
				frame.ZIndex + 3,
				s[3]
			)
		end
	end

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

-- Reusable mount function used by BOTH runtime BossHUD.Init() and Flipbook 2.9.0 stories.
function BossHUD.Mount(parent: Instance): BossHudHandle
	local root = Instance.new("Frame")
	root.Name = "BossHUDRoot"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Parent = parent

	-- 4-edge crimson vignette strips (intro accent)
	local vignetteEdges: { Frame } = {}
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
		edge.Parent = root
		table.insert(vignetteEdges, edge)
	end

	local function setVignetteAlpha(alpha: number)
		for _, edge in ipairs(vignetteEdges) do
			edge.BackgroundTransparency = alpha
			edge.Visible = alpha < 0.99
		end
	end

	-- Sharp 8% Letterbox bars with crimson inner trim
	local letterboxTop = Instance.new("Frame")
	letterboxTop.Name = "IntroLetterboxTop"
	letterboxTop.Size = UDim2.new(1, 0, 0, 0)
	letterboxTop.Position = UDim2.fromScale(0, 0)
	letterboxTop.BackgroundColor3 = Color3.fromRGB(10, 6, 14)
	letterboxTop.BorderSizePixel = 0
	letterboxTop.Active = false
	letterboxTop.Visible = false
	letterboxTop.ZIndex = 2
	letterboxTop.Parent = root

	local topTrim = Instance.new("Frame")
	topTrim.Size = UDim2.new(1, 0, 0, 2)
	topTrim.AnchorPoint = Vector2.new(0, 1)
	topTrim.Position = UDim2.fromScale(0, 1)
	topTrim.BackgroundColor3 = Color3.fromRGB(224, 52, 66)
	topTrim.BorderSizePixel = 0
	topTrim.Parent = letterboxTop

	local letterboxBottom = Instance.new("Frame")
	letterboxBottom.Name = "IntroLetterboxBottom"
	letterboxBottom.Size = UDim2.new(1, 0, 0, 0)
	letterboxBottom.AnchorPoint = Vector2.new(0, 1)
	letterboxBottom.Position = UDim2.fromScale(0, 1)
	letterboxBottom.BackgroundColor3 = Color3.fromRGB(10, 6, 14)
	letterboxBottom.BorderSizePixel = 0
	letterboxBottom.Active = false
	letterboxBottom.Visible = false
	letterboxBottom.ZIndex = 2
	letterboxBottom.Parent = root

	local botTrim = Instance.new("Frame")
	botTrim.Size = UDim2.new(1, 0, 0, 2)
	botTrim.Position = UDim2.fromScale(0, 0)
	botTrim.BackgroundColor3 = Color3.fromRGB(224, 52, 66)
	botTrim.BorderSizePixel = 0
	botTrim.Parent = letterboxBottom

	-- Modern Pixel RPG Boss Intro Title Card (lower-third, clears crosshair + Boss)
	local introBanner = Instance.new("Frame")
	introBanner.Name = "BossIntroBanner"
	introBanner.Size = UDim2.fromOffset(540, 102)
	introBanner.AnchorPoint = Vector2.new(0.5, 1)
	introBanner.Position = UDim2.new(0.5, 0, 0.87, 0)
	introBanner.BackgroundColor3 = Color3.fromRGB(18, 10, 16)
	introBanner.BackgroundTransparency = 0.12
	introBanner.Active = false
	introBanner.Visible = false
	introBanner.ZIndex = 3
	introBanner.Parent = root
	addPixelBevel(
		introBanner,
		Color3.fromRGB(12, 6, 10),
		Color3.fromRGB(236, 62, 74),
		Color3.fromRGB(255, 204, 112),
		true
	)
	local introBracketLeft = attachUiSprite(
		introBanner,
		"bracket_left",
		UDim2.fromOffset(22, 62),
		UDim2.new(0, -18, 0.5, 0),
		Vector2.new(1, 0.5),
		4
	)
	local introBracketRight = attachUiSprite(
		introBanner,
		"bracket_right",
		UDim2.fromOffset(22, 62),
		UDim2.new(1, 18, 0.5, 0),
		Vector2.new(0, 0.5),
		4
	)

	local introTitle = Instance.new("TextLabel")
	introTitle.Size = UDim2.new(1, -24, 0, 32)
	introTitle.Position = UDim2.fromOffset(12, 8)
	introTitle.BackgroundTransparency = 1
	introTitle.Text = "CRIMSON WARDEN"
	introTitle.TextColor3 = Color3.fromRGB(255, 104, 112)
	introTitle.Font = Enum.Font.RobotoMono
	introTitle.TextSize = 25
	introTitle.ZIndex = 4
	introTitle.Parent = introBanner

	local introSubtitle = Instance.new("TextLabel")
	introSubtitle.Size = UDim2.new(1, -24, 0, 18)
	introSubtitle.Position = UDim2.fromOffset(12, 41)
	introSubtitle.BackgroundTransparency = 1
	introSubtitle.Text = "KEEPER OF THE ECLIPSE THRESHOLD"
	introSubtitle.TextColor3 = Color3.fromRGB(248, 204, 126)
	introSubtitle.Font = Enum.Font.RobotoMono
	introSubtitle.TextSize = 13
	introSubtitle.TextWrapped = true
	introSubtitle.ZIndex = 4
	introSubtitle.Parent = introBanner

	local introDivider = Instance.new("Frame")
	introDivider.Size = UDim2.new(0.92, 0, 0, 2)
	introDivider.AnchorPoint = Vector2.new(0.5, 0)
	introDivider.Position = UDim2.new(0.5, 0, 0, 64)
	introDivider.BackgroundColor3 = Color3.fromRGB(236, 62, 74)
	introDivider.BorderSizePixel = 0
	introDivider.ZIndex = 4
	introDivider.Parent = introBanner

	local introQuote = Instance.new("TextLabel")
	introQuote.Size = UDim2.new(1, -24, 0, 24)
	introQuote.Position = UDim2.fromOffset(12, 70)
	introQuote.BackgroundTransparency = 1
	introQuote.Text = string.format('"%s"', QUOTE_INTRO)
	introQuote.TextColor3 = Color3.fromRGB(244, 246, 252)
	introQuote.Font = Enum.Font.RobotoMono
	introQuote.TextSize = 14
	introQuote.TextWrapped = true
	introQuote.ZIndex = 4
	introQuote.Parent = introBanner

	-- Repositioned Boss HP Bar: bottom-center directly above CombatHUD's weapon panel
	-- so it NEVER obscures Crimson Warden's head in the northern 2D combat zone!
	local container = Instance.new("Frame")
	container.Name = "BossBarContainer"
	container.Size = UDim2.fromOffset(404, 46)
	container.Position = UDim2.new(0.5, 0, 1, -134)
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.BackgroundColor3 = Color3.fromRGB(18, 10, 16)
	container.BackgroundTransparency = 0.06
	container.Visible = false
	container.ZIndex = 3
	container.Parent = root
	local innerStroke = addPixelBevel(
		container,
		Color3.fromRGB(10, 6, 10),
		Color3.fromRGB(236, 62, 74),
		Color3.fromRGB(255, 198, 104),
		true
	)

	-- Flanking CC0 Duelyst crimson brackets + shield crest badge
	local bossBracketLeft = attachUiSprite(
		container,
		"bracket_left",
		UDim2.fromOffset(18, 42),
		UDim2.new(0, -10, 0.5, 0),
		Vector2.new(1, 0.5),
		4
	)
	local bossBracketRight = attachUiSprite(
		container,
		"bracket_right",
		UDim2.fromOffset(18, 42),
		UDim2.new(1, 10, 0.5, 0),
		Vector2.new(0, 0.5),
		4
	)
	local crest = attachUiSprite(
		container,
		"boss_crest",
		UDim2.fromOffset(32, 32),
		UDim2.new(0, 10, 0.5, 0),
		Vector2.new(0, 0.5),
		5
	)
	local contentLeft = 12
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -(contentLeft + 12), 0, 18)
	titleLabel.Position = UDim2.fromOffset(contentLeft, 4)
	titleLabel.BackgroundTransparency = 1
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Text = "CRIMSON WARDEN - PHASE 1"
	titleLabel.TextColor3 = Color3.fromRGB(255, 122, 126)
	titleLabel.Font = Enum.Font.RobotoMono
	titleLabel.TextSize = 12
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	titleLabel.ZIndex = 4
	titleLabel.Parent = container

	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(1, -(contentLeft + 12), 0, 16)
	hpBg.Position = UDim2.fromOffset(contentLeft, 24)
	hpBg.BackgroundColor3 = Color3.fromRGB(40, 14, 22)
	hpBg.BorderSizePixel = 0
	hpBg.ZIndex = 4
	hpBg.Parent = container

	local isCompactBar = false
	local barHeightPx = 46
	local lastBossName = "CRIMSON WARDEN"
	local lastHp = 2400
	local lastMaxHp = 2400

	local function syncCrestLayout()
		if isCompactBar then
			titleLabel.Visible = false
			hpBg.Position = UDim2.fromOffset(3, 3)
			hpBg.Size = UDim2.new(1, -6, 1, -6)
			return
		end
		titleLabel.Visible = true
		local showCrest = crest ~= nil and crest.Visible and crest:GetAttribute("Allowed") ~= false
		local smallCrest = barHeightPx <= 34
		if crest then
			crest.Size = if smallCrest then UDim2.fromOffset(24, 24) else UDim2.fromOffset(32, 32)
			crest.Position = if smallCrest
				then UDim2.new(0, 8, 0.5, 0)
				else UDim2.new(0, 10, 0.5, 0)
		end
		local pad = if showCrest then (if smallCrest then 38 else 48) else 10
		if barHeightPx <= 30 then
			titleLabel.TextSize = 9
			titleLabel.Position = UDim2.fromOffset(pad, 1)
			titleLabel.Size = UDim2.new(1, -(pad + 10), 0, 11)
			hpBg.Position = UDim2.fromOffset(pad, 13)
			hpBg.Size = UDim2.new(1, -(pad + 10), 0, 13)
		elseif barHeightPx <= 34 then
			titleLabel.TextSize = 10
			titleLabel.Position = UDim2.fromOffset(pad, 2)
			titleLabel.Size = UDim2.new(1, -(pad + 10), 0, 12)
			hpBg.Position = UDim2.fromOffset(pad, 16)
			hpBg.Size = UDim2.new(1, -(pad + 10), 0, 14)
		elseif barHeightPx <= 40 then
			titleLabel.TextSize = 10
			titleLabel.Position = UDim2.fromOffset(pad, 2)
			titleLabel.Size = UDim2.new(1, -(pad + 12), 0, 14)
			hpBg.Position = UDim2.fromOffset(pad, 18)
			hpBg.Size = UDim2.new(1, -(pad + 12), 0, 16)
		else
			titleLabel.TextSize = 12
			titleLabel.Position = UDim2.fromOffset(pad, 4)
			titleLabel.Size = UDim2.new(1, -(pad + 12), 0, 18)
			hpBg.Position = UDim2.fromOffset(pad, 24)
			hpBg.Size = UDim2.new(1, -(pad + 12), 0, 16)
		end
	end

	-- Shift content right cleanly once CC0 Duelyst crest loads
	if crest then
		syncCrestLayout()
		crest:GetPropertyChangedSignal("Visible"):Connect(syncCrestLayout)
	end

	local bgStroke = Instance.new("UIStroke")
	bgStroke.Color = Color3.fromRGB(12, 6, 10)
	bgStroke.Thickness = 2
	bgStroke.Parent = hpBg

	local hpTrail = Instance.new("Frame")
	hpTrail.Name = "HpTrail"
	hpTrail.Size = UDim2.fromScale(1, 1)
	hpTrail.BackgroundColor3 = Color3.fromRGB(255, 226, 168)
	hpTrail.BorderSizePixel = 0
	hpTrail.ZIndex = 4
	hpTrail.Parent = hpBg

	local hpFill = Instance.new("Frame")
	hpFill.Name = "HpFill"
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(224, 42, 58)
	hpFill.BorderSizePixel = 0
	hpFill.ZIndex = 5
	hpFill.Parent = hpBg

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
		tick.ZIndex = 6
		tick.Parent = hpBg
	end

	local hpValueLabel = Instance.new("TextLabel")
	hpValueLabel.Size = UDim2.fromScale(1, 1)
	hpValueLabel.BackgroundTransparency = 1
	hpValueLabel.Text = "2400 / 2400"
	hpValueLabel.TextColor3 = Color3.new(1, 1, 1)
	hpValueLabel.TextStrokeTransparency = 0.15
	hpValueLabel.Font = Enum.Font.RobotoMono
	hpValueLabel.TextSize = 11
	hpValueLabel.ZIndex = 7
	hpValueLabel.Parent = hpBg

	-- Short Boss narrative quote strip (floats cleanly right above the Boss HP Bar)
	local quoteLabel = Instance.new("TextLabel")
	quoteLabel.Name = "BossQuoteLabel"
	quoteLabel.Size = UDim2.fromOffset(500, 22)
	quoteLabel.AnchorPoint = Vector2.new(0.5, 1)
	quoteLabel.Position = UDim2.new(0.5, 0, 1, -190)
	quoteLabel.BackgroundTransparency = 1
	quoteLabel.Text = ""
	quoteLabel.TextColor3 = Color3.fromRGB(255, 224, 112)
	quoteLabel.TextStrokeTransparency = 0.15
	quoteLabel.Font = Enum.Font.RobotoMono
	quoteLabel.TextSize = 13
	quoteLabel.Visible = false
	quoteLabel.ZIndex = 4
	quoteLabel.Parent = root

	-- Queued DAWN RECLAIMED banner (plays strictly AFTER Boss 1.3s death animation!)
	local dawnBanner = Instance.new("Frame")
	dawnBanner.Name = "DawnReclaimedBanner"
	dawnBanner.Size = UDim2.fromOffset(490, 76)
	dawnBanner.AnchorPoint = Vector2.new(0.5, 0.5)
	dawnBanner.Position = UDim2.new(0.5, 0, 0.24, 0)
	dawnBanner.BackgroundColor3 = Color3.fromRGB(28, 20, 12)
	dawnBanner.BackgroundTransparency = 0.10
	dawnBanner.Active = false
	dawnBanner.Visible = false
	dawnBanner.ZIndex = 4
	dawnBanner.Parent = root
	addPixelBevel(
		dawnBanner,
		Color3.fromRGB(16, 12, 8),
		Color3.fromRGB(255, 210, 96),
		Color3.fromRGB(255, 240, 176),
		true
	)

	local dawnText = Instance.new("TextLabel")
	dawnText.Size = UDim2.new(1, -20, 0, 34)
	dawnText.Position = UDim2.fromOffset(10, 8)
	dawnText.BackgroundTransparency = 1
	dawnText.Text = "DAWN RECLAIMED"
	dawnText.TextColor3 = Color3.fromRGB(255, 226, 124)
	dawnText.Font = Enum.Font.RobotoMono
	dawnText.TextSize = 23
	dawnText.TextWrapped = true
	dawnText.ZIndex = 5
	dawnText.Parent = dawnBanner

	local crackHint = Instance.new("TextLabel")
	crackHint.Size = UDim2.new(1, -20, 0, 20)
	crackHint.Position = UDim2.fromOffset(10, 44)
	crackHint.BackgroundTransparency = 1
	crackHint.Text = "...a faint crack fractures the rising light..."
	crackHint.TextColor3 = Color3.fromRGB(246, 176, 168)
	crackHint.Font = Enum.Font.RobotoMono
	crackHint.TextSize = 11
	crackHint.TextWrapped = true
	crackHint.ZIndex = 5
	crackHint.Parent = dawnBanner

	local function setSpriteAllowed(img: ImageLabel?, allowed: boolean)
		if not img then
			return
		end
		img:SetAttribute("Allowed", allowed)
		if not allowed then
			img.Visible = false
		elseif assets.ready(UI_ATLAS) then
			img.Visible = true
		end
	end

	local function refreshHpValueLabel()
		if isCompactBar then
			hpValueLabel.Text = string.format("WARDEN %d/%d", lastHp, lastMaxHp)
			hpValueLabel.TextSize = 10
		else
			hpValueLabel.Text = string.format("%d / %d", lastHp, lastMaxHp)
			hpValueLabel.TextSize = 11
		end
	end

	local function updateLayout()
		local abs = root.AbsoluteSize
		local w, h = abs.X, abs.Y
		if w <= 0 or h <= 0 then
			return
		end

		-- Responsive Boss Intro Banner
		local introW = math.min(540, w - 20)
		local narrow = w < 480
		introBanner.Size = UDim2.fromOffset(introW, if narrow then 92 else 102)
		introTitle.TextSize = if narrow then 20 else 25
		introSubtitle.TextSize = if narrow then 10 else 13
		introQuote.TextSize = if narrow then 11 else 14
		introDivider.Position = UDim2.new(0.5, 0, 0, if narrow then 58 else 64)
		introQuote.Position = UDim2.fromOffset(12, if narrow then 63 else 70)
		local introBrackets = w >= 620
		setSpriteAllowed(introBracketLeft, introBrackets)
		setSpriteAllowed(introBracketRight, introBrackets)

		-- Responsive Dawn Reclaimed Banner
		dawnBanner.Size = UDim2.fromOffset(math.min(490, w - 20), if narrow then 68 else 76)
		dawnText.TextSize = if narrow then 18 else 23
		crackHint.TextSize = if narrow then 10 else 11
		crackHint.Position = UDim2.fromOffset(10, if narrow then 40 else 44)

		-- Responsive Boss HP Bar (aligned against actual BUY/Sentry clearance)
		local stacked, bMargin, side, buyTop = computeHudClearance(w, h)
		quoteLabel.TextTruncate = Enum.TextTruncate.AtEnd
		if not stacked and w >= 780 then
			isCompactBar = false
			barHeightPx = 34
			container.Size = UDim2.fromOffset(340, 34)
			container.AnchorPoint = Vector2.new(0.5, 1)
			container.Position = UDim2.new(0.5, 0, 1, -124)
			quoteLabel.Size = UDim2.fromOffset(420, 18)
			quoteLabel.AnchorPoint = Vector2.new(0.5, 1)
			quoteLabel.Position = UDim2.new(0.5, 0, 1, -162)
			quoteLabel.TextSize = 12
			quoteLabel.TextXAlignment = Enum.TextXAlignment.Center
			if bossBracketLeft then
				bossBracketLeft.Size = UDim2.fromOffset(14, 30)
			end
			if bossBracketRight then
				bossBracketRight.Size = UDim2.fromOffset(14, 30)
			end
			setSpriteAllowed(bossBracketLeft, true)
			setSpriteAllowed(bossBracketRight, true)
			setSpriteAllowed(crest, true)
		elseif not stacked then
			isCompactBar = false
			local barW = math.clamp(w - 2 * (bMargin + side + 8), 188, 320)
			local barH = 30
			local qH = 16
			barHeightPx = barH
			container.Size = UDim2.fromOffset(barW, barH)
			container.AnchorPoint = Vector2.new(0.5, 1)
			container.Position = UDim2.new(0.5, 0, 1, -124)
			quoteLabel.Size = UDim2.fromOffset(barW, qH)
			quoteLabel.AnchorPoint = Vector2.new(0.5, 1)
			quoteLabel.Position = UDim2.new(0.5, 0, 1, -158)
			quoteLabel.TextSize = 10
			quoteLabel.TextXAlignment = Enum.TextXAlignment.Center
			setSpriteAllowed(bossBracketLeft, false)
			setSpriteAllowed(bossBracketRight, false)
			setSpriteAllowed(crest, false)
		elseif buyTop >= 224 then
			-- Tall stacked portrait (e.g. 360x640): BossBar + Quote sit cleanly above BUY
			isCompactBar = false
			barHeightPx = 42
			local barW = math.min(w - 20, 340)
			container.Size = UDim2.fromOffset(barW, 42)
			container.AnchorPoint = Vector2.new(0.5, 0)
			container.Position = UDim2.new(0.5, 0, 0, 154)
			quoteLabel.Size = UDim2.fromOffset(barW, 20)
			quoteLabel.AnchorPoint = Vector2.new(0.5, 0)
			quoteLabel.Position = UDim2.new(0.5, 0, 0, 200)
			quoteLabel.TextSize = 11
			quoteLabel.TextXAlignment = Enum.TextXAlignment.Center
			setSpriteAllowed(bossBracketLeft, false)
			setSpriteAllowed(bossBracketRight, false)
			setSpriteAllowed(crest, barW >= 280)
		elseif buyTop >= 156 then
			-- Mid stacked portrait (360x511, 360x512, 360x568, 360x574, 500x512, 500x574):
			-- full-width 32px BossBar above BUY (>= 160), Quote in left slot beside side-by-side toggles
			isCompactBar = false
			barHeightPx = 32
			local barW = math.min(w - 20, 340)
			local leftW = math.min(w - 170, 190)
			container.Size = UDim2.fromOffset(barW, 32)
			container.AnchorPoint = Vector2.new(0.5, 0)
			container.Position = UDim2.new(0.5, 0, 0, 124)
			quoteLabel.Size = UDim2.fromOffset(leftW, 18)
			quoteLabel.AnchorPoint = Vector2.new(0, 0)
			quoteLabel.Position = UDim2.fromOffset(8, 102)
			quoteLabel.TextSize = 10
			quoteLabel.TextXAlignment = Enum.TextXAlignment.Left
			setSpriteAllowed(bossBracketLeft, false)
			setSpriteAllowed(bossBracketRight, false)
			setSpriteAllowed(crest, false)
		else
			-- Compact 360x400 tier: BossBar strictly between MutatorPill (75..93) and BUY (116);
			-- brief 2s BossQuote sits in the clear 15px bottom strip below CenterPanel (384..400).
			isCompactBar = true
			barHeightPx = 21
			local leftW = math.min(w - 170, 190)
			container.Size = UDim2.fromOffset(leftW, 21)
			container.AnchorPoint = Vector2.new(0, 0)
			container.Position = UDim2.fromOffset(8, 94)
			quoteLabel.Size = UDim2.fromOffset(math.min(w - 16, 340), 15)
			quoteLabel.AnchorPoint = Vector2.new(0.5, 1)
			quoteLabel.Position = UDim2.new(0.5, 0, 1, 0)
			quoteLabel.TextSize = 10
			quoteLabel.TextXAlignment = Enum.TextXAlignment.Center
			setSpriteAllowed(bossBracketLeft, false)
			setSpriteAllowed(bossBracketRight, false)
			setSpriteAllowed(crest, false)
		end
		syncCrestLayout()
		refreshHpValueLabel()
	end

	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)
	task.defer(updateLayout)

	local targetHpRatio = 1
	local trailHpRatio = 1
	local lastPhaseSeen = 1
	local quoteToken = 0

	local function showQuote(text: string, duration: number, color: Color3)
		quoteToken += 1
		local myToken = quoteToken
		quoteLabel.Text = text
		quoteLabel.TextColor3 = color
		quoteLabel.Visible = true
		task.delay(duration, function()
			if quoteToken == myToken and quoteLabel.Parent then
				quoteLabel.Visible = false
			end
		end)
	end

	local function setIntroVisible(visible: boolean, progress: number?, reduceFlashes: boolean?)
		if not visible then
			letterboxTop.Visible = false
			letterboxBottom.Visible = false
			introBanner.Visible = false
			setVignetteAlpha(1)
			return
		end
		local p = math.clamp(progress or 0.72, 0, 1)
		local reduce = if reduceFlashes ~= nil then reduceFlashes else true
		letterboxTop.Visible = true
		letterboxBottom.Visible = true

		local barScale = 1
		if p < 0.20 then
			barScale = p / 0.20
		elseif p > 0.86 then
			barScale = (1 - p) / 0.14
		end
		local barHeight = 0.08 * math.clamp(barScale, 0, 1)
		letterboxTop.Size = UDim2.new(1, 0, barHeight, 0)
		letterboxBottom.Size = UDim2.new(1, 0, barHeight, 0)

		local minAlpha = if reduce then 0.78 else 0.56
		local vig = 1
		if p >= 0.10 and p <= 0.65 then
			local pulse = math.sin(((p - 0.10) / 0.55) * math.pi)
			vig = 1 - pulse * (1 - minAlpha)
		end
		setVignetteAlpha(vig)

		local showBanner = p >= 0.55 and p < 1
		introBanner.Visible = showBanner
		if showBanner then
			local fadeT = math.clamp((p - 0.55) / 0.10, 0, 1)
			local fadeOut = math.clamp((1 - p) / 0.10, 0, 1)
			local alpha = 1 - math.min(fadeT, fadeOut)
			introTitle.TextTransparency = alpha
			introSubtitle.TextTransparency = alpha
			introQuote.TextTransparency = alpha
			introDivider.Size = UDim2.new(math.max(0.05, fadeT * 0.92), 0, 0, 2)
			introDivider.BackgroundTransparency = alpha
		end
	end

	local function setBossState(state: any)
		if state.Active ~= true then
			container.Visible = false
			lastPhaseSeen = 1
			targetHpRatio = 1
			trailHpRatio = 1
			hpTrail.Size = UDim2.fromScale(1, 1)
			return
		end
		if state.IntroActive == true then
			container.Visible = false
			return
		end

		container.Visible = true
		local maxHp = math.max(1, state.MaxHP or 1)
		local hp = math.clamp(state.HP or 0, 0, maxHp)
		lastBossName = state.Name or "CRIMSON WARDEN"
		lastHp = hp
		lastMaxHp = maxHp
		targetHpRatio = hp / maxHp
		if trailHpRatio < targetHpRatio then
			trailHpRatio = targetHpRatio
			hpTrail.Size = UDim2.fromScale(trailHpRatio, 1)
		end
		hpFill.Size = UDim2.fromScale(targetHpRatio, 1)
		refreshHpValueLabel()

		if state.Phase == 2 then
			if lastPhaseSeen < 2 then
				showQuote(string.format('"%s"', QUOTE_PHASE2), 2.4, Color3.fromRGB(255, 224, 78))
			end
			lastPhaseSeen = 2
			titleLabel.Text = `{lastBossName} - PHASE 2`
			titleLabel.TextColor3 = Color3.fromRGB(255, 222, 82)
			innerStroke.Color = Color3.fromRGB(255, 198, 62)
			hpFill.BackgroundColor3 = Color3.fromRGB(255, 120, 44)
		else
			lastPhaseSeen = 1
			titleLabel.Text = `{lastBossName} - PHASE 1`
			titleLabel.TextColor3 = Color3.fromRGB(255, 122, 126)
			innerStroke.Color = Color3.fromRGB(236, 62, 74)
			hpFill.BackgroundColor3 = Color3.fromRGB(224, 42, 58)
		end
	end

	return {
		Root = root,
		SetBossState = setBossState,
		SetIntroVisible = setIntroVisible,
		SetDawnVisible = function(visible: boolean)
			dawnBanner.Visible = visible
		end,
		ShowQuote = showQuote,
		Step = function(dt: number)
			if container.Visible and math.abs(trailHpRatio - targetHpRatio) > 0.001 then
				trailHpRatio = if trailHpRatio > targetHpRatio
					then math.max(targetHpRatio, trailHpRatio - dt * 0.42)
					else targetHpRatio
				hpTrail.Size = UDim2.fromScale(trailHpRatio, 1)
			end
		end,
		Destroy = function()
			quoteToken += 1
			root:Destroy()
		end,
	}
end

local function makeToggleButton(
	localPlayer: Player,
	parent: Instance,
	name: string,
	pos: UDim2,
	attrName: string,
	labelPrefix: string,
	defaultVal: boolean
): TextButton
	if localPlayer:GetAttribute(attrName) == nil then
		localPlayer:SetAttribute(attrName, defaultVal)
	end

	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.fromOffset(148, 22)
	btn.Position = pos
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
	btn.BackgroundTransparency = 0.08
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.Font = Enum.Font.RobotoMono
	btn.TextSize = 11
	btn.TextWrapped = true
	btn.Parent = parent

	local sizeConstraint = Instance.new("UITextSizeConstraint")
	sizeConstraint.MinTextSize = 7
	sizeConstraint.MaxTextSize = 11
	sizeConstraint.Parent = btn

	local st = Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Thickness = 2
	st.Parent = btn

	local function refresh()
		local enabled = localPlayer:GetAttribute(attrName) == true
		btn.Text = `{labelPrefix}: {if enabled then "ON" else "OFF"}`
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
	return btn
end

function BossHUD.Init()
	local localPlayer = Players.LocalPlayer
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

	local toggleFlashesBtn = makeToggleButton(
		localPlayer,
		screenGui,
		"ToggleReduceFlashes",
		UDim2.new(1, -16, 0, 104),
		"ReduceFlashes",
		"Reduce Flashes",
		true
	)
	local toggleShakeBtn = makeToggleButton(
		localPlayer,
		screenGui,
		"ToggleReduceShake",
		UDim2.new(1, -16, 0, 130),
		"ReduceCameraShake",
		"Reduce Shake",
		false
	)

	local function updateToggleLayout()
		local abs = screenGui.AbsoluteSize
		local w, h = abs.X, abs.Y
		if w <= 0 or h <= 0 then
			return
		end
		local stacked, _, side, buyTop = computeHudClearance(w, h)
		local compactText = false
		if not stacked and w >= 780 then
			toggleFlashesBtn.Size = UDim2.fromOffset(148, 22)
			toggleShakeBtn.Size = UDim2.fromOffset(148, 22)
			toggleFlashesBtn.Position = UDim2.new(1, -16, 0, 104)
			toggleShakeBtn.Position = UDim2.new(1, -16, 0, 130)
		elseif not stacked then
			local togW = math.min(138, side)
			toggleFlashesBtn.Size = UDim2.fromOffset(togW, 22)
			toggleShakeBtn.Size = UDim2.fromOffset(togW, 22)
			toggleFlashesBtn.Position = UDim2.new(1, -8, 0, 104)
			toggleShakeBtn.Position = UDim2.new(1, -8, 0, 128)
			compactText = togW < 130
		elseif buyTop >= 224 then
			toggleFlashesBtn.Size = UDim2.fromOffset(148, 22)
			toggleShakeBtn.Size = UDim2.fromOffset(148, 22)
			toggleFlashesBtn.Position = UDim2.new(1, -10, 0, 104)
			toggleShakeBtn.Position = UDim2.new(1, -10, 0, 128)
		elseif buyTop >= 156 then
			-- Mid stacked (360x511/512/568/574): side-by-side above full-width BossBar (124)
			toggleFlashesBtn.Size = UDim2.fromOffset(72, 20)
			toggleShakeBtn.Size = UDim2.fromOffset(72, 20)
			toggleFlashesBtn.Position = UDim2.new(1, -84, 0, 101)
			toggleShakeBtn.Position = UDim2.new(1, -8, 0, 101)
			compactText = true
		else
			-- Compact 360x400 tier: side-by-side right column, below ComboBadge (98), above Sentry (126)
			toggleFlashesBtn.Size = UDim2.fromOffset(72, 22)
			toggleShakeBtn.Size = UDim2.fromOffset(72, 22)
			toggleFlashesBtn.Position = UDim2.new(1, -84, 0, 101)
			toggleShakeBtn.Position = UDim2.new(1, -8, 0, 101)
			compactText = true
		end
		local flashesConstraint = toggleFlashesBtn:FindFirstChildOfClass("UITextSizeConstraint")
		local shakeConstraint = toggleShakeBtn:FindFirstChildOfClass("UITextSizeConstraint")
		if flashesConstraint then
			flashesConstraint.MaxTextSize = if compactText then 9 else 11
		end
		if shakeConstraint then
			shakeConstraint.MaxTextSize = if compactText then 9 else 11
		end
	end
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateToggleLayout)
	task.defer(updateToggleLayout)

	local hud = BossHUD.Mount(screenGui)
	local activeIntro: {
		IntroStartedAt: number,
		IntroEndsAt: number,
	}? = nil
	local introConn: RBXScriptConnection? = nil
	local victoryToken = 0
	local bossDefeatEndsAt = 0

	local function clearIntro()
		activeIntro = nil
		if introConn then
			introConn:Disconnect()
			introConn = nil
		end
		hud.SetIntroVisible(false)
	end

	local function startIntro(state: any)
		clearIntro()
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
		activeIntro = { IntroStartedAt = startedAt, IntroEndsAt = endsAt }
		hud.SetBossState({ Active = false })

		introConn = RunService.RenderStepped:Connect(function()
			local st = activeIntro
			if not st then
				clearIntro()
				return
			end
			local dur = math.max(0.001, st.IntroEndsAt - st.IntroStartedAt)
			local progress =
				math.clamp((Workspace:GetServerTimeNow() - st.IntroStartedAt) / dur, 0, 1)
			local reduceFlashes = localPlayer:GetAttribute("ReduceFlashes") ~= false
			hud.SetIntroVisible(true, progress, reduceFlashes)
			if progress >= 1 then
				clearIntro()
			end
		end)
	end

	RunService.RenderStepped:Connect(function(dt: number)
		hud.Step(dt)
	end)

	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			victoryToken += 1
			hud.SetDawnVisible(false)
			startIntro(state)
		else
			clearIntro()
		end
	end)

	Remotes.GetEvent("BossStateChanged").OnClientEvent:Connect(function(state: any)
		if activeIntro ~= nil then
			hud.SetBossState({ Active = false })
			return
		end
		hud.SetBossState(state)
	end)

	Remotes.GetEvent("BossTelegraph").OnClientEvent:Connect(function(payload: any)
		if payload.AttackType == "BossDefeat" then
			bossDefeatEndsAt = Workspace:GetServerTimeNow()
				+ (payload.Duration or BOSS_DEATH_DURATION)
			hud.ShowQuote(string.format('"%s"', QUOTE_DEFEAT), 2.0, Color3.fromRGB(255, 198, 178))
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "GameOver" then
			clearIntro()
			victoryToken += 1
			hud.SetDawnVisible(false)
		elseif waveState.Phase == "Intermission" or waveState.Phase == "Active" then
			victoryToken += 1
			hud.SetDawnVisible(false)
		elseif waveState.Phase == "Victory" then
			victoryToken += 1
			local myVictory = victoryToken
			local waitLeft = math.max(0, bossDefeatEndsAt - Workspace:GetServerTimeNow())
			task.delay(waitLeft, function()
				if victoryToken == myVictory then
					hud.SetDawnVisible(true)
				end
			end)
		end
	end)
end

return table.freeze(BossHUD)
