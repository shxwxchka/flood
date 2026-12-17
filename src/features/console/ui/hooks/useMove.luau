local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

return function(windowRef: React.Ref<Frame?>, moveDragDetectorRef: React.Ref<DragDetector?>)
	React.useEffect(function()
		local window = windowRef.current
		local moveDragDetector = moveDragDetectorRef.current

		if not window or not moveDragDetector then
			return
		end

		local startInputPosition = Vector2.zero
		local startPosition = UDim2.fromOffset(0, 0)

		local dragStartConn = moveDragDetector.DragStart:Connect(function(position: any)
			startInputPosition = position
			startPosition = window.Position
		end)

		local dragContinueConn = moveDragDetector.DragContinue:Connect(function(position: any)
			local delta = position - startInputPosition

			window.Position = UDim2.new(
				startPosition.X.Scale,
				startPosition.X.Offset + delta.X,
				startPosition.Y.Scale,
				startPosition.Y.Offset + delta.Y
			)
		end)

		return function()
			dragStartConn:Disconnect()
			dragContinueConn:Disconnect()
		end
	end, {})
end
