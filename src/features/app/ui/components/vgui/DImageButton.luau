local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

local e = React.createElement

type DImageButtonProps = {
	AnchorPoint: Vector2?,
	Position: UDim2?,
	Size: UDim2?,
	Image: string?,
	ImageColor3: Color3?,
	ResampleMode: Enum.ResamplerMode?,
	ZIndex: number?,
	MouseEnter: (() -> ())?,
	MouseLeave: (() -> ())?,
	DoLeftClickDown: (() -> ())?,
	DoLeftClickUp: (() -> ())?,
	DoRightClickDown: (() -> ())?,
	DoRightClickUp: (() -> ())?,
	children: React.ReactNode?,
}

local DEFAULTS = {
	Size = UDim2.fromOffset(24, 24),
	Image = "",
}

return function(props: DImageButtonProps)
	return e("ImageButton", {
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size or DEFAULTS.Size,
		BackgroundTransparency = 1,
		Image = props.Image or DEFAULTS.Image,
		ImageColor3 = props.ImageColor3,
		ResampleMode = props.ResampleMode,
		ZIndex = props.ZIndex,
		[React.Event.MouseEnter] = function()
			if props.MouseEnter then
				props.MouseEnter()
			end
		end,
		[React.Event.MouseLeave] = function()
			if props.MouseLeave then
				props.MouseLeave()
			end
		end,
		[React.Event.MouseButton1Down] = function()
			if props.DoLeftClickDown then
				props.DoLeftClickDown()
			end
		end,
		[React.Event.MouseButton1Up] = function()
			if props.DoLeftClickUp then
				props.DoLeftClickUp()
			end
		end,
		[React.Event.MouseButton2Down] = function()
			if props.DoRightClickDown then
				props.DoRightClickDown()
			end
		end,
		[React.Event.MouseButton2Up] = function()
			if props.DoRightClickUp then
				props.DoRightClickUp()
			end
		end,
	}, props.children)
end
