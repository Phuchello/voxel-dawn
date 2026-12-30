-- Studio-only load test. Do not publish this generated place.
local folder = workspace:WaitForChild("VoxelDawnPixelGhosts", 30)
assert(folder, "Sprite folder unavailable")
local gui = Instance.new("ScreenGui")
gui.Name = "StudioBenchmark"
gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.Size = UDim2.fromOffset(510, 32)
label.Position = UDim2.new(0.5, -255, 1, -180)
label.BackgroundColor3 = Color3.fromRGB(15, 20, 34)
label.TextColor3 = Color3.fromRGB(149, 250, 225)
label.Font = Enum.Font.Code
label.TextSize = 14
label.Parent = gui
local samples, elapsed = {}, 0
local function spriteCount()
	local walkers, boss = 0, 0
	for _, model in ipairs(folder:GetChildren()) do
		if model:FindFirstChild("PixelSpriteBB", true) then
			if model.Name == "SpriteAnchor_mob_walker" then
				walkers += 1
			end
			if model.Name == "SpriteAnchor_mob_boss_crimson_warden" then
				boss += 1
			end
		end
	end
	return walkers, boss
end
local deadline = os.clock() + 60
repeat
	if os.clock() > deadline then
		warn(label.Text)
		label.Text = "Sprite count timeout. Check Studio Output."
		return
	end
	task.wait(0.25)
	local walkers, boss = spriteCount()
	label.Text = string.format("STUDIO TEST  |  %d/50 Walker + %d/1 Boss", walkers, boss)
until walkers == 50 and boss == 1
task.wait(1)
while elapsed < 10 do
	local dt = game:GetService("RunService").RenderStepped:Wait()
	elapsed += dt
	table.insert(samples, 1000 * dt)
	if #samples % 15 == 0 then
		label.Text = string.format("50 Walker + Boss  |  %.1f / 10 s", elapsed)
	end
end
local walkers, boss = spriteCount()
if walkers ~= 50 or boss ~= 1 then
	label.Text = "Invalid sample, restart without firing"
	return
end
table.sort(samples)
label.Text = string.format(
	"51 sprites | %.1f FPS | p50 %.1f / p95 %.1f ms | %.0f MB",
	#samples / elapsed,
	samples[math.ceil(#samples * 0.5)],
	samples[math.ceil(#samples * 0.95)],
	game:GetService("Stats"):GetTotalMemoryUsageMb()
)
print(label.Text)
