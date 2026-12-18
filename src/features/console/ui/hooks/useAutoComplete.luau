local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local React = require(ReplicatedStorage.Packages.React)
local FormatInputBoxText = require(ReplicatedStorage.Source.Features.Console.Modules.FormatInputBoxText)
local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)

local function isTypingCommandName(inputBoxText: string): boolean
	return inputBoxText:match("^%s*%S*$") ~= nil
end

local function getAutoCompleteByInputBoxText(inputBoxText: string): ({ string }, boolean)
	local hasSpaceAtEnd = inputBoxText:match("%s$") ~= nil
	local formattedText = FormatInputBoxText(inputBoxText)
	local splittedFormattedText = formattedText == "" and {} or string.split(formattedText, " ")

	local name = splittedFormattedText[1] or ""
	local args = table.clone(splittedFormattedText)

	if args and #args > 0 then
		table.remove(args, 1)
	end

	local newSuggests = {}
	local spaceAfterSubmit = false

	if name == "" then
		return newSuggests, spaceAfterSubmit
	end

	if #args == 0 and not hasSpaceAtEnd then
		for _, command in RegistryServiceClient.commands do
			if command.name ~= name and string.sub(command.name, 1, #name) == name then
				table.insert(newSuggests, command.name)
			end
		end
	else
		for _, command in RegistryServiceClient.commands do
			if command.name == name and command.autoComplete then
				local currentArg = if hasSpaceAtEnd then "" else (args[#args] or "")
				local suggestions, addSpace = command.autoComplete(name, args)

				spaceAfterSubmit = addSpace == true

				for _, suggest in suggestions or {} do
					if
						suggest ~= currentArg
						and (currentArg == "" or string.sub(suggest, 1, #currentArg) == currentArg)
					then
						table.insert(newSuggests, suggest)
					end
				end

				break
			end
		end
	end

	return newSuggests, spaceAfterSubmit
end

return function(
	suggestContainerRef: React.Ref<Frame?>,
	inputBoxText: string,
	suggests: { string },
	setSuggests: ({ string }) -> (),
	selectedSuggest: string?,
	setSelectedSuggest: (string?) -> (),
	setSpaceAfterSubmit: (boolean) -> ()
)
	React.useEffect(function()
		if not RunService:IsRunning() then
			return
		end

		local newSuggests = getAutoCompleteByInputBoxText(inputBoxText)

		setSuggests(newSuggests)
		setSelectedSuggest(nil)
		setSpaceAfterSubmit(false)

		return function() end
	end, { inputBoxText })

	React.useEffect(function()
		if not RunService:IsRunning() then
			return
		end

		local inputBeganConn = UserInputService.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Up then
				local currentIndex = 0

				if selectedSuggest then
					currentIndex = table.find(suggests, selectedSuggest, 1) or 0
				end

				local nextSuggest = suggests[currentIndex - 1] or suggests[#suggests]

				setSelectedSuggest(nextSuggest)
			elseif input.KeyCode == Enum.KeyCode.Down then
				local currentIndex = 0

				if selectedSuggest then
					currentIndex = table.find(suggests, selectedSuggest, 1) or 0
				end

				local prevSuggest = suggests[currentIndex + 1] or suggests[1]

				setSelectedSuggest(prevSuggest)
			end
		end)

		if selectedSuggest then
			if isTypingCommandName(inputBoxText) then
				local nextSuggests, addSpace = getAutoCompleteByInputBoxText(selectedSuggest .. " ")

				setSpaceAfterSubmit(addSpace or #nextSuggests > 0)
			else
				local _, addSpace = getAutoCompleteByInputBoxText(inputBoxText)

				setSpaceAfterSubmit(addSpace)
			end
		else
			setSpaceAfterSubmit(false)
		end

		return function()
			inputBeganConn:Disconnect()
		end
	end, { suggests, selectedSuggest, inputBoxText })

	React.useEffect(function()
		if not RunService:IsRunning() then
			return
		end

		local suggestContainer = suggestContainerRef.current

		if suggestContainer then
			suggestContainer.Visible = #suggests > 0
		end

		return function() end
	end, { suggests })
end
