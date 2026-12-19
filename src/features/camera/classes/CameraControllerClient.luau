local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local MovementControllerClient = require(ReplicatedStorage.Source.Features.Movement.Classes.MovementControllerClient)

local CameraControllerClient = {}
CameraControllerClient.__index = CameraControllerClient

function CameraControllerClient.new(movementController: MovementControllerClient): CameraControllerClient
	local self = setmetatable({
		movementController = movementController,
		destroyed = Signal.new(),
	}, CameraControllerClient)

	return self
end

function CameraControllerClient.update(self: CameraControllerClient)

end

function CameraControllerClient.destroy(self: CameraControllerClient)
	self.destroyed:Fire()
end

type MovementControllerClient = MovementControllerClient.MovementControllerClient

export type CameraControllerClient = typeof(setmetatable(
	{} :: {
		movementController: MovementControllerClient,
		destroyed: Signal.Signal<>,
	},
	CameraControllerClient
))

return CameraControllerClient
