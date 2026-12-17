local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local PropsServiceServer = require(ServerScriptService.Features.Props.PropsServiceServer)

local WaterServiceServer = {}

function WaterServiceServer.init(_self: WaterServiceServer)
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Include
	overlapParams.FilterDescendantsInstances = { Workspace:FindFirstChild("Water") :: Model }

	RunService.Heartbeat:Connect(function()
		for _, prop in PropsServiceServer.props do
			local primaryPart = prop.PrimaryPart

			if primaryPart then
			end
		end
	end)
end

type WaterServiceServer = typeof(WaterServiceServer)

return WaterServiceServer :: WaterServiceServer
