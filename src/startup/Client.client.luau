local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MovementServiceClient = require(ReplicatedStorage.Source.Features.Movement.MovementServiceClient)
local UI = require(script.Parent.UI)
local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)
local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)

OutputServiceClient:init()
RegistryServiceClient:init()
MovementServiceClient:init()
UI:mount()
