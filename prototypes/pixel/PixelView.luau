local function start()
	local P = game:GetService("Players")
	local me = P.LocalPlayer
	local run = game:GetService("RunService")
	local input = game:GetService("UserInputService")

	local gui = Instance.new("ScreenGui")
	gui.Name = "PixelStudy"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -2
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = me:WaitForChild("PlayerGui")
	local sprites = require(script.Parent.PixelArt)
	local palette = sprites.palette
	local stage, arena, deck, oldMaterial, oldColor = require(script.Parent.PixelFloor)()
	local function box(parent, x, y, w, h, col, z)
		local a = Instance.new("Frame")
		a.BorderSizePixel = 0
		a.Position = UDim2.fromOffset(x, y)
		a.Size = UDim2.fromOffset(w, h)
		a.BackgroundColor3 = col
		a.ZIndex = z or 1
		a.Parent = parent
		return a
	end

	-- Run-length encode each pose once. Reuse the same rectangles when turning.
	local cache = {}
	local function pose(kind, face)
		local id = kind .. face
		if cache[id] then
			return cache[id]
		end
		local frame = { runs = {}, w = 0, h = 0 }
		for row in sprites[kind][face]:gmatch("[^\r\n]+") do
			local y = frame.h
			frame.h += 1
			frame.w = math.max(frame.w, #row)
			local x = 1
			while x <= #row do
				local key = row:sub(x, x)
				local last = x
				while row:sub(last + 1, last + 1) == key do
					last += 1
				end
				if key ~= "." then
					local color = palette[key]
					if kind == "Runner" then
						color = ({ g = palette.t, h = palette.y, f = palette.o, v = palette.r })[key]
							or color
					end
					local eye = kind == "CrimsonWarden" and y == 8 and key == "y"
					local bulb = kind == "Beacon" and (key == "y" or key == "t" or key == "w")
					table.insert(frame.runs, {
						x = x - 1,
						y = y,
						w = last - x + 1,
						color = assert(color, "Unknown palette key " .. key),
						eye = eye,
						bulb = bulb,
					})
				end
				x = last + 1
			end
		end
		cache[id] = frame
		return frame
	end
	local function paint(e, face, step, flash, phase, lit)
		if
			e.face == face
			and e.step == step
			and e.flash == flash
			and e.phase == phase
			and e.lit == lit
		then
			return
		end
		e.face, e.step, e.flash, e.phase, e.lit = face, step, flash, phase, lit
		local data = pose(e.kind, face)
		for i, r in ipairs(data.runs) do
			local pix = e.parts[i]
			if not pix then
				pix = box(e.sprite, 0, 0, 1, 1, palette.k)
				e.parts[i] = pix
			end
			local lift = 0
			if step ~= 0 and r.y >= data.h - 3 and ((r.x < data.w / 2) == (step == 1)) then
				lift = 1
			end
			pix.Position = UDim2.fromOffset(r.x, r.y - lift)
			pix.Size = UDim2.fromOffset(r.w, 1)
			pix.Visible = true
			if r.eye then
				pix.BackgroundColor3 = phase and palette.y or palette.p
			elseif r.bulb and not lit then
				pix.BackgroundColor3 = palette.l
			else
				pix.BackgroundColor3 = flash and palette.w or r.color
			end
		end
		for i = #data.runs + 1, #e.parts do
			e.parts[i].Visible = false
		end
	end
	local function setup(e, parent)
		local f = pose(e.kind, "south")
		e.w, e.h = f.w, f.h
		e.sprite = box(parent, 0, 0, f.w, f.h, palette.k, 3)
		e.sprite.BackgroundTransparency = 1
		e.sprite.AnchorPoint = Vector2.new(0.5, 0.5)
		e.parts = {}
		paint(e, "south", 0, false, false, false)
	end
	local entries = {}
	local pixel = true
	-- A live Part can lose its Luau wrapper when it is only a weak key.
	-- Keep its original modifier until it leaves the world (including respawns).
	local hidden = {}
	workspace.DescendantRemoving:Connect(function(part)
		local saved = hidden[part]
		if saved ~= nil then
			hidden[part] = nil
			part.LocalTransparencyModifier = saved
		end
	end)
	local function hide(part)
		if part:IsA("BasePart") and hidden[part] == nil then
			hidden[part] = part.LocalTransparencyModifier
			if pixel then
				part.LocalTransparencyModifier = 1
			end
		end
	end
	-- In the combined preview, PR #17 owns enemies and Beacons.
	local atlasMode = script.Parent:FindFirstChild("StudioAtlasPreview") ~= nil
	local function add(model, root, kind)
		if atlasMode and kind ~= "Hero" and kind ~= "Crate" then
			return
		end
		if not root or entries[model] or not sprites[kind] then
			return
		end
		local e = {
			model = model,
			root = root,
			kind = kind,
			hero = kind == "Hero",
			crate = kind == "Crate",
			boss = kind == "CrimsonWarden",
		}
		entries[model] = e
		if kind == "Beacon" then
			e.beacon = true
			hide(root)
			hide(model.BeaconLamp)
		elseif e.crate then
			hide(root)
		else
			for _, p in ipairs(model:GetDescendants()) do
				hide(p)
			end
			e.conn = model.DescendantAdded:Connect(hide)
		end
		local frame = box(gui, 0, 0, 1, 1, palette.k)
		frame.BackgroundTransparency = 1
		e.frame = frame
		e.scale = Instance.new("UIScale")
		e.scale.Parent = frame
		setup(e, frame)
		local w, h = e.w, e.h
		e.shadow = box(frame, -math.floor(w * 0.44), 0, math.floor(w * 0.88), 2, palette.k, 1)
		e.shadow.BackgroundTransparency = 0.2
		if e.hero then
			local gun = { kind = "Gun" }
			setup(gun, frame)
			e.gun = gun.sprite
		elseif not e.crate and not e.beacon then
			e.hp = root:FindFirstChild("HpBar")
			if e.hp then
				e.hp.Enabled = not pixel and not e.boss
			end
			if not e.boss then
				local back = box(frame, -6, -h - 3, 12, 2, palette.k, 4)
				back.Visible = false
				e.bar = box(back, 0, 0, 12, 1, palette.g)
			end
			e.last = model:GetAttribute("HP")
		end
	end
	local function watchPad(pad)
		if not pad.Name:match("^BeaconPad_") then
			return
		end
		local base = pad:WaitForChild("Pedestal", 10)
		if base and pad:WaitForChild("BeaconLamp", 10) and pad.Parent then
			add(pad, base, "Beacon")
		end
	end
	task.spawn(function()
		local pads = workspace:WaitForChild("VoxelDawnBeacons")
		pads.ChildAdded:Connect(watchPad)
		for _, pad in ipairs(pads:GetChildren()) do
			task.spawn(watchPad, pad)
		end
	end)
	for _, a in ipairs(arena:GetChildren()) do
		if a.Name:match("^CoverCrate_") then
			add(a, a, "Crate")
		elseif
			a.Name:match("^CoverCrateTrim")
			or a.Name:match("^GridLine")
			or a.Name == "ArenaSpawn"
		then
			hide(a)
		end
	end
	local mobs = workspace:WaitForChild("VoxelDawnEnemies")
	local function mob(a)
		if not a:IsA("Model") then
			return
		end
		local r = a.PrimaryPart or a:FindFirstChild("Root") or a:WaitForChild("Root", 5)
		if r then
			add(a, r, a:GetAttribute("EnemyKind"))
		end
	end
	for _, a in ipairs(mobs:GetChildren()) do
		task.spawn(mob, a)
	end
	mobs.ChildAdded:Connect(function(a)
		task.defer(mob, a)
	end)
	local function hook(p)
		local function spawn(c)
			local r = c:WaitForChild("HumanoidRootPart", 10)
			if r and c.Parent then
				add(c, r, "Hero")
			end
		end
		p.CharacterAdded:Connect(spawn)
		if p.Character then
			task.spawn(spawn, p.Character)
		end
	end
	for _, p in ipairs(P:GetPlayers()) do
		hook(p)
	end
	P.PlayerAdded:Connect(hook)
	local function aim(e, camera, frame, dir, scale)
		local muzzle = e.muzzle
		if not muzzle or not muzzle:IsDescendantOf(e.model) then
			local gun = e.model:FindFirstChild("VoxelDawnEquippedGun")
			muzzle = gun and gun:FindFirstChild("Muzzle", true)
			e.muzzle = muzzle
		end
		local origin = camera:WorldToViewportPoint(e.root.Position)
		local target = camera:WorldToViewportPoint(e.root.Position + dir * 6)
		local angle = math.atan2(target.Y - origin.Y, target.X - origin.X)
		-- Project the actual barrel end. The 16 by 6 sprite rotates about its centre.
		local tip = if muzzle and muzzle:IsA("BasePart")
			then camera:WorldToViewportPoint(muzzle.Position)
			else target
		e.gun.Rotation = math.deg(angle)
		e.gun.Position = UDim2.fromOffset(
			(tip.X - frame.Position.X.Offset) / scale - math.cos(angle) * 8,
			(tip.Y - frame.Position.Y.Offset) / scale - math.sin(angle) * 8
		)
		-- Keep the barrel tip on Muzzle, but draw behind the face when aiming up.
		e.gun.ZIndex = dir.Z < -0.08 and 2 or 5
	end
	local originalStroke = {}
	local function toggle(on)
		local hud = me.PlayerGui:FindFirstChild("VoxelDawnHUD")
		if hud then
			for _, v in ipairs(hud:GetDescendants()) do
				if v:IsA("UIStroke") and v.Parent:IsA("TextButton") then
					originalStroke[v] = originalStroke[v] or v.ApplyStrokeMode
					v.ApplyStrokeMode = if on
						then Enum.ApplyStrokeMode.Border
						else originalStroke[v]
				elseif v:IsA("UICorner") then
					if not v:GetAttribute("SavedRadius") then
						v:SetAttribute("SavedRadius", v.CornerRadius)
					end
					v.CornerRadius = on and UDim.new(0, 0) or v:GetAttribute("SavedRadius")
				elseif v:IsA("TextButton") or v:IsA("TextLabel") then
					if not v:GetAttribute("SavedFont") then
						v:SetAttribute("SavedFont", v.Font.Name)
					end
					v.Font = on and Enum.Font.Arcade or Enum.Font[v:GetAttribute("SavedFont")]
				end
			end
		end
		pixel = on
		me:SetAttribute("PixelView", on)
		gui.Enabled = on
		stage.Parent = on and workspace or nil
		deck.Material = on and Enum.Material.Neon or oldMaterial
		deck.Color = on and Color3.fromHex("1c1933") or oldColor
		for a, value in pairs(hidden) do
			if a.Parent then
				a.LocalTransparencyModifier = on and 1 or value
			else
				hidden[a] = nil
			end
		end
		for _, e in pairs(entries) do
			if e.hp then
				e.hp.Enabled = not on and not e.boss
			end
		end
	end
	toggle(true)
	input.InputBegan:Connect(function(key, processed)
		if not atlasMode and not processed and key.KeyCode == Enum.KeyCode.V then
			toggle(not pixel)
		end
	end)
	run:BindToRenderStep("PixelStudy", Enum.RenderPriority.Last.Value, function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local view = camera.ViewportSize
		local unit = view.Y / 46
		local now = time()
		for model, e in pairs(entries) do
			if not model.Parent or not e.root.Parent then
				e.frame:Destroy()
				if e.conn then
					e.conn:Disconnect()
				end
				entries[model] = nil
			elseif pixel then
				local pos = e.root.Position
				local screen = camera:WorldToViewportPoint(Vector3.new(pos.X, 1, pos.Z))
				local frame = e.frame
				frame.Visible = screen.Z > 0
					and screen.X > -130
					and screen.X < view.X + 130
					and screen.Y > -150
					and screen.Y < view.Y + 220
				if not frame.Visible then
					continue
				end
				local factor = e.boss and 0.40 or e.beacon and 0.32 or e.hero and 0.27 or 0.23
				local scale = math.max(2, math.round(unit * factor))
				if e.crate then
					scale = unit * 5.5 / 16
				end
				e.scale.Scale = scale
				local y = math.round(screen.Y + (e.crate and scale * 6 or 0))
				frame.Position = UDim2.fromOffset(math.round(screen.X), y)
				frame.ZIndex = math.clamp(math.floor(screen.Y) + 200, 1, 10000)
				if e.crate or e.beacon then
					e.sprite.Position = UDim2.fromOffset(0, -e.h / 2)
					if e.beacon then
						paint(
							e,
							"south",
							0,
							false,
							false,
							model.BeaconLamp.Material == Enum.Material.Neon
						)
					end
					continue
				end
				local dir = e.root.CFrame.LookVector
				local face
				if math.abs(dir.X) > math.abs(dir.Z) then
					face = if dir.X > 0 then "east" else "west"
				else
					face = if dir.Z > 0 then "south" else "north"
				end
				-- Anchored enemies update at the server tick rate. Bridge gaps between ticks.
				if e.previous and (pos - e.previous).Magnitude > 0.005 then
					e.walkUntil = now + 0.11
				end
				e.previous = pos
				local walk = now < (e.walkUntil or 0)
				local beat = math.floor(now * (e.kind == "Runner" and 15 or 10)) % 4
				local step = if not walk or beat % 2 == 1 then 0 elseif beat == 0 then 1 else -1
				e.sprite.Position = UDim2.fromOffset(0, -e.h / 2 - math.abs(step))
				local phase = false
				if e.hero then
					aim(e, camera, frame, dir, scale)
				else
					local hp = model:GetAttribute("HP") or 0
					local max = model:GetAttribute("MaxHP") or 1
					phase = hp <= max / 2
					if e.last ~= hp then
						if e.last and hp < e.last then
							e.untilFlash = now + 0.075
						end
						e.last = hp
					end
					if e.bar and e.displayed ~= hp then
						e.bar.Parent.Visible = hp < max
						e.bar.Size = UDim2.fromOffset(math.ceil(12 * hp / max), 1)
						e.displayed = hp
					end
				end
				paint(e, face, step, now < (e.untilFlash or 0), phase, false)
			end
		end
	end)
end
return { start = start }
