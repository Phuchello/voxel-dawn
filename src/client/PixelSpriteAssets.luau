--!strict
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ids = require(ReplicatedStorage.Shared.Config.PixelAssetIds)
local loaded: { [string]: boolean } = {}
local localImages: { [string]: EditableImage } = {}
local assets = {}

function assets.load()
	-- Only the separate offline Studio test build includes this module.
	local embedded = script.Parent:FindFirstChild("StudioAtlasPreview")
	if RunService:IsStudio() and embedded and embedded:IsA("ModuleScript") then
		local ok, result = pcall(function()
			return require(embedded)
		end)
		if ok then
			localImages = result
		else
			warn("[PixelSprite] Studio preview unavailable, keeping voxel fallback", result)
		end
	end
	local pending = 0
	for name, id in pairs(ids) do
		if localImages[name] or not string.match(id, "^rbxassetid://[1-9]%d*$") then
			continue
		end
		pending += 1
		task.spawn(function()
			local probe = Instance.new("ImageLabel")
			probe.Image = id
			local fetched = false
			local ok = pcall(function()
				ContentProvider:PreloadAsync(
					{ probe },
					function(_cid: string, status: Enum.AssetFetchStatus)
						if status == Enum.AssetFetchStatus.Success then
							fetched = true
						end
					end
				)
			end)
			loaded[name] = ok and fetched
			if not loaded[name] then
				warn("[PixelSprite] Could not load", name)
			end
			probe:Destroy()
			pending -= 1
		end)
	end
	local deadline = os.clock() + 12
	while pending > 0 and os.clock() < deadline do
		task.wait()
	end
end

function assets.ready(name: string): boolean
	return loaded[name] == true or localImages[name] ~= nil
end

function assets.assign(image: ImageLabel, name: string)
	if localImages[name] then
		image.ImageContent = Content.fromObject(localImages[name])
	else
		image.Image = ids[name]
	end
end

function assets.visible(image: ImageLabel, name: string): boolean
	return localImages[name] ~= nil or (loaded[name] == true and image.IsLoaded)
end

return table.freeze(assets)
