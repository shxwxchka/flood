local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

local DEFAULT_SIZE = UDim2.fromOffset(14, 14)

return function(suggestsContainerRef: React.Ref<Frame>, suggests: { string })
	local size, setSize = React.useState(DEFAULT_SIZE)

	React.useEffect(function()
		local container = suggestsContainerRef.current

		if container then
			container.Size = size
		end
	end, { size, suggestsContainerRef })

	React.useEffect(function()
		local container = suggestsContainerRef.current

		if not container then
			return
		end

		local scheduled = false

		local function recalc()
			scheduled = false

			local currentContainer = suggestsContainerRef.current

			if not currentContainer then
				return
			end

			currentContainer.Size = DEFAULT_SIZE

			local largestX = 14

			for _, child in currentContainer:GetChildren() do
				if child:IsA("TextButton") then
					if child.AbsoluteSize.X > largestX then
						largestX = child.AbsoluteSize.X
					end
				end
			end

			local nextSize = UDim2.fromOffset(largestX + 2, 14 * #suggests + 2)

			currentContainer.Size = nextSize

			setSize(nextSize)
		end

		local function scheduleUpdate()
			if scheduled then
				return
			end

			scheduled = true

			task.defer(recalc)
		end

		local childAddedConn = container.ChildAdded:Connect(function(child: Instance)
			if child:IsA("TextButton") then
				scheduleUpdate()
			end
		end)

		local childRemovedConn = container.ChildRemoved:Connect(function(child: Instance)
			if child:IsA("TextButton") then
				scheduleUpdate()
			end
		end)

		scheduleUpdate()

		return function()
			scheduled = false
			childAddedConn:Disconnect()
			childRemovedConn:Disconnect()
		end
	end, { suggests, suggestsContainerRef })
end
