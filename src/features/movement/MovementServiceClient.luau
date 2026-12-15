local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementController = require(ReplicatedStorage.Source.Features.Movement.Classes.MovementController)

local MovementServiceClient = {}

function MovementServiceClient.init(_self: MovementServiceClient) end

function MovementServiceClient.createMovementController(_self: MovementServiceClient)
	local movementController = MovementController.new()

	return movementController
end

type MovementServiceClient = typeof(MovementServiceClient)

return MovementServiceClient :: MovementServiceClient
