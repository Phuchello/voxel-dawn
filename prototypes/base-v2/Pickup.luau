-- Grove solo preview. The gem is drawn in the sprite, never awarded to inventory.
local pickup = {}
local started
function pickup.start()
	started = started or os.clock()
end
function pickup.cancel()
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
