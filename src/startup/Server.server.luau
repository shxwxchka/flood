local ServerScriptService = game:GetService("ServerScriptService")

local AgentServiceServer = require(ServerScriptService.Features.Agents.AgentServiceServer)
local LoadingServiceServer = require(ServerScriptService.Features.Loading.LoadingServiceServer)
local OutputServiceServer = require(ServerScriptService.Features.Output.OutputServiceServer)
local PropsServiceServer = require(ServerScriptService.Features.Props.PropsServiceServer)
local RegistryServiceServer = require(ServerScriptService.Features.Registry.RegistryServiceServer)

OutputServiceServer:init()
RegistryServiceServer:init()
PropsServiceServer:init()
AgentServiceServer:init()
LoadingServiceServer:init()
