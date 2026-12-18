local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)

local AgentClient = {}

function AgentClient.new(_player: Player): AgentClient
	local self = setmetatable({
		destroyed = Signal.new(),
	}, AgentClient)

	return self
end

function AgentClient.destroy(self: AgentClient)
	self.destroyed = Signal.new()
end

export type AgentClient = typeof(setmetatable(
	{} :: {
		destroyed: Signal.Signal<>,
	},
	AgentClient
))

return AgentClient
