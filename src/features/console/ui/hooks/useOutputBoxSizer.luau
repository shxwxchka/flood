local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local React = require(ReplicatedStorage.Packages.React)

local function resizeOutputBox(outputBoxRef: React.Ref<TextBox?>, outputBoxPaddingRef: React.Ref<UIPadding?>)
	local outputBox = outputBoxRef.current
	local outputBoxPadding = outputBoxPaddingRef.current

	if not outputBox or not outputBoxPadding then
		return
	end

	local paddingTop = outputBoxPadding.PaddingTop.Offset
	local paddingBottom = outputBoxPadding.PaddingBottom.Offset
	local paddingLeft = outputBoxPadding.PaddingLeft.Offset
	local paddingRight = outputBoxPadding.PaddingRight.Offset

	local width = math.max(1, outputBox.AbsoluteSize.X - paddingLeft - paddingRight)

	local textBoundsParams = Instance.new("GetTextBoundsParams")
	textBoundsParams.Text = string.gsub(outputBox.ContentText, "<[^>]->", "")
	textBoundsParams.Font = outputBox.FontFace
	textBoundsParams.Size = outputBox.TextSize
	textBoundsParams.Width = width

	local textBounds = TextService:GetTextBoundsAsync(textBoundsParams)
	local height = math.ceil(textBounds.Y) + paddingTop + paddingBottom

	outputBox.Size = UDim2.new(1, 0, 0, height)
end

return function(outputBoxRef: React.Ref<TextBox?>, outputBoxPaddingRef: React.Ref<UIPadding?>)
	React.useEffect(function()
		local outputBox = outputBoxRef.current
		local outputBoxPadding = outputBoxPaddingRef.current

		if not outputBox or not outputBoxPadding then
			return function() end
		end

		local function update()
			resizeOutputBox(outputBoxRef, outputBoxPaddingRef)
		end

		update()

		local textChangedConn = outputBox:GetPropertyChangedSignal("Text"):Connect(update)
		local sizeChangedConn = outputBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)

		return function()
			textChangedConn:Disconnect()
			sizeChangedConn:Disconnect()
		end
	end, {})
end
