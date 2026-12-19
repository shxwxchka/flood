local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local PlayerServiceServer = require(ServerScriptService.Features.Players.PlayerServiceServer)
local Networker = require(ReplicatedStorage.Packages.Networker)

local LoadingServiceServer = {}

function LoadingServiceServer.init(self: LoadingServiceServer)
	self.networker = Networker.server.new("LoadingService", self, {
		self.finished,
		self.canceled,
	})
end

function LoadingServiceServer.finished(_self: LoadingServiceServer, player: Player)
	OutputServiceServer:messageAllClients(player.Name .. " client loaded")
end

function LoadingServiceServer.canceled(_self: LoadingServiceServer, player: Player)
	PlayerServiceServer:disconnect(player)
end

type LoadingServiceServer = typeof(LoadingServiceServer) & {
	networker: Networker.Server,
}

return LoadingServiceServer :: LoadingServiceServer
