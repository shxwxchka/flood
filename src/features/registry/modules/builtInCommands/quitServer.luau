local ServerScriptService = game:GetService("ServerScriptService")

local PlayerServiceServer = require(ServerScriptService.Features.Players.PlayerServiceServer)
local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)

return function()
	RegistryServiceServer:registerCommand({
		name = "quit",
		callback = function(player)
			if not player then
				return
			end

            PlayerServiceServer:disconnect(player)
		end,
	})
end
