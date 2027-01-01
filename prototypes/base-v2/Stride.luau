-- Visual follow-through only. The distance-driven foot cycle stays in Outfit.
local stride = {}
local heading, fastSince, lastFast, brakeAt, brakeDir
function stride.reset()
	heading, fastSince, lastFast, brakeAt, brakeDir = nil, nil, nil, nil, nil
end
function stride.step(now, velocity, fullSpeed)
	local speed = velocity.Magnitude
	local fast = speed > 0.7 and speed >= fullSpeed * 0.88
	local direction = if speed > 0.7 then velocity.Unit else nil
	local dust
	if heading and now - lastFast > 0.12 then
		heading, fastSince = nil, nil
	end
	if heading and (not direction or direction:Dot(heading) < -0.45) then
		if lastFast - fastSince >= 0.18 and not brakeAt then
			brakeAt, brakeDir, dust = now, heading, heading
		end
		heading, fastSince = nil, nil
	end
	if fast then
		fastSince = fastSince or now
		heading, lastFast = direction, now
	end
	if brakeAt then
		local age = now - brakeAt
		if age < 0.16 then
			local turn = direction and direction:Dot(brakeDir) < -0.45
			local lean = if age < 0.05 then brakeDir.X elseif turn then direction.X else -brakeDir.X
			return if turn then "Turn" else "Brake",
				math.round(lean),
				if age < 0.085 then 2 else 1,
				dust
		end
		brakeAt = nil
	end
	if fast and now - fastSince >= 0.14 then
		local amount = if now - fastSince < 0.26 then 1 else 2
		return "Sprint", math.round(direction.X * amount), 1
	end
	return "Normal", 0, 0
end
return stride
