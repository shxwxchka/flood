local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hook = require(ReplicatedStorage.Source.Core.Util.Hook)
local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)
local Admins = require(ReplicatedStorage.Source.Features.Registry.Modules.Admins)

local localPlayer = Players.LocalPlayer

local ADMIN_COMMANDS = {}

return function()
	Hook:add("runCommand", "permissions", function(name: string)
		local isPlayerAdmin = table.find(Admins, localPlayer.UserId) and true or false
		local isAdminCommand = table.find(ADMIN_COMMANDS, name) and true or false

		if not isPlayerAdmin and isAdminCommand then
			OutputServiceClient:message("You dont have permission to run this command", "error")

			return false
		end

		return true
	end)
end
