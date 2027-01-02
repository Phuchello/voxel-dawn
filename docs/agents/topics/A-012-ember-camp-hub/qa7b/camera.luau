-- Offline QA7b snapshot, qaWorld lines 1931-1957. Only the Arena branch is exercised.
local rb = require("@lune/roblox")
local pos, CFrame, Enum = rb.Vector3.new, rb.CFrame, rb.Enum
local function run(external, owner, w, h, debugOn)
	local world = {
		GetAttribute = function(_, k)
			return k == "ExternalArenaCamera" and external
		end,
	}
	local me = {
		GetAttribute = function(_, k)
			return k == "ArenaCameraOwner" and owner
		end,
	}
	local cam = { ViewportSize = { X = w, Y = h } }
	if external or owner == "B" then
		setmetatable(cam, {
			__newindex = function()
				error("Camera write during handoff")
			end,
		})
	end
	local arena, dt, CAM_BASE_OFFSET = true, 1 / 60, pos(0, 50, 50)
	local camAt, lastCamMode, lastCamZoom
	local camOverridePos, camOverrideLook
	if debugOn then
		camOverridePos, camOverrideLook = pos(0, 2, 3), pos(0, 0, 0)
	end
	local externalArenaCam = arena
		and (
			world:GetAttribute("ExternalArenaCamera") == true
			or me:GetAttribute("ArenaCameraOwner") == "B"
		)
	if externalArenaCam then
		-- Yield camera control cleanly to Package B / Claude when Arena camera ownership is handed off
		lastCamMode = "External"
	elseif typeof(camOverridePos) == "Vector3" and typeof(camOverrideLook) == "Vector3" then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = world:GetAttribute("DebugCamFov") or 36
		cam.CFrame = CFrame.lookAt(camOverridePos, camOverrideLook)
		lastCamMode = "Debug"
	elseif arena then
		-- Strictly preserve original pre-V9.3.4 Arena camera formula using REAL ViewportSize (zero 1.55 clamp, zero Camp solver!)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 26
		local arenaFocus = pos(0, 0, -110)
		if not camAt or (camAt - arenaFocus).Magnitude > 42 then
			camAt = arenaFocus
		end
		camAt = camAt:Lerp(arenaFocus, 1 - math.exp(-dt * 8))
		local realVp = cam.ViewportSize
		local arenaZoom = math.max(1, 1.26 * realVp.Y / math.max(1, realVp.X))
		lastCamZoom = arenaZoom
		lastCamMode = "Arena"
		cam.CFrame = CFrame.lookAt(camAt + CAM_BASE_OFFSET * arenaZoom, camAt)
	end
	return lastCamMode, lastCamZoom, cam
end
for _, debugOn in { true, false } do
	assert(run(true, nil, 360, 640, debugOn) == "External", "world handoff")
	assert(run(false, "B", 640, 360, debugOn) == "External", "player handoff")
end
assert(run(false, nil, 360, 640, true) == "Debug", "debug control")
for _, case in { { 360, 640, 2.24 }, { 640, 360, 1 } } do
	local mode, zoom, cam = run(false, nil, case[1], case[2], false)
	assert(mode == "Arena" and math.abs(zoom - case[3]) < 0.00001, "Arena zoom")
	assert(cam.FieldOfView == 26 and cam.CameraType == Enum.CameraType.Scriptable, "Arena lens")
	assert(math.abs(cam.CFrame.Position.Y - 50 * case[3]) < 0.001, "Arena height")
end
print("PASS QA7b camera snapshot: 4 handoffs, debug control, portrait and landscape")
