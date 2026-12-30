--!strict
-- Upload assets/sfx/*.wav to the experience owner and set the matching IDs here.
-- Two voices per weapon so rapid fire has a bounded tail.
local ids: { [string]: string } = { VoxelRifle = "", PixelShotgun = "" }
local voices: { [string]: { Sound } } = {}
local cursor: { [string]: number } = {}
return function(weapon: string)
	local id = ids[weapon]
	if not id or id == "" then
		return
	end
	if not voices[weapon] then
		local pool: { Sound } = {}
		for _ = 1, 2 do
			local sound = Instance.new("Sound")
			sound.Name = weapon .. "Shot"
			sound.SoundId = id
			sound.Volume = 0.32
			sound.Parent = game:GetService("SoundService")
			table.insert(pool, sound)
		end
		voices[weapon] = pool
		cursor[weapon] = 0
	end
	local index = cursor[weapon] % 2 + 1
	cursor[weapon] = index
	local sound = voices[weapon][index]
	sound:Stop()
	sound:Play()
end
