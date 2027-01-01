local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local outfit = rb.deserializePlace(
	fs.readFile(assert(require("@lune/process").args[1], "Pass the Grove QA place path"))
)
	:GetService("StarterPlayer").StarterPlayerScripts.World.Outfit
local rig = require("@lune/serde").decode("json", outfit.Data.Source:match("%[=%[(.*)%]=%]"))
local paint = luau.load([[
local rig,idle,Vector2=...
local life={phase="Alive"}
local states={}
local pixels=buffer.create(16384)
local look,gaze,reach=0,0,0
local idleSince,nextBlink
local Random={new=function() return {NextNumber=function() return 99 end} end}
local gui={SetAttribute=function(self,k,v) self[k]=v end}
local tex={WritePixelsBuffer=function() end}
]] .. outfit.Source:match("(local function visible.-)local previous, art") .. [[
return function(view,left,armed,coat,time)
 states={coat=coat,shoes=coat,pack=coat,hair=coat,skirt=false,rifle=armed==1,staff=armed==2}
 idleSince,nextBlink=0,99
 local action
 chest,headLift,lid,action,look,gaze,reach=rest(time,true,view)
 local stage=if states.staff then rig.magic.banks[if view=="back" then 8 elseif view=="front" then 26 else 19].stages[5] else nil
 paint(17,left,view,stage,"",0,0)
 assert(action==(if time>=18 and time<20.6 then "Stretch" elseif time>=8 and time<10.16 then "Look" else "Rest"))
 assert(armed==0 or reach==0)
 if time==19.35 then assert(chest==-2 and headLift==-2 and (armed~=0 or reach>0)) end
 local result=buffer.tostring(pixels)
 chest,headLift,lid,action,look,gaze,reach=rest(time,false,view)
 assert(reach==0 and look==0 and gaze==0 and chest==0 and lid==0 and idleSince==nil)
 return result
end
]])(rig, luau.load(outfit.Idle.Source)(), rb.Vector2)

local n = 0
for _, v in { "front", "side", "back", "left" } do
	for a = 0, 2 do
		for _, coat in { false, true } do
			local feet
			local times = { 0, 8.4, 9.5, 19.35, 21 }
			for i = 0, 63 do
				table.insert(times, 18 + i / 24)
			end
			for _, t in times do
				local result = paint(if v == "left" then "side" else v, v == "left", a, coat, t)
				local sole = result:sub(60 * 256 + 1)
				feet = feet or sole
				assert(feet == sole)

				n += 1
			end
		end
	end
end

print("PASS", n)
