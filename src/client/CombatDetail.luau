--!strict
local player = game:GetService("Players").LocalPlayer
local Policy = require(script.Parent.QualityPolicy)
local Detail = {}
local profile = Policy.levels[2]

local function refresh()
	local tier = player:GetAttribute("VDGraphicsTier")
	profile = Policy.levels[2]
	for _, level in Policy.levels do
		if level.name == tier then
			profile = level
			break
		end
	end
end
player:GetAttributeChangedSignal("VDGraphicsTier"):Connect(refresh)
refresh()

function Detail.current()
	return profile
end

-- Hit and death share a 50 ms gate. Fourteen slots cover the longest
-- particle lifetime (550 ms) with room for timing jitter.
type Slot = { anchor: Part, emitter: ParticleEmitter }
local slots: { Slot } = {}
local cursor = 0
local lastBurst = -math.huge

local function createSlot(folder: Folder): Slot
	local anchor = Instance.new("Part")
	anchor.Name = "MobSpark"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Rate = 0
	emitter.Parent = anchor
	anchor.Parent = folder
	return { anchor = anchor, emitter = emitter }
end

function Detail.spark(
	folder: Folder,
	now: number,
	pos: Vector3,
	runner: boolean,
	death: boolean,
	reduce: boolean
)
	if profile.name == "Low" or now - lastBurst < 0.05 then
		return
	end
	lastBurst = now
	cursor = cursor % 14 + 1
	local slot = slots[cursor]
	if not slot or slot.anchor.Parent ~= folder then
		slot = createSlot(folder)
		slots[cursor] = slot
	end
	local em = slot.emitter
	em:Clear()
	slot.anchor.Position = Vector3.new(pos.X, if death then 2 else 2.3, pos.Z)
	if death then
		em.Color = if runner
			then ColorSequence.new(Color3.fromRGB(224, 232, 248), Color3.fromRGB(232, 46, 72))
			else ColorSequence.new(Color3.fromRGB(255, 224, 122), Color3.fromRGB(214, 148, 56))
		em.Lifetime = NumberRange.new(0.28, 0.55)
		em.Speed = NumberRange.new(2.2, 5.2)
		em.SpreadAngle = Vector2.new(85, 85)
		em.Acceleration = Vector3.new(0, 4, 0)
	else
		em.Color = if runner
			then ColorSequence.new(Color3.fromRGB(255, 240, 224), Color3.fromRGB(232, 58, 82))
			else ColorSequence.new(Color3.fromRGB(255, 232, 162), Color3.fromRGB(232, 152, 58))
		em.Lifetime = NumberRange.new(0.16, 0.30)
		em.Speed = NumberRange.new(3.5, 7)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Acceleration = Vector3.zero
	end
	em.Size = NumberSequence.new(if death then 0.42 else 0.36, 0)
	em.LightEmission = if reduce then 0.45 elseif death then 0.72 else 0.80
	em:Emit(math.round((if death then 7 else 4) * profile.particles))
end

return table.freeze(Detail)
