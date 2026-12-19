local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Signal = require(ReplicatedStorage.Packages.Signal)
local MovementControllerClient = require(ReplicatedStorage.Source.Features.Movement.Classes.MovementControllerClient)

local MovementServiceClient = {}

function MovementServiceClient.init(self: MovementServiceClient)
	self.movementControllers = {}
	self.movementControllerAdded = Signal.new()
	self.movementControllerRemoved = Signal.new()

	local function onPlayerAdded(player: Player)
		self:createMovementController(player)
	end

	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)

	RunService.PreSimulation:Connect(function(deltaTime)
		for _, movementController in self.movementControllers do
			movementController:update(deltaTime)
		end
	end)
end

function MovementServiceClient.createMovementController(
	self: MovementServiceClient,
	player: Player
): MovementControllerClient
	local movementController = MovementControllerClient.new(player)

	table.insert(self.movementControllers, movementController)

	self.movementControllerAdded:Fire(movementController)

	movementController.destroyed:Once(function()
		local index = table.find(self.movementControllers, movementController)

		if index then
			table.remove(self.movementControllers, index)

			self.movementControllerRemoved:Fire(movementController)
		end
	end)

	return movementController
end

function MovementServiceClient.getMovementController(
	self: MovementServiceClient,
	player: Player
): MovementControllerClient?
	for _, movementController in self.movementControllers do
		if movementController.player == player then
			return movementController
		end
	end

	return nil
end

type MovementControllerClient = MovementControllerClient.MovementControllerClient

type MovementServiceClient = typeof(MovementServiceClient) & {
	movementControllers: { MovementControllerClient },
	movementControllerAdded: Signal.Signal<MovementControllerClient>,
	movementControllerRemoved: Signal.Signal<MovementControllerClient>,
}

return MovementServiceClient :: MovementServiceClient
