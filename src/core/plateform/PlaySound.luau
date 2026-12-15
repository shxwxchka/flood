local SoundService = game:GetService("SoundService")

type PlaySoundInfo = {
	SoundId: string,
	Volume: number?,
	Looped: boolean?,
}

local function newSound(info: PlaySoundInfo, parent: Instance?)
	local sound = Instance.new("Sound")

	for property, value in info do
		sound[property] = value
	end

	sound.Parent = parent or SoundService

	return sound
end

return function(info: PlaySoundInfo, parent: Instance?)
	local sound = newSound(info, parent)

	sound.Ended:Once(function()
		sound:Destroy()
	end)

	sound:Play()

	return sound
end
