local stats = game:GetService("Stats")
local policy = require(script.QualityPolicy)
local assets = require(script.PixelSpriteAssets)
local folder = workspace:WaitForChild("VoxelDawnEnemies")
local gui = Instance.new("ScreenGui")
gui.Name = "StudioQualityBenchmark"
gui.Parent = player:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.BackgroundTransparency = 0.2
label.BackgroundColor3 = Color3.fromRGB(10, 16, 26)
label.TextColor3 = Color3.fromRGB(255, 210, 130)
label.TextSize = 14
label.Font = Enum.Font.Code
label.Size = UDim2.new(1, 0, 0, 112)
label.Position = UDim2.fromScale(0, 0.55)
label.Text = "STUDIO QA / Loading"
label.Parent = gui
local lines = {}
local stage = -1
local frames = {}
local elapsed = 0
local valid = true
local sim, rx, tx, readings = 0, 0, 0, 0
local nextSample = 0
local done = false
local conn
conn = game:GetService("RunService").RenderStepped:Connect(function(dt)
	local n = folder:GetAttribute("BenchCount")
	if not n then
		return
	end
	if n ~= stage then
		if stage > 0 and not done then
			warn("[VDQA] incomplete stage", stage)
		end
		stage = n
		frames = {}
		elapsed, sim, rx, tx, readings, nextSample = 0, 0, 0, 0, 0, 4
		valid = true
		done = false
		if n == 0 then
			conn:Disconnect()
			label.Text = "COMPLETE\n" .. table.concat(lines, "\n")
			return
		end
		label.Text = "WARMUP / " .. n .. " Walkers\n" .. table.concat(lines, "\n")
	end
	if done then
		return
	end
	elapsed += dt
	if elapsed < 4 then
		return
	end
	table.insert(frames, dt)
	if elapsed >= nextSample then
		nextSample = elapsed + 0.5
		valid = valid
			and folder:GetAttribute("AliveCount") == n
			and assets.ready("atlas_walker_nightfiend.png")
		sim += folder:GetAttribute("SimStepMs") or 0
		rx += stats.DataReceiveKbps
		tx += stats.DataSendKbps
		readings += 1
	end
	if elapsed >= 13 then
		done = true
		local fps, ms, p95 = policy.summary(frames)
		local line = string.format(
			"%d %s %.1f FPS / %.1f ms / P95 %.1f / %.0f MB / AI %.2f ms / RX %.1f TX %.1f Kbps%s",
			n,
			player:GetAttribute("VDGraphicsTier"),
			fps,
			ms,
			p95,
			stats:GetTotalMemoryUsageMb(),
			sim / readings,
			rx / readings,
			tx / readings,
			if valid and #frames >= 10 and readings >= 12 then "" else " INVALID"
		)
		print("[VDQA]", line)
		table.insert(lines, line)
		label.Text = table.concat(lines, "\n")
	end
end)
Remotes.GetEvent("CombatClientReady"):FireServer()
