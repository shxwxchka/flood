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
					local message = DEFAULT_MESSAGE
					local words = table.clone(args)

					table.remove(words, 1)

					for i, word in words do
						message = i == 1 and word or message .. " " .. word
					end

					targetPlayer:Kick(message)

					OutputServiceServer:messageOnClient(
						player,
						"Dropped " .. targetPlayerName .. " from server (" .. message .. ")"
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
