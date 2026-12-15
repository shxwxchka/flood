local LoadingServiceUtils = {}

function LoadingServiceUtils.getPathInTable(
	self: LoadingServiceUtils,
	rootTable: { [any]: any },
	targetValue: any,
	currentPath: { string }?
): string?
	local pathSegments = if currentPath then table.clone(currentPath) else {}

	for entryKey, entryValue in rootTable do
		local nextPath = table.clone(pathSegments)

		table.insert(nextPath, tostring(entryKey))

		if entryValue == targetValue then
			return table.concat(nextPath, "/")
		end

		if type(entryValue) == "table" then
			local nestedPath = self:getPathInTable(entryValue, targetValue, nextPath)

			if nestedPath then
				return nestedPath
			end
		end
	end

	return nil
end

type LoadingServiceUtils = typeof(LoadingServiceUtils)

return LoadingServiceUtils :: LoadingServiceUtils
