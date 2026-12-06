--!strict
-- Studio only: checks that this player's avatar models actually downloaded.
-- If they didn't, the avatar would be invisible, so it tells the server, which
-- swaps in a simple blocky avatar (see AvatarFallbackService).

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AvatarCheckController = {}

local function modelsFailed(character: Model): boolean
	local meshes: { Instance } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(meshes, d)
		end
	end
	if #meshes == 0 then
		return false
	end
	local failed = false
	ContentProvider:PreloadAsync(meshes, function(_contentId: string, status: Enum.AssetFetchStatus)
		if status == Enum.AssetFetchStatus.Failure then
			failed = true
		end
	end)
	return failed
end

function AvatarCheckController.start()
	if not RunService:IsStudio() then
		return
	end
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
	local remote = remotes and remotes:WaitForChild("AvatarFailed", 10)
	if not (remote and remote:IsA("RemoteEvent")) then
		return
	end
	local player = Players.LocalPlayer
	local function check(character: Model)
		character:WaitForChild("HumanoidRootPart", 10)
		task.wait(1) -- give the avatar's parts a moment to arrive
		if character.Parent and modelsFailed(character) then
			remote:FireServer()
		end
	end
	player.CharacterAdded:Connect(check)
	if player.Character then
		task.spawn(check, player.Character)
	end
end

return AvatarCheckController
