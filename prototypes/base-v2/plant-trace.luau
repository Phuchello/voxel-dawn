-- Run on the Studio QA client with shoes and skirt on, rifle off.
-- Walk on flat terrain for 12 seconds. Read workspace:GetAttribute("FootLog").
-- Records time, root X/Z, frame, view, stance, raw sole X/Y, correction X/Y, matching pixels.
local p = game.Players.LocalPlayer
local g = p.PlayerGui.HeroWardrobe
local root = p.Character.HumanoidRootPart
local run = game:GetService("RunService")
local rig = require(p.PlayerScripts.World.Outfit.Data)
local img = g.Wardrobe.Preview.ImageContent.Object
assert(
	g:GetAttribute("shoes") and g:GetAttribute("skirt") and not g:GetAttribute("rifle"),
	"Enable shoes and skirt, disable rifle"
)
workspace:SetAttribute("FootLog", nil)
local time = 0
local data = {}
local c
c = run.RenderStepped:Connect(function(dt)
	if time == 0 and g:GetAttribute("Frame") == 17 then
		return
	end
	time += dt
	local pos = root.Position
	local f = g:GetAttribute("Frame")
	local v = g:GetAttribute("Facing")
	local k = g:GetAttribute("Plant") or ""
	local dx = g:GetAttribute("PlantX") or 0
	local dy = g:GetAttribute("PlantY") or 0
	local x, y, count = 0, -1, 0
	if k ~= "" then
		local view = (v == "left" or v == "right") and "side" or v
		for _, layer in rig.views[view][f] do
			if layer[1] == k .. "Shoe" then
				local s = layer[2]
				local b = img:ReadPixelsBuffer(Vector2.zero, Vector2.new(64, 64))
				local n = 0
				for i = 1, #s, 3 do
					for j = s[i], s[i] + s[i + 1] - 1 do
						local u = j % 64
						local a = math.floor(j / 64)
						if v == "left" then
							u = 63 - u
						end
						if a > y then
							y = a
							x = 0
							n = 0
							count = 0
						end
						if a == y then
							x += u
							n += 1
							if
								buffer.readu32(b, 4 * ((a + dy) * 64 + u + dx))
								== rig.palette[s[i + 2]]
							then
								count += 1
							end
						end
					end
				end
				x /= n
				break
			end
		end
	end
	table.insert(
		data,
		string.format(
			"%.4f,%.4f,%.4f,%d,%s,%s,%.2f,%d,%d,%d,%d",
			time,
			pos.X,
			pos.Z,
			f,
			v,
			k,
			x,
			y,
			dx,
			dy,
			count
		)
	)
	if time > 12 then
		workspace:SetAttribute("FootLog", table.concat(data, ";"))
	end
	if time > 12 then
		c:Disconnect()
	end
end)
