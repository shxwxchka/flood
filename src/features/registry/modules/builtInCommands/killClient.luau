local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)

return function()
	RegistryServiceClient:registerCommand({
		name = "kill",
		callback = function() end,
	})
end
