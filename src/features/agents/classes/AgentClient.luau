local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)

local AgentClient = {}

local function getAgentAttribute(player: Player, attributeName: string): any
	return player:GetAttribute("_agent" .. attributeName)
end

function AgentClient.new(player: Player): AgentClient
	local self = setmetatable({
		destroyed = Signal.new(),
	}, AgentClient)

	print(player, getAgentAttribute(player, "Loaded"))
	print(player, getAgentAttribute(player, "Kicked"))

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
