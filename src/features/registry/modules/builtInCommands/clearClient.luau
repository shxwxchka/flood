local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)
local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)

return function()
	RegistryServiceClient:registerCommand({
		name = "clear",
		callback = function()
			OutputServiceClient:clear()
		end,
	})
end
