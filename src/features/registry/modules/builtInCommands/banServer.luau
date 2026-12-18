local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)

local DEFAULT_REASON = "Banned from server"

return function()
	RegistryServiceServer:registerCommand({
		name = "ban",
		callback = function(player, _, args)
			local targetPlayerName = args[1]

			if not targetPlayerName then
				if player then
					OutputServiceServer:messageOnClient(player, "Usage: ban <player name> <duration> <reason>")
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

			local duration = tonumber(args[2])

			if not duration then
				if player then
					OutputServiceServer:messageOnClient(player, "Invalid duration specified")
				end

				return
			end

			local reason = DEFAULT_REASON
			local words = table.clone(args)

			for _ = 1, 2 do
				table.remove(words, 1)
			end

			for i, word in words do
				reason = i == 1 and word or reason .. " " .. word
			end

			Players:BanAsync({
				UserIds = { targetPlayer.UserId },
				Duration = duration,
				DisplayReason = reason,
				PrivateReason = reason,
				ExcludeAltAccounts = false,
				ApplyToUniverse = true,
			})
		end,
		flags = { admin = true },
	})
end
