local cube = require(script.Parent.PropsConfigs.cube)

return {
	["cube"] = cube,
} :: {
	[string]: {
		name: string,
		model: Model,
		physics: {
			water: {
				attachments: { Vector3 },
			},
		},
	},
}
