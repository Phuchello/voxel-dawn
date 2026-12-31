local run = game:GetService("RunService")
local player = game.Players.LocalPlayer
local rs = game.ReplicatedStorage
local remotes = require(rs.Shared.Remotes)
local policy = require(script.Parent.QualityPolicy)
local log = {}
local function report(msg)
	table.insert(log, msg)
	workspace:SetAttribute("Report63", table.concat(log, "\n"))
	print("[QA63]", msg)
end
return function()
	local labels, emitters = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
	local nc, ns, bad, swaps, maxRed = 0, 0, 0, 0, 0
	local shots, hits, crits, blasts, bursts, shown = 0, 0, 0, 0, 0, 0
	_G.qa63Spark = function(em)
		if not emitters[em] then
			ns += 1
			emitters[em] = true
		end
		bursts += 1
		if player:GetAttribute("ReduceFlashes") then
			maxRed = math.max(maxRed, em.LightEmission)
		end
	end
	_G.qa63Label = function(l, crit)
		if labels[l] == nil then
			nc += 1
		elseif labels[l] and not crit then
			swaps += 1
		end
		labels[l] = crit == true
		if
			not l.Parent.Enabled
			or l.TextTransparency ~= 0
			or (l.Text:sub(1, 4) == "CRIT") ~= (crit == true)
		then
			bad += 1
		end
		shown += 1
	end
	remotes.GetEvent("WeaponEffect").OnClientEvent:Connect(function(payload)
		if payload.ShooterUserId ~= player.UserId then
			return
		end
		shots += 1
		for _, s in payload.Shots do
			if s.HitModel and s.HitModel:GetAttribute("EnemyKind") == "Walker" and s.Damage > 0 then
				hits += 1
			end
			if s.IsCrit then
				crits += 1
			end
			if s.Effect == "Blast" then
				blasts += 1
			end
		end
	end)
	local function tier(value, reduce)
		_G.qa63Tier = value
		player:SetAttribute("ReduceFlashes", reduce)
		player:SetAttribute("ReduceShake", reduce)
		task.wait(0.18)
		assert(player:GetAttribute("VDGraphicsTier") == policy.levels[value].name, "tier")
	end
	local function decals(kind)
		local count = 0
		for _, part in workspace.VoxelDawnBossVFX:GetChildren() do
			if
				part.Name
				== (
					if kind == "Charge"
						then "FloorDecal_telegraph_charge_lane"
						else "FloorDecal_telegraph_ring_outer"
				)
			then
				local im = part:FindFirstChildWhichIsA("ImageLabel", true)
				if (im and im.Visible and im.ImageTransparency < 1) or part.Transparency < 1 then
					count += 1
				end
			end
		end
		return count
	end
	local function test()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		local c = player.Character or player.CharacterAdded:Wait()
		c:WaitForChild("VoxelDawnEquippedGun", 15)
		remotes.GetEvent("SelectFatebound"):FireServer("Blast", 2)
		local view = workspace.CurrentCamera.ViewportSize
		report(
			string.format(
				"%s %dx%d",
				if rs.QAControl.Value then "Control" else "Candidate",
				view.X,
				view.Y
			)
		)
		local deadline = os.clock() + 25
		repeat
			task.wait(0.1)
		until hits >= 1 or os.clock() > deadline
		assert(hits > 0, "no live Walker hit")
		task.wait(3)
		local vfx = workspace.VoxelDawnVFX
		for _, level in { 3, 1, 2, 3 } do
			tier(level, level ~= 3)
			local samples = {}
			local t, light, tracer = 0, 0, 0
			local s, h, e, l = shots, hits, bursts, shown
			local parts = vfx:GetChildren()
			while t < 6 do
				local dt = run.RenderStepped:Wait()
				t += dt
				table.insert(samples, dt)
				if vfx.MuzzleFlash.PointLight.Enabled then
					light += 1
				end
				for _, a in parts do
					if a.Name == "Tracer" and a.Transparency < 1 then
						tracer += 1
						break
					end
				end
			end
			local fps, _, p95 = policy.summary(samples)
			report(
				string.format(
					"%s fps=%.1f p95=%.2f shots=%d hits=%d labels=%d sparks=%d lightFrames=%d tracerFrames=%d",
					policy.levels[level].name,
					fps,
					p95,
					shots - s,
					hits - h,
					shown - l,
					bursts - e,
					light,
					tracer
				)
			)
		end
		report(
			string.format(
				"crit=%d blast=%d labels=%d unique=%d critToNormal=%d bad=%d bursts=%d emitters=%d reducedMax=%.2f",
				crits,
				blasts,
				shown,
				nc,
				swaps,
				bad,
				bursts,
				ns,
				maxRed
			)
		)
		for _, kind in { "Slam", "Charge", "Rain" } do
			tier(3, false)
			rs.QA63Signal:FireServer(kind)
			task.wait(0.46)
			local before = decals(kind)
			tier(1, true)
			task.wait(0.25)
			local after = decals(kind)
			task.wait(1.95)
			report(
				string.format(
					"%s high=%d lowReduced=%d residual=%d",
					kind,
					before,
					after,
					decals(kind)
				)
			)
		end
		report("DONE")
	end
	task.spawn(function()
		local ok, err = pcall(test)
		if not ok then
			report("ERROR " .. tostring(err))
		end
		_G.qa63Tier = nil
	end)
end
