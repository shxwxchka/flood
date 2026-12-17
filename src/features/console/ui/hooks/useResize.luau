local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

local function bindDragDetector(
	windowRef: React.Ref<Frame?>,
	dragDetectorRef: React.Ref<DragDetector?>,
	dx: number,
	dy: number,
	minWidth: number,
	minHeight: number
)
	local window = windowRef.current
	local dragDetector = dragDetectorRef.current

	if not window or not dragDetector then
		return
	end

	local startInputPosition = Vector2.zero
	local startAbsoluteSize = Vector2.zero
	local startPosition = UDim2.fromOffset(0, 0)

	local function resetDragDetector()
		startInputPosition = Vector2.zero
		startAbsoluteSize = Vector2.zero
		startPosition = UDim2.fromOffset(0, 0)
	end

	local dragStartConn = dragDetector.DragStart:Connect(function(position: Vector2)
		startInputPosition = position
		startAbsoluteSize = window.AbsoluteSize
		startPosition = window.Position
	end)

	local dragContinueConn = dragDetector.DragContinue:Connect(function(position: Vector2)
		local anchorPoint = window.AnchorPoint
		local delta = position - startInputPosition

		local newWidth = math.max(minWidth, startAbsoluteSize.X + delta.X * dx)
		local newHeight = math.max(minHeight, startAbsoluteSize.Y + delta.Y * dy)

		local deltaWidth = newWidth - startAbsoluteSize.X
		local deltaHeight = newHeight - startAbsoluteSize.Y

		local offsetX = if dx > 0
			then deltaWidth * anchorPoint.X
			elseif dx < 0 then -deltaWidth * (1 - anchorPoint.X)
			else 0

		local offsetY = if dy > 0
			then deltaHeight * anchorPoint.Y
			elseif dy < 0 then -deltaHeight * (1 - anchorPoint.Y)
			else 0

		window.Size = UDim2.fromOffset(newWidth, newHeight)
		window.Position = UDim2.new(
			startPosition.X.Scale,
			startPosition.X.Offset + offsetX,
			startPosition.Y.Scale,
			startPosition.Y.Offset + offsetY
		)
	end)

	local dragEndConn = dragDetector.DragEnd:Connect(resetDragDetector)

	return function()
		resetDragDetector()
		dragStartConn:Disconnect()
		dragContinueConn:Disconnect()
		dragEndConn:Disconnect()
	end
end

return function(
	windowRef: React.Ref<Frame>,
	topDragDetectorRef: React.Ref<DragDetector>,
	bottomDragDetectorRef: React.Ref<DragDetector>,
	leftDragDetectorRef: React.Ref<DragDetector>,
	rightDragDetectorRef: React.Ref<DragDetector>,
	leftTopDragDetectorRef: React.Ref<DragDetector>,
	leftBottomDragDetectorRef: React.Ref<DragDetector>,
	rightTopDragDetectorRef: React.Ref<DragDetector>,
	rightBottomDragDetectorRef: React.Ref<DragDetector>,
	resizeGripDragDetectorRef: React.Ref<DragDetector>,
	minWidth: number,
	minHeight: number
)
	React.useEffect(function()
		local cleanups = {}

		local dragDetectors = {
			{ ref = topDragDetectorRef, dx = 0, dy = -1 },
			{ ref = bottomDragDetectorRef, dx = 0, dy = 1 },
			{ ref = leftDragDetectorRef, dx = -1, dy = 0 },
			{ ref = rightDragDetectorRef, dx = 1, dy = 0 },
			{ ref = leftTopDragDetectorRef, dx = -1, dy = -1 },
			{ ref = leftBottomDragDetectorRef, dx = -1, dy = 1 },
			{ ref = rightTopDragDetectorRef, dx = 1, dy = -1 },
			{ ref = rightBottomDragDetectorRef, dx = 1, dy = 1 },
			{ ref = resizeGripDragDetectorRef, dx = 1, dy = 1 },
		}

		for _, dragDetector in dragDetectors do
			table.insert(
				cleanups,
				bindDragDetector(windowRef, dragDetector.ref, dragDetector.dx, dragDetector.dy, minWidth, minHeight)
			)
		end

		return function()
			for _, cleanup in cleanups do
				cleanup()
			end
		end
	end, {})
end
