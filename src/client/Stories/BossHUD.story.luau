--!nocheck
-- Flipbook 2.9.0 UI Story for Voxel Dawn BossHUD (Modern Pixel RPG).
-- Open Flipbook inside Roblox Studio to preview & tweak every BossHUD state interactively!

local BossHUD = require(script.Parent.Parent.BossHUD)

return {
	name = "BossHUD (Modern Pixel RPG)",
	summary = "Preview bottom-center Boss HP bar, Phase 2 crimson-gold shift, Intro banner, and Dawn Reclaimed card.",
	controls = {
		Phase = 1,
		HpPercent = 76,
		ShowIntro = false,
		ShowDawn = false,
		ReduceFlashes = true,
	},
	story = function(props)
		local target = props.target or props
		local controls = props.controls
			or {
				Phase = 1,
				HpPercent = 76,
				ShowIntro = false,
				ShowDawn = false,
				ReduceFlashes = true,
			}

		local bg = Instance.new("Frame")
		bg.Name = "StoryStage"
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(28, 33, 48)
		bg.BorderSizePixel = 0
		bg.Parent = target

		local hud = BossHUD.Mount(bg)
		local maxHp = 2400
		local hp = math.floor(maxHp * math.clamp(controls.HpPercent / 100, 0, 1))

		if controls.ShowIntro then
			hud.SetIntroVisible(true, 0.72, controls.ReduceFlashes)
			hud.SetBossState({ Active = false })
		else
			hud.SetIntroVisible(false)
			hud.SetBossState({
				Active = true,
				IntroActive = false,
				Name = "CRIMSON WARDEN",
				HP = hp,
				MaxHP = maxHp,
				Phase = if controls.Phase >= 2 then 2 else 1,
			})
		end
		hud.SetDawnVisible(controls.ShowDawn == true)

		return function()
			hud.Destroy()
			bg:Destroy()
		end
	end,
}
