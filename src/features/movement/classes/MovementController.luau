local MovementController = {}
MovementController.__index = MovementController

function MovementController.new(): MovementController
	local self = setmetatable({}, MovementController)

	return self
end

export type MovementController = typeof(setmetatable({} :: {}, MovementController))

return MovementController
