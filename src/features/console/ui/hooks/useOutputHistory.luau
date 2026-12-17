local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local React = require(ReplicatedStorage.Packages.React)
local ColorizeText = require(ReplicatedStorage.Source.Core.UI.ColorizeText)
local EscapeText = require(ReplicatedStorage.Source.Core.UI.EscapeText)
local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)

return function(
	setOutputBoxText: (string) -> (),
	outputHistory: { { message: string, messageType: string?, messageColor: Color3 } },
	setOutputHistory: ({ { message: string, messageType: string?, messageColor: Color3 } }) -> (),
	outputMessageColor: Color3,
	warnMessageColor: Color3,
	errorMessageColor: Color3
)
	React.useEffect(function()
		if not RunService:IsRunning() then
			return
		end

		local messageOutConn = OutputServiceClient.messageOut:Connect(function(message, messageType)
			setOutputHistory(function(lastMessageHistory)
				local color = outputMessageColor

				if messageType == "warn" then
					color = warnMessageColor
				elseif messageType == "error" then
					color = errorMessageColor
				end

				local newMessageHistory = table.clone(lastMessageHistory)

				table.insert(newMessageHistory, {
					message = message,
					messageType = messageType,
					messageColor = color,
				})

				return newMessageHistory
			end)
		end)

		local clearedConn = OutputServiceClient.cleared:Connect(function()
			setOutputHistory({})
		end)

		return function()
			messageOutConn:Destroy()
			clearedConn:Destroy()
		end
	end, { outputHistory })

	React.useEffect(function()
		local formattedLines = table.create(#outputHistory)

		for index, messageTable in outputHistory do
			formattedLines[index] = ColorizeText(EscapeText(messageTable.message), messageTable.messageColor)
		end

		setOutputBoxText(table.concat(formattedLines, "\n"))

		return function() end
	end, { outputHistory })
end
