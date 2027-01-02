-- Lune. Compare the baked Grove renderer at fixed times with identical blink timing.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local args = require("@lune/process").args
local outfit = rb.deserializePlace(fs.readFile(args[1])):GetService("StarterPlayer").StarterPlayerScripts.World.Outfit
local rig = require("@lune/serde").decode("json", outfit.Data.Source:match("%[=%[(.*)%]=%]"))
local render = luau.load([[
local rig,idle,Vector2=...
local pickupFrame,victoryFrame,gestureFrame=0,0,0
local life={phase="Alive"}
local states,pixels
local look,gaze,reach=0,0,0
local idleSince,nextBlink
local Random={new=function() return {NextNumber=function() return 99 end} end}
local gui={SetAttribute=function(self,k,v) self[k]=v end}
local tex={WritePixelsBuffer=function() end}
local zone,changed,dirty
local player={
 GetAttribute=function(_,key) assert(key=="LocationZone") return zone end,
 GetAttributeChangedSignal=function(_,key)
  assert(key=="LocationZone")
  return {Connect=function(_,cb) changed=cb end}
 end
}
]] .. outfit.Source:match("(local stillIdle.-)syncIdleZone%(%)\n%-%- Solo visual preview") .. [[
syncIdleZone()
assert(not stillIdle and dirty)
local function enter(nextZone)
 if zone==nextZone then return end
 zone=nextZone
 dirty=false
 changed()
 assert(dirty and idleSince==nil and gui.StillIdle==(zone=="Arena"))
end

]] .. outfit.Source:match("(local function visible.-)local previous, art") .. [[
return function(view,left,w,mask,time,locked)
 pixels=buffer.create(16384)
 states={rifle=w==1,staff=w==2}
 for i,k in {"hair","coat","skirt","shoes","pack"} do states[k]=bit32.btest(mask,2^(i-1)) end
 enter(if locked then "Arena" else "Camp")
 idleSince,nextBlink=0,1.5
 local action
 chest,headLift,lid,action,look,gaze,reach=rest(time,true,view)
 if locked then assert(action=="Rest" and chest==0 and headLift==0 and reach==0 and gaze==0 and look==0)
 elseif time==19.35 then assert(action=="Stretch")
 elseif time==8.6 then assert(action=="Look") end
 local stage=if states.staff then rig.magic.banks[if view=="back" then 8 elseif view=="front" then 26 else 19].stages[5] else nil
 paint(17,left,view,stage,"",0,0)
 return buffer.tostring(pixels),lid,gui.grip,gui.support,gui.muzzle or gui.seed
end
]])(rig, luau.load(outfit.Idle.Source)(), rb.Vector2)
local out = {}
local count, maximum, breath = 0, 0, 0
for _, dir in { "side", "left", "front", "back" } do
	local view = if dir == "left" then "side" else dir
	for w = 0, 2 do
		for mask = 0, 31 do
			local function sample(t, locked)
				return render(view, dir == "left", w, mask, t, locked)
			end
			local base, _, a, b, c = sample(0, false)
			for _, t in { 0, 0.8, 1.2, 1.52, 1.58, 1.64, 1.7, 8.6, 19.35, 21 } do
				local img, lid, x, y, z = sample(t, true)
				assert(x == a and y == b and z == c, "mount drift")
				if lid == 0 then
					assert(img == base, "body drift")
				else
					assert(dir ~= "back")
					local delta = 0
					for i = 1, #img, 4 do
						if img:sub(i, i + 3) ~= base:sub(i, i + 3) then
							local p = (i - 1) / 4
							local u = if dir == "left" then 63 - p % 64 else p % 64
							local v = math.floor(p / 64)
							local valid = if view == "side"
								then (u >= 28 and u <= 33 or u >= 40 and u <= 42)
								else (u >= 24 and u <= 29 or u >= 35 and u <= 40)
							assert(valid and v >= 21 and v <= 25, dir .. " blink " .. u .. "," .. v)
							delta += 1
						end
					end
					maximum = math.max(maximum, delta)
				end
				count += 1
			end
			if mask == 31 or mask == 0 then
				for _, locked in { false, true } do
					for _, t in { 0, 0.8, 1.2, 1.52, 1.58, 1.64, 1.7, 2.1, 2.3, 8.6, 19.35 } do
						local img = sample(t, locked)
						if not locked and t == 1.2 and mask == 31 and dir == "side" and w == 1 then
							for i = 1, #img, 4 do
								if img:sub(i, i + 3) ~= base:sub(i, i + 3) then
									breath += 1
								end
							end
						end
						table.insert(out, img)
					end
				end
			end
		end
	end
end
print("PASS", count, "max blink pixels", maximum, "rifle breath delta", breath)
if args[2] then
	fs.writeFile(args[2], table.concat(out))
end
