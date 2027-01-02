local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local targets = { "BaseV2" }
if require("@lune/process").args[1] == "camp" then
	table.insert(targets, "EmberReach-BaseV2")
end
for _, name in targets do
	local place = roblox.deserializePlace(fs.readFile(name .. ".rbxl"))
	local scripts = place.StarterPlayer.StarterPlayerScripts
	local gallery = scripts.BaseV2
	luau.compile(gallery.Source)
	luau.compile(gallery.Rig.Source)
	assert(gallery.Rig.Source:find(fs.readFile("export/Rig.json"), 1, true))
	if name ~= "BaseV2" then
		assert(scripts.World:FindFirstChild("Marksman"))
		assert(not scripts.World.Source:find("QADrive"))
	end
	print("PASS", name, "gallery + rig")
end
