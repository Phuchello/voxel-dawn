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
	return math.clamp(frame, 1, 26), if chest and frame > 26 then frame - 26 else nil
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
-- Imported from AnhVuKhi/Chest/GemGlint.png. Triples: dx, dy, packed RGBA.
local glintFrames = {
	{ -1, -1, 0xffe1e6cf, 0, -1, 0xffdfe7ce, -1, 0, 0xffdae0c6, 0, 0, 0xffdfe6cc },
	{ -1, -3, 0xffb3d447, 0, -3, 0xffb9d95d, -1, -2, 0xffe2f1ac, 0, -2, 0xffdfeeaf, -3, -1, 0xffadd24d, -2, -1, 0xffe3f2ad, -1, -1, 0xffb7ebfe, 0, -1, 0xffbaeefd, 1, -1, 0xff6ac1f5, 2, -1, 0xffadd34a, -3, 0, 0xffdeecaa, -2, 0, 0xffe2f0b8, -1, 0, 0xffb4ecfe, 0, 0, 0xffeafafe, 1, 0, 0xffbeebfc, 2, 0, 0xffdeebaa, -1, 1, 0xff6ac0f7, 0, 1, 0xffb1e2fc, -1, 2, 0xffb3d15b, 0, 2, 0xffd6eaa1 },
	{ -1, -4, 0xffb7db57, 0, -4, 0xffe4f6b7, -3, -3, 0xffc1d85c, -1, -3, 0xffb7d956, 0, -3, 0xffe5f8b9, 2, -3, 0xffbdd955, -2, -2, 0xffb2d04a, -1, -2, 0xff5db5f2, 0, -2, 0xff9ae0f8, 1, -2, 0xffb2ce3d, -4, -1, 0xffbbe052, -3, -1, 0xffbde356, -2, -1, 0xff56b3f5, -1, -1, 0xffd8f5fe, 0, -1, 0xffe0f8fe, 1, -1, 0xff9ae8ff, 2, -1, 0xff5cb5f3, 3, -1, 0xffbade59, -4, 0, 0xffe3f6bc, -3, 0, 0xffe7f7be, -2, 0, 0xff98e4fe, -1, 0, 0xffe0f8fe, 0, 0, 0xffecfbfd, 1, 0, 0xff93e5ff, 2, 0, 0xff93dffb, 3, 0, 0xffe5f5c0, -2, 1, 0xffb8d247, -1, 1, 0xffa7eaff, 0, 1, 0xffa8eafe, 1, 1, 0xffb0ce39, -3, 2, 0xff5eb7f6, -1, 2, 0xff5bb0ef, 0, 2, 0xff9bdef6, 2, 2, 0xff6cbcf8, -1, 3, 0xffb8d85e, 0, 3, 0xffe1f5bf },
	{ -1, -4, 0xff64b2f0, -2, -2, 0xffc0d75b, 1, -2, 0xffbcd445, -1, -1, 0xffbed74e, 0, -1, 0xffbbd54e, 3, -1, 0xff6ab7ee, -4, 0, 0xff5db4ea, -1, 0, 0xffb5cd41, 0, 0, 0xffebf9f6, -2, 1, 0xffdee9c1, 1, 1, 0xffdce6cb, 0, 3, 0xff6eb5ea },
	{ -1, -4, 0xffe2eebf, -3, -3, 0xff6cc1f8, -2, -3, 0xff6bbdf0, 1, -3, 0xffb2ce3f, 2, -3, 0xffb9d246, -3, -2, 0xff6bbff2, 2, -2, 0xffb6ce53, -4, 0, 0xffdeeab7, 3, 0, 0xffe1eec6, 2, 1, 0xff6cbdf8, -3, 2, 0xffaccf36, -2, 2, 0xffb2d751, 1, 2, 0xff65b8f5, 2, 2, 0xffe0f0f9, -3, 3, 0xffb5d45b, 0, 3, 0xffdff0bf },
	{ -1, -4, 0xff64afe7, 2, -3, 0xffb1d253, -4, -1, 0xff5fafec, 3, 0, 0xff65b1eb, -3, 2, 0xffb6cd58, 0, 3, 0xff67b2e8 },
	{ -1, -2, 0xffbbd55d, 0, -2, 0xffb5ce57, -1, -1, 0xffd6e3a4, 0, -1, 0xffd3e19d, -2, 0, 0xffb2ca43, -1, 0, 0xffd5e39d, 0, 0, 0xffedfdfc, 1, 0, 0xffadc64a, -1, 1, 0xffafcb51, 0, 1, 0xffadc94a },
	{  },
}
local function glint(pixels, view, left, tick)
	local x = if view == "front" then 42 elseif view == "back" then 44 else 47
	local y = if view == "front" then 46 elseif view == "back" then 47 else 40
	local dots = glintFrames[tick]
	for i = 1, #dots, 3 do
		local u = x + dots[i]
		local v = y + dots[i + 1]
		buffer.writeu32(pixels, 4 * (v * 64 + (if left then 63 - u else u)), dots[i + 2])
	end
end

-- Negative indices select existing weapon stow/draw poses. Visual QA only.
local potionEnds = { 140, 260, 395, 540, 785, 930, 1055, 1200 }
local waveEnds = { 140, 260, 400, 560, 720, 880, 1020, 1200 }
local bowEnds = { 100, 190, 280, 370, 510, 570, 650, 760 }
function pickup.gestureKey(seconds, armed, waving, bow)
	local ms = math.round(seconds * 1000)
	if armed then
		if ms < 60 then return -1 end
		if ms < 120 then return -2 end
		ms -= 120
	end
	local ends = if bow then bowEnds elseif waving then waveEnds else potionEnds
	for key, deadline in ends do
		if ms < deadline then return key end
	end
	if armed and ms < ends[8] + 120 then return if ms < ends[8] + 60 then -2 else -1 end
	return 0
end

local victoryEnds = { 140, 260, 385, 555, 790, 950 }
function pickup.victoryKey(seconds)
	for i, deadline in victoryEnds do
		if seconds * 1000 < deadline then
			return i
		end
	end
	return 0
end

function pickup.drawVictory(pixels, pose, left, states)
	buffer.fill(pixels, 0, 0)
	for _, name in { "pack", "body", "shoes", "skirt", "coat", "hair", "front" } do
		if name == "body" or states[name] or (name == "front" and pose.front) then
			local layer = pose[name]
			for i = 1, #layer, 2 do
				local p = layer[i]
				buffer.writeu32(pixels, 4 * (if left then p + 63 - 2 * (p % 64) else p), layer[i + 1])
			end
		end
	end
end

function pickup.drawSheet(pixels, rig, left, frame, states, view, holdTick)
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
		if holdTick then glint(pixels, view, left, holdTick) end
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
