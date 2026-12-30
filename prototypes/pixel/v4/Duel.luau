local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
local Duel = {}
local root, boss, hpConn
local offset = Vector3.zero
local zoom = 0
local untilTime = 0
local action = ""
local amber = Color3.fromHex("FFCE64")
local coral = Color3.fromHex("FF4967")
local mint = Color3.fromHex("59FFE2")
local layer = Instance.new("ScreenGui")
layer.Name = "WardenCombat"
layer.IgnoreGuiInset = true
layer.ResetOnSpawn = false
layer.DisplayOrder = 3
layer.Parent = gui

local function label()
	local text = Instance.new("TextLabel")
	text.BackgroundColor3 = Color3.fromHex("111528")
	text.BorderSizePixel = 0
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Size = UDim2.fromOffset(248, 24)
	text.Position = UDim2.new(0.5, 0, 0, 62)
	text.Font = Enum.Font.GothamBold
	text.TextSize = 14
	text.TextStrokeTransparency = 0.5
	text.Visible = false
	text.Parent = layer
	return text
end
local cue = label()
local effects = Instance.new("Folder")
effects.Name = "DuelFX"
effects.Parent = workspace

local function mark(pos, angle, w, h, color)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanQuery = false
	p.CanTouch = false
	p.CanCollide = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(w, 0.05, h)
	p.CFrame = CFrame.new(pos.X, 1.32, pos.Z) * CFrame.Angles(0, angle, 0)
	p.Parent = effects
	return p
end

local function burst(pos, color, radius)
	for i = 1, 12 do
		local a = i * math.pi / 6
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local p = mark(pos + dir * 0.7, a, 0.19, if i % 2 == 0 then 1.6 else 0.7, color)
		TweenService:Create(p, TweenInfo.new(0.32, Enum.EasingStyle.Quart), {
			CFrame = p.CFrame + dir * radius,
			Transparency = 1,
		}):Play()
		Debris:AddItem(p, 0.35)
	end
end

function Duel.track(model, part)
	if hpConn then
		hpConn:Disconnect()
	end
	effects:ClearAllChildren()
	boss, root = model, part
	untilTime = 0
	local hp = model:GetAttribute("HP")
	hpConn = model:GetAttributeChangedSignal("HP"):Connect(function()
		local value = model:GetAttribute("HP")
		local loss = (hp or value) - value
		hp = value
		if loss <= 0 then
			return
		end
		local exposed = workspace:GetServerTimeNow() < (model:GetAttribute("ExposedUntil") or 0)
		local point = workspace.CurrentCamera:WorldToViewportPoint(part.Position)
		local text = label()
		text.BackgroundTransparency = 1
		text.Position = UDim2.fromOffset(point.X + math.random(-42, 42), point.Y - 42)
		text.TextColor3 = if exposed then mint else amber
		text.TextSize = if exposed then 25 else 18
		text.Text = tostring(loss)
		text.Visible = true
		TweenService:Create(text, TweenInfo.new(0.52), {
			Position = text.Position - UDim2.fromOffset(0, 46),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		Debris:AddItem(text, 0.55)
	end)
end

local function warning(center, radius, delayTime)
	local count = if radius > 6 then 36 else 16
	for i = 1, count do
		local a = 2 * math.pi * i / count
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local p = mark(
			center + dir * (radius - 0.13),
			a,
			5.6 * radius / count,
			0.26,
			if i % 4 == 0 then amber else coral
		)
		Debris:AddItem(p, delayTime)
	end
	local current = boss
	task.delay(delayTime, function()
		if current and current == boss and current.Parent then
			burst(center, amber, radius * 0.8)
		end
	end)
end

function Duel.attack(p)
	local kind = p.AttackType
	if kind == "BossDefeat" then
		effects:ClearAllChildren()
		untilTime = 0
		return
	end
	local now = workspace:GetServerTimeNow()
	untilTime = (p.ServerTime or now) + (p.Duration or 0)
	local left = math.max(0, untilTime - now)
	if kind == "Charge" then
		action = "HÚC   /   NÉ NGANG"
		local dir = p.Direction.Unit
		local angle = math.atan2(dir.X, dir.Z)
		local side = Vector3.new(dir.Z, 0, -dir.X)
		for _, sign in ipairs({ -1, 1 }) do
			local line = mark(
				p.Origin + dir * p.Length * 0.5 + side * sign * (p.Width / 2 - 0.12),
				angle,
				0.24,
				math.max(0.05, p.Length),
				coral
			)
			Debris:AddItem(line, left + p.ChargeDuration)
			for i = 2, p.Length - 1, 4 do
				local chevron = mark(
					p.Origin + dir * i + side * sign * 0.54,
					angle - sign * 0.84,
					0.3,
					1.6,
					amber
				)
				Debris:AddItem(chevron, left)
			end
		end
	elseif kind == "Slam" then
		action = "ĐẬP ĐẤT   /   RA KHỎI VÒNG"
		warning(p.Center, p.Radius, left)
	elseif kind == "Rain" then
		action = "MƯA MÁU   /   DI CHUYỂN"
		for i, pos in ipairs(p.Positions) do
			warning(pos, p.Radius, left + (i - 1) * p.Stagger)
		end
		untilTime += (#p.Positions - 1) * p.Stagger
	else
		action = "GIAI ĐOẠN II"
	end
end

local lastExposure = 0
local coveredBanner
function Duel.frame(focus, dt, camera)
	local target = Vector3.zero
	local extra = 0
	local now = workspace:GetServerTimeNow()
	local live = root and root.Parent and boss.Parent
	if live then
		local delta = root.Position - focus
		local bias = Vector3.new(delta.X * 0.38, 0, delta.Z * 0.46 - 3)
		target = bias.Unit * math.min(bias.Magnitude, 18)
		if bias.Magnitude < 0.001 then
			target = Vector3.zero
		end
		extra = math.clamp((math.abs(delta.Z) - 13) * 0.14, 0, 3.6)
		local expiry = boss:GetAttribute("ExposedUntil") or 0
		if expiry > now and expiry ~= lastExposure then
			lastExposure = expiry
			burst(root.Position, mint, 5)
		end
		cue.Visible = expiry > now or untilTime > now
		if cue.Visible then
			cue.TextColor3 = if expiry > now then mint else amber
			cue.Text = if expiry > now
				then string.format("HỞ GIÁP   ×1.5    %.1fs", expiry - now)
				else action
		end
	else
		if root then
			effects:ClearAllChildren()
		end
		root, boss = nil, nil
		cue.Visible = false
	end
	local hud = gui:FindFirstChild("VoxelDawnHUD")
	local banner = hud and hud:FindFirstChild("TopBanner")
	if live and banner and banner.Visible then
		coveredBanner = banner
		banner.Visible = false
	elseif not live and coveredBanner then
		coveredBanner.Visible = true
		coveredBanner = nil
	end
	local blend = 1 - math.exp(-dt * 6)
	offset = offset:Lerp(target, blend)
	zoom += (extra - zoom) * blend
	camera.FieldOfView = 9 + zoom
	return focus + offset
end
return Duel
