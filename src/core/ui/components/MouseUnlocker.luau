local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Charm = require(ReplicatedStorage.Packages.Charm)
local React = require(ReplicatedStorage.Packages.React)
local useMouseUnlockAtom = require(ReplicatedStorage.Source.Core.UI.Hooks.useMouseUnlockAtom)

local e = React.createElement

return function()
	local active, setActive = React.useState(false)

	React.useEffect(function()
		local function update()
			setActive(useMouseUnlockAtom())
		end

		update()

		local disconnect = Charm.subscribe(useMouseUnlockAtom, function()
			update()
		end)

		return function()
			disconnect()
		end
	end, { active })

	return if active
		then e(React.Fragment, nil, {
			MouseUnlocker = e("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				TextTransparency = 1,
				Modal = true,
				ZIndex = 0,
			}),
		})
		else nil
end
