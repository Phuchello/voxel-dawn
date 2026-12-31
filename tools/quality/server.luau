assert(game:GetService("RunService"):IsStudio(), "Studio QA only")
local folder = DummyTargetService.GetEnemiesFolder()
local started = false
Remotes.GetEvent("CombatClientReady").OnServerEvent:Connect(function(player)
	if started then
		return
	end
	started = true
	local character = assert(player.Character)
	local shield = Instance.new("ForceField")
	shield.Visible = false
	shield.Parent = character
	character:PivotTo(CFrame.new(0, 5, 0))
	for _, n in ipairs({ 10, 30, 50, 100 }) do
		DummyTargetService.ClearAll()
		for i = 1, n do
			local angle = i * 2.39996
			local radius = 10 + 20 * math.sqrt(i / n)
			local point = Vector3.new(math.sin(angle) * radius, 1, math.cos(angle) * radius)
			local id = assert(DummyTargetService.SpawnEnemy("Walker", { SpawnPos = point }))
			DummyTargetService.SetEnemyInvulnerable(id, true)
		end
		folder:SetAttribute("BenchCount", n)
		task.wait(15)
	end
	folder:SetAttribute("BenchCount", 0)
	DummyTargetService.ClearAll()
end)
