--!strict
local Quality = require(script.Parent.AdaptiveQuality)
-- Pooled 2D pixel particle emitter for ScreenGui ambient atmosphere & Boss cinematics.
-- Strictly honors ReduceFlashes (halves count & lowers opacity).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type AmbientMode = "Night" | "BloodMoon" | "Dawn"
export type BurstKind = "Intro" | "Phase2" | "Dawn"

type Particle = {
	Frame: Frame,
	Active: boolean,
	X: number, -- normalized 0..1
	Y: number, -- normalized 0..1
	Vx: number,
	Vy: number,
	Life: number,
	MaxLife: number,
	BaseAlpha: number,
	SizePx: number,
}

local MAX_PARTICLES = 48

local ScreenParticle2D = {}

local localPlayer = Players.LocalPlayer
local rng = Random.new()
local gui: ScreenGui? = nil
local pool: { Particle } = {}
local ambientMode: AmbientMode = "Night"
local spawnAccum = 0
local loopConn: RBXScriptConnection? = nil

local function shouldReduceFlashes(): boolean
	return localPlayer:GetAttribute("ReduceFlashes") ~= false
end

local function paletteForMode(mode: AmbientMode): { Color3 }
	if mode == "BloodMoon" then
		return {
			Color3.fromRGB(246, 74, 88),
			Color3.fromRGB(255, 148, 72),
			Color3.fromRGB(204, 38, 62),
		}
	elseif mode == "Dawn" then
		return {
			Color3.fromRGB(255, 232, 134),
			Color3.fromRGB(255, 204, 92),
			Color3.fromRGB(255, 248, 210),
		}
	end
	return {
		Color3.fromRGB(134, 158, 224),
		Color3.fromRGB(98, 118, 184),
		Color3.fromRGB(178, 194, 242),
	}
end

local function acquire(): Particle?
	for _, p in ipairs(pool) do
		if not p.Active then
			return p
		end
	end
	return nil
end

local function spawnAmbient()
	local p = acquire()
	if not p then
		return
	end
	local colors = paletteForMode(ambientMode)
	local col = colors[rng:NextInteger(1, #colors)]
	local sizePx = if ambientMode == "BloodMoon"
		then rng:NextInteger(3, 5)
		else rng:NextInteger(2, 4)

	p.Active = true
	p.X = rng:NextNumber(0.02, 0.98)
	p.Y = if ambientMode == "Dawn" then rng:NextNumber(0.65, 1.02) else rng:NextNumber(0.88, 1.04)
	p.Vx = rng:NextNumber(-0.022, 0.022)
	p.Vy = if ambientMode == "BloodMoon"
		then -rng:NextNumber(0.055, 0.11)
		elseif ambientMode == "Dawn" then -rng:NextNumber(0.035, 0.075)
		else -rng:NextNumber(0.022, 0.048)
	p.Life = 0
	p.MaxLife = rng:NextNumber(4.5, 9.5)
	p.BaseAlpha = if shouldReduceFlashes() then 0.56 else 0.28
	p.SizePx = sizePx

	p.Frame.Size = UDim2.fromOffset(sizePx, sizePx)
	p.Frame.BackgroundColor3 = col
	p.Frame.Position = UDim2.fromScale(p.X, p.Y)
	p.Frame.BackgroundTransparency = 1
	p.Frame.Visible = true
end

function ScreenParticle2D.SetMode(mode: AmbientMode)
	ambientMode = mode
end

function ScreenParticle2D.Burst(kind: BurstKind)
	if not gui then
		return
	end
	local reduce = shouldReduceFlashes()
	local count = if reduce then 10 else 22
	local colors = if kind == "Dawn"
		then paletteForMode("Dawn")
		elseif kind == "Phase2" then {
			Color3.fromRGB(255, 224, 96),
			Color3.fromRGB(246, 74, 88),
			Color3.fromRGB(255, 148, 56),
		}
		else paletteForMode("BloodMoon")

	for _ = 1, math.ceil(count * Quality.current().particles) do
		local p = acquire()
		if not p then
			break
		end
		local angle = rng:NextNumber(0, math.pi * 2)
		local spd = rng:NextNumber(0.14, 0.42)
		local sizePx = rng:NextInteger(3, 6)
		p.Active = true
		p.X = rng:NextNumber(0.42, 0.58)
		p.Y = if kind == "Intro" then rng:NextNumber(0.20, 0.36) else rng:NextNumber(0.38, 0.54)
		p.Vx = math.cos(angle) * spd
		p.Vy = math.sin(angle) * spd - 0.08
		p.Life = 0
		p.MaxLife = rng:NextNumber(0.55, 1.35)
		p.BaseAlpha = if reduce then 0.48 else 0.14
		p.SizePx = sizePx

		p.Frame.Size = UDim2.fromOffset(sizePx, sizePx)
		p.Frame.BackgroundColor3 = colors[rng:NextInteger(1, #colors)]
		p.Frame.Position = UDim2.fromScale(p.X, p.Y)
		p.Frame.BackgroundTransparency = p.BaseAlpha
		p.Frame.Visible = true
	end
end

function ScreenParticle2D.Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("VoxelDawnScreenParticles")
	if existing then
		existing:Destroy()
	end
	if loopConn then
		loopConn:Disconnect()
		loopConn = nil
	end
	table.clear(pool)

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "VoxelDawnScreenParticles"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 1
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui
	gui = screenGui

	for i = 1, MAX_PARTICLES do
		local f = Instance.new("Frame")
		f.Name = `P{i}`
		f.BorderSizePixel = 0
		f.Active = false
		f.Visible = false
		f.ZIndex = 1
		f.Parent = screenGui
		table.insert(pool, {
			Frame = f,
			Active = false,
			X = 0,
			Y = 0,
			Vx = 0,
			Vy = 0,
			Life = 0,
			MaxLife = 1,
			BaseAlpha = 0.5,
			SizePx = 3,
		})
	end

	-- Pre-seed gentle ambient motes so first frame already feels alive
	for _ = 1, 8 do
		spawnAmbient()
		local p = pool[_]
		if p and p.Active then
			p.Y = rng:NextNumber(0.10, 0.96)
			p.Life = rng:NextNumber(0.5, 2.5)
			p.Frame.Position = UDim2.fromScale(p.X, p.Y)
		end
	end

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "Victory" then
			ScreenParticle2D.SetMode("Dawn")
			ScreenParticle2D.Burst("Dawn")
		elseif waveState.Wave == 5 and waveState.Phase == "Active" then
			ScreenParticle2D.SetMode("BloodMoon")
		elseif waveState.Phase == "Intermission" then
			ScreenParticle2D.SetMode("Night")
		end
	end)

	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			ScreenParticle2D.SetMode("BloodMoon")
		end
	end)

	loopConn = RunService.RenderStepped:Connect(function(dt: number)
		local rate = if ambientMode == "BloodMoon"
			then 4.2
			elseif ambientMode == "Dawn" then 3.4
			else 1.6
		if shouldReduceFlashes() then
			rate *= 0.65
		end
		spawnAccum += math.min(dt, 0.1) * rate * Quality.current().particles
		while spawnAccum >= 1 do
			spawnAccum -= 1
			spawnAmbient()
		end

		for _, p in ipairs(pool) do
			if p.Active then
				p.Life += dt
				if p.Life >= p.MaxLife or p.Y < -0.05 or p.X < -0.05 or p.X > 1.05 then
					p.Active = false
					p.Frame.Visible = false
				else
					local u = p.Life / p.MaxLife
					p.X += p.Vx * dt + math.sin(p.Life * 2.1 + p.SizePx) * 0.008 * dt
					p.Y += p.Vy * dt
					local fade = if u < 0.15 then u / 0.15 elseif u > 0.72 then (1 - u) / 0.28 else 1
					p.Frame.Position = UDim2.fromScale(p.X, p.Y)
					p.Frame.BackgroundTransparency = 1 - (1 - p.BaseAlpha) * math.clamp(fade, 0, 1)
				end
			end
		end
	end)
end

return table.freeze(ScreenParticle2D)
