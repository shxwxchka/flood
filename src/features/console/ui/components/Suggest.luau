local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local Fonts = require(ReplicatedStorage.Source.Core.UI.Fonts)

local e = React.createElement

type SuggestProps = {
	suggest: string,
	selectedSuggest: string?,
	setSelectedSuggest: (string?) -> (),
	submit: () -> (),
}

local COLORS = {
	SUGGEST = Color3.fromRGB(234, 234, 234),
	SUGGEST_TEXT = Color3.fromRGB(79, 79, 79),
	SUGGEST_SELECTED = Color3.fromRGB(133, 184, 241),
	SUGGEST_TEXT_SELECTED = Color3.fromRGB(255, 255, 255),
}

return function(props: SuggestProps)
	local suggestColor, setSuggestColor = React.useState(COLORS.SUGGEST)
	local suggestTextColor, setSuggestTextColor = React.useState(COLORS.SUGGEST_TEXT)

	local function selected()
		setSuggestColor(COLORS.SUGGEST_SELECTED)
		setSuggestTextColor(COLORS.SUGGEST_TEXT_SELECTED)
	end

	local function deselected()
		setSuggestColor(COLORS.SUGGEST)
		setSuggestTextColor(COLORS.SUGGEST_TEXT)
	end

	React.useEffect(function()
		if props.suggest == props.selectedSuggest then
			selected()
		else
			deselected()
		end
	end, { props.selectedSuggest })

	return e("TextButton", {
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundColor3 = suggestColor,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = props.suggest,
		TextColor3 = suggestTextColor,
		TextSize = 13,
		FontFace = Fonts.RobotoMonoLight,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.X,
		[React.Event.MouseEnter] = function()
			props.setSelectedSuggest(props.suggest)
		end,
		[React.Event.MouseButton1Up] = function()
			if props.selectedSuggest == props.suggest then
				props.submit()
			end
		end,
	}, {
		Padding = e("UIPadding", {
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 8),
		}),
	})
end
