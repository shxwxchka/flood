local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

return function(windowRef: React.Ref<Frame>, moveDragDetectorRef: React.Ref<DragDetector>)
	React.useEffect(function()
		local startInputPosition: Vector2?
		local startPosition: UDim2?

		local dragStartConn = moveDragDetectorRef.current.DragStart:Connect(function(position: Vector2)
			startInputPosition = position
			startPosition = windowRef.current.Position
		end)

		local dragContinueConn = moveDragDetectorRef.current.DragContinue:Connect(function(position: Vector2)
			local delta = position - startInputPosition

			windowRef.current.Position = UDim2.new(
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
