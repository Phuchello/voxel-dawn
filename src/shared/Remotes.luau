--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"

local Remotes = {}

local function getRemotesFolder(): Folder
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end

	if RunService:IsServer() then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
		return folder
	end

	local waited = ReplicatedStorage:WaitForChild(FOLDER_NAME)
	assert(waited:IsA("Folder"), "ReplicatedStorage.Remotes must be a Folder")
	return waited
end

function Remotes.GetEvent(name: string): RemoteEvent
	local folder = getRemotesFolder()
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end

	if RunService:IsServer() then
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
		return event
	end

	local waited = folder:WaitForChild(name)
	assert(waited:IsA("RemoteEvent"), `Remote "{name}" must be a RemoteEvent`)
	return waited
end

return table.freeze(Remotes)
