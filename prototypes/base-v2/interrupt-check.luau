-- Lune integration test for the Grove Solo place. Drive the embedded Outfit.update
-- with deterministic input samples. No Studio, live camera, or server simulation.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local path = assert(require("@lune/process").args[1], "Pass a Grove QA place")
local outfit = rb.deserializePlace(fs.readFile(path))
	:GetService("StarterPlayer").StarterPlayerScripts.World.Outfit
local rig = require("@lune/serde").decode("json", outfit.Data.Source:match("%[=%[(.*)%]=%]"))
local loadPickup = luau.load("local os=...\n" .. outfit.Pickup.Source)
local loadStride = luau.load(outfit.Stride.Source)
local idle = luau.load(outfit.Idle.Source)()
local make = luau.load([[
local rig,rb,idle,loadPickup,loadStride,dir,weapon,mask=...
local Vector2,Vector3,Color3=rb.Vector2,rb.Vector3,rb.Color3
local now,mode=0,"idle"
local os={clock=function() return now end}
local pickup,stride=loadPickup(os),loadStride()
local states={staff=weapon=="staff",rifle=weapon=="rifle"}
for i,k in {"hair","coat","skirt","shoes","pack"} do states[k]=bit32.btest(mask,2^(i-1)) end
local pixels=buffer.create(16384)
local gui={SetAttribute=function(self,k,v) self[k]=v end,GetAttribute=function(self,k) return self[k] end}
local tex={WritePixelsBuffer=function() end}
local im={Parent={Adornee={WorldPosition=Vector3.zero}}}
local life={phase="Alive",step=function() return false,0 end}
local player={GetAttribute=function() return false end}
local game={StarterPlayer={CharacterWalkSpeed=16}}
local workspace={CurrentCamera={CFrame={UpVector={Z=-0.7}}}}
local Random={new=function() return {NextNumber=function() return 99 end} end}
local direction=({right=Vector3.xAxis,left=-Vector3.xAxis,front=Vector3.zAxis,back=-Vector3.zAxis})[dir]
local dash={pose=function() if mode=="dash" then return direction,0.4 end end,render=function() end}
local aim={step=function()
 if mode=="aim" then return 19,0,dir=="left" end
 return 0,0,false
end,effects=function() end}
local function swapFrame() return 0 end
local waving,drawingBow=false,false
local victoryFrame,pickupFrame,gestureFrame=0,0,0
local victoryAt,gestureAt,rescueFrame,holdTick,idleSince,nextBlink
local look,gaze,reach=0,0,0
local hitAt,dirty,preview=-1,true,{}
]] .. outfit.Source:match("(local function visible.-)return { update = update }") .. [[
art,previous,view,left=im,Vector3.zero,if dir=="left" or dir=="right" then "side" else dir,dir=="left"
return function(time,action)
 now,mode=time,action
 if action=="pickup" then pickup.start() end
 if action=="chest" then pickup.startChest() end
 if action=="potion" or action=="wave" then waving=action=="wave"; gestureAt=now end
 if action=="bow" then drawingBow=true; gestureAt=now end
 if action=="rifle" or action=="staff" or action=="empty" then
  states.staff,states.rifle=action=="staff",action=="rifle"
  gestureAt=nil
  dirty=true
 end
 local moving=action=="dash" or action=="move"
 update(im,if moving then direction*0.25 else Vector3.zero,if moving then direction*16 else Vector3.zero)
 return buffer.tostring(pixels),table.clone(gui),pickupFrame,gestureFrame
end
]])
local total, completed = 0, 0
for _, dir in { "left", "right", "front", "back" } do
	for _, weapon in { "staff", "rifle" } do
		for _, mask in { 0, 27, 31 } do
			local function create()
				return make(rig, rb, idle, loadPickup, loadStride, dir, weapon, mask)
			end
			local finish = create()
			local base = finish(0, "idle")
			finish(0.01, "potion")
			finish(0.72, "idle")
			local after, _, _, drink = finish(1.46, "idle")
			assert(drink == 0 and after == base, dir .. " did not restore idle after drinking")
			completed += 1
			for _, mode in { "move", "aim", "dash" } do
				for _, fps in { 30, 60 } do
					for _, kind in { "pickup", "chest", "potion", "wave" } do
						local cuts = if kind == "potion" or kind == "wave"
							then { { 0.72, 5 }, { 1.35, -2 }, { 1.40, -1 } }
							else { { 0.56, 11 }, { 0.72, 15 }, { 1.55, 30 }, { 1.60, 31 }, {
								1.63,
								32,
							} }
						for _, cut in cuts do
							local t = math.ceil(cut[1] * fps) / fps
							local label =
								table.concat({ dir, weapon, mask, mode, fps, kind, t }, " ")
							local run = create()
							run(0, kind)
							local _, before, p, d = run(t, "idle")
							assert(
								(if kind == "potion" or kind == "wave" then d else p) == cut[2],
								label .. " cut " .. p .. "/" .. d
							)
							assert(
								not before.grip and not before.seed and not before.muzzle,
								label .. " prop still active"
							)
							local clean = create()
							clean(0, "idle")
							for _, action in { mode, "idle" } do
								t += 1 / fps
								local actual, g, a, b = run(t, action)
								local expected, h = clean(t, action)
								assert(a == 0 and b == 0, label .. " action resumed")
								assert(actual == expected, label .. " pixels " .. action)
								for _, key in
									{ "grip", "support", "seed", "muzzle", "Facing", "Frame" }
								do
									assert(g[key] == h[key], label .. " " .. key)
								end
								assert(
									g.grip and (if weapon == "staff" then g.seed else g.muzzle),
									label .. " missing mount " .. action
								)
							end
							total += 1
						end
					end
				end
			end
		end
	end
end
print("PASS interruptions", total, "completed drinks", completed)

if rig.longbowEast then
 local count=0
 for _,dir in {"left","right"} do
  for _,weapon in {"staff","rifle","empty"} do
   for mask=0,31 do
    for _,mode in {"dash","staff","rifle","empty"} do
     local run=make(rig,rb,idle,loadPickup,loadStride,dir,weapon,mask)
     run(0,"bow")
     local _,before=run(if weapon=="empty" then 0.42 else 0.54,"idle")
     assert(before.LongbowFrame==5 and before.BowGrip and before.BowNock and before.ArrowRest)
     local clean=make(rig,rb,idle,loadPickup,loadStride,dir,weapon,mask)
     clean(0,"idle")
     local actual,g=run(0.56,mode)
     local expected,h=clean(0.56,mode)
     assert(actual==expected and g.LongbowFrame==0 and not g.BowGrip and not g.BowNock and not g.ArrowRest,dir..weapon..mode)
     for _,key in {"grip","support","seed","muzzle"} do assert(g[key]==h[key],key) end
     count+=1
    end
   end
  end
 end
 print("PASS bow F05 interruptions",count)
end
