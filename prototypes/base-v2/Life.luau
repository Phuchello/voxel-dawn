-- Solo presentation only. A real KO waits for the new character, never a timer.
local player = game.Players.LocalPlayer
local life = { phase = "Alive" }
local started, demo, frame = 0, false, -1
local function enter(phase, preview)
	life.phase, started, demo, frame = phase, os.clock(), preview, -1
end

function life.preview()
	if life.phase == "Alive" then
		enter("Falling", true)
	elseif demo then
		enter("Alive", false)
	end
end

function life.ko()
	if demo or life.phase ~= "Down" and life.phase ~= "Falling" then
		enter("Falling", false)
	end
end

player.CharacterAdded:Connect(function()
	enter("Rising", false)
end)

-- Quantize only the visual effect. Never alter the player's physics or HP.
function life.step(now, moving)
	if demo and moving then
		enter("Alive", false)
	end
	local elapsed = now - started
	if life.phase == "Falling" and elapsed >= 1 then
		enter("Down", demo)
	elseif life.phase == "Down" and demo and elapsed >= 0.32 then
		enter("Rising", true)
	elseif life.phase == "Rising" and elapsed >= 0.95 then
		enter("Alive", false)
	end
	local tick = if life.phase == "Down" then 0 else math.max(0, math.floor((now - started) * 24))
	local redraw = tick ~= frame
	frame = tick
	local t = frame / 24
	if life.phase == "Falling" then
		return redraw, if t < 0.09 then 1 elseif t < 0.18 then 3 else 6
	end
	return redraw,
		if life.phase == "Rising" then math.clamp(math.round((0.85 - t) * 19), 0, 5) else 0
end

-- Native 64px sprite. Colors are RGBA bytes packed little-endian.
local gold, amber, mint, teal, white = 0xff83d9ff, 0xff437bfc, 0xffdcffe2, 0xffbfce4f, 0xffedffff
local function dot(buf, x, y, color)
	x, y = math.round(x), math.round(y)
	if x >= 0 and x < 64 and y >= 0 and y < 64 then
		buffer.writeu32(buf, 4 * (64 * y + x), color)
	end
end

function life.draw(buf)
	if life.phase == "Down" then
		buffer.fill(buf, 0, 0)
		return
	end
	local t = frame / 24
	local rising = life.phase == "Rising"
	local from = if rising then 0.12 else 0.29
	if t < from and not rising then
		return
	end
	local u = math.clamp((t - from) / 0.54, 0, 1)
	local edge = 71 - 82 * u
	local reduced = player:GetAttribute("ReduceFlashes")
	local bright, dark = if rising then mint else gold, if rising then teal else amber
	-- Deterministic 2px clusters keep the dissolving edge coherent between frames.
	for y = 0, 63 do
		for x = 0, 63 do
			local i = (64 * y + x) * 4
			if buffer.readu32(buf, i) ~= 0 then
				local d = y - edge + ((x // 2 * 17 + y // 2 * 7) % 11 - 5)
				if (d >= 0) ~= rising then
					buffer.writeu32(buf, i, 0)
				elseif math.abs(d) < 3 and not reduced then
					buffer.writeu32(buf, i, if math.abs(d) < 1 then bright else dark)
				end
			end
		end
	end
	if reduced then
		return
	end
	if rising then
		local radius = 21 * math.sin(math.pi * math.min(t / 0.89, 1)) ^ 0.55
		if radius > 1 then
			for i = 0, 63 do
				local a = i * math.pi / 32
				dot(
					buf,
					32 + radius * math.cos(a),
					58 + radius * 0.2 * math.sin(a),
					if i % 8 < 2 then bright else dark
				)
			end
		end
	end
	for i = 1, 16 do
		local k = (t - (if rising then 0 else 0.27) - (i % 5) * 0.055)
			/ (if rising then 0.64 else 0.47)
		if k > 0 and k < 1 then
			local a = i * 2.4 + k
			local x = 32 + math.cos(a) * (if rising then 24 - 15 * k else 8 + 19 * k)
			local y = if rising then 59 - k * (35 + i % 4 * 6) else 53 - i % 4 * 8 - k * 31
			dot(buf, x, y, bright)
			if i % 3 == 0 and k > 0.2 and k < 0.7 then
				dot(buf, x, y, white)
				dot(buf, x + 1, y, dark)
				dot(buf, x - 1, y, dark)
				dot(buf, x, y - 1, bright)
				dot(buf, x, y + 1, bright)
			end
		end
	end
end
return life
