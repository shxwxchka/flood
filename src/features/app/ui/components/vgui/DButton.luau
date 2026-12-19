local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local Fonts = require(ReplicatedStorage.Source.Core.UI.Fonts)
local useMouseUnlocker = require(ReplicatedStorage.Source.Core.UI.Hooks.useMouseUnlocker)

local e = React.createElement

type DButtonProps = {
	AnchorPoint: Vector2?,
	Position: UDim2?,
	Size: UDim2?,
	Text: string?,
	TextXAlignment: Enum.TextXAlignment?,
	TextYAlignment: Enum.TextYAlignment?,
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
	Size = UDim2.fromOffset(250, 30),
	Text = "",
}

local COLORS = {
	BACKGROUND_IDLE = Color3.fromRGB(228, 228, 228),
	BACKGROUND_HOVERED = Color3.fromRGB(241, 241, 241),
	BACKGROUND_HOLD = Color3.fromRGB(83, 180, 245),
	TEXT_IDLE = Color3.fromRGB(81, 81, 81),
	TEXT_HOVERED = Color3.fromRGB(32, 115, 180),
	TEXT_HOLD = Color3.fromRGB(255, 255, 255),
}

return function(props: DButtonProps)
	local ref = React.useRef(nil :: TextButton?)

	local backgroundColor3, setBackgroundColor3 = React.useState(COLORS.BACKGROUND_IDLE)
	local textColor3, setTextColor3 = React.useState(COLORS.TEXT_IDLE)

	useMouseUnlocker(ref)

	return e("TextButton", {
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size or DEFAULTS.Size,
		BackgroundColor3 = backgroundColor3,
		Text = props.Text or DEFAULTS.Text,
		TextColor3 = textColor3,
		TextSize = 14,
		FontFace = Fonts.RobotoMonoLight,
		TextXAlignment = props.TextXAlignment,
		TextYAlignment = props.TextYAlignment,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		ZIndex = props.ZIndex,
		ref = ref,
		[React.Event.MouseEnter] = function()
			setBackgroundColor3(COLORS.BACKGROUND_HOVERED)
			setTextColor3(COLORS.TEXT_HOVERED)

			if props.MouseEnter then
				props.MouseEnter()
			end
		end,
		[React.Event.MouseLeave] = function()
			setBackgroundColor3(COLORS.BACKGROUND_IDLE)
			setTextColor3(COLORS.TEXT_IDLE)

			if props.MouseLeave then
				props.MouseLeave()
			end
		end,
		[React.Event.MouseButton1Down] = function()
			setBackgroundColor3(COLORS.BACKGROUND_HOLD)
			setTextColor3(COLORS.TEXT_HOLD)

			if props.DoLeftClickDown then
				props.DoLeftClickDown()
			end
		end,
		[React.Event.MouseButton1Up] = function()
			setBackgroundColor3(COLORS.BACKGROUND_HOVERED)
			setTextColor3(COLORS.TEXT_HOVERED)

			if props.DoLeftClickUp then
				props.DoLeftClickUp()
			end
		end,
		[React.Event.MouseButton2Down] = function()
			setBackgroundColor3(COLORS.BACKGROUND_HOLD)
			setTextColor3(COLORS.TEXT_HOLD)

			if props.DoRightClickDown then
				props.DoRightClickDown()
			end
		end,
		[React.Event.MouseButton2Up] = function()
			setBackgroundColor3(COLORS.BACKGROUND_HOVERED)
			setTextColor3(COLORS.TEXT_HOVERED)

			if props.DoRightClickUp then
				props.DoRightClickUp()
			end
		end,
	}, props.children)
end
