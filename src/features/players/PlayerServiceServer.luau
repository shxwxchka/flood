local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)

local PlayerServiceServer = {}

function PlayerServiceServer.init(self: PlayerServiceServer)
	Players.CharacterAutoLoads = false

	local function onPlayerAdded(player: Player)
		player:SetAttribute("kicked", false)
	end

	local function onPlayerRemoving(player: Player)
		local kicked = player:GetAttribute("kicked") :: boolean

		if kicked then
			return
		end

		self:disconnect(player)
	end

	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
end

function PlayerServiceServer.kick(_self: PlayerServiceServer, player: Player, reason: string?)
	local kicked = player:GetAttribute("kicked") :: boolean

	if kicked then
		return
	end

	player:Kick(reason or "Kicked from server")

	OutputServiceServer:messageAllClients("Dropped " .. player.Name .. " from server (" .. reason .. ")")

	player:SetAttribute("kicked", true)
end

function PlayerServiceServer.disconnect(self: PlayerServiceServer, player: Player)
	self:kick(player, "Disconnected by user")
end

type PlayerServiceServer = typeof(PlayerServiceServer)

return PlayerServiceServer :: PlayerServiceServer
