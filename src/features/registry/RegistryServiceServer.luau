local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local Charm = require(ReplicatedStorage.Packages.Charm)
local Networker = require(ReplicatedStorage.Packages.Networker)
local Hook = require(ReplicatedStorage.Source.Core.Util.Hook)
local StateService = require(ReplicatedStorage.Source.Features.State.StateService)

local builtInHooks = ServerScriptService.Features.Registry.Modules.BuiltInHooks
local builtInCommands = ServerScriptService.Features.Registry.Modules.BuiltInCommands
local builtInConVars = ServerScriptService.Features.Registry.Modules.BuiltInConVars

local RegistryServiceServer = {}

type CommandCallback = (player: Player?, name: string, args: { string }) -> ()

type Command = {
	name: string,
	callback: CommandCallback,
}

type RegisterCommandConfig = {
	name: string,
	callback: CommandCallback,
}

type RegisterConVarConfig = {
	name: string,
	value: string?,
}

function RegistryServiceServer.init(self: RegistryServiceServer)
	self.networker = Networker.server.new("RegistryService", self, {
		self.askRunCommandOnServer,
		self.getServerCommandsNames,
	})

	self.commands = {}
	self.commandsNames = Charm.atom({})

	Charm.subscribe(function()
		return self.commandsNames()
	end, function()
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
	self.commands[config.name] = {
		name = config.name,
		callback = config.callback,
	}

	local newCommandsNames = table.clone(self.commandsNames())

	table.insert(newCommandsNames, config.name)

	self.commandsNames(newCommandsNames)
end

function RegistryServiceServer.runCommand(self: RegistryServiceServer, player: Player?, name: string, args: { string })
	for _, command in self.commands do
		if command.name == name then
			if Hook:run("runCommand", player, name, args) then
				command.callback(player, name, args)

				break
			end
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

function RegistryServiceServer.getServerCommandsNames(self: RegistryServiceServer): { string }
	return self.commandsNames()
end

function RegistryServiceServer.registerConVar(self: RegistryServiceServer, config: RegisterConVarConfig)
	StateService:setNodeParams("ConVars", { [config.name] = config.value })

	self:registerCommand({
		name = config.name,
		callback = function(_, _, args)
			self:setConVar(config.name, (args and args[1]) or nil)
		end,
	})
end

function RegistryServiceServer.setConVar(_self: RegistryServiceServer, name: string, value: string?)
	StateService:setNodeParams("ConVars", { [name] = value })

	if value then
		OutputServiceServer:messageAllClients('Setted server var "' .. name .. '" to ' .. value, "warn")
	else
		OutputServiceServer:messageAllClients('Removed server var "' .. name .. '"', "warn")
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
	commands: { [string]: Command },
	commandsNames: Charm.Atom<{ string }>,
}

return RegistryServiceServer :: RegistryServiceServer
