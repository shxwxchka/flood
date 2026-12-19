local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Signal = require(ReplicatedStorage.Packages.Signal)
local MovementControllerClient = require(ReplicatedStorage.Source.Features.Movement.Classes.MovementControllerClient)

local currentCamera = Workspace.CurrentCamera

local CameraControllerClient = {}
CameraControllerClient.__index = CameraControllerClient

function CameraControllerClient.new(movementController: MovementControllerClient): CameraControllerClient
	local self = setmetatable({
		movementController = movementController,
		active = false,
		mouseDelta = Vector2.zero,
		camX = 0,
		camY = 0,
		camZ = 0,
		janitor = Janitor.new(),
		destroyed = Signal.new(),
	}, CameraControllerClient)

	self:enable()

	return self
end

function CameraControllerClient.enable(self: CameraControllerClient)
	assert(not self.active, "CameraController is already enabled")

	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	self.activeJanitor = Janitor.new()

	self.activeJanitor:Add(
		UserInputService.InputChanged:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseMovement
			then
				self.mouseDelta = UserInputService:GetMouseDelta()
			end
		end),
		"Disconnect"
	)

	self.active = true
end

function CameraControllerClient.disable(self: CameraControllerClient)
	assert(self.active, "CameraController is already disabled")

	UserInputService.MouseBehavior = Enum.MouseBehavior.Default

	self.activeJanitor:Destroy()
	self.activeJanitor = nil
	self.active = false
end

function CameraControllerClient.lock(self: CameraControllerClient)
	assert(self.active, "Cannot lock camera: Camera is disabled")

	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
end

function CameraControllerClient.unlock(self: CameraControllerClient)
	assert(self.active, "Cannot unlock camera: Camera is disabled")

	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

function CameraControllerClient.update(self: CameraControllerClient)
	if not self.active then
		return
	end

	self.camX -= self.mouseDelta.X / UserInputService.MouseDeltaSensitivity / 2
	self.camY = math.clamp(self.camY - self.mouseDelta.Y / UserInputService.MouseDeltaSensitivity / 2, -89, 89)
	self.mouseDelta = Vector2.zero

	local camPosition = self.movementController.hull.Position + Vector3.new(0, 1.5, 0)
	local camRotationX = CFrame.Angles(0, math.rad(self.camX), 0)
	local camRotationYZ = CFrame.Angles(math.rad(self.camY), 0, math.rad(self.camZ))
	local camRotation = camRotationX * camRotationYZ
	local camCFrame = CFrame.new(camPosition) * camRotation * CFrame.new(0, 0, self.finalCamDistance)

	currentCamera.CFrame = camCFrame

	print(camCFrame)
end

function CameraControllerClient.destroy(self: CameraControllerClient)
	self.destroyed:Fire()
end

type Janitor = Janitor.Janitor
type MovementControllerClient = MovementControllerClient.MovementControllerClient

export type CameraControllerClient = typeof(setmetatable(
	{} :: {
		movementController: MovementControllerClient,
		active: boolean,
		mouseDelta: Vector2,
		camX: number,
		camY: number,
		camZ: number,
		janitor: Janitor,
		activeJanitor: Janitor?,
		destroyed: Signal.Signal<>,
	},
	CameraControllerClient
))

return CameraControllerClient
