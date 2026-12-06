--!strict
-- Makes sure every player gets an avatar standing on solid ground.
--
--   * Turns character auto-loading on (a place can have it switched off).
--   * If a player still has no avatar a few seconds after joining, spawns one.
--   * If an avatar falls below the map, puts it back on the spawn.
--   * Prints each spawn in Output so problems are easy to see.

local Players = game:GetService("Players")

local SPAWN_CHECK_DELAY = 4
local FALL_LIMIT = -40
local FALL_CHECK_INTERVAL = 1

local SpawnService = {}

local function spawnCFrame(): CFrame
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawn then
		return spawn.CFrame + Vector3.new(0, 4, 0)
	end
	return CFrame.new(0, 6, 0)
end

local function ensureCharacter(player: Player)
	task.wait(SPAWN_CHECK_DELAY)
	if player.Parent and not player.Character then
		warn(
			`[SpawnService] {player.Name} had no avatar after {SPAWN_CHECK_DELAY}s, spawning one now`
		)
		local ok, err = pcall(player.LoadCharacterAsync, player)
		if not ok then
			warn(`[SpawnService] Could not spawn {player.Name}: {err}`)
		end
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and root:IsA("BasePart") then
			print(`[SpawnService] {player.Name} spawned at {math.floor(root.Position.Y)} height`)
		else
			warn(`[SpawnService] {player.Name}'s avatar has no HumanoidRootPart`)
		end
	end)
	task.spawn(ensureCharacter, player)
end

local function rescueFallers()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and root.Position.Y < FALL_LIMIT then
			warn(`[SpawnService] {player.Name} fell below the map, moving back to spawn`)
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = spawnCFrame()
		end
	end
end

function SpawnService.init()
	Players.CharacterAutoLoads = true
end

function SpawnService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	while true do
		task.wait(FALL_CHECK_INTERVAL)
		rescueFallers()
	end
end

return SpawnService
