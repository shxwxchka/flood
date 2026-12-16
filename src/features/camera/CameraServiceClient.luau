local Workspace = game:GetService("Workspace")

local CameraServiceClient = {}

function CameraServiceClient.init(_self: CameraServiceClient)
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	Workspace.CurrentCamera.CFrame = CFrame.new(0, 0, 24)
end

type CameraServiceClient = typeof(CameraServiceClient)

return CameraServiceClient :: CameraServiceClient
