local MovementController = {}
MovementController.__index = MovementController

function MovementController.new(): MovementController
	local self = setmetatable({}, MovementController)

	return self
end

function MovementController.setModel(self: MovementController, model: Model)
	self.model = model
end

export type MovementController = typeof(setmetatable(
	{} :: {
		model: Model?,
	},
	MovementController
))

return MovementController
