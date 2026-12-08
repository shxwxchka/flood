return function()
	local part = Instance.new("Part")
	part.Anchored = true
	part.Position = Vector3.zero
	part.Size = Vector3.new(1, 1, 1)
	part.Color = Color3.fromRGB(255, 255, 255)
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth

	return part
end
