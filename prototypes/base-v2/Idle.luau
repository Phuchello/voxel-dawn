-- Timings are relative to uninterrupted idle. No animation threads to cancel.
local idle = {}
-- Eyes lead. The second glance is shorter and comes back through centre.
local glance = {
	{ 0.14, 0, 1 },
	{ 0.31, 1, 1 },
	{ 0.74, 2, 0 },
	{ 0.95, 1, 0 },
	{ 1.05, 1, -1 },
	{ 1.18, 0, -1 },
	{ 1.62, -1, -1 },
	{ 1.84, -1, 0 },
	{ 2.16, 0, 0 },
}
local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
function idle.pose(elapsed, armed)
	local t = elapsed % 28
	if t >= 8 and t < 10.16 then
		for _, key in glance do
			if t - 8 < key[1] then
				return "Look", key[2], key[3], 0, 0, 0, 0
			end
		end
	elseif t >= 18 and t < 20.6 then
		local u = t - 18
		local lift = if u >= 0.77 and u < 1.73 then 2 elseif u >= 0.38 and u < 2.14 then 1 else 0
		local head = if u >= 0.87 and u < 1.85 then 2 elseif u >= 0.54 and u < 2.23 then 1 else 0
		local blink = if u >= 0.78 and u < 1.58 then 2 elseif u >= 0.70 and u < 1.68 then 1 else 0
		local step = if armed or u < 0.12 or u >= 2.46 then 0 else 1 + math.floor((u - 0.12) * 24)
		return "Stretch", if u > 1.14 and u < 1.79 then 1 else 0, 0, step, lift, blink, head
	end
	return "Rest", 0, 0, 0, 0, 0, 0
end

-- Reuse front sleeves for the side idle, whose original arms are baked into the torso.
-- Inverse sampling around each shoulder keeps the pixel outlines solid.
local cache = {}
function idle.arms(rig, view, step)
	local key = view .. step
	if cache[key] then
		return cache[key]
	end
	local arms = {}
	local back = view == "back"
	local time = (step - 1) / 24
	for _, layer in rig.views[if back then "back" else "front"][17] do
		local name, spans = layer[1], layer[2]
		if not (name:match("^[lr]Arm$") or name:match("^[lr]Sleeve$")) then
			continue
		end
		local src = {}
		for i = 1, #spans, 3 do
			for p = spans[i], spans[i] + spans[i + 1] - 1 do
				src[p] = spans[i + 2]
			end
		end
		local sign = if name:sub(1, 1) == "l" then -1 else 1
		local cx, cy = 32 + sign * 7, if back then 37 else 36
		-- Stagger the two shoulders, then let the forearm unfold after the elbow.
		local u = time - (if sign > 0 then 0.085 else 0)
		local amount = ease(u / 0.86) * ease((2.24 - u) / 0.96)
		local angle = math.rad((if sign < 0 then 119 else 112) * amount)
		local bend = math.rad(24 * math.sin(math.pi * amount) + 5 * amount)
		local out = {}
		local rotations = {}
		for y = cy - 16, cy + 16 do
			for x = cx - 16, cx + 16 do
				local dx, dy = x - cx, y - cy
				local radius = math.round(math.sqrt(dx * dx + dy * dy))
				local rotation = rotations[radius]
				if not rotation then
					local theta = angle + bend * (ease((radius - 4) / 9) - 0.5)
					rotation = { math.cos(theta), -sign * math.sin(theta) }
					rotations[radius] = rotation
				end
				local c, s = rotation[1], rotation[2]
				local sx = math.round(cx + dx * c + dy * s)
				local sy = math.round(cy - dx * s + dy * c)
				local color = src[sy * 64 + sx]
				if color then
					table.insert(out, y * 64 + x)
					table.insert(out, 1)
					table.insert(out, color)
				end
			end
		end
		table.insert(arms, { name, out })
	end
	cache[key] = arms
	return arms
end
return idle
