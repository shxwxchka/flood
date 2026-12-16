local Hook = {}

type HookFunction = (...any) -> ...any

function Hook.init(self: Hook)
	self.hooks = {}
end

function Hook.add(self: Hook, eventName: string, hookId: any, hookFunction: HookFunction)
	if not self.hooks[eventName] then
		self.hooks[eventName] = {}
	end

	self.hooks[eventName][hookId] = hookFunction
end

function Hook.remove(self: Hook, eventName: string, hookId: any)
	if not self.hooks[eventName] then
		return
	end

	if not self.hooks[eventName][hookId] then
		return
	end

	self.hooks[eventName][hookId] = nil

	if #self.hooks[eventName] == 0 then
		self.hooks[eventName] = nil
	end
end

function Hook.run(self: Hook, eventName: string, ...: any): boolean
	if not self.hooks[eventName] then
		return
	end

	for _, hookFunction in self.hooks[eventName] do
		if hookFunction(...) then
			continue
		else
			return false
		end
	end

	return true
end

type Hook = typeof(Hook) & { hooks: { [string]: { [any]: HookFunction } } }

return Hook :: Hook
