local fs = require("@lune/fs")
local data = require("./Sprites")
local M = require("./Motion")
local poses = require("@lune/serde").decode("json", fs.readFile("anchors.json")).poses
local looks =
	{ {}, { coat = "jacket", hair = true }, { coat = "coat", boots = true, hair = true, cap = true, scarf = true } }
local results = {}
local function at(b, x, y)
	return buffer.readu32(b, 4 * ((y + 40) * 160 + x + 40))
end
for i = 1, 16 do
	local pose = poses[i]
	local foot = pose.feet[if pose.support == "screenLeft" then 1 else 2]
	local base = M.draw(data, i, {}, 0, false)
	for _, look in looks do
		look.gun = false
		local bare = M.draw(data, i, look, 0, false)
		assert(foot[2] == 76 and at(bare, foot[1], 76) ~= 0)
		for x = 0, 79 do
			assert(at(bare, x, 77) == 0)
		end
		look.gun = true
		for aim = 0, 7 do
			local b, p = M.draw(data, i, look, aim, true)
			local hand = pose.hands[if aim >= 3 and aim <= 5 then 1 else 2]
			assert(p.gx == hand[1] and p.gy == hand[2])
			assert(math.abs((p.mx - p.gx) ^ 2 + (p.my - p.gy) ^ 2 - 2404) < 1e-5)
			if aim == 0 then
				assert(p.mx == pose.muzzle[1] and p.my == pose.muzzle[2])
			end
			assert(at(base, p.gx, p.gy) ~= 0, "empty hand")
			assert(at(b, math.round(p.mx), math.round(p.my)) == 0xff79dfff)
			for y = 10, 38 do
				for x = 24, 55 do
					if at(bare, x, y) ~= 0 then
						assert(at(bare, x, y) == at(b, x, y), "face covered")
					end
				end
			end
			if look.coat == "coat" and i <= 8 then
				table.insert(results, buffer.tostring(b))
			end
		end
		look.gun = false
		local reset = M.draw(data, i, {}, 0, false)
		assert(buffer.tostring(base) == buffer.tostring(reset))
	end
end
fs.writeFile("aim.rgba", table.concat(results))
print("PASS 16 poses x 3 looks x 8 directions, support foot, face, muzzle, flash, reset")
