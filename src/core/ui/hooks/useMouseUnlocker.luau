local ReplicatedStorage = game:GetService("ReplicatedStorage")

local useMouseUnlockAtom = require(script.Parent.useMouseUnlockAtom)
local React = require(ReplicatedStorage.Packages.React)
local AbsoluteVisibleChanged = require(ReplicatedStorage.Source.Core.UI.AbsoluteVisibleChanged)
local IsAbsoluteVisible = require(ReplicatedStorage.Source.Core.UI.IsAbsoluteVisible)

local mouseUnlockers = {}

local function updateMouseUnlockAtom()
	if #mouseUnlockers > 0 and not useMouseUnlockAtom() then
		useMouseUnlockAtom(true)
	elseif #mouseUnlockers <= 0 and useMouseUnlockAtom() then
		useMouseUnlockAtom(false)
	end
end

return function(ref: React.Ref<GuiObject>)
	React.useEffect(function()
		local guiObject = ref.current

		if not guiObject then
			return
		end

		local function update()
			local index = table.find(mouseUnlockers, guiObject)

			if IsAbsoluteVisible(guiObject) then
				if not index then
					table.insert(mouseUnlockers, guiObject)
				end
			else
				if index then
					table.remove(mouseUnlockers, index)
				end
			end

			updateMouseUnlockAtom()
		end

		update()

		local absoluteVisibleChangedDisconnect = AbsoluteVisibleChanged(guiObject, function()
			update()
		end)

		return function()
			absoluteVisibleChangedDisconnect()

			local index = table.find(mouseUnlockers, guiObject)

			if index then
				table.remove(mouseUnlockers, index)
			end

			updateMouseUnlockAtom()
		end
	end, { ref.current })
end
