--!strict
-- Pixel bounds relative to the usable ScreenGui area, including the Sentry button.
local HudLayout = {}

function HudLayout.Bottom(width: number, height: number)
	local margin = if width >= 712 then 18 else 8
	local stacked = (width < 480 and height >= 340) or (width < 600 and height >= 512)
	local available = if stacked then width - 2 * margin else width - 2 * (margin + 124 + 8)
	local centerWidth = math.clamp(available, 1, 320)
	local gap = if stacked then 4 else 8
	local side =
		math.min(170, math.floor((width - (if stacked then 0 else centerWidth)) / 2) - margin - gap)
	local lift = if stacked then (if height >= 512 then 184 else 120) else 0
	-- Keep the first interactive row below #19's toggles (end at y=123).
	local square = stacked and height < 399
	if square then
		lift = math.min(lift, height - 254)
		centerWidth = math.min(centerWidth, math.floor((lift - 16) * 320 / 102))
	end
	local short = square or (not stacked and width < 780)
	local compact = height - lift < 390
	return {
		Margin = margin,
		Lift = lift,
		Side = side,
		CenterWidth = centerWidth,
		Compact = compact,
		Short = short,
		SentryWidth = 120,
		SentryHeight = 44,
		SentryBottom = (if short then 84 else 110) + lift,
		DashHeight = if short then 24 else 34,
		DashBottom = (if short then 54 else 68) + lift,
		AutoBottom = (if short then 6 else 18) + lift,
		-- Free space for a centered Boss bar above the weapons (Gói A).
		CenterGap = if stacked then 0 else width - 2 * (margin + side + 6),
		SideTop = height - lift - (if short then 128 elseif compact then 164 else 230),
	}
end

return table.freeze(HudLayout)
