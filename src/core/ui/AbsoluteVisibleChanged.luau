local IsAbsoluteVisible = require(script.Parent.IsAbsoluteVisible)

return function(guiObject: GuiObject, callback: (boolean) -> ())
	local connections = {}
	local lastVisible = IsAbsoluteVisible(guiObject)

	callback(lastVisible)

	local function update()
		local nowVisible = IsAbsoluteVisible(guiObject)

		if nowVisible ~= lastVisible then
			lastVisible = nowVisible

			callback(nowVisible)
		end
	end

	local function bind()
		for _, connection in connections do
			connection:Disconnect()
		end

		table.clear(connections)

		local currentGuiObject = guiObject

		while currentGuiObject do
			if currentGuiObject:IsA("ScreenGui") then
				table.insert(connections, currentGuiObject:GetPropertyChangedSignal("Enabled"):Connect(update))
			elseif currentGuiObject:IsA("GuiObject") then
				table.insert(connections, currentGuiObject:GetPropertyChangedSignal("Visible"):Connect(update))
			end

			currentGuiObject = currentGuiObject.Parent
		end
	end

	table.insert(
		connections,
		guiObject.AncestryChanged:Connect(function()
			bind()
			update()
		end)
	)

	bind()

	return function()
		for _, connection in connections do
			connection:Disconnect()
		end

		table.clear(connections)
	end
end
