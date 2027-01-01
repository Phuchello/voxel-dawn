-- Source pixel coordinates, zero based. All drawing happens before camera projection.
local M = {}
M.Size = 80
M.Studs = 5
M.Width, M.Height = 176, 104
M.Duration = 12
local W, H = M.Width, M.Height
local sin, cos, round = math.sin, math.cos, math.round
local function read(src, x, y)
	if x < 0 or y < 0 or x >= 80 or y >= 80 then
		return 0
	end
	return buffer.readu32(src, 4 * (80 * y + x))
end
local function dot(dst, x, y, rgba)
	if rgba >= 0x80000000 and x >= 0 and x < W and y >= 0 and y < H then
		buffer.writeu32(dst, 4 * (y * W + x), rgba)
	end
end

function M.sample(t)
	t = t % M.Duration
	local run = t >= 2 and t < 6 or t >= 8 and t < 10
	local rear = t >= 1 and t < 4 or t >= 5 and t < 8.5 or t >= 9.5 and t < 11
	local hat = t >= 1.5 and t < 3.5 or t >= 4.5 and t < 7.5 or t >= 9 and t < 11.5
	local angle = math.rad(8 * sin(t * math.pi / 2))
	local fire = (t >= 2.5 and t < 5.5 or t >= 6.5 and t < 7.5 or t >= 8.5 and t < 10.5) and t % 0.5 < 0.082
	return { rear = rear, hat = hat, phase = if run then t * math.pi * 4 else 0, run = run, angle = angle, fire = fire }
end

function M.pose(state, correct)
	local shift = if state.rear and correct then 1 else 0
	local stride = if state.run then sin(state.phase) else 0
	local lift = round(math.abs(stride) * 2)
	local dy = shift - lift
	-- Glove at (55,56). Trigger grip at (28,46), barrel exit just past (75,36).
	local hx, hy = 55, 56 + dy
	local a = state.angle - (if state.fire then math.rad(3) else 0)
	local c, s = cos(a), sin(a)
	local mx, my = hx + 48 * c + 10 * s, hy + 48 * s - 10 * c
	return {
		shift = shift,
		dy = dy,
		hx = hx,
		hy = hy,
		mx = mx,
		my = my,
		c = c,
		s = s,
		stride = stride,
		key = (if state.rear then "back" else "front") .. (if state.hat then "_hat" else ""),
	}
end

function M.draw(data, state, correct)
	local p = M.pose(state, correct)
	local dst = buffer.create(W * H * 4)
	local body = data[p.key]
	local x0, y0 = 33, 11
	local function gun()
		-- Inverse sample to avoid holes in the rotated rifle.
		for y = -32, 27 do
			for x = -33, 56 do
				local u, v = round(28 + x * p.c + y * p.s), round(46 - x * p.s + y * p.c)
				dot(dst, x0 + p.hx + x, y0 + p.hy + y, read(data.rifle, u, v))
			end
		end
	end
	if state.rear then
		gun()
	end
	-- Swing each boot separately. Match the supporting sole to the frame's rest row.
	local rest = if state.rear then 75 else 76
	local swing = if state.run then cos(state.phase) else 0
	for y = 66, rest do
		for x = 27, 53 do
			local side = if x < 41 then 1 else -1
			local follow = math.clamp((y - 65) / 5, 0, 1)
			local dx = round(3 * swing * side * follow)
			local up = round(4 * math.max(0, p.stride * side) * follow)
			local plant = if side < 0 and p.stride > 0 then round((rest - 74) * follow) else 0
			local yy = y + p.dy + round((p.shift - p.dy) * follow) + plant - up
			dot(dst, x0 + x + dx, y0 + yy, read(body, x, y))
			if y <= 71 then
				dot(dst, x0 + x + dx, y0 + yy - 1, read(body, x, y))
			end
		end
	end
	for y = 4, 69 do
		for x = 13, 62 do
			if y >= 66 and x >= 27 and x <= 53 then
				continue
			end
			local scarf = if x < 23 and y >= 43 and y <= 51 then round(p.stride * (23 - x) * 0.3) else 0
			dot(dst, x0 + x, y0 + y + p.dy + scarf, read(body, x, y))
		end
	end
	if not state.rear then
		gun()
	end
	-- Foreground glove covers the grip at every aim angle.
	for y = 54, 59 do
		for x = 53, 57 do
			dot(dst, x0 + x, y0 + y + p.dy, read(body, x, y))
		end
	end
	if state.fire then
		for d = 0, 6 do
			local radius = if d < 4 then 1 else 0
			for j = -radius, radius do
				dot(
					dst,
					x0 + round(p.mx + d * p.c),
					y0 + round(p.my + d * p.s) + j,
					if j == 0 then 0xffefffff else 0xff69ccff
				)
			end
		end
	end
	return dst, p
end
return M
