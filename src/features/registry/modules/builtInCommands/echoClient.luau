local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)
local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)

return function()
	RegistryServiceClient:registerCommand({
		name = "echo",
		callback = function(_, args)
			local message = ""

			for i, word in args do
				message = i == 1 and word or message .. " " .. word
			end

			OutputServiceClient:message(message)
		end,
		autoComplete = function()
			return {}, true
		end,
	})
end
