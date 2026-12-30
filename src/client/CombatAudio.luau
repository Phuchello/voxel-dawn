--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundConfig = require(ReplicatedStorage.Shared.Config.SoundConfig)

local CombatAudio = {}

local rng = Random.new()
local soundFolder: Folder? = nil
local actionEpoch = 0
local bossDefeatEndsAt = 0
local victoryToken = 0

local function playCue(cueName: string)
	local def = SoundConfig[cueName]
	if not def or not soundFolder then
		return
	end
	if not string.match(def.AssetId, "^rbxassetid://[1-9]%d*$") then
		return
	end

	local sound = Instance.new("Sound")
	sound.Name = cueName
	sound.SoundId = def.AssetId
	sound.Volume = def.Volume
	sound.PlaybackSpeed = rng:NextNumber(def.PitchMin, def.PitchMax)
	sound.Parent = soundFolder
	sound:Play()
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	task.delay(6, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

function CombatAudio.Init()
	local existing = SoundService:FindFirstChild("VoxelDawnSFX")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelDawnSFX"
	folder.Parent = SoundService
	soundFolder = folder

	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			local epoch = actionEpoch
			playCue("sfx_boss_drum_intro")
			local startedAt = state.IntroStartedAt or Workspace:GetServerTimeNow()
			local slamDelay = math.max(0, startedAt + 0.42 - Workspace:GetServerTimeNow())
			task.delay(slamDelay, function()
				if actionEpoch == epoch then
					playCue("sfx_boss_pillar_slam")
				end
			end)
		end
	end)

	Remotes.GetEvent("BossTelegraph").OnClientEvent:Connect(function(payload: any)
		local atk = payload.AttackType
		local startedAt = payload.ServerTime or Workspace:GetServerTimeNow()
		local epoch = actionEpoch

		if atk == "Slam" then
			local waitSec =
				math.max(0, startedAt + (payload.Duration or 1.1) - Workspace:GetServerTimeNow())
			task.delay(waitSec, function()
				if actionEpoch == epoch then
					playCue("sfx_boss_slam")
				end
			end)
		elseif atk == "Charge" then
			local waitSec =
				math.max(0, startedAt + (payload.Duration or 0.9) - Workspace:GetServerTimeNow())
			task.delay(waitSec, function()
				if actionEpoch == epoch then
					playCue("sfx_boss_scythe_charge")
				end
			end)
		elseif atk == "Rain" then
			local positions = payload.Positions
			local stagger = payload.Stagger or 0.18
			local dur = payload.Duration or 1.05
			if typeof(positions) == "table" then
				for i = 1, #positions do
					local waitSec = math.max(
						0,
						startedAt + dur + (i - 1) * stagger - Workspace:GetServerTimeNow()
					)
					task.delay(waitSec, function()
						if actionEpoch == epoch then
							playCue("sfx_boss_rain_burst")
						end
					end)
				end
			end
		elseif atk == "PhaseShift" then
			playCue("sfx_boss_phase2_crack")
		elseif atk == "BossDefeat" then
			actionEpoch += 1
			bossDefeatEndsAt = Workspace:GetServerTimeNow() + (payload.Duration or 1.30)
			playCue("sfx_boss_defeat")
		end
	end)

	Remotes.GetEvent("BeaconNotice").OnClientEvent:Connect(function()
		playCue("sfx_beacon_on")
	end)

	Remotes.GetEvent("EnemyBatchUpdate").OnClientEvent:Connect(function(kind: any)
		if typeof(kind) == "string" and kind ~= "CrimsonWarden" then
			playCue("sfx_zombie_death")
		end
	end)

	Remotes.GetEvent("WaveStateChanged").OnClientEvent:Connect(function(waveState: any)
		if waveState.Phase == "Victory" then
			victoryToken += 1
			local myToken = victoryToken
			local waitLeft = math.max(0, bossDefeatEndsAt - Workspace:GetServerTimeNow())
			task.delay(waitLeft, function()
				if victoryToken == myToken then
					playCue("sfx_dawn_reclaimed")
				end
			end)
		elseif waveState.Phase == "GameOver" or waveState.Phase == "Intermission" then
			actionEpoch += 1
			victoryToken += 1
			bossDefeatEndsAt = 0
		end
	end)
end

return table.freeze(CombatAudio)
