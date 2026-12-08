local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local AgentServer = require(ServerScriptService.Features.Agents.Classes.AgentServer)

local AgentServiceServer = {}

function AgentServiceServer.init(self: AgentServiceServer)
	Players.CharacterAutoLoads = false

	local function onPlayerAdded(player: Player)
		AgentServer.new(player)
	end

	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
end

type AgentServiceServer = typeof(AgentServiceServer)

return AgentServiceServer :: AgentServiceServer
