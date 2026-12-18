local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)

return function()
	RegistryServiceServer:registerCommand({
		name = "kill",
		callback = function(player)
			if not player then
				return
			end

			local character = player.Character

			if not character then
				return
			end

			local humanoid = character:FindFirstChild("Humanoid") :: Humanoid?

			if not humanoid or humanoid.Health <= 0 then
				return
			end

			humanoid.Health = 0

			OutputServiceServer:messageOnClient(player, player.Name .. " killed!")
		end,
		flags = {},
	})
end
