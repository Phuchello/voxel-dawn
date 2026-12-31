--!strict
local Policy = require(script.Parent.QualityPolicy)
local RunService = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local state = Policy.new()
local Quality = {}
function Quality.current()
	return Policy.levels[state.level]
end
function Quality.Init()
	player:SetAttribute("VDGraphicsTier", Quality.current().name)
	RunService.RenderStepped:Connect(function(dt)
		local old = state.level
		Policy.sample(state, dt)
		if state.level ~= old then
			player:SetAttribute("VDGraphicsTier", Quality.current().name)
		end
	end)
end
return Quality
