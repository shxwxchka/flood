local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Charm = require(ReplicatedStorage.Packages.Charm)
local Networker = require(ReplicatedStorage.Packages.Networker)
local Hook = require(ReplicatedStorage.Source.Core.Util.Hook)
local RegistryServiceUtils = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceUtils)
local StateService = require(ReplicatedStorage.Source.Features.State.StateService)

local builtInHooks = ServerScriptService.Features.Registry.Modules.BuiltInHooks
local builtInCommands = ServerScriptService.Features.Registry.Modules.BuiltInCommands
local builtInConVars = ServerScriptService.Features.Registry.Modules.BuiltInConVars

local RegistryServiceServer = {}

type ServerCommandArgs = RegistryServiceUtils.CommandArgs
type ServerCommandCallback = (player: Player?, name: string, args: ServerCommandArgs) -> ()
type ServerCommandFlags = RegistryServiceUtils.CommandFlags

type ServerCommand = {
	name: string,
	callback: ServerCommandCallback,
	flags: ServerCommandFlags?,
}

type RegisterCommandConfig = {
	name: string,
	callback: ServerCommandCallback,
	flags: ServerCommandFlags?,
}

type ServerConVarFlags = RegistryServiceUtils.ConVarFlags

type ServerConVar = {
	name: string,
	value: string?,
	flags: ServerConVarFlags?,
}

type RegisterConVarConfig = {
	name: string,
	value: string?,
	flags: ServerConVarFlags?,
}

function RegistryServiceServer.init(self: RegistryServiceServer)
	self.networker = Networker.server.new("RegistryService", self, {
		self.askRunCommandOnServer,
		self.getServerCommandsNames,
	})

	self.commands = {}
	self.commandsNames = Charm.atom({})
	self.conVars = {}

	Charm.subscribe(self.commandsNames, function()
		self:updateServerCommandsNames()
	end)

	StateService:addNode("ConVars")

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

function RegistryServiceServer.registerCommand(self: RegistryServiceServer, config: RegisterCommandConfig)
	assert(not self.commands[config.name], "Command is already registrated")

	self.commands[config.name] = {
		name = config.name,
		callback = config.callback,
		flags = config.flags,
	}

	local newCommandsNames = table.clone(self.commandsNames())

	table.insert(newCommandsNames, config.name)

	self.commandsNames(newCommandsNames)
end

function RegistryServiceServer.runCommand(
	self: RegistryServiceServer,
	player: Player?,
	name: string,
	args: ServerCommandArgs
)
	local command = self.commands[name]

	if command then
		local flags = command.flags or {}

		if Hook:run("runCommand", player, name, args, flags) then
			command.callback(player, name, args, flags)
		end
	end
end

function RegistryServiceServer.askRunCommandOnServer(
	self: RegistryServiceServer,
	player: Player?,
	name: string,
	args: ServerCommandArgs?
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

function RegistryServiceServer.getServerCommandsNames(self: RegistryServiceServer): { string }
	return self.commandsNames()
end

function RegistryServiceServer.registerConVar(self: RegistryServiceServer, config: RegisterConVarConfig)
	local isConVarRegistrated = table.find(self.conVars, config.name)

	assert(not isConVarRegistrated, "ConVar is already registrated")

	StateService:setNodeParams("ConVars", { [config.name] = config.value })

	self:registerCommand({
		name = config.name,
		callback = function(player, _, args)
			self:setConVar(player, config.name, (args and args[1]) or nil)
		end,
	})

	self.conVars[config.name] = {
		name = config.name,
		value = config.value,
		flags = config.flags,
	}
end

function RegistryServiceServer.setConVar(self: RegistryServiceServer, player: Player?, name: string, value: string?)
	local conVar = self.conVars[name]

	if conVar then
		if Hook:run("setConVar", player, name, value, conVar.flags or {}) then
			StateService:setNodeParams("ConVars", { [name] = value })
		end
	end
end

function RegistryServiceServer.getConVar(_self: RegistryServiceServer, name: string): string?
	return StateService:getNodeParam("ConVars", name)
end

function RegistryServiceServer.conVarChanged(
	_self: RegistryServiceServer,
	name: string,
	callback: (newValue: string?) -> ()
)
	return StateService:nodeParamChanged("ConVars", name, callback)
end

type RegistryServiceServer = typeof(RegistryServiceServer) & {
	networker: Networker.Server,
	commands: { [string]: ServerCommand },
	commandsNames: Charm.Atom<{ string }>,
	conVars: { [string]: ServerConVar },
}

return RegistryServiceServer :: RegistryServiceServer
