local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementController = require(ReplicatedStorage.Source.Features.Movement.Classes.MovementController)

local MovementServiceClient = {}

function MovementServiceClient.init(self: MovementServiceClient)
	self:createMovementController()
end

function MovementServiceClient.createMovementController(_self: MovementServiceClient)
	local movementController = MovementController.new()

	return movementController
end

type MovementServiceClient = typeof(MovementServiceClient)

return MovementServiceClient :: MovementServiceClient
