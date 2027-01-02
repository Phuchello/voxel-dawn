local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local args = require("@lune/process").args
local outfit = rb.deserializePlace(fs.readFile(args[1])):GetService("StarterPlayer").StarterPlayerScripts.World.Outfit
local r = require("@lune/luau").load(outfit.Rescue.Source)()
local rig = require("@lune/serde").decode("json", outfit.Data.Source:match("%[=%[(.*)%]=%]"))
assert(r.pose(2560) == nil)
local function hands(layer)
	local result = {}
	for i = 1, #layer, 2 do
		local x, y = layer[i] % 64 - 32, math.floor(layer[i] / 64)
		if x >= 10 and y > 34 and y < 53 and layer[i + 1] % 256 > 190 then
			table.insert(result, { x, y })
		end
	end
	return result
end
local paint = require("@lune/luau").load([[
local rig,rescue,idle,Vector2=...
local Random={new=function() return {NextNumber=function() return 99 end} end}
local pickupFrame,victoryFrame=0,0
local life={phase="Alive"}
local states,pixels,rescueFrame
local look,gaze,reach=0,0,0
local gui={SetAttribute=function(self,k,v) self[k]=v end}
local tex={WritePixelsBuffer=function() end}
]] .. outfit.Source:match("(local function visible.-)local previous, art") .. [[
return function(buf,frame,options,mirror)
 pixels,rescueFrame,states=buf,frame,options
 local stage=if frame.stage>0 then rescue.carry(rig,frame,states) else nil
 paint(17,mirror,"side",stage,"",0,0)
 assert(not gui.grip and not gui.seed and not gui.muzzle and not gui.support)
end
]])(rig, r, require("@lune/luau").load(outfit.Idle.Source)(), rb.Vector2)
local out = {}
local a, b = buffer.create(16384), buffer.create(16384)
local function export(left, gap)
	local pair = buffer.create(32768)
	local center = if left then 84 else 43
	for _, item in { { a, center }, { b, center + (if left then -gap else gap) } } do
		for p = 0, 4095 do
			local c = buffer.readu32(item[1], 4 * p)
			if c ~= 0 then
				buffer.writeu32(
					pair,
					4 * (math.floor(p / 64) * 128 + item[2] - 31 + (if left then -1 else 0) + p % 64),
					c
				)
			end
		end
	end
	table.insert(out, buffer.tostring(pair))
end
local function contact(frame, options)
	local function points(buf)
		local layer = {}
		for i = 0, 4095 do
			local c = buffer.readu32(buf, i * 4)
			if c ~= 0 then
				table.insert(layer, i)
				table.insert(layer, c)
			end
		end
		return hands(layer)
	end
	r.draw(a, rig, frame, options, false, false)
	r.draw(b, rig, frame, options, false, true)
	local closest = math.huge
	local other = points(b)
	for _, p in points(a) do
		for _, q in other do
			closest = math.min(closest, (frame.gap - p[1] - q[1] - 1) ^ 2 + (p[2] - q[2]) ^ 2)
		end
	end
	assert(closest <= 2, "Hand gap at " .. frame.n)
end
for mask = 0, 31 do
	local options = {}
	for i, k in { "hair", "coat", "skirt", "shoes", "pack" } do
		options[k] = bit32.btest(mask, 2 ^ (i - 1))
	end
	for _, helper in { false, true } do
		for weapon = 0, 2 do
			options.rifle, options.staff = weapon == 1, weapon == 2
			r.start(helper)
			assert(r.step(os.clock(), true, weapon > 0).helper == helper)
			assert(not r.step(os.clock(), false) and not r.step(os.clock(), true))
			for ms = 0, 2540, 20 do
				local frame = r.sample(ms, helper, weapon > 0)
				if ms >= 1160 and ms < 1960 then
					assert(frame.stage == 0)
				end
				if ms >= 2080 then
					assert(frame.stage == (if weapon > 0 then 3 else 0))
				end
				if ms >= 1260 and ms <= 1560 and ms % 100 == 60 then
					contact(frame, options)
				end
				if mask == 27 or mask == 31 then
					for _, left in { false, true } do
						paint(a, frame, options, left)
						r.draw(b, rig, frame, options, not left, true)
						export(left, frame.gap)
					end
				end
			end
		end
	end
end
fs.writeFile(args[2], table.concat(out))
print("PASS Rescue pair", #out)
