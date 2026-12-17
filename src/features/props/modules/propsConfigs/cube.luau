local ReplicatedStorage = game:GetService("ReplicatedStorage")

local assets = ReplicatedStorage:FindFirstChild("Assets") :: Folder
local models = assets:FindFirstChild("Models") :: Folder
local props = models:FindFirstChild("Props") :: Folder

return {
	name = "cube",
	model = props:FindFirstChild("cube") :: Model,
	physics = {
		water = {
			attachments = {
				Vector3.new(0, 1, 0),
				Vector3.new(0, -1, 0),
				Vector3.new(0, 0, -1),
				Vector3.new(0, 0, 1),
				Vector3.new(-1, 0, 0),
				Vector3.new(1, 0, 0),
			},
		},
	},
}
