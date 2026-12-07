local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)

local DEFAULT_MESSAGE = "Kicked from server"

return function()
	RegistryServiceServer:registerCommand({
		name = "kick",
		callback = function(player, _, args)
			local targetPlayerName = args[1]

			if targetPlayerName then
				local targetPlayer = Players:FindFirstChild(targetPlayerName) :: Player?

				if targetPlayer then
					local message = args[2]

					targetPlayer:Kick(message)

					OutputServiceServer:messageOnClient(
						player,
						"Dropped " .. targetPlayerName .. " from server (" .. (message or DEFAULT_MESSAGE) .. ")"
					)
				else
					OutputServiceServer:messageOnClient(player, 'Player "' .. targetPlayerName .. '" not found')
				end
			else
				OutputServiceServer:messageOnClient(player, "Usage: kick <player name>")
			end
		end,
	})
end
