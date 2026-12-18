--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RegistryServiceUtils = require(script.Parent.RegistryServiceUtils)
local Charm = require(ReplicatedStorage.Packages.Charm)
local Networker = require(ReplicatedStorage.Packages.Networker)
local Hook = require(ReplicatedStorage.Source.Core.Util.Hook)
local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)
local StateService = require(ReplicatedStorage.Source.Features.State.StateService)

local builtInHooks = ReplicatedStorage.Source.Features.Registry.Modules.BuiltInHooks
local builtInCommands = ReplicatedStorage.Source.Features.Registry.Modules.BuiltInCommands
local builtInConVars = ReplicatedStorage.Source.Features.Registry.Modules.BuiltInConVars

local RegistryServiceClient = {}

type ClientCommandArgs = RegistryServiceUtils.CommandArgs
type ClientCommandCallback = (name: string, args: ClientCommandArgs) -> ()
type ClientCommandAutoComplete = (name: string, args: ClientCommandArgs) -> (ClientCommandArgs, boolean)

type ClientCommand = {
	name: string,
	callback: ClientCommandCallback,
	autoComplete: ClientCommandAutoComplete?,
}

type RegisterClientCommandConfig = {
	name: string,
	callback: ClientCommandCallback,
	autoComplete: ClientCommandAutoComplete?,
}

type RegisterClientConVarConfig = {
	name: string,
	value: string?,
}

local function isCommandHasServerSide(serverCommandNames: { string }, name: string): boolean
	return table.find(serverCommandNames, name) and true or false
end

function RegistryServiceClient.init(self: RegistryServiceClient)
	self.networker = Networker.client.new("RegistryService", self)
	self.commands = {}
	self.serverCommandsNames = Charm.atom(self:getServerCommandsNames())

	for _, builtInHook in builtInHooks:GetChildren() do
		local BuiltInHook = require(builtInHook) :: () -> ()

		BuiltInHook()
	end

	for _, builtInCommand in builtInCommands:GetChildren() do
		local BuiltInCommand = require(builtInCommand) :: () -> ()

		BuiltInCommand()
	end

	for _, builtInConVar in builtInConVars:GetChildren() do
		local BuiltInConVar = require(builtInConVar) :: () -> ()

		BuiltInConVar()
	end
end

function RegistryServiceClient.registerCommand(self: RegistryServiceClient, config: RegisterClientCommandConfig)
	self.commands[config.name] = {
		name = config.name,
		callback = config.callback,
		autoComplete = config.autoComplete,
	}
end

function RegistryServiceClient.runCommand(self: RegistryServiceClient, name: string, args: ClientCommandArgs)
	local targetCommand: ClientCommand?
	local hasServerSide = isCommandHasServerSide(self.serverCommandsNames(), name)

	for _, command in self.commands do
		if command.name == name then
			targetCommand = command

			break
		end
	end

	if targetCommand and not hasServerSide then
		if Hook:run("runCommand", name, args) then
			targetCommand.callback(name, args)
		end
	elseif not hasServerSide then
		OutputServiceClient:message(string.format(RegistryServiceUtils.UNKNOWN_COMMAND_MESSAGE, name))
	end

	if hasServerSide then
		self:askRunCommandOnServer(name, args)
	end
end

function RegistryServiceClient.askRunCommandOnServer(
	self: RegistryServiceClient,
	name: string,
	args: ClientCommandArgs?
)
	self.networker:fire("askRunCommandOnServer", name, args)
end

function RegistryServiceClient.updateServerCommandsNames(self: RegistryServiceClient, serverCommandsNames: { string })
	self.serverCommandsNames(serverCommandsNames)
end

function RegistryServiceClient.getServerCommandsNames(self: RegistryServiceClient): { string }
	return self.networker:fetch("getServerCommandsNames") :: { string }
end

function RegistryServiceClient.registerConVar(self: RegistryServiceClient, config: RegisterClientConVarConfig)
	if not StateService:getNodeParam("ConVars", config.name) then
		StateService:getNodeParam("ConVars", config.name, config.value or "")
	end

	self:registerCommand({
		name = config.name,
		callback = function(_, args)
			local hasServerSide = isCommandHasServerSide(self.serverCommandsNames(), config.name)

			if not hasServerSide then
				self:setConVar(config.name, (args and args[1]) or "")
			end
		end,
		autoComplete = function(_, args)
			return {}, args and #args <= 1 or false
		end,
	})
end

function RegistryServiceClient.setConVar(_self: RegistryServiceClient, name: string, value: string?)
	StateService:setNodeParams("ConVars", { [name] = value })
end

function RegistryServiceClient.getConVar(_self: RegistryServiceClient, name: string): string?
	return StateService:getNodeParam("ConVars", name)
end

function RegistryServiceClient.conVarChanged(
	_self: RegistryServiceClient,
	name: string,
	callback: (newValue: string?) -> ()
)
	return StateService:nodeParamChanged("ConVars", name, callback)
end

type RegistryServiceClient = typeof(RegistryServiceClient) & {
	networker: Networker.Client,
	commands: { [string]: ClientCommand },
	serverCommandsNames: Charm.Atom<{ string }>,
}

return RegistryServiceClient :: RegistryServiceClient
