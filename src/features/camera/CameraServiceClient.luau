local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraControllerClient = require(ReplicatedStorage.Source.Features.Camera.Classes.CameraControllerClient)
local MovementControllerClient = require(ReplicatedStorage.Source.Features.Movement.Classes.MovementControllerClient)
local MovementServiceClient = require(ReplicatedStorage.Source.Features.Movement.MovementServiceClient)

local localPlayer = Players.LocalPlayer

local CameraServiceClient = {}

function CameraServiceClient.init(self: CameraServiceClient)
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	Workspace.CurrentCamera.CFrame = CFrame.new(0, 0, 0)

	self.cameraControllers = {}

	local function onMovementControllerAdded(movementController: MovementControllerClient)
		if movementController.player == localPlayer then
			self:createCameraController(movementController)
		end
	end

	for _, movementController in MovementServiceClient.movementControllers do
		onMovementControllerAdded(movementController)
	end

	MovementServiceClient.movementControllerAdded:Connect(onMovementControllerAdded)

	RunService:BindToRenderStep("UpdateCameraControllers", Enum.RenderPriority.Camera.Value, function()
		for _, cameraController in self.cameraControllers do
			cameraController:update()
		end
	end)
end

function CameraServiceClient.createCameraController(
	self: CameraServiceClient,
	movementController: MovementControllerClient
): CameraControllerClient
	local cameraController = CameraControllerClient.new(movementController)

	table.insert(self.cameraControllers, cameraController)

	cameraController.destroyed:Once(function()
		local index = table.find(self.cameraControllers, cameraController)

		if index then
			table.remove(self.cameraControllers, index)
		end
	end)

	return cameraController
end

function CameraServiceClient.lockCamera(self: CameraServiceClient)
	for _, cameraController in self.cameraControllers do
		cameraController:lock()
	end
end

function CameraServiceClient.unlockCamera(self: CameraServiceClient)
	for _, cameraController in self.cameraControllers do
		cameraController:unlock()
	end
end

type CameraControllerClient = CameraControllerClient.CameraControllerClient
type MovementControllerClient = MovementControllerClient.MovementControllerClient

type CameraServiceClient = typeof(CameraServiceClient) & {
	cameraControllers: { CameraControllerClient },
}

return CameraServiceClient :: CameraServiceClient
