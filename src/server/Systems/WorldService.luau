--!strict
-- Builds the map in code, because Rojo only syncs scripts. A fresh Baseplate
-- (or even a totally empty place) gets a playable world when the game starts:
--   * ground and a spawn point (only if the place doesn't already have them)
--   * a stone spawn plaza in the middle
--   * a lighter grass field showing where coins spawn, with a low fence
--   * pedestals for the egg stands (the eggs themselves come from PetService)
--   * trees around the edge
--
-- Everything goes in Workspace.World, so it's easy to find in the Explorer.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local GRASS = Color3.fromRGB(95, 170, 80)
local FIELD = Color3.fromRGB(125, 200, 95)
local STONE = Color3.fromRGB(165, 165, 175)
local FENCE = Color3.fromRGB(150, 105, 65)
local TRUNK = Color3.fromRGB(110, 75, 45)
local LEAVES = Color3.fromRGB(60, 140, 60)

local TREE_COUNT = 28
local FENCE_SEGMENTS = 48

local WorldService = {}

local world: Folder

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = world
	return p
end

-- A flat disc lying on the ground (a cylinder turned on its side).
local function disc(
	name: string,
	radius: number,
	height: number,
	y: number,
	center: Vector3,
	color: Color3,
	material: Enum.Material
): Part
	return part({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = CFrame.new(center.X, y + height / 2, center.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material,
		CanCollide = true,
	})
end

local function ensureGround()
	if workspace:FindFirstChild("Baseplate") then
		return
	end
	local ground = part({
		Name = "Baseplate",
		Size = Vector3.new(512, 16, 512),
		Position = Vector3.new(0, -8, 0),
		Color = GRASS,
		Material = Enum.Material.Grass,
	})
	ground.Parent = workspace
end

local function ensureSpawn()
	if workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
		return
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Color = STONE
	spawn.Material = Enum.Material.Slate
	spawn.Duration = 0 -- no force field bubble
	spawn.Parent = workspace
end

local function buildCoinField()
	local center = Config.COINS.SPAWN_CENTER
	local radius = Config.COINS.SPAWN_RADIUS
	disc("CoinField", radius + 4, 0.2, 0, center, FIELD, Enum.Material.Grass)
	disc("SpawnPlaza", 14, 0.4, 0, center, STONE, Enum.Material.Slate)

	-- low fence posts around the field
	local fenceRadius = radius + 6
	for i = 1, FENCE_SEGMENTS do
		local angle = (i / FENCE_SEGMENTS) * math.pi * 2
		local position = center
			+ Vector3.new(math.cos(angle) * fenceRadius, 0, math.sin(angle) * fenceRadius)
		part({
			Name = "FencePost",
			Size = Vector3.new(1, 3, 1),
			Position = Vector3.new(position.X, 1.5, position.Z),
			Color = FENCE,
			Material = Enum.Material.Wood,
		})
	end
end

local function buildEggPedestals()
	for _, egg in Config.EGGS do
		local base = egg.position - Vector3.new(0, 2.5, 0) -- the egg ball is 5 studs tall
		disc("EggPedestal", 4, base.Y, 0, base, STONE, Enum.Material.Marble)
	end
end

local function buildTrees()
	local rng = Random.new(42) -- same layout every time
	local center = Config.COINS.SPAWN_CENTER
	local minRadius = Config.COINS.SPAWN_RADIUS + 14
	for _ = 1, TREE_COUNT do
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = minRadius + rng:NextNumber(0, 40)
		local x = center.X + math.cos(angle) * distance
		local z = center.Z + math.sin(angle) * distance
		local height = rng:NextNumber(8, 14)
		part({
			Name = "TreeTrunk",
			Size = Vector3.new(2, height, 2),
			Position = Vector3.new(x, height / 2, z),
			Color = TRUNK,
			Material = Enum.Material.Wood,
		})
		local leafSize = rng:NextNumber(8, 12)
		part({
			Name = "TreeLeaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(leafSize, leafSize, leafSize),
			Position = Vector3.new(x, height + leafSize * 0.3, z),
			Color = LEAVES,
			Material = Enum.Material.Grass,
		})
	end
end

function WorldService.init()
	local folder = Instance.new("Folder")
	folder.Name = "World"
	folder.Parent = workspace
	world = folder

	ensureGround()
	ensureSpawn()
	buildCoinField()
	buildEggPedestals()
	buildTrees()

	Lighting.ClockTime = 14
	print("[WorldService] world built")
end

return WorldService
