local StateNode = {}
StateNode.__index = StateNode

type StateNodeConfig = {
	state: Folder,
	name: string,
	prevStateNode: StateNode?,
}

export type StateNode = typeof(setmetatable(
	{} :: {
		name: string,
		instance: Configuration,
	},
	StateNode
))

function StateNode.new(config: StateNodeConfig): StateNode
	local self = setmetatable({
		name = config.name,
	}, StateNode)

	local instance = Instance.new("Configuration")
	instance.Name = config.name

	if config.prevStateNode then
		instance.Parent = config.prevStateNode.instance
	else
		instance.Parent = config.state
	end

	self.instance = instance

	return self
end

return StateNode
