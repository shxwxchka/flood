local AgentServer = {}
AgentServer.__index = AgentServer

function AgentServer.new(player: Player): AgentServer
	local self = setmetatable({}, AgentServer)

	print("agent created from:", player)

	return self
end

export type AgentServer = typeof(setmetatable({} :: {}, AgentServer))

return AgentServer
