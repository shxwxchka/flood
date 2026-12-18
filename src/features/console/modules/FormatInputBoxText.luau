return function(inputBoxText: string): string
	return inputBoxText:lower():gsub("^%s+", ""):gsub("%s+", " ")
end
