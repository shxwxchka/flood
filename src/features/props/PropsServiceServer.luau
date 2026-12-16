local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PropsConfig = require(ReplicatedStorage.Source.Features.Props.Modules.PropsConfig)
local PropsServiceServerUtils = require(script.Parent.PropsServiceServerUtils)

local DEFAULT_SPAWN_CFRAME = CFrame.new(0, 4, 0)

local PropsServiceServer = {}

function PropsServiceServer.init(self: PropsServiceServer)
	self.props = {}

	local propsStorage = Instance.new("Folder")
	propsStorage.Name = "PropsStorage"
	propsStorage.Parent = Workspace

	self.propsStorage = propsStorage

	--self:spawnProp("cube")
end

function PropsServiceServer.spawnProp(self: PropsServiceServer, name: string, cframe: CFrame)
	local propConfig = PropsConfig[name]

	if not propConfig then
		return
	end

	local prop = Instance.new("Model")
	local model = propConfig.model:Clone()

	local primaryPart = model:FindFirstChild("PrimaryPart") :: BasePart?

	if primaryPart then
		prop.PrimaryPart = primaryPart
	end

	PropsServiceServerUtils:createAttachments(prop, propConfig.physics.water.attachments)
	PropsServiceServerUtils:createVectorForces(prop)

	model:PivotTo(cframe or DEFAULT_SPAWN_CFRAME)

	model.Name = "Model"
	prop.Name = name
	model.Parent = prop
	prop.Parent = self.propsStorage

	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part:SetNetworkOwner(nil)
		end
	end

	table.insert(self.props, prop)

	return model
end

type PropsServiceServer = typeof(PropsServiceServer) & {
	props: { Model },
	propsStorage: Folder,
}

return PropsServiceServer :: PropsServiceServer
