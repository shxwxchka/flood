local ServerScriptService = game:GetService("ServerScriptService")

local AgentServiceServer = require(ServerScriptService.Features.Agents.AgentServiceServer)
local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)

return function()
	RegistryServiceServer:registerCommand({
		name = "quit",
		callback = function(player)
			if not player then
				return
			end

			local agent = AgentServiceServer:getAgentFromPlayer(player)

			if agent then
				agent:destroy()
			end
		end,
	})
end
