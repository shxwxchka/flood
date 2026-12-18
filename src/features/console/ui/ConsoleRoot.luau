local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local React = require(ReplicatedStorage.Packages.React)
local Sift = require(ReplicatedStorage.Packages.Sift)
local Fonts = require(ReplicatedStorage.Source.Core.UI.Fonts)
local DButton = require(ReplicatedStorage.Source.Features.App.UI.Components.Vgui.DButton)
local DImageButton = require(ReplicatedStorage.Source.Features.App.UI.Components.Vgui.DImageButton)
local DScrollPanel = require(ReplicatedStorage.Source.Features.App.UI.Components.Vgui.DScrollPanel)
local FormatInputBoxText = require(ReplicatedStorage.Source.Features.Console.Modules.FormatInputBoxText)
local Suggest = require(ReplicatedStorage.Source.Features.Console.UI.Components.Suggest)
local useAutoComplete = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useAutoComplete)
local useMove = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useMove)
local useOutputBoxSizer = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useOutputBoxSizer)
local useOutputHistory = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useOutputHistory)
local useResize = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useResize)
local useSuggestsContainerSizer = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useSuggestsContainerSizer)
local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)
local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)
local Assets = require(ReplicatedStorage.Source.Game.Assets)

local e = React.createElement

local COLORS = {
	MESSAGE_OUTPUT = Color3.fromRGB(255, 255, 255),
	MESSAGE_WARN = Color3.fromRGB(255, 222, 102),
	MESSAGE_ERROR = Color3.fromRGB(255, 90, 90),
}

local STARTER_ANCHOR_POINT = Vector2.new(1, 0)
local STARTER_POSITION = UDim2.new(1, -16, 0, 16)
local STARTER_WIDTH = 712
local STARTER_HEIGHT = 523
local MIN_WIDTH = 300
local MIN_HEIGHT = 200
local BIND = Enum.KeyCode.Backquote

return function()
	local windowRef = React.useRef(nil :: Frame?)
	local inputBoxRef = React.useRef(nil :: TextBox?)
	local outputBoxRef = React.useRef(nil :: TextBox?)
	local outputBoxPaddingRef = React.useRef(nil :: UIPadding?)
	local suggestsContainerRef = React.useRef(nil :: Frame?)
	local moveDragDetectorRef = React.useRef(nil :: DragDetector?)
	local resizeGripDragDetector = React.useRef(nil :: DragDetector?)
	local topDragDetector = React.useRef(nil :: DragDetector?)
	local bottomDragDetector = React.useRef(nil :: DragDetector?)
	local leftDragDetector = React.useRef(nil :: DragDetector?)
	local rightDragDetector = React.useRef(nil :: DragDetector?)
	local leftTopDragDetector = React.useRef(nil :: DragDetector?)
	local rightTopDragDetector = React.useRef(nil :: DragDetector?)
	local leftBottomDragDetector = React.useRef(nil :: DragDetector?)
	local rightBottomDragDetector = React.useRef(nil :: DragDetector?)

	local inputBoxText, setInputBoxText = React.useState("")
	local outputBoxText, setOutputBoxText = React.useState("")
	local outputHistory, setOutputHistory = React.useState({} :: { { message: string, messageType: string? } })
	local suggests, setSuggests = React.useState({} :: { string })
	local selectedSuggest, setSelectedSuggest = React.useState(nil :: string?)
	local spaceAfterSubmit, setSpaceAfterSubmit = React.useState(false)
	local shown, setShown = React.useState(false)

	local function submit()
		if RunService:IsRunning() then
			local formattedText = FormatInputBoxText(inputBoxText)

			if selectedSuggest then
				setInputBoxText(function()
					if selectedSuggest then
						if formattedText == "" or formattedText:match("%s$") then
							return formattedText .. selectedSuggest .. (spaceAfterSubmit and " " or "")
						else
							return formattedText:gsub("%S+$", selectedSuggest) .. (spaceAfterSubmit and " " or "")
						end
					else
						return ""
					end
				end)
			else
				OutputServiceClient:message("] " .. inputBoxText)

				if formattedText ~= "" then
					local splittedFormattedText = string.split(formattedText, " ")

					local name = splittedFormattedText[1]
					local args = table.clone(splittedFormattedText)

					table.remove(args, 1)

					RegistryServiceClient:runCommand(name, args)

					setInputBoxText("")
				end
			end

			task.spawn(function()
				task.wait()

				local inputBox = inputBoxRef.current

				if inputBox then
					inputBox:CaptureFocus()
				end
			end)
		end
	end

	useOutputHistory(
		setOutputBoxText,
		outputHistory,
		setOutputHistory,
		COLORS.MESSAGE_OUTPUT,
		COLORS.MESSAGE_WARN,
		COLORS.MESSAGE_ERROR
	)

	useAutoComplete(
		suggestsContainerRef,
		inputBoxText,
		suggests,
		setSuggests,
		selectedSuggest,
		setSelectedSuggest,
		setSpaceAfterSubmit
	)

	useMove(windowRef, moveDragDetectorRef)

	useResize(
		windowRef,
		topDragDetector,
		bottomDragDetector,
		leftDragDetector,
		rightDragDetector,
		leftTopDragDetector,
		leftBottomDragDetector,
		rightTopDragDetector,
		rightBottomDragDetector,
		resizeGripDragDetector,
		MIN_WIDTH,
		MIN_HEIGHT
	)

	useOutputBoxSizer(outputBoxRef, outputBoxPaddingRef)
	useSuggestsContainerSizer(suggestsContainerRef, suggests)

	React.useEffect(function()
		local inputBeganConn = UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
			if gameProcessedEvent then
				return
			end

			if input.KeyCode == BIND then
				setShown(not shown)
			end
		end)

		return function()
			inputBeganConn:Disconnect()
		end
	end, { shown })

	return e(React.Fragment, nil, {
		ConsoleContainer = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 255,
		}, {
			ConsoleWindow = e("Frame", {
				AnchorPoint = STARTER_ANCHOR_POINT,
				Position = STARTER_POSITION,
				Size = UDim2.fromOffset(STARTER_WIDTH, STARTER_HEIGHT),
				BackgroundTransparency = 1,
				Visible = shown,
				ref = windowRef,
			}, {
				StrokeContainer = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = 3,
				}, {
					Stroke = e("UIStroke", {
						Color = Color3.fromRGB(35, 35, 35),
						BorderStrokePosition = Enum.BorderStrokePosition.Inner,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						LineJoinMode = Enum.LineJoinMode.Miter,
					}),
				}),
				Borders = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = 1,
				}, {
					Top = e("Frame", {
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.fromScale(0.5, 0),
						Size = UDim2.new(1, 0, 0, 33),
						BackgroundColor3 = Color3.fromRGB(107, 110, 114),
						BorderSizePixel = 0,
					}),
					Bottom = e("Frame", {
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.fromScale(0.5, 1),
						Size = UDim2.new(1, 0, 0, 48),
						BackgroundColor3 = Color3.fromRGB(107, 110, 114),
						BorderSizePixel = 0,
					}),
					Left = e("Frame", {
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.fromScale(0, 0.5),
						Size = UDim2.new(0, 16, 1, 0),
						BackgroundColor3 = Color3.fromRGB(107, 110, 114),
						BorderSizePixel = 0,
					}),
					Right = e("Frame", {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.new(0, 16, 1, 0),
						BackgroundColor3 = Color3.fromRGB(107, 110, 114),
						BorderSizePixel = 0,
					}),
				}),
				Title = e("TextLabel", {
					Size = UDim2.new(1, 0, 0, 32),
					BackgroundTransparency = 1,
					Text = "Console",
					TextColor3 = Color3.fromRGB(235, 235, 235),
					TextSize = 13,
					FontFace = Fonts.RobotoMonoSemiBold,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					ZIndex = 3,
				}, {
					Padding = e("UIPadding", {
						PaddingTop = UDim.new(0, 8),
						PaddingLeft = UDim.new(0, 16),
					}),
				}),
				Output = e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 33),
					Size = UDim2.new(1, -32, 1, -81),
					BackgroundColor3 = Color3.fromRGB(79, 80, 83),
					BackgroundTransparency = 0.05,
					BorderSizePixel = 0,
					ZIndex = 1,
				}, {
					Stroke = e("UIStroke", {
						Color = Color3.fromRGB(80, 80, 80),
						BorderStrokePosition = Enum.BorderStrokePosition.Inner,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						LineJoinMode = Enum.LineJoinMode.Miter,
					}),
					DScrollPanel = e(DScrollPanel, nil, {
						OutputBox = e("TextBox", {
							Size = UDim2.fromScale(1, 1),
							BackgroundTransparency = 1,
							Text = outputBoxText,
							TextColor3 = Color3.fromRGB(255, 255, 255),
							TextSize = 13,
							FontFace = Fonts.RobotoMonoLight,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextYAlignment = Enum.TextYAlignment.Top,
							TextWrapped = true,
							RichText = true,
							ClearTextOnFocus = false,
							MultiLine = true,
							TextEditable = false,
							Interactable = false,
							ref = outputBoxRef,
						}, {
							Padding = e("UIPadding", {
								PaddingTop = UDim.new(0, 2),
								PaddingBottom = UDim.new(0, 2),
								PaddingLeft = UDim.new(0, 4),
								PaddingRight = UDim.new(0, 4),
								ref = outputBoxPaddingRef,
							}),
						}),
					}),
				}),
				InputBox = e("TextBox", {
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.new(0, 16, 1, -16),
					Size = UDim2.new(1, -104, 0, 24),
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BorderSizePixel = 0,
					Text = inputBoxText,
					TextColor3 = Color3.new(0, 0, 0),
					TextSize = 16,
					FontFace = Fonts.RobotoMonoLight,
					TextXAlignment = Enum.TextXAlignment.Left,
					ClearTextOnFocus = false,
					ClipsDescendants = true,
					ZIndex = 2,
					ref = inputBoxRef,
					[React.Change.Text] = function(rbx: TextBox)
						setInputBoxText(function()
							return rbx.Text
						end)
					end,
					[React.Event.FocusLost] = function(_, enterPressed: boolean)
						if enterPressed then
							submit()
						end
					end,
				}, {
					Padding = e("UIPadding", {
						PaddingLeft = UDim.new(0, 4),
					}),
					Stroke = e("UIStroke", {
						Color = Color3.fromRGB(80, 80, 80),
						BorderStrokePosition = Enum.BorderStrokePosition.Inner,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						LineJoinMode = Enum.LineJoinMode.Miter,
					}),
				}),
				Submit = e(DButton, {
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -16, 1, -16),
					Size = UDim2.fromOffset(64, 24),
					Text = "Submit",
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 2,
					DoLeftClickUp = function()
						submit()
					end,
				}, {
					Padding = e("UIPadding", {
						PaddingLeft = UDim.new(0, 6),
					}),
					Stroke = e("UIStroke", {
						Color = Color3.fromRGB(80, 80, 80),
						BorderStrokePosition = Enum.BorderStrokePosition.Inner,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						LineJoinMode = Enum.LineJoinMode.Miter,
					}),
				}),
				SuggestsContainer = e(
					"Frame",
					{
						AnchorPoint = Vector2.new(0, 0),
						Position = UDim2.new(0, 16, 1, -16),
						Size = UDim2.fromOffset(0, 0),
						BackgroundColor3 = Color3.fromRGB(234, 234, 234),
						BackgroundTransparency = 0,
						BorderSizePixel = 0,
						ZIndex = 5,
						Visible = false,
						ref = suggestsContainerRef,
					},
					{
						Stroke = e("UIStroke", {
							Color = Color3.fromRGB(80, 80, 80),
							BorderStrokePosition = Enum.BorderStrokePosition.Inner,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							LineJoinMode = Enum.LineJoinMode.Miter,
						}),
						Padding = e("UIPadding", {
							PaddingTop = UDim.new(0, 1),
							PaddingBottom = UDim.new(0, 1),
							PaddingLeft = UDim.new(0, 1),
							PaddingRight = UDim.new(0, 1),
						}),
						ListLayout = e("UIListLayout"),
					},
					Sift.Array.map(suggests, function(suggest: string)
						return e(Suggest, {
							suggest = suggest,
							selectedSuggest = selectedSuggest,
							setSelectedSuggest = setSelectedSuggest,
							submit = submit,
						})
					end)
				),
				ResizeGrip = e(DImageButton, {
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -4, 1, -4),
					Size = UDim2.fromOffset(12, 12),
					Image = Assets.materials.vgui.resize_grip,
					ImageColor3 = Color3.fromRGB(185, 185, 186),
					ZIndex = 3,
				}),
				Close = e(DImageButton, {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -8, 0, 8),
					Size = UDim2.fromOffset(15, 15),
					Image = Assets.materials.vgui.close,
					ImageColor3 = Color3.fromRGB(185, 185, 186),
					ResampleMode = Enum.ResamplerMode.Pixelated,
					ZIndex = 4,
					DoLeftClickUp = function()
						setShown(false)
					end,
				}),
				Move = e("Frame", {
					Size = UDim2.new(1, 0, 0, 33),
					BackgroundTransparency = 1,
					ZIndex = 3,
				}, {
					DragDetector = e("UIDragDetector", {
						DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
						ref = moveDragDetectorRef,
					}),
				}),
				Resize = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					ZIndex = 4,
				}, {
					Top = e("TextButton", {
						AnchorPoint = Vector2.new(0.5, 0),
						Position = UDim2.fromScale(0.5, 0),
						Size = UDim2.new(1, 0, 0, 4),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 1,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = topDragDetector,
						}),
					}),
					Bottom = e("TextButton", {
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.fromScale(0.5, 1),
						Size = UDim2.new(1, 0, 0, 4),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 2,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = bottomDragDetector,
						}),
					}),
					Left = e("TextButton", {
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.fromScale(0, 0.5),
						Size = UDim2.new(0, 4, 1, 0),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 3,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = leftDragDetector,
						}),
					}),
					Right = e("TextButton", {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Size = UDim2.new(0, 4, 1, 0),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 4,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = rightDragDetector,
						}),
					}),
					LeftTop = e("TextButton", {
						AnchorPoint = Vector2.new(0, 0),
						Position = UDim2.fromScale(0, 0),
						Size = UDim2.fromOffset(6, 6),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 5,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = leftTopDragDetector,
						}),
					}),
					RightTop = e("TextButton", {
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.fromScale(1, 0),
						Size = UDim2.fromOffset(6, 6),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 6,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = rightTopDragDetector,
						}),
					}),
					LeftBottom = e("TextButton", {
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.fromScale(0, 1),
						Size = UDim2.fromOffset(6, 6),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 7,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = leftBottomDragDetector,
						}),
					}),
					RightBottom = e("TextButton", {
						AnchorPoint = Vector2.new(1, 1),
						Position = UDim2.fromScale(1, 1),
						Size = UDim2.fromOffset(6, 6),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 8,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = rightBottomDragDetector,
						}),
					}),
					ResizeGrip = e("TextButton", {
						AnchorPoint = Vector2.new(1, 1),
						Position = UDim2.fromScale(1, 1),
						Size = UDim2.fromOffset(16, 16),
						BackgroundTransparency = 1,
						TextTransparency = 1,
						ZIndex = 9,
					}, {
						DragDetector = e("UIDragDetector", {
							DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
							ref = resizeGripDragDetector,
						}),
					}),
				}),
			}),
		}),
	})
end
