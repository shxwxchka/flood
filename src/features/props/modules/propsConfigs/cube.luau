local ReplicatedStorage = game:GetService("ReplicatedStorage")

return {
	name = "cube",
	model = ReplicatedStorage.Assets.Models.Props.cube :: Model,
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
