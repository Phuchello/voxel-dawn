-- Studio-only pair preview. No changes to the characters or health.
local rescue = {}
local startTime, board, helperTexture
local helperPixels = buffer.create(16384)

function rescue.pose(ms)
	if ms < 0 or ms >= 2560 then
		return nil
	end
	if ms < 1160 then
		local helper = if ms < 720 then 7 elseif ms < 840 then 5 elseif ms < 960 then 4 elseif ms < 1060 then 3 else 1
		return "down", math.min(6, 1 + math.floor(ms / 120)), helper, 32
	end
	-- Hold the clean seventh cell through the last beat and the standing pause.
	local n = math.min(7, 1 + math.floor((ms - 1160) / 100))
	-- Hold the reaching arm until the other hero has planted a foot.
	return "rise", n, if n == 4 then 3 else n, ({ 32, 29, 29, 29, 30, 32, 33 })[n]
end

local helping = false
function rescue.start(asHelper)
	if not startTime then
		startTime = os.clock()
		helping = asHelper == true
	end
end
function rescue.cancel()
	startTime = nil
	if board then
		board.Enabled = false
	end
end
-- Weapon stages 1/2 lower the item, 3 is the normal carry pose.
-- Both actors have free hands throughout the lift.
function rescue.sample(ms, helper, armed)
	local phase, n, h, gap = rescue.pose(ms)
	if not phase then
		return nil
	end
	local stage = 0
	if armed then
		local lower = if helper then 480 else 0
		if ms < lower then
			stage = 3
		elseif ms < lower + 60 then
			stage = 1
		elseif ms < lower + 120 then
			stage = 2
		elseif ms >= 1960 then
			stage = if ms < 2020 then 2 elseif ms < 2080 then 1 else 3
		end
		-- Leave room for the muzzle until the item is put away.
		gap += math.clamp(math.floor((lower + 420 - ms) / 25), 0, 12)
		gap += math.clamp(math.floor((ms - 1660) / 25), 0, 12)
	end
	return { phase = phase, n = n, h = h, gap = gap, helper = helper, stage = stage }
end

function rescue.step(now, allowed, armed)
	if not startTime then
		return nil
	end
	local frame = rescue.sample((now - startTime) * 1000, helping, armed)
	if not allowed or not frame then
		rescue.cancel()
		return nil
	end
	return frame
end

local function stamp(buf, layer, mirror)
	for i = 1, #layer, 2 do
		local p = layer[i]
		if mirror then
			p += 63 - 2 * (p % 64)
		end
		buffer.writeu32(buf, 4 * p, layer[i + 1])
	end
end

function rescue.draw(buf, rig, frame, states, mirror, partner)
	buffer.fill(buf, 0, 0)
	local helper = frame.helper ~= partner
	local key = if helper then "help" else frame.phase
	local n = if helper then frame.h else frame.n
	local wear = rig.rescueWear[key][n]
	if states.pack then
		stamp(buf, wear.pack, mirror)
	end
	stamp(buf, rig.rescue[key][n], mirror)
	for _, name in { "shoes", "skirt", "coat", "hair" } do
		if states[name] then
			stamp(buf, wear[name], mirror)
		end
	end
end

function rescue.carry(rig, frame, states)
	if frame.stage == 3 then
		return if states.staff then rig.magic.banks[19].stages[5] else nil
	end
	return rig.swap.side[if states.staff then "staff" else "rifle"][frame.stage]
end

function rescue.partner(im, frame, rig, states, left)
	local main = im.Parent
	if not board or not board.Parent then
		board = Instance.new("BillboardGui")
		board.Name = "RescuePartnerQA"
		board.Enabled = false
		board.LightInfluence = 0
		helperTexture = helperTexture
			or assert(game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(64, 64) }))
		local partner = Instance.new("ImageLabel")
		partner.Size = UDim2.fromScale(1, 1)
		partner.BackgroundTransparency = 1
		partner.ResampleMode = Enum.ResamplerMode.Pixelated
		partner.ImageContent = Content.fromObject(helperTexture)
		partner.Parent = board
		board.Parent = main.Adornee
	end
	board.Adornee = main.Adornee
	board.Parent = main.Adornee
	board.AlwaysOnTop = main.AlwaysOnTop
	board.Size = main.Size
	board.SizeOffset = main.SizeOffset + Vector2.new((if left then -1 else 1) * frame.gap / 64, 0)
	rescue.draw(helperPixels, rig, frame, states, not left, true)
	helperTexture:WritePixelsBuffer(Vector2.zero, Vector2.new(64, 64), helperPixels)
	board.Enabled = true
end
return rescue
