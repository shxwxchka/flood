local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatePart = require(ReplicatedStorage.Source.Core.CreatePart)

local MovementController = {}
MovementController.__index = MovementController

function MovementController.new(): MovementController
	local self = setmetatable({}, MovementController)

	local hull = CreatePart()

	return self
end

function MovementController.setModel(self: MovementController, model: Model)
	self.model = model

	print("setted model:", model)
end

export type MovementController = typeof(setmetatable(
	{} :: {
		model: Model?,
	},
	MovementController
))

return MovementController
