--!strict
-- Studio-only safety net for an invisible avatar.
--
-- Your avatar's body is made of 3D models that Studio downloads from Roblox.
-- If those downloads fail (for example when Roblox blocks the account, which
-- shows up in Studio's logs as "User is moderated"), the avatar still spawns
-- but nothing is drawn, so Play looks like an empty camera.
--
-- When that happens in Studio, this swaps in a simple blocky avatar made only
-- from basic shapes, which need no downloads. It never runs in a published
-- game, so real players always get their own avatars.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local Net = require(ReplicatedStorage.Shared.Net)

local HEAD_COLOR = Color3.fromRGB(245, 205, 50)
local TORSO_COLOR = Color3.fromRGB(13, 105, 172)
local LIMB_COLOR = Color3.fromRGB(245, 205, 50)
local LEG_COLOR = Color3.fromRGB(40, 127, 71)

local AvatarFallbackService = {}

local installed = false

local function limb(
	model: Model,
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3,
	collide: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(offset)
	p.Color = color
	p.CanCollide = collide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function joint(name: string, part0: BasePart, part1: BasePart, c0: CFrame, c1: CFrame)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = part0
	m.Part1 = part1
	m.C0 = c0
	m.C1 = c1
	m.Parent = part0
end

-- A classic R6 rig (the old 6-block Roblox body) built from plain Parts.
local function buildBlockyCharacter(): Model
	local model = Instance.new("Model")
	model.Name = "StarterCharacter"

	local root = limb(
		model,
		"HumanoidRootPart",
		Vector3.new(2, 2, 1),
		Vector3.new(0, 3, 0),
		TORSO_COLOR,
		false
	)
	root.Transparency = 1
	local torso =
		limb(model, "Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), TORSO_COLOR, true)
	local head = limb(model, "Head", Vector3.new(2, 1, 1), Vector3.new(0, 4.5, 0), HEAD_COLOR, true)
	local leftArm =
		limb(model, "Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), LIMB_COLOR, false)
	local rightArm =
		limb(model, "Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0), LIMB_COLOR, false)
	local leftLeg =
		limb(model, "Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), LEG_COLOR, false)
	local rightLeg =
		limb(model, "Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), LEG_COLOR, false)

	-- Rounded head shape built into Roblox (no download needed).
	local headMesh = Instance.new("SpecialMesh")
	headMesh.MeshType = Enum.MeshType.Head
	headMesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	headMesh.Parent = head

	-- Standard R6 joint positions.
	local turned = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1))
	local facingRight = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, -1), Vector3.new(0, 1, 0))
	local facingLeft = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(0, 1, 0))
	joint("RootJoint", root, torso, turned, turned)
	joint("Neck", torso, head, CFrame.new(0, 1, 0) * turned, CFrame.new(0, -0.5, 0) * turned)
	joint(
		"Right Shoulder",
		torso,
		rightArm,
		CFrame.new(1, 0.5, 0) * facingRight,
		CFrame.new(-0.5, 0.5, 0) * facingRight
	)
	joint(
		"Left Shoulder",
		torso,
		leftArm,
		CFrame.new(-1, 0.5, 0) * facingLeft,
		CFrame.new(0.5, 0.5, 0) * facingLeft
	)
	joint(
		"Right Hip",
		torso,
		rightLeg,
		CFrame.new(1, -1, 0) * facingRight,
		CFrame.new(0.5, 1, 0) * facingRight
	)
	joint(
		"Left Hip",
		torso,
		leftLeg,
		CFrame.new(-1, -1, 0) * facingLeft,
		CFrame.new(-0.5, 1, 0) * facingLeft
	)

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.Parent = model

	model.PrimaryPart = root
	return model
end

local function installFallback()
	installed = true
	warn(
		"[AvatarFallback] Your avatar's 3D models could not be downloaded, so it would be invisible."
			.. " Using a simple blocky avatar for this Studio test."
			.. " If Studio's logs say 'User is moderated', sign in at roblox.com to see the account notice."
	)
	local old = StarterPlayer:FindFirstChild("StarterCharacter")
	if old then
		old:Destroy()
	end
	StarterPlayer.LoadCharacterAppearance = false
	buildBlockyCharacter().Parent = StarterPlayer
end

-- The player's own game window is the one that downloads the avatar's models,
-- so it checks them (see AvatarCheckController) and reports a failure here.
local function onAvatarFailed(player: Player)
	if not installed then
		installFallback()
	end
	if player.Parent and not player:GetAttribute("BlockyAvatar") then
		player:SetAttribute("BlockyAvatar", true)
		player:LoadCharacter()
	end
end

function AvatarFallbackService.init()
	if not RunService:IsStudio() then
		return
	end
	Net.event(Net.AVATAR_FAILED).OnServerEvent:Connect(onAvatarFailed)
end

return AvatarFallbackService
