-- Grove solo preview. The gem is drawn in the sprite, never awarded to inventory.
local pickup = {}
local started
function pickup.start()
	started = started or os.clock()
end
local chest = false
function pickup.startChest()
	if not started then
		chest = true
		pickup.start()
	end
end

-- The lock sits on the pickup contact. The lid pivots outwards, away from the hand.
local function drawChest(pixels, left, frame)
	local ink, wood, red, oak, gold, light, white =
		0xff352036, 0xff332b71, 0xff394bb2, 0xff537ee0, 0xff4596ed, 0xff74dcff, 0xffdbffff
	local function box(x, y, w, h, c)
		if left then
			x = 64 - x - w
		end
		for j = y, y + h - 1 do
			for i = x, x + w - 1 do
				buffer.writeu32(pixels, 4 * (j * 64 + i), c)
			end
		end
	end
	local f = if frame > 29 then 27 elseif frame > 26 then 0 else frame
	local lift = math.clamp(f - 10, 0, 6)
	box(41, 55, 14, 7, ink)
	box(42, 56, 12, 5, wood)
	box(42, 57, 12, 2, red)
	box(42, 57, 12, 1, oak)
	box(42, 60, 12, 1, red)
	for _, x in { 43, 52 } do
		box(x, 56, 1, 5, gold)
		box(x, 57, 1, 1, light)
	end
	if lift > 0 then
		box(42, 55, 12, 1, if f <= 19 then light else gold)
		box(44, 55, 8, 1, if f <= 17 then white else wood)
	end
	local endX = ({ 41, 42, 44, 47, 50, 53, 56 })[lift + 1]
	local height = ({ 0, 2, 5, 7, 9, 10, 10 })[lift + 1]
	for i = 0, 13 do
		local x = 54 + math.round((endX - 54) * i / 13)
		local y = 54 - math.round(height * i / 13)
		local w = if lift < 3 then 1 else 4
		local h = if lift < 3 then 4 else 2
		box(x, y - h + 1, w, h, ink)
	end
	for i = 1, 12 do
		local x = 54 + math.round((endX - 54) * i / 13)
		local y = 54 - math.round(height * i / 13)
		local band = i == 2 or i == 11
		if lift < 3 then
			box(x, y - 2, 1, 2, if band then gold else red)
			box(x, y - 2, 1, 1, if band then light else oak)
		else
			box(x + 1, y - 1, 2, 1, if band then light else wood)
		end
	end
	box(46, 56, 4, 4, ink)
	box(47, 56, 2, 3, gold)
	box(47, 56, 2, 1, light)
	box(47, 57, 1, 1, wood)
	if f >= 13 and f <= 25 then
		for i, v in { { 51, 48 }, { 58, 53 }, { 49, 44 }, { 53, 51 } } do
			local age = f - 12 - i
			if age < 0 or age > 8 then
				continue
			end
			local x, y = v[1], v[2] - math.floor(age * 0.8)
			if age >= 2 and age <= 4 then
				box(x - 1, y, 3, 1, light)
				box(x, y - 1, 1, 3, light)
			end
			box(x, y, 1, 1, if age < 6 then white else gold)
		end
	end
end

function pickup.cancel()
	chest = false
	started = nil
end
function pickup.useSheet(rig, states)
	return rig.pickupWear ~= nil
		or rig.pickupEast ~= nil
			and not (states.hair or states.coat or states.skirt or states.shoes or states.pack or states.staff or states.rifle)
end
function pickup.step(now, allowed, sheet, armed)
	if not started then
		return 0
	end
	local frame = 1 + math.floor((now - started) * 24)
	local holster = sheet and armed
	if not allowed or frame > (if holster then 40 elseif sheet then 34 else 26) then
		pickup.cancel()
		return 0
	end
	-- Reserve 27..29 for putting away the weapon and 30..32 for drawing it.
	if holster then
		if frame <= 3 then
			return 26 + frame
		end
		if frame >= 38 then
			return frame - 8
		end
		frame -= 3
	end
	-- The browser player holds F06 for the eight extra ticks before looping.
	return math.clamp(frame, 1, 26)
end
function pickup.reaching(frame)
	return frame >= 4 and frame <= 23
end
function pickup.stage(rig, view, frame, weapon)
	if weapon and frame > 26 then
		local n = if frame <= 29 then frame - 26 else 33 - frame
		local poses = rig.swap[view]
		return if n == 3 then poses.clear else poses[weapon][n]
	end
	if not weapon or pickup.reaching(frame) then
		return nil
	end
	local n = math.min(frame, 27 - frame)
	local swap = rig.swap[view]
	return if n == 3 then swap.clear else swap[weapon][n]
end

-- Source order F01, F02, F03, F04, F04b, F05, F06. Hold the contact and lift.
local keys = { 1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 6, 6, 6, 7, 7, 7, 7, 7 }
local order = { "shoes", "skirt", "coat", "hair" }
function pickup.drawSheet(pixels, rig, left, frame, states, view)
	if frame > 26 then
		if chest then
			drawChest(pixels, left, frame)
		end
		return
	end
	buffer.fill(pixels, 0, 0)
	local key = keys[frame]
	local vertical = rig.pickupVertical and rig.pickupVertical[view]
	local pose = vertical and vertical[key]
	local wear = if pose then pose.wear else rig.pickupWear and rig.pickupWear[key]
	local function stamp(spans)
		for i = 1, #spans, 2 do
			local p = spans[i]
			buffer.writeu32(pixels, 4 * (if left then p + 63 - 2 * (p % 64) else p), spans[i + 1])
		end
	end
	if not pose and wear and states.pack then
		stamp(wear.pack)
	end
	stamp(if pose then pose.body else rig.pickupEast[key])
	if wear then
		for _, name in order do
			if pose and name == "hair" and states.pack then
				stamp(wear.pack)
			end
			if states[name] then
				stamp(wear[name])
			end
		end
	end
	if chest then
		drawChest(pixels, left, frame)
	end
end

local depth = { 0, 0, 0, 0, 1, 2, 4, 6, 8, 9, 10, 11, 11, 11, 10, 9, 7, 5, 3, 2, 1, 0, 0, 0, 0, 0 }
local gem = { ".ooo.", "ogwgo", "owgto", "ogtbo", ".obo." }
local colors = { o = 0xff433027, g = 0xffb0f35d, w = 0xffdfffff, t = 0xff8bc421, b = 0xff71651c }
function pickup.draw(pixels, rig, idle, view, left, coat, frame)
	local function put(x, y, color)
		buffer.writeu32(pixels, 4 * (64 * y + (if left then 63 - x else x)), color)
	end
	local drop = depth[frame]
	local tilt = math.round(drop * 0.38)
	local handX, handY = 43 + tilt, 47 + drop
	if pickup.reaching(frame) then
		-- Map the torso down through the knees, with the bottom three rows planted.
		for y = 59, 0, -1 do
			local weight = math.clamp((59 - y) / (18 - drop), 0, 1)
			local source = y - math.round(drop * weight)
			-- Pitch toward the gem around the neck. Lower rows are already
			-- committed, so every sample must come from this row or higher.
			local upper = math.clamp((37 - source) / 8, 0, 1)
			local forward = tilt * weight * math.clamp((57 - source) / 21, 0, 1)
			local pitch = drop / 11 * (if view == "side" then 0.20 else 0.145)
			local shift = math.round(forward + pitch * math.max(0, 34 - source))
			local slope = pitch * upper
			local row = 64 * y
			for x = 63, 0, -1 do
				local sx = x - shift
				local sy = math.min(y, source - math.round(slope * (sx - 27)))
				local color = 0
				if sx >= 0 and sy >= 0 then
					local index = 64 * sy + (if left then 63 - sx else sx)
					color = buffer.readu32(pixels, 4 * index)
				end
				buffer.writeu32(pixels, 4 * (row + (if left then 63 - x else x)), color)
			end
		end
		-- Use the existing shoulder, hand and sleeve art. The free arm balances the bend.
		local function arm(side, step)
			for _, layer in idle.arms(rig, view, step) do
				if layer[1] ~= side .. (if coat then "Sleeve" else "Arm") then
					continue
				end
				local a = layer[2]
				for i = 1, #a, 3 do
					local x, y = a[i] % 64, math.floor(a[i] / 64)
					put(x + tilt, y + drop, rig.palette[a[i + 2]])
				end
			end
		end
		arm("l", 1 + math.round(drop * 0.6))
		arm("r", 1)
	end
	if frame <= 19 then
		local x, y = 47, 58
		if frame >= 13 then
			x, y = handX, handY
		end
		for row, line in gem do
			for col = 1, 5 do
				local color = colors[line:sub(col, col)]
				if color then
					put(x + col - 3, y + row - 3, color)
				end
			end
		end
	elseif frame <= 23 then
		local r = frame - 18
		for _, sign in { -1, 1 } do
			put(44 + sign * r, 48 - r, colors.w)
			put(44, 48 + sign * r, colors.g)
		end
	end
end
return pickup
