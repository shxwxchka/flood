local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AgentClient = require(ReplicatedStorage.Source.Features.Agents.Classes.AgentClient)

local AgentServiceClient = {}

function AgentServiceClient.init(self: AgentServiceClient)
	self.agents = {}

	local function onPlayerAdded(player: Player)
		if not player:GetAttribute("agentInitedOnServer") :: boolean then
			player:GetAttributeChangedSignal("agentInitedOnServer"):Wait()
		end

		self:createAgent(player)
	end

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
end

function AgentServiceClient.createAgent(self: AgentServiceClient, player: Player): AgentClient
	local agent = AgentClient.new(player)

	table.insert(self.agents, agent)

	agent.destroyed:Once(function()
		local index = table.find(self.agents, agent)

		if index then
			table.remove(self.agents, index)
		end
	end)

	return agent
end

type AgentClient = AgentClient.AgentClient

type AgentServiceClient = typeof(AgentServiceClient) & {
	agents: { AgentClient },
}

return AgentServiceClient :: AgentServiceClient
