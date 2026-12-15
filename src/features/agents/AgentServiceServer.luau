local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local AgentServer = require(ServerScriptService.Features.Agents.Classes.AgentServer)

local AgentServiceServer = {}

function AgentServiceServer.init(self: AgentServiceServer)
	self.agents = {}

	Players.CharacterAutoLoads = false

	local function onPlayerAdded(player: Player)
		self:createAgent(player)
	end

	local function onPlayerRemoved(player: Player)
		for _, agent in self.agents do
			if agent.player == player then
				agent:destroy()
			end
		end
	end

	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoved)
end

function AgentServiceServer.createAgent(self: AgentServiceServer, player: Player): AgentServer
	local agent = AgentServer.new(player)

	table.insert(self.agents, agent)

	agent.destroyed:Once(function()
		local index = table.find(self.agents, agent)

		if index then
			table.remove(self.agents, index)
		end
	end)

	return agent
end

function AgentServiceServer.getAgentFromPlayer(self: AgentServiceServer, player: Player): AgentServer?
	for _, agent in self.agents do
		if agent.player == player then
			return agent
		end
	end

	return nil
end

type AgentServer = AgentServer.AgentServer

type AgentServiceServer = typeof(AgentServiceServer) & {
	agents: { AgentServer },
}

return AgentServiceServer :: AgentServiceServer
