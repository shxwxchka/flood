return function(inputBoxText: string): string
	return inputBoxText:gsub("^%s+", ""):gsub("%s+", " ")
end
