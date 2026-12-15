local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RegistryServiceUtils = require(script.Parent.RegistryServiceUtils)
local Charm = require(ReplicatedStorage.Packages.Charm)
local Networker = require(ReplicatedStorage.Packages.Networker)
local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)

local builtInCommands = ReplicatedStorage.Source.Features.Registry.Modules.BuiltInCommands

local RegistryServiceClient = {}

type CommandCallback = (name: string, args: { string }?) -> ()
type CommandAutoComplete = (name: string, args: { string }?) -> ({ string }, boolean)

type Command = {
	name: string,
	callback: CommandCallback,
	autoComplete: CommandAutoComplete?,
}

type RegisterCommandConfig = {
	name: string,
	callback: CommandCallback,
	autoComplete: CommandAutoComplete?,
}

function RegistryServiceClient.init(self: RegistryServiceClient)
	self.networker = Networker.client.new("RegistryService", self)
	self.commands = {}
	self.serverCommandsNames = Charm.atom(self:getServerCommandsNames())

	for _, builtInCommand in builtInCommands:GetChildren() do
		local BuiltInCommand = require(builtInCommand) :: () -> ()

		BuiltInCommand()
	end
end

function RegistryServiceClient.registerCommand(self: RegistryServiceClient, config: RegisterCommandConfig)
	self.commands[config.name] = {
		name = config.name,
		callback = config.callback,
		autoComplete = config.autoComplete,
	}
end

function RegistryServiceClient.runCommand(self: RegistryServiceClient, name: string, args: { string }?)
	local targetCommand: Command?
	local hasServerSide = table.find(self.serverCommandsNames(), name) and true or false

	for _, command in self.commands do
		if command.name == name then
			targetCommand = command

			break
		end
	end

	if targetCommand then
		targetCommand.callback(name, args)
	elseif not hasServerSide then
		OutputServiceClient:message(string.format(RegistryServiceUtils.UNKNOWN_COMMAND_MESSAGE, name))
	end

	if hasServerSide then
		self:askRunCommandOnServer(name, args)
	end
end

function RegistryServiceClient.askRunCommandOnServer(self: RegistryServiceClient, name: string, args: { string }?)
	self.networker:fire("askRunCommandOnServer", name, args)
end

function RegistryServiceClient.updateServerCommandsNames(self: RegistryServiceClient, serverCommandsNames: { string })
	self.serverCommandNames(serverCommandsNames)
end

function RegistryServiceClient.getServerCommandsNames(self: RegistryServiceClient)
	return self.networker:fetch("getServerCommandsNames") :: { string }
end

type RegistryServiceClient = typeof(RegistryServiceClient) & {
	networker: Networker.Client,
	commands: { Command },
	serverCommandsNames: Charm.Atom<{ string }>,
}

return RegistryServiceClient :: RegistryServiceClient
