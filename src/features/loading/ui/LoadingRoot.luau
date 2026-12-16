local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Charm = require(ReplicatedStorage.Packages.Charm)
local React = require(ReplicatedStorage.Packages.React)
local PlaySound = require(ReplicatedStorage.Source.Core.Plateform.PlaySound)
local Fonts = require(ReplicatedStorage.Source.Core.UI.Fonts)
local DButton = require(ReplicatedStorage.Source.Features.App.UI.Components.Vgui.DButton)
local LoadingServiceClient = require(ReplicatedStorage.Source.Features.Loading.LoadingServiceClient)
local Assets = require(ReplicatedStorage.Source.Game.Assets)

local e = React.createElement

local MAX_SEGMENTS_COUNT = 25

return function()
	local labelText, setLabelText = React.useState("Connecting...")
	local shown, setShown = React.useState(true)

	local function updateLabelText()
		local loadingCanceled = LoadingServiceClient.loadingCanceled()
		local loadingStatus = LoadingServiceClient.loadingStatus()
		local assetsLoaded = LoadingServiceClient.assetsLoaded()
		local maxAssetsLoaded = LoadingServiceClient.maxAssetsLoaded()
		local currentAssetPath = LoadingServiceClient.currentAssetPath()

		if loadingCanceled then
			setLabelText("Disconnecting...")
		else
			if loadingStatus == "assetsLoading" then
				if currentAssetPath then
					setLabelText(
						'Downloading: "' .. currentAssetPath .. '" (' .. assetsLoaded .. "/" .. maxAssetsLoaded .. ")"
					)
				else
					setLabelText("Downloading... (" .. assetsLoaded .. "/" .. maxAssetsLoaded .. ")")
				end
			elseif loadingStatus == "assetsLoaded" then
				setLabelText("Assets downloaded!")
			elseif loadingStatus == "mapLoading" then
				setLabelText("Downloading map...")
			elseif loadingStatus == "mapLoaded" then
				setLabelText("Map downloaded!")
			elseif loadingStatus == "readyToPlay" then
				setLabelText("Ready to play!")
			end
		end
	end

	local function renderBarSegments()
		local children = {}

		local loadingStarted = LoadingServiceClient.loadingStarted()
		local loadingFinished = LoadingServiceClient.loadingFinished()
		local loadingCanceled = LoadingServiceClient.loadingCanceled()
		local assetsLoaded = LoadingServiceClient.assetsLoaded()
		local maxAssetsLoaded = LoadingServiceClient.maxAssetsLoaded()

		local segmentsCount = 0

		if loadingStarted then
			segmentsCount = assetsLoaded / maxAssetsLoaded * MAX_SEGMENTS_COUNT
		elseif loadingFinished then
			segmentsCount = MAX_SEGMENTS_COUNT
		elseif loadingCanceled then
			segmentsCount = 0
		end

		for _ = 1, segmentsCount do
			table.insert(
				children,
				e("Frame", {
					Size = UDim2.fromOffset(8, 16),
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BorderSizePixel = 0,
				})
			)
		end

		return children
	end

	React.useEffect(function()
		local function update()
			updateLabelText()
		end

		local assetsLoadedChangeDisconnect = Charm.subscribe(LoadingServiceClient.assetsLoaded, update)
		local assetsMaxLoadedChangeDisconnect = Charm.subscribe(LoadingServiceClient.maxAssetsLoaded, update)
		local loadingStartedChangeDisconnect = Charm.subscribe(LoadingServiceClient.loadingStarted, update)
		local loadingFinishedChangeDisconnect = Charm.subscribe(LoadingServiceClient.loadingFinished, update)
		local loadingCanceledChangeDisconnect = Charm.subscribe(LoadingServiceClient.loadingCanceled, update)
		local loadingStatusChangeDisconnect = Charm.subscribe(LoadingServiceClient.loadingStatus, update)
		local currentAssetPathChangeDisconnect = Charm.subscribe(LoadingServiceClient.currentAssetPath, update)

		updateLabelText()

		return function()
			assetsLoadedChangeDisconnect()
			assetsMaxLoadedChangeDisconnect()
			loadingStartedChangeDisconnect()
			loadingFinishedChangeDisconnect()
			loadingCanceledChangeDisconnect()
			loadingStatusChangeDisconnect()
			currentAssetPathChangeDisconnect()
		end
	end, {})

	React.useEffect(function()
		if LoadingServiceClient.loadingFinished() or LoadingServiceClient.loadingCanceled() then
			return
		end

		local loadingFinishedChangeDisconnect

		loadingFinishedChangeDisconnect = Charm.subscribe(LoadingServiceClient.loadingFinished, function()
			loadingFinishedChangeDisconnect()
			setShown(false)
			PlaySound({ SoundId = Assets.sound.player.drown })
		end)

		return function()
			loadingFinishedChangeDisconnect()
		end
	end, {})

	return if shown
		then e(React.Fragment, {}, {
			LoadingContainer = e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 250,
			}, {
				Background = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.fromRGB(25, 25, 25),
					BorderSizePixel = 0,
					ZIndex = 1,
				}),
				Panel = e("Frame", {
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -8, 1, -8),
					Size = UDim2.fromOffset(392, 64),
					BackgroundColor3 = Color3.fromRGB(107, 110, 114),
					BorderSizePixel = 0,
					ZIndex = 2,
				}, {
					Stroke = e("UIStroke", {
						Color = Color3.fromRGB(35, 35, 35),
						BorderStrokePosition = Enum.BorderStrokePosition.Outer,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						LineJoinMode = Enum.LineJoinMode.Miter,
					}),
					Label = e("TextLabel", {
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						Text = labelText,
						TextColor3 = Color3.fromRGB(255, 255, 255),
						TextSize = 16,
						FontFace = Fonts.RobotoMonoLight,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
					}, {
						Padding = e("UIPadding", {
							PaddingTop = UDim.new(0, 8),
							PaddingLeft = UDim.new(0, 8),
						}),
					}),
					Bar = e("Frame", {
						Position = UDim2.fromOffset(8, 32),
						Size = UDim2.fromOffset(304, 24),
						BackgroundColor3 = Color3.fromRGB(77, 79, 82),
						BorderSizePixel = 0,
					}, {
						Padding = e("UIPadding", {
							PaddingTop = UDim.new(0, 4),
							PaddingBottom = UDim.new(0, 4),
							PaddingLeft = UDim.new(0, 4),
							PaddingRight = UDim.new(0, 4),
						}),
						ListLayout = e("UIListLayout", {
							Padding = UDim.new(0, 4),
							FillDirection = Enum.FillDirection.Horizontal,
						}),
					}, renderBarSegments()),
					Cancel = e(DButton, {
						Position = UDim2.fromOffset(318, 32),
						Size = UDim2.fromOffset(66, 24),
						Text = "Cancel",
						TextXAlignment = Enum.TextXAlignment.Left,
						DoLeftClickUp = function()
							if not RunService:IsRunning() then
								return
							end

							LoadingServiceClient:cancelLoading()
						end,
					}, {
						Padding = e("UIPadding", {
							PaddingLeft = UDim.new(0, 6),
						}),
						Stroke = e("UIStroke", {
							Color = Color3.fromRGB(79, 79, 79),
							BorderStrokePosition = Enum.BorderStrokePosition.Inner,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							LineJoinMode = Enum.LineJoinMode.Miter,
						}),
					}),
				}),
			}),
		})
		else nil
end
