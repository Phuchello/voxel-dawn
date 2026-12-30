--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SoundConfig = require(ReplicatedStorage.Shared.Config.SoundConfig)

local CombatAudio = {}

local rng = Random.new()
local soundFolder: Folder? = nil
local musicFolder: Folder? = nil
local currentBgm: Sound? = nil
local currentBgmKey: string? = nil
local actionEpoch = 0
local bossDefeatEndsAt = 0
local victoryToken = 0

local function playCue(cueName: string)
	local def = SoundConfig.Sfx[cueName]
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

local function crossfadeMusic(bgmKey: string, fadeSeconds: number?)
	if not musicFolder or currentBgmKey == bgmKey then
		return
	end
	local def = SoundConfig.Music[bgmKey]
	if not def or not string.match(def.AssetId, "^rbxassetid://[1-9]%d*$") then
		return
	end
	local fade = fadeSeconds or 1.4
	local prev = currentBgm
	if prev then
		local outTween = TweenService:Create(prev, TweenInfo.new(fade), { Volume = 0 })
		outTween:Play()
		task.delay(fade + 0.1, function()
			if prev.Parent then
				prev:Stop()
				prev:Destroy()
			end
		end)
	end

	local nextSound = Instance.new("Sound")
	nextSound.Name = bgmKey
	nextSound.SoundId = def.AssetId
	nextSound.Looped = def.Looped
	nextSound.Volume = 0
	nextSound.Parent = musicFolder
	nextSound:Play()
	TweenService:Create(nextSound, TweenInfo.new(fade), { Volume = def.Volume }):Play()

	currentBgm = nextSound
	currentBgmKey = bgmKey
end

function CombatAudio.SetMusicPhase(phase: "Night" | "BloodMoon" | "Dawn")
	if phase == "BloodMoon" then
		crossfadeMusic("bgm_bloodmoon", 1.2)
	elseif phase == "Dawn" then
		crossfadeMusic("bgm_dawn", 1.8)
	else
		crossfadeMusic("bgm_night", 1.4)
	end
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

	local existingMusic = SoundService:FindFirstChild("VoxelDawnBGM")
	if existingMusic then
		existingMusic:Destroy()
	end
	local mFolder = Instance.new("Folder")
	mFolder.Name = "VoxelDawnBGM"
	mFolder.Parent = SoundService
	musicFolder = mFolder
	currentBgm = nil
	currentBgmKey = nil

	CombatAudio.SetMusicPhase("Night")

	local function watchBeaconModel(child: Instance)
		if not child:IsA("Model") then
			return
		end
		local prevActive = child:GetAttribute("BeaconActive") == true
		child:GetAttributeChangedSignal("BeaconActive"):Connect(function()
			local curActive = child:GetAttribute("BeaconActive") == true
			if not prevActive and curActive then
				playCue("sfx_beacon_on")
			end
			prevActive = curActive
		end)
	end

	local function watchBeaconFolder(beaconFolder: Instance)
		beaconFolder.ChildAdded:Connect(watchBeaconModel)
		for _, child in ipairs(beaconFolder:GetChildren()) do
			watchBeaconModel(child)
		end
	end

	local existingBeacons = Workspace:FindFirstChild("VoxelDawnBeacons")
	if existingBeacons then
		watchBeaconFolder(existingBeacons)
	end
	Workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == "VoxelDawnBeacons" then
			watchBeaconFolder(child)
		end
	end)

	Remotes.GetEvent("BossIntroState").OnClientEvent:Connect(function(state: any)
		if state.IntroActive == true then
			local startedAt = state.IntroStartedAt
			local endsAt = state.IntroEndsAt
			local now = Workspace:GetServerTimeNow()
			if
				typeof(startedAt) ~= "number"
				or typeof(endsAt) ~= "number"
				or endsAt <= startedAt
				or now >= endsAt
			then
				return
			end
			local epoch = actionEpoch
			CombatAudio.SetMusicPhase("BloodMoon")
			if now - startedAt <= 0.35 then
				playCue("sfx_boss_drum_intro")
			end
			-- Exact parity with BossTelegraphVFX impact trigger (progress == 0.46)
			local impactAt = startedAt + (endsAt - startedAt) * 0.46
			local slamDelay = impactAt - now
			if slamDelay >= -0.05 then
				task.delay(math.max(0, slamDelay), function()
					if actionEpoch == epoch then
						playCue("sfx_boss_pillar_slam")
					end
				end)
			end
		end
	end)

	Remotes.GetEvent("BossTelegraph").OnClientEvent:Connect(function(payload: any)
		local atk = payload.AttackType
		local now = Workspace:GetServerTimeNow()
		local startedAt = payload.ServerTime or now
		local epoch = actionEpoch

		if atk == "Slam" then
			local cueAt = startedAt + (payload.Duration or 1.1)
			local waitSec = cueAt - now
			if waitSec >= -0.15 then
				task.delay(math.max(0, waitSec), function()
					if actionEpoch == epoch then
						playCue("sfx_boss_slam")
					end
				end)
			end
		elseif atk == "Charge" then
			local cueAt = startedAt + (payload.Duration or 0.9)
			local waitSec = cueAt - now
			if waitSec >= -0.15 then
				task.delay(math.max(0, waitSec), function()
					if actionEpoch == epoch then
						playCue("sfx_boss_scythe_charge")
					end
				end)
			end
		elseif atk == "Rain" then
			local positions = payload.Positions
			local stagger = payload.Stagger or 0.18
			local dur = payload.Duration or 1.05
			if typeof(positions) == "table" then
				for i = 1, #positions do
					local cueAt = startedAt + dur + (i - 1) * stagger
					local waitSec = cueAt - now
					if waitSec >= -0.15 then
						task.delay(math.max(0, waitSec), function()
							if actionEpoch == epoch then
								playCue("sfx_boss_rain_burst")
							end
						end)
					end
				end
			end
		elseif atk == "PhaseShift" then
			playCue("sfx_boss_phase2_crack")
		elseif atk == "BossDefeat" then
			actionEpoch += 1
			bossDefeatEndsAt = now + (payload.Duration or 1.30)
			playCue("sfx_boss_defeat")
		end
	end)

	Remotes.GetEvent("WeaponEffect").OnClientEvent:Connect(function(payload: any)
		local localPlayer = Players.LocalPlayer
		if not localPlayer or typeof(payload) ~= "table" then
			return
		end
		if payload.ShooterUserId ~= localPlayer.UserId or typeof(payload.Shots) ~= "table" then
			return
		end
		for _, shot in ipairs(payload.Shots) do
			if typeof(shot) == "table" and (shot.HitModel ~= nil or shot.Killed == true) then
				playCue("sfx_hit_confirm")
				break
			end
		end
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
					CombatAudio.SetMusicPhase("Dawn")
				end
			end)
		elseif waveState.Phase == "GameOver" then
			actionEpoch += 1
			victoryToken += 1
			bossDefeatEndsAt = 0
		elseif waveState.Phase == "Intermission" then
			actionEpoch += 1
			victoryToken += 1
			bossDefeatEndsAt = 0
			CombatAudio.SetMusicPhase("Night")
		elseif waveState.Wave == 5 and waveState.Phase == "Active" then
			CombatAudio.SetMusicPhase("BloodMoon")
		end
	end)
end

return table.freeze(CombatAudio)
