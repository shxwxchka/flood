local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Charm = require(ReplicatedStorage.Packages.Charm)
local Networker = require(ReplicatedStorage.Packages.Networker)

local builtInCommands = ServerScriptService.Features.Registry.Modules.BuiltInCommands

local RegistryServiceServer = {}

type CommandCallback = (player: Player?, name: string, args: { string }?) -> ()

type Command = {
	name: string,
	callback: CommandCallback,
}

type RegisterCommandConfig = {
	name: string,
	callback: CommandCallback,
}

function RegistryServiceServer.init(self: RegistryServiceServer)
	self.networker = Networker.server.new("RegistryService", self, {
		self.askRunCommandOnServer,
		self.getServerCommandsNames,
	})

	self.commands = {}
	self.commandsNames = Charm.atom({})

	Charm.subscribe(self.commandsNames, function()
		self:updateServerCommandsNames()
	end)

	for _, builtInCommand in builtInCommands:GetChildren() do
		local BuiltInCommand = require(builtInCommand) :: () -> ()

		BuiltInCommand()
	end
end

function RegistryServiceServer.registerCommand(self: RegistryServiceServer, config: RegisterCommandConfig)
	self.commands[config.name] = {
		name = config.name,
		callback = config.callback,
	}

	local newCommandsNames = table.clone(self.commandsNames())

	table.insert(newCommandsNames, config.name)

	self.commandsNames(newCommandsNames)
end

function RegistryServiceServer.runCommand(self: RegistryServiceServer, player: Player?, name: string, args: { string }?)
	for _, command in self.commands do
		if command.name == name then
			command.callback(player, name, args)

			break
		end
	end
end

function RegistryServiceServer.askRunCommandOnServer(
	self: RegistryServiceServer,
	player: Player?,
	name: string,
	args: { string }?
)
	if typeof(name) ~= "string" then
		return
	end

	local filteredArgs = {}

	if typeof(args) == "table" then
		for _, arg in args do
			if type(arg) == "string" then
				table.insert(filteredArgs, arg)
			end
		end
	end

	self:runCommand(player, name, filteredArgs)
end

function RegistryServiceServer.updateServerCommandsNames(self: RegistryServiceServer)
	self.networker:fireAll("updateServerCommandsNames", self.commandsNames())
end

function RegistryServiceServer.getServerCommandsNames(self: RegistryServiceServer)
	return self.commandsNames()
end

type RegistryServiceServer = typeof(RegistryServiceServer) & {
	commands: { Command },
	commandsNames: Charm.Atom<{ string }>,
}

return RegistryServiceServer :: RegistryServiceServer
