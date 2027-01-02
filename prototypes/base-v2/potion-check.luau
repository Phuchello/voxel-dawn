local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local args = require("@lune/process").args
local outfit = rb.deserializePlace(fs.readFile(args[1]))
	:GetService("StarterPlayer").StarterPlayerScripts.World.Outfit
local r = require("@lune/luau").load(outfit.Pickup.Source)()
local rig = require("@lune/serde").decode("json", outfit.Data.Source:match("%[=%[(.*)%]=%]"))
local wave = args[3] == "wave"
local paint = require("@lune/luau").load([[
local rig,pickup,idle,Vector2,waving=...
local Random={new=function() return {NextNumber=function() return 99 end} end}
local pickupFrame,victoryFrame=0,0
local life={phase="Alive"}
local states,pixels,gestureFrame
local look,gaze,reach=0,0,0
local gui={SetAttribute=function(self,k,v) self[k]=v end}
local tex={WritePixelsBuffer=function() end}
]] .. outfit.Source:match("(local function visible.-)local previous, art") .. [[
return function(buf,frame,options,mirror)
 pixels,gestureFrame,states=buf,frame,options
 local stage=if frame<0 then rig.swap.side[if states.staff then "staff" else "rifle"][-frame] elseif frame==0 and states.staff then rig.magic.banks[19].stages[5] else nil
 paint(17,mirror,"side",stage,"",0,0)
 if frame~=0 then assert(not gui.grip and not gui.seed and not gui.muzzle and not gui.support) end
end
]])(rig, r, require("@lune/luau").load(outfit.Idle.Source)(), rb.Vector2, wave)
local out = {}
local a, b = buffer.create(16384), buffer.create(16384)
for w = 0, 2 do
	local armed = w > 0
	local keys = { 0, -1, -2, 1, 2, 3, 4, 5, 6, 7, 8, -2, -1 }
	local times = if wave then { 0, 60, 120, 260, 380, 520, 680, 840, 1000, 1140, 1320, 1380, 1440 } else { 0, 60, 120, 260, 380, 515, 660, 905, 1050, 1175, 1320, 1380, 1440 }
	for i, t in times do
		if armed or t >= 120 and t <= 1320 then
			local expect = if t == 1440 or not armed and t == 1320 then 0 else keys[i + 1]
			assert(r.gestureKey((t - (if armed then 0 else 120)) / 1000, armed, wave) == expect)
		end
	end
	for mask = 0, 31 do
		local options = { rifle = w == 1, staff = w == 2 }
		for i, k in { "hair", "coat", "skirt", "shoes", "pack" } do
			options[k] = bit32.btest(mask, 2 ^ (i - 1))
		end
		local first
		for _, key in keys do
			local frame = if key < 0 and not armed then 0 else key
			paint(a, frame, options, false)
			paint(b, frame, options, true)
			for p = 0, 4095 do
				assert(buffer.readu32(a, 4 * p) == buffer.readu32(b, 4 * bit32.bxor(p, 63)))
			end
			if frame == 1 then
				first = buffer.tostring(a)
			end
			if frame == 8 then
				assert(first == buffer.tostring(a))
			end
			table.insert(out, buffer.tostring(a))
		end
	end
end
if args[2] then
	fs.writeFile(args[2], table.concat(out))
end
print(if wave then "PASS Wave" else "PASS Potion", #out * 2)
