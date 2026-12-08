local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)

return function()
	RegistryServiceClient:registerCommand({
		name = "kick",
		callback = function() end,
		autoComplete = function(_, args)
			print(args)

			if #args == 1 then
				local playersNames = {}

				for _, player in Players:GetPlayers() do
					table.insert(playersNames, player.Name)
				end

				return playersNames
			end

			return {}
		end,
	})
end
