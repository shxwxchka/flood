local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local Hook = require(ReplicatedStorage.Source.Core.Util.Hook)
local Admins = require(ReplicatedStorage.Source.Features.Registry.Modules.Admins)

local ADMIN_COMMANDS = {
	--"kick",
	--"ban",
	--"sv_cheats",
}

return function()
	Hook:add("runCommand", "permissions", function(player: Player?, name: string)
		if not player then
			return true
		end

		local isPlayerAdmin = table.find(Admins, player.UserId) and true or false
		local isAdminCommand = table.find(ADMIN_COMMANDS, name) and true or false

		if not isPlayerAdmin and isAdminCommand then
			OutputServiceServer:messageOnClient(player, "You dont have permission to run this command", "error")

			return false
		end

		return true
	end)
end
