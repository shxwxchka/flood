local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Charm = require(ReplicatedStorage.Packages.Charm)
local Signal = require(ReplicatedStorage.Packages.Signal)
local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)

local AgentServer = {}
AgentServer.__index = AgentServer

local function setAgentAttribute(player: Player, attributeName: string, attributeValue: any)
	player:SetAttribute("_agent" .. attributeName, attributeValue)
end

function AgentServer.new(player: Player): AgentServer
	local self = setmetatable({
		player = player,
		loaded = Charm.atom(false),
		kicked = Charm.atom(false),
		destroyed = Signal.new(),
	}, AgentServer)

	setAgentAttribute(player, "Loaded", false)
	setAgentAttribute(player, "Kicked", false)

	Charm.subscribe(function()
		return self.loaded()
	end, function(newValue: boolean)
		setAgentAttribute(player, "Loaded", newValue)
	end)

	Charm.subscribe(function()
		return self.kicked()
	end, function(newValue: boolean)
		setAgentAttribute(player, "Kicked", newValue)
	end)

	player:SetAttribute("agentInitedOnServer", true)

	return self
end

function AgentServer.kick(self: AgentServer, reason: string?)
	reason = reason or "Kicked from server"

	self.player:Kick(reason)

	OutputServiceServer:messageAllClients("Dropped " .. self.player.Name .. " from server (" .. reason .. ")")

	self.kicked(true)
end

function AgentServer.destroy(self: AgentServer)
	if not self.kicked() then
		self:kick("Disconnected by user")
	end

	self.destroyed:Fire()
end

export type AgentServer = typeof(setmetatable(
	{} :: {
		player: Player,
		loaded: Charm.Atom<boolean>,
		kicked: Charm.Atom<boolean>,
		destroyed: Signal.Signal<>,
	},
	AgentServer
))

return AgentServer
