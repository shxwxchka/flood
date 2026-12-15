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
				local targetWater = false

				for _, water in Workspace:GetPartBoundsInBox(primaryPart.CFrame, primaryPart.Size, overlapParams) do
					targetWater = water

					break
				end

				if targetWater then
					for _, attachment in primaryPart:GetChildren() do
						if attachment:IsA("Attachment") then
							local vectorForcePath = attachment:FindFirstChild("VectorForcePath") :: ObjectValue
							local vectorForce = vectorForcePath.Value :: VectorForce

							local waterSurfaceY = targetWater.Position.Y + (targetWater.Size.Y / 2)
							local depth = math.max(0, waterSurfaceY - attachment.WorldPosition.Y)
							local forceY = primaryPart.AssemblyMass / (#primaryPart:GetChildren() / 2) * depth

							vectorForce.Force = Vector3.new(0, forceY, 0)
						end
					end
				end
			end
		end
	end)
end

type WaterServiceServer = typeof(WaterServiceServer)

return WaterServiceServer :: WaterServiceServer
