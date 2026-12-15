local PropsServiceServerUtils = {}

function PropsServiceServerUtils.createAttachments(_self: PropsServiceServerUtils, prop: Model, offsets: { Vector3 })
	local primaryPart = prop.PrimaryPart

	if not primaryPart then
		return
	end

	for _, offset in offsets do
		local size = primaryPart.Size
		local x = size.X / 2 * offset.X
		local y = size.Y / 2 * offset.Y
		local z = size.Z / 2 * offset.Z

		local attachment = Instance.new("Attachment")
		attachment.Position = Vector3.new(x, y, z)
		attachment.Visible = true
		attachment.Parent = primaryPart
	end
end

function PropsServiceServerUtils.createVectorForces(_self: PropsServiceServerUtils, prop: Model)
	local primaryPart = prop.PrimaryPart

	if not primaryPart then
		return
	end

	for _, attachment in primaryPart:GetChildren() do
		if attachment:IsA("Attachment") then
			local vectorForce = Instance.new("VectorForce")
			vectorForce.RelativeTo = Enum.ActuatorRelativeTo.World
			vectorForce.Attachment0 = attachment
			vectorForce.Force = Vector3.zero
			vectorForce.Parent = primaryPart

			local vectorForcePath = Instance.new("ObjectValue")
			vectorForcePath.Name = "VectorForcePath"
			vectorForcePath.Value = vectorForce
			vectorForcePath.Parent = attachment
		end
	end
end

type PropsServiceServerUtils = typeof(PropsServiceServerUtils)

return PropsServiceServerUtils :: PropsServiceServerUtils
