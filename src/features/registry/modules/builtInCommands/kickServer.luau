local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local PlayerServiceServer = require(ServerScriptService.Features.Players.PlayerServiceServer)
local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)

return function()
	RegistryServiceServer:registerCommand({
		name = "kick",
		callback = function(player, _, args)
			local targetPlayerName = args[1]

			if not targetPlayerName then
				if player then
					OutputServiceServer:messageOnClient(player, "Usage: kick <player name> <reason>")
				end

				return
			end

			local targetPlayer = Players:FindFirstChild(targetPlayerName) :: Player?

			if not targetPlayer then
				if player then
					OutputServiceServer:messageOnClient(player, 'Player "' .. targetPlayerName .. '" not found')
				end

				return
			end

			local reason
			local words = table.clone(args)

			table.remove(words, 1)

			for _, word in words do
				if not reason then
					reason = word
				else
					reason = reason .. " " .. word
				end
			end

			PlayerServiceServer:kick(targetPlayer, reason)
		end,
		flags = { admin = true, cheat = true },
	})
end
