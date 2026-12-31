local fs = require("@lune/fs")
local r = require("@lune/roblox")
local l = require("@lune/luau")
local test = r.deserializePlace(fs.readFile("Marksman-Run.rbxl")).StarterPlayer.StarterPlayerScripts.Test
l.compile(test.Source)
local packed = l.load(
	test.Sprites.Source,
	{ environment = {
		script = test.Sprites,
		require = function(m)
			return l.load(m.Source)()
		end,
	} }
)()
local M = l.load(test.Motion.Source)()
local expected = fs.readFile("aim.rgba")
local k = 1
for i = 1, 8 do
	for aim = 0, 7 do
		local b = M.draw(
			packed,
			i,
			{ coat = "coat", hair = true, cap = true, boots = true, scarf = true, gun = true },
			aim,
			true
		)
		assert(buffer.tostring(b) == expected:sub(k, k + 102399))
		k += 102400
	end
end
print("PASS rebuilt Studio data and 64 aim samples")
