local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local Hook = require(ReplicatedStorage.Source.Core.Util.Hook)
local RegistryServiceUtils = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceUtils)

type ConVarFlags = RegistryServiceUtils.ConVarFlags

return function()
	Hook:add("setConVar", "notify", function(_, name: string, value: string?, flags: ConVarFlags)
		if flags.notify then
			OutputServiceServer:messageAllClients('Setted server var "' .. name .. '" to ' .. value, "warn")
		end

		return true
	end)
end
