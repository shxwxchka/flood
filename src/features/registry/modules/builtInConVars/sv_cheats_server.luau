local ServerScriptService = game:GetService("ServerScriptService")

local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)

return function()
	RegistryServiceServer:registerConVar({ name = "sv_cheats", value = "0", flags = { notify = true } })
end
