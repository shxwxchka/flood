local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Signal = require(ReplicatedStorage.Packages.Signal)
local MovementServiceUtils = require(ReplicatedStorage.Source.Features.Movement.MovementServiceUtils)

local GRAVITY = 600
local FRICTION = 8
local ACCELERATE = 10
local AIR_ACCELERATE = 10
local AIR_SPEED_CAP = 30
local MAX_VELOCITY = 3500
local WALK_SPEED = 200
local JUMP_POWER = 200

local HULL_SIZE = Vector3.new(2.18, 4.9, 2.18)
local HULL_POSITION = Vector3.zero

local ENABLE_BUNNY_HOPPING = true
local AUTO_BUNNY_HOPPING = true

local CONFIG = {
	friction = FRICTION,
	accelerate = ACCELERATE,
	airAccelerate = AIR_ACCELERATE,
	enableBunnyHopping = ENABLE_BUNNY_HOPPING,
	autoBunnyHopping = AUTO_BUNNY_HOPPING,
	gravityStuds = MovementServiceUtils:toStuds(GRAVITY),
	maxVelocityStuds = MovementServiceUtils:toStuds(MAX_VELOCITY),
	walkSpeedStuds = MovementServiceUtils:toStuds(WALK_SPEED),
	jumpPowerStuds = MovementServiceUtils:toStuds(JUMP_POWER),
	airSpeedCapStuds = MovementServiceUtils:toStuds(AIR_SPEED_CAP),
	groundProbeDepth = MovementServiceUtils:toStuds(2),
	minMoveSpeed = MovementServiceUtils:toStuds(1),
	minFrictionSpeed = MovementServiceUtils:toStuds(0.1),
	launchSpeed = MovementServiceUtils:toStuds(140),
	ungroundSpeed = MovementServiceUtils:toStuds(250),
	swimUpSpeed = MovementServiceUtils:toStuds(100),
	sinkSpeed = MovementServiceUtils:toStuds(60),
	waterJumpFallLimit = MovementServiceUtils:toStuds(180),
	waterJumpReach = MovementServiceUtils:toStuds(24),
	waterJumpPushSpeed = MovementServiceUtils:toStuds(50),
	waterJumpLiftSpeed = MovementServiceUtils:toStuds(256),
	waterJumpClearance = MovementServiceUtils:toStuds(8),
	waterJumpLandingDepth = MovementServiceUtils:toStuds(1024),
	landSlowFallSpeed = MovementServiceUtils:toStuds(64),
	stayOnGroundMinDrop = MovementServiceUtils:toStuds(0.015625),
	waterFeetOffset = MovementServiceUtils:toStuds(1),
}

local MovementControllerClient = {}
MovementControllerClient.__index = MovementControllerClient

type MoveState = MovementServiceUtils.MoveState
type PartContact = MovementServiceUtils.PartContact
type Janitor = Janitor.Janitor

export type MovementControllerClient = typeof(setmetatable(
	{} :: {
		player: Player,
		hull: Part,
		fitProbe: Part,
		move: MoveState,
		touchedParts: { [BasePart]: PartContact },
		waterParts: { [BasePart]: true },
		traceParams: RaycastParams,
		overlapParams: OverlapParams,
		jumpPressedSinceTick: boolean,
		tickAccumulator: number,
		janitor: Janitor,
		destroyed: Signal.Signal<>,
	},
	MovementControllerClient
))

function MovementControllerClient.new(player: Player, position: Vector3?, size: Vector3?): MovementControllerClient
	position = position or HULL_POSITION
	size = size or HULL_SIZE

	local traceParams = RaycastParams.new()
	traceParams.FilterType = Enum.RaycastFilterType.Exclude
	traceParams.RespectCanCollide = true
	traceParams.IgnoreWater = true

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.RespectCanCollide = true

	local _, cameraYaw = MovementServiceUtils:anglesFromDirection(Workspace.CurrentCamera.CFrame.LookVector)

	local self = setmetatable({
		player = player,
		hull = MovementServiceUtils:createHull(position, size),
		fitProbe = MovementServiceUtils:createFitProbe(size),
		move = MovementServiceUtils:newMoveState(position, cameraYaw),
		touchedParts = {},
		waterParts = {},
		traceParams = traceParams,
		overlapParams = overlapParams,
		jumpPressedSinceTick = false,
		tickAccumulator = 0,
		janitor = Janitor.new(),
		destroyed = Signal.new(),
	}, MovementControllerClient)

	for _, descendant in Workspace:GetDescendants() do
		MovementServiceUtils:trackWaterPart(descendant, self.waterParts, self.traceParams, self.overlapParams)
	end

	self.janitor:Add(
		Workspace.DescendantAdded:Connect(function(descendant)
			MovementServiceUtils:trackWaterPart(descendant, self.waterParts, self.traceParams, self.overlapParams)
		end),
		"Disconnect"
	)

	self.janitor:Add(
		Workspace.DescendantRemoving:Connect(function(descendant)
			MovementServiceUtils:untrackWaterPart(descendant, self.waterParts)
		end),
		"Disconnect"
	)

	self.janitor:Add(
		UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
			if not gameProcessedEvent and input.KeyCode == Enum.KeyCode.Space then
				self.jumpPressedSinceTick = true
			end
		end),
		"Disconnect"
	)

	return self
end

function MovementControllerClient.update(self: MovementControllerClient, deltaTime: number)
	self.jumpPressedSinceTick, self.tickAccumulator = MovementServiceUtils:process(
		deltaTime,
		self.hull,
		self.move,
		self.touchedParts,
		self.traceParams,
		self.overlapParams,
		self.fitProbe,
		self.waterParts,
		self.jumpPressedSinceTick,
		self.tickAccumulator,
		CONFIG
	)
end

function MovementControllerClient.destroy(self: MovementControllerClient)
	self.hull:Destroy()
	self.fitProbe:Destroy()
	self.janitor:Destroy()
	self.destroyed:Fire()
end

return MovementControllerClient
