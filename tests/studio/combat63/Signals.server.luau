assert(game:GetService("RunService"):IsStudio())
local rs = game.ReplicatedStorage
local remotes = require(rs.Shared.Remotes)
local signal = Instance.new("RemoteEvent")
signal.Name = "QA63Signal"
signal.OnServerEvent:Connect(function(p, kind)
	if
		#game.Players:GetPlayers() ~= 1 or (kind ~= "Slam" and kind ~= "Rain" and kind ~= "Charge")
	then
		return
	end
	local pos = p.Character.HumanoidRootPart.Position
	remotes.GetEvent("BossTelegraph"):FireClient(p, {
		AttackType = kind,
		ServerTime = workspace:GetServerTimeNow(),
		Center = pos,
		Radius = 6,
		Duration = 1.8,
		Origin = pos + Vector3.new(0, 0, -10),
		Direction = Vector3.zAxis,
		Length = 20,
		Width = 5,
		CapRadius = 2.5,
		Positions = { pos + Vector3.new(-6, 0, 0), pos + Vector3.new(6, 0, 0) },
		Stagger = 0.1,
	})
end)
signal.Parent = rs
