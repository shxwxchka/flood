local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StateService = {}

function StateService.init(self: StateService)
	local state: Folder?

	if RunService:IsServer() then
		state = Instance.new("Folder")
		state.Name = "State"
		state.Parent = ReplicatedStorage
	else
		state = ReplicatedStorage:WaitForChild("State") :: Folder?
	end

	if state then
		self.state = state
	end
end

function StateService.addStateCategory(self: StateService, stateCategoryName: string)
	local stateCategory = Instance.new("Configuration")
	stateCategory.Name = stateCategoryName
	stateCategory.Parent = self.state
end

function StateService.setStateCategoryFlag(
	self: StateService,
	stateCategoryName: string,
	flagName: string,
	flagValue: string?
)
	local stateCategory = self.state:FindFirstChild(stateCategoryName) :: Configuration?

	if stateCategory then
		stateCategory:SetAttribute(flagName, flagValue)
	end
end

function StateService.getStateCategoryFlag(self: StateService, stateCategoryName: string, flagName: string): string?
	local stateCategory = self.state:FindFirstChild(stateCategoryName) :: Configuration?

	if stateCategory then
		return stateCategory:GetAttribute(flagName) :: string?
	else
		return nil
	end
end

function StateService.stateCategoryFlagChanged(
	self: StateService,
	stateCategoryName: string,
	flagName: string,
	callback: (newFlagValue: string?) -> ()
): (() -> ())?
	local stateCategory = self.state:FindFirstChild(stateCategoryName) :: Configuration?

	if stateCategory then
		local connection = stateCategory:GetAttributeChangedSignal(flagName):Connect(function()
			callback(stateCategory:GetAttribute(flagName) :: string?)
		end)

		return function()
			connection:Disconnect()
		end
	else
		return nil
	end
end

type StateService = typeof(StateService) & { state: Folder }

return StateService :: StateService
