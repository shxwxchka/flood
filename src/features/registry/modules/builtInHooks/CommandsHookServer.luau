local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)
local Hook = require(ReplicatedStorage.Source.Core.Util.Hook)
local Admins = require(ReplicatedStorage.Source.Features.Registry.Modules.Admins)
local RegistryServiceUtils = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceUtils)

type CommandFlags = RegistryServiceUtils.CommandFlags

return function()
	Hook:add("runCommand", "cheat", function(player: Player?, _, _, flags: CommandFlags?)
		if not player then
			return true
		end

		local isCheatsDisabled = tonumber(RegistryServiceServer:getConVar("sv_cheats")) <= 0

		print(isCheatsDisabled)

		if isCheatsDisabled and flags and flags.cheat then
			OutputServiceServer:messageAllClients("Cheats disabled", "warn")

			return false
		end

		return true
	end)

	Hook:add("runCommand", "admin", function(player: Player?, _, _, flags: CommandFlags?)
		if not player then
			return true
		end

		local isPlayerAdmin = table.find(Admins, player.UserId) and true or false

		if not isPlayerAdmin and flags.admin then
			OutputServiceServer:messageOnClient(player, "You dont have permission to run this command", "error")

			return false
		end

		return true
	end)
end
