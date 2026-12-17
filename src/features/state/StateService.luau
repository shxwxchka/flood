local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StateNode = require(ReplicatedStorage.Source.Features.State.Classes.StateNode)

local StateService = {}

function StateService.init(self: StateService)
	local state: Folder?

	if RunService:IsServer() then
		state = Instance.new("Folder")
		state.Name = "State"
		state.Parent = ReplicatedStorage
	else
		state = ReplicatedStorage:WaitForChild("State") :: Folder
	end

	self.state = state
	self.nodes = {}
end

function StateService.addNode(self: StateService, nodeName: string, prevStateNode: StateNode?): StateNode
	local stateNode = StateNode.new({
		state = self.state,
		name = nodeName,
		prevStateNode = prevStateNode,
	})

	table.insert(self.nodes, stateNode)

	return stateNode
end

function StateService.getNode(self: StateService, nodeName: string): StateNode?
	for _, stateNode in self.nodes do
		if stateNode.name == nodeName then
			return stateNode
		end
	end

	return nil
end

function StateService.setNodeParams(self: StateService, nodeName: string, newParams: { [string]: any })
	local stateNode = self:getNode(nodeName)

	if stateNode then
		for newParamName, newParamValue in newParams do
			stateNode.instance:SetAttribute(newParamName, newParamValue)
		end
	end
end

function StateService.getNodeParam(self: StateService, nodeName: string, paramName: string): any
	local stateNode = self:getNode(nodeName)

	if stateNode then
		return stateNode.instance:GetAttribute(paramName) :: any
	end

	return nil
end

function StateService.nodeParamChanged(
	self: StateService,
	nodeName: string,
	paramName: string,
	callback: (newNodeParamValue: any) -> ()
): (() -> ())?
	local stateNode = self:getNode(nodeName)

	if stateNode then
		local attributeChanged = stateNode.instance:GetAttributeChangedSignal(paramName):Connect(function()
			callback(stateNode.instance:GetAttribute(paramName) :: any)
		end)

		return function()
			attributeChanged:Disconnect()
		end
	end

	return nil
end

type StateNode = StateNode.StateNode

type StateService = typeof(StateService) & {
	state: Folder,
	nodes: { StateNode },
}

return StateService :: StateService
