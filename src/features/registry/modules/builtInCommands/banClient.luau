local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)

local DEFAULT_DURATIONS = { "-1", "60", "120", "180", "240", "300" }

return function()
	RegistryServiceClient:registerCommand({
		name = "ban",
		callback = function() end,
		autoComplete = function(_, args)
			if #args == 1 then
				local playersNames = {}

				for _, player in Players:GetPlayers() do
					table.insert(playersNames, player.Name)
				end

				return playersNames, true
			elseif #args == 2 then
				return DEFAULT_DURATIONS, true
			end

			return {}, true
		end,
	})
end
