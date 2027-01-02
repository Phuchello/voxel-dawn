local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local outfit =
	rb.deserializePlace(fs.readFile(assert(require("@lune/process").args[1], "Pass the Grove QA place path")))
		:GetService("StarterPlayer").StarterPlayerScripts.World.Outfit
local rig = require("@lune/serde").decode("json", outfit.Data.Source:match("%[=%[(.*)%]=%]"))
local paint = luau.load([[
local rig,idle,Vector2,pickup=...
local pickupFrame=0
local victoryFrame=0
local holdTick
local life={phase="Alive"}
local states={}
local pixels=buffer.create(16384)
local look,gaze,reach=0,0,0
local idleSince,nextBlink
local Random={new=function() return {NextNumber=function() return 99 end} end}
local gui={SetAttribute=function(self,k,v) self[k]=v end}
local tex={WritePixelsBuffer=function() end}
]] .. (outfit.Source:match("(local function victoryPoses.-)if rig.victoryEast then") or "") .. outfit.Source:match(
	"(local function visible.-)local previous, art"
) .. [[
return function(view,left,armed,coat,time,frame,mask,chest,tick,victory)
 victoryFrame=victory or 0
 holdTick=tick
 if chest then pickup.startChest() end
 states={coat=coat,shoes=coat,pack=coat,hair=coat,skirt=false,rifle=armed==1,staff=armed==2}
 if mask then
 for i,k in {"hair","coat","skirt","shoes","pack"} do states[k]=bit32.btest(mask,2^(i-1)) end
 assert(pickup.useSheet(rig,states))
 end
 idleSince,nextBlink=0,99
 local action
 chest,headLift,lid,action,look,gaze,reach=rest(time,true,view)
 local stage=if states.staff then rig.magic.banks[if view=="back" then 8 elseif view=="front" then 26 else 19].stages[5] else nil
 pickupFrame=frame or 0
 if frame then
  stage=if rig.pickupWear and frame<=26 then nil else pickup.stage(rig,view,frame,if armed==1 then "rifle" elseif armed==2 then "staff" else nil)
 end
 paint(17,left,view,stage,"",0,0)
 if victory then
  assert(not gui.grip and not gui.muzzle)
  return buffer.tostring(pixels)
 end
 if frame then
  if chest then pickup.cancel() end
  assert(not gui.grip and not gui.seed and not gui.muzzle)
  return buffer.tostring(pixels)
 end
 assert(action==(if time>=18 and time<20.6 then "Stretch" elseif time>=8 and time<10.16 then "Look" else "Rest"))
 assert(armed==0 or reach==0)
 if time==19.35 then assert(chest==-2 and headLift==-2 and (armed~=0 or reach>0)) end
 local result=buffer.tostring(pixels)
 chest,headLift,lid,action,look,gaze,reach=rest(time,false,view)
 assert(reach==0 and look==0 and gaze==0 and chest==0 and lid==0 and idleSince==nil)
 return result
end
]])(
	rig,
	luau.load(outfit.Idle.Source)(),
	rb.Vector2,
	if outfit:FindFirstChild("Pickup") then luau.load(outfit.Pickup.Source)() else nil
)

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

if outfit:FindFirstChild("Pickup") then
	local controller = luau.load(outfit.Pickup.Source)()
	for _, fps in { 30, 60, 120 } do
		for cut = 1, fps do
			controller.start()
			local start = os.clock()
			assert(controller.step(start, true) > 0)
			assert(controller.step(start + cut / fps, false) == 0)
			assert(controller.step(start + (cut + 1) / fps, true) == 0)
		end
		controller.start()
		assert(controller.step(os.clock() + 1.1, true) == 0)
	end
	controller.start()
	local now = os.clock()
	assert(controller.step(now + 1.3, true, true) == 26)
	assert(controller.step(now + 1.43, true, true) == 0)
	local frames = {}
	local count = 0
	for _, view in { "front", "side", "back", "left" } do
		for a = 0, 2 do
			for _, coat in { false, true } do
				local left = view == "left"
				local facing = if left then "side" else view
				local soles = paint(facing, left, a, coat, 0):sub(61 * 256 + 1)
				for i = 1, 26 do
					local result = paint(facing, left, a, coat, 0, i)
					if rig.pickupWear or rig.pickupEast and a == 0 and not coat then
						local buf = buffer.fromstring(result)
						local function sample(x, y)
							return buffer.readu32(buf, 4 * (y * 64 + (if left then 63 - x else x)))
						end
						local planted = false
						for x = 22, 30 do
							planted = planted or sample(x, 61) ~= 0
							assert(sample(x, 62) == 0)
						end
						assert(planted, view .. i)
						local vertical = rig.pickupVertical and rig.pickupVertical[facing]
						local gemY = if i <= 14
							then 59
							elseif vertical then (if i <= 18
								then 53
								elseif facing == "front" then (if i <= 21 then 49 else 46)
								else (if i <= 21 then 46 else 47))
							elseif i <= 18 then 52
							elseif i <= 21 then 42
							else 40
						local found = false
						for x = if vertical then 40 else 44, 50 do
							local c = sample(x, gemY)
							if bit32.extract(c, 8, 8) > bit32.extract(c, 0, 8) + 48 then
								found = true
							end
						end
						assert(found, view .. i)
					else
						assert(result:sub(61 * 256 + 1) == soles)
						if i == 13 then
							local center = (58 * 64 + (if left then 16 else 47)) * 4
							assert(buffer.readu32(buffer.fromstring(result), center) == 0xffb0f35d)
						end
					end
					if require("@lune/process").args[2] then
						table.insert(frames, result)
					end
					count += 1
				end
			end
		end
	end
	if #frames > 0 then
		fs.writeFile(require("@lune/process").args[2], table.concat(frames))
	end
	print("PASS pickup", count)
end

if rig.pickupWear then
	local ctl = luau.load(outfit.Pickup.Source)()
	local results = {}
	local chestFrames = {}
	local chestOut = require("@lune/process").args[4]
	local n = 0
	for mask = 0, 31 do
		for _, direction in (if rig.pickupVertical then { "side", "left", "front", "back" } else { "side", "left" }) do
			local left = direction == "left"
			local facing = if left then "side" else direction
			for weapon = 0, 2 do
				ctl.start()
				local now = os.clock()
				local seen = {}
				for step = 1, (if weapon == 0 then 34 else 40) do
					local f = ctl.step(now + (step - 0.5) / 24, true, true, weapon ~= 0)
					local expected = if weapon == 0
						then math.min(step, 26)
						elseif step <= 3 then 26 + step
						elseif step >= 38 then step - 8
						else math.min(26, step - 3)
					assert(f == expected)
					if not seen[f] then
						local image = paint(facing, left, weapon, true, 0, f, mask)
						seen[f] = image
						if f == 13 then
							local buf = buffer.fromstring(image)
							local center = buffer.readu32(
								buf,
								4 * (59 * 64 + (if left then 16 elseif facing == "front" then 46 else 47))
							)
							assert(bit32.extract(center, 8, 8) > bit32.extract(center, 0, 8) + 40)
						end
						n += 1
					end
					if require("@lune/process").args[3] and (mask == 27 or mask == 31) then
						table.insert(results, seen[f])
						if chestOut then
							local tick = step - (if weapon == 0 then 26 else 29)
							local hold = if tick >= 1 and tick <= 8 then tick else nil
							local chest = paint(facing, left, weapon, true, 0, f, mask, true, hold)
							if hold then
								local base = paint(facing, left, weapon, true, 0, f, mask, true)
								assert((chest == base) == (hold == 8))
							end
							assert(chest ~= seen[f])
							local x = if left then 16 else 47
							assert(buffer.readu32(buffer.fromstring(chest), 4 * (56 * 64 + x)) == 0xff74dcff)
							assert(paint(facing, left, weapon, true, 0, f, mask) == seen[f])
							table.insert(chestFrames, chest)
						end
					end
				end
				assert(ctl.step(now + 2, true, true, weapon ~= 0) == 0)
				if weapon > 0 then
					assert(seen[27] == seen[32] and seen[28] == seen[31] and seen[29] == seen[30])
					assert(seen[27] ~= seen[29] and seen[27] ~= seen[28])
				end
			end
		end
	end
	if #results > 0 then
		fs.writeFile(require("@lune/process").args[3], table.concat(results))
	end
	if chestOut then
		fs.writeFile(chestOut, table.concat(chestFrames))
		print("PASS chest", #chestFrames)
	end
	print("PASS wardrobe", n)
end

if rig.victoryEast then
	-- Victory must retain the hem even under a weapon and leave raised fists bare.
	for _, poses in { rig.victoryEast, rig.victoryStaff, rig.victoryUnarmed } do
		for key, pose in poses do
			local hem = 0
			local dip = if poses == rig.victoryUnarmed and key == 2 then 2 else 0
			for i = 1, #pose.skirt, 2 do
				local x, y = pose.skirt[i] % 64, math.floor(pose.skirt[i] / 64)
				if y == 51 + dip and x >= 29 and x <= 36 then hem += 1 end
			end
			assert(hem == 8, "Victory skirt clipped at " .. key)
			if key == 4 or key == 5 then
				for i = 1, #pose.coat, 2 do
					local p = pose.coat[i]
					assert(p % 64 < 46 or math.floor(p / 64) > 36, "Victory sleeve over fist")
				end
			end
		end
	end
	-- Check actual sleeve and fist pixels against the bare-arm render.
	for key, points in { [3] = { 43, 40, 39, 37 }, [4] = { 44, 38, 46, 32 }, [5] = { 44, 39, 47, 34 } } do
		local bare = buffer.fromstring(paint("side", false, 1, false, 0, nil, 0, nil, nil, key))
		local worn = buffer.fromstring(paint("side", false, 1, true, 0, nil, 2, nil, nil, key))
		local arm = 4 * (64 * points[2] + points[1])
		local fist = 4 * (64 * points[4] + points[3])
		assert(buffer.readu32(worn, arm) ~= buffer.readu32(bare, arm), "Missing rifle sleeve " .. key)
		assert(buffer.readu32(worn, fist) == buffer.readu32(bare, fist), "Covered rifle fist " .. key)
	end
	local ctl = luau.load(outfit.Pickup.Source)()
	for i, ms in { 1, 141, 261, 386, 556, 791, 951 } do
		assert(ctl.victoryKey(ms / 1000) == i % 7)
	end
	local count = 0
	for _, weapon in (if rig.victoryStaff then { 0, 1, 2 } else { 1 }) do
		for mask = 0, 31 do
			local standing = paint("side", false, weapon, true, 0, nil, mask)
			for key = 1, 6 do
				local right = buffer.fromstring(paint("side", false, weapon, true, 0, nil, mask, nil, nil, key))
				local left = buffer.fromstring(paint("side", true, weapon, true, 0, nil, mask, nil, nil, key))
				for p = 0, 4095 do
					assert(buffer.readu32(right, p * 4) == buffer.readu32(left, (p + 63 - 2 * (p % 64)) * 4))
				end
				assert(buffer.readu32(right, 4 * (61 * 64 + 28)) ~= 0)
				if key == 1 or key == 6 then
					assert(buffer.readstring(right, 55 * 256, 9 * 256) == standing:sub(55 * 256 + 1), "Foot drift")
				end
			end
		end
		count += 384
	end
	print("PASS victory", count)
end
