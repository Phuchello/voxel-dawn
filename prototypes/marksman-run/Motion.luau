-- Standalone QA sprite renderer. Pose index belongs to the caller, not the outfit.
local Motion = {}
Motion.size = 160
local offset = 40
local function pixel(out, x, y, c)
	if c < 0x80000000 then
		return
	end
	assert(x >= -offset and x < 120 and y >= -offset and y < 120, "sprite clipping")
	buffer.writeu32(out, 4 * ((y + offset) * 160 + x + offset), c)
end
local function layer(out, src)
	for i = 0, buffer.len(src) - 6, 6 do
		pixel(out, buffer.readu8(src, i), buffer.readu8(src, i + 1), buffer.readu32(src, i + 2))
	end
end
function Motion.socket(pose, aim)
	local a = math.rad(45 * aim)
	local c, s = math.cos(a), math.sin(a)
	local left = aim >= 3 and aim <= 5
	local hand = if left then pose.left else pose.right
	-- Mirror the stock on left-facing shots. At north keep barrel outside the head.
	local flip = if left or aim == 6 then -1 else 1
	local gx, gy = hand[1], hand[2]
	return {
		gx = gx,
		gy = gy,
		mx = gx + 48 * c + 10 * flip * s,
		my = gy + 48 * s - 10 * flip * c,
		c = c,
		s = s,
		flip = flip,
	}
end
local function gun(out, src, p)
	for y = -54, 54 do
		for x = -54, 54 do
			local u = math.round(28 + x * p.c + y * p.s)
			local v = math.round(46 + p.flip * (y * p.c - x * p.s))
			if y + p.gy >= 41 or buffer.readu32(out, 4 * ((y + p.gy + offset) * 160 + x + p.gx + offset)) == 0 then
				if u >= 0 and u < 80 and v >= 0 and v < 80 then
					pixel(out, x + p.gx, y + p.gy, buffer.readu32(src, 4 * (v * 80 + u)))
				end
			end
		end
	end
end
function Motion.draw(data, index, look, aim, flash)
	local p = data.poses[index]
	local a = Motion.socket(p, aim)
	local out = buffer.create(160 * 160 * 4)
	local behind = aim >= 5 or (index > 8 and (aim == 0 or aim == 4))
	if look.gun and behind then
		gun(out, data.rifle, a)
	end
	layer(out, p.base)
	if look.boots then
		layer(out, p.boots)
	end
	if look.coat then
		layer(out, p[look.coat])
	end
	if look.scarf then
		layer(out, p.scarf)
	end
	if look.hair then
		layer(out, if look.cap then p.capHair else p.hair)
	end
	if look.cap then
		layer(out, p.cap)
	end
	if look.gun and not behind then
		gun(out, data.rifle, a)
	end
	layer(out, p.hands)
	if look.gun and flash then
		for i = 0, 6 do
			pixel(out, math.round(a.mx + i * a.c), math.round(a.my + i * a.s), 0xff79dfff)
		end
	end
	return out, a
end
return Motion
