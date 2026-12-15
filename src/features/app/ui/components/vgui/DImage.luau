local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

local e = React.createElement

type DImageProps = {
	AnchorPoint: Vector2?,
	Position: UDim2?,
	Size: UDim2?,
	Image: string?,
	ImageColor3: Color3?,
	ZIndex: number?,
	children: React.ReactNode?,
}

local DEFAULTS = {
	Size = UDim2.fromOffset(24, 24),
	Image = "",
}

return function(props: DImageProps)
	return e("ImageLabel", {
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size or DEFAULTS.Size,
		BackgroundTransparency = 1,
		Image = props.Image or DEFAULTS.Image,
		ImageColor3 = props.ImageColor3,
		ZIndex = props.ZIndex,
	}, props.children)
end
