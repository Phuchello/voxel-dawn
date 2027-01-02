local stride = require("./Stride")
local Vector2 = require("@lune/roblox").Vector2
local count = 0
for _, fps in { 30, 60, 120 } do
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local v = Vector2.new(math.cos(angle), math.sin(angle)) * 16
		for _, kind in { "Brake", "Turn", "Corner", "Reset" } do
			stride.reset()
			local function step(n, vel)
				return stride.step(n / fps, vel, 16)
			end
			for n = 0, fps - 1 do
				local phase, x, y, dust = step(n, v)
				assert(not dust)
				if n > fps * 0.3 then
					assert(phase == "Sprint" and x == math.round(v.X / 8) and y == 1)
				end
			end
			if kind == "Reset" then
				stride.reset()
			end
			local nextV = if kind == "Turn"
				then -v
				elseif kind == "Corner" then Vector2.new(-v.Y, v.X)
				else Vector2.zero
			local phase, _, dip, dust = step(fps, nextV)
			if kind == "Turn" or kind == "Brake" then
				assert(phase == kind and dip == 2 and dust:Dot(v) > 15)
			else
				assert(not dust and phase == (if kind == "Reset" then "Normal" else "Sprint"))
			end
			for n = fps + 1, fps * 2 do
				local state, _, _, again = step(n, nextV)
				assert(not again)
				if n > fps * 1.2 then
					assert(state == (if nextV.Magnitude > 0 then "Sprint" else "Normal"))
				end
			end
			count += 1
		end
		stride.reset()
		for n = 0, fps do
			local state, _, _, dust = stride.step(n / fps, if n % 2 == 0 then v else -v, 16)
			assert(not dust and state == "Normal")
		end
		stride.reset()
		for n = 0, fps do
			assert(stride.step(n / fps, v * 0.5, 16) == "Normal")
		end
	end
end
print("PASS", count)
return count
