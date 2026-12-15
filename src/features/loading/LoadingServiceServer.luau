local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AgentServiceServer = require(ServerScriptService.Features.Agents.AgentServiceServer)
local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local Networker = require(ReplicatedStorage.Packages.Networker)

local LoadingServiceServer = {}

function LoadingServiceServer.init(self: LoadingServiceServer)
	self.networker = Networker.server.new("LoadingService", self, {
		self.finished,
		self.canceled,
	})
end

function LoadingServiceServer.finished(_self: LoadingServiceServer, player: Player)
	local agent = AgentServiceServer:getAgentFromPlayer(player)

	if agent then
		agent.loaded(true)

		OutputServiceServer:messageAllClients(player.Name .. " client loaded")
	end
end

function LoadingServiceServer.canceled(_self: LoadingServiceServer, player: Player)
	local agent = AgentServiceServer:getAgentFromPlayer(player)

	agent:destroy()
end

type LoadingServiceServer = typeof(LoadingServiceServer) & {
	networker: Networker.Server,
}

return LoadingServiceServer :: LoadingServiceServer
