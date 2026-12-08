local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local React = require(ReplicatedStorage.Packages.React)
local Sift = require(ReplicatedStorage.Packages.Sift)
local Fonts = require(ReplicatedStorage.Source.Core.UI.Fonts)
local DScrollPanel = require(ReplicatedStorage.Source.Features.App.UI.Components.Vgui.DScrollPanel)
local Suggest = require(ReplicatedStorage.Source.Features.Console.UI.Components.Suggest)
local useAutoComplete = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useAutoComplete)
local useMove = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useMove)
local useResize = require(ReplicatedStorage.Source.Features.Console.UI.Hooks.useResize)
local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)
local RegistryServiceClient = require(ReplicatedStorage.Source.Features.Registry.RegistryServiceClient)

local e = React.createElement

local COLORS = {
	SUBMIT = Color3.fromRGB(228, 228, 228),
	SUBMIT_TEXT = Color3.fromRGB(81, 81, 81),
	SUBMIT_HOVERED = Color3.fromRGB(241, 241, 241),
	SUBMIT_TEXT_HOVERED = Color3.fromRGB(32, 115, 180),
	SUBMIT_HOLD = Color3.fromRGB(83, 180, 245),
	SUBMIT_TEXT_HOLD = Color3.fromRGB(255, 255, 255),
}

local STARTER_ANCHOR_POINT = Vector2.new(1, 0)
local STARTER_POSITION = UDim2.new(1, -16, 0, 16)
local STARTER_WIDTH = 712
local STARTER_HEIGHT = 523
local MIN_WIDTH = 300
local MIN_HEIGHT = 200
local BIND = Enum.KeyCode.Backquote

return function()
	local containerRef = React.useRef(nil :: Frame)
	local inputBoxRef = React.useRef(nil :: TextBox)
	local outputBoxRef = React.useRef(nil :: TextBox)
	local submitRef = React.useRef(nil :: Frame)
	local submitTextRef = React.useRef(nil :: TextLabel)
	local suggestContainerRef = React.useRef(nil :: Frame)
	local moveDragDetectorRef = React.useRef(nil :: DragDetector)
	local resizeGripDragDetector = React.useRef(nil :: DragDetector)
	local topDragDetector = React.useRef(nil :: DragDetector)
	local bottomDragDetector = React.useRef(nil :: DragDetector)
	local leftDragDetector = React.useRef(nil :: DragDetector)
	local rightDragDetector = React.useRef(nil :: DragDetector)
	local leftTopDragDetector = React.useRef(nil :: DragDetector)
	local rightTopDragDetector = React.useRef(nil :: DragDetector)
	local leftBottomDragDetector = React.useRef(nil :: DragDetector)
	local rightBottomDragDetector = React.useRef(nil :: DragDetector)

	local inputBoxText, setInputBoxText = React.useState("")
	local outputBoxText, setOutputBoxText = React.useState("")
	local messageHistory, setMessageHistory = React.useState({} :: { { message: string, messageType: string? } })
	local suggests, setSuggests = React.useState({} :: { string })
	local selectedSuggest, setSelectedSuggest = React.useState(nil :: string?)
	local spaceAfterSubmit, setSpaceAfterSubmit = React.useState(false)
	local shown, setShown = React.useState(false)

	local function submit()
		if RunService:IsRunning() then
			if selectedSuggest then
				setInputBoxText(function()
					if inputBoxText == "" or inputBoxText:match("%s$") then
						return inputBoxText .. selectedSuggest .. (spaceAfterSubmit and " " or "")
					else
						return inputBoxText:gsub("%S+$", selectedSuggest) .. (spaceAfterSubmit and " " or "")
					end
				end)
			else
				OutputServiceClient:message("] " .. inputBoxText)

				local formattedText = inputBoxText:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")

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

				inputBoxRef.current:CaptureFocus()
			end)
		end
	end

	React.useEffect(function()
		local newOutputBoxText = ""

		for i, messageTable in messageHistory do
			newOutputBoxText = (i == 1 and messageTable.message) or newOutputBoxText .. "\n" .. messageTable.message
		end

		setOutputBoxText(newOutputBoxText)

		return function() end
	end, { messageHistory })

	React.useEffect(function()
		if not RunService:IsRunning() then
			return
		end

		local messageOut = OutputServiceClient.messageOut:Connect(function(message, messageType)
			setMessageHistory(function(lastMessageHistory)
				local newMessageHistory = table.clone(lastMessageHistory)

				table.insert(newMessageHistory, { message = message, messageType = messageType })

				return newMessageHistory
			end)
		end)

		local cleared = OutputServiceClient.cleared:Connect(function()
			setMessageHistory({})
		end)

		return function()
			messageOut:Destroy()
			cleared:Destroy()
		end
	end, { messageHistory })

	useAutoComplete(
		suggestContainerRef,
		inputBoxText,
		suggests,
		setSuggests,
		selectedSuggest,
		setSelectedSuggest,
		setSpaceAfterSubmit
	)

	useMove(containerRef, moveDragDetectorRef)

	useResize(
		containerRef,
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

	React.useEffect(function()
		local inputBegan = UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
			if gameProcessedEvent then
				return
			end

			if input.KeyCode == BIND then
				setShown(not shown)
			end
		end)

		return function()
			inputBegan:Disconnect()
		end
	end, { shown })

	return e(React.Fragment, nil, {
		ConsoleContainer = e("Frame", {
			AnchorPoint = STARTER_ANCHOR_POINT,
			Position = STARTER_POSITION,
			Size = UDim2.fromOffset(STARTER_WIDTH, STARTER_HEIGHT),
			BackgroundTransparency = 1,
			Visible = shown,
			ref = containerRef,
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
				DScrollPanel = e(DScrollPanel, {}, {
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
							PaddingTop = UDim.new(0, 1),
							PaddingBottom = UDim.new(0, 1),
							PaddingLeft = UDim.new(0, 3),
							PaddingRight = UDim.new(0, 3),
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
			Submit = e("Frame", {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -16, 1, -16),
				Size = UDim2.fromOffset(64, 24),
				BackgroundColor3 = COLORS.SUBMIT,
				BorderSizePixel = 0,
				ZIndex = 2,
				ref = submitRef,
			}, {
				Text = e("TextLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Text = "Submit",
					TextColor3 = COLORS.SUBMIT_TEXT,
					TextSize = 14,
					FontFace = Fonts.RobotoMonoLight,
					TextXAlignment = Enum.TextXAlignment.Left,
					ref = submitTextRef,
				}, {
					Padding = e("UIPadding", {
						PaddingLeft = UDim.new(0, 6),
					}),
				}),
				Stroke = e("UIStroke", {
					Color = Color3.fromRGB(80, 80, 80),
					BorderStrokePosition = Enum.BorderStrokePosition.Inner,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					LineJoinMode = Enum.LineJoinMode.Miter,
				}),
				Button = e("TextButton", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					TextTransparency = 1,
					[React.Event.MouseEnter] = function()
						submitRef.current.BackgroundColor3 = COLORS.SUBMIT_HOVERED
						submitTextRef.current.TextColor3 = COLORS.SUBMIT_TEXT_HOVERED
					end,
					[React.Event.MouseLeave] = function()
						submitRef.current.BackgroundColor3 = COLORS.SUBMIT
						submitTextRef.current.TextColor3 = COLORS.SUBMIT_TEXT
					end,
					[React.Event.MouseButton1Down] = function()
						submitRef.current.BackgroundColor3 = COLORS.SUBMIT_HOLD
						submitTextRef.current.TextColor3 = COLORS.SUBMIT_TEXT_HOLD
					end,
					[React.Event.MouseButton1Up] = function()
						submitRef.current.BackgroundColor3 = COLORS.SUBMIT_HOVERED
						submitTextRef.current.TextColor3 = COLORS.SUBMIT_TEXT_HOVERED

						submit()
					end,
				}),
			}),
			SuggestContainer = e(
				"Frame",
				{
					AnchorPoint = Vector2.new(0, 0),
					Position = UDim2.new(0, 16, 1, -16),
					Size = UDim2.fromOffset(16, 16),
					BackgroundColor3 = Color3.fromRGB(234, 234, 234),
					BackgroundTransparency = 0,
					BorderSizePixel = 0,
					AutomaticSize = Enum.AutomaticSize.XY,
					ZIndex = 5,
					Visible = false,
					ref = suggestContainerRef,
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
					})
				end)
			),
			ResizeGrip = e("TextButton", {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -4, 1, -4),
				Size = UDim2.fromOffset(12, 12),
				BackgroundTransparency = 1,
				TextTransparency = 1,
				ZIndex = 3,
			}, {
				Icon = e("ImageLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Image = "rbxassetid://123720322872834",
					ImageColor3 = Color3.fromRGB(185, 185, 186),
				}),
			}),
			Close = e("Frame", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -8, 0, 8),
				Size = UDim2.fromOffset(15, 15),
				BackgroundTransparency = 1,
				ZIndex = 4,
			}, {
				Icon = e("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Image = "rbxassetid://131347504015529",
					ImageColor3 = Color3.fromRGB(185, 185, 186),
					ResampleMode = Enum.ResamplerMode.Pixelated,
				}),
				Button = e("TextButton", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					TextTransparency = 1,
					[React.Event.MouseButton1Up] = function()
						setShown(false)
					end,
				}),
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
	})
end
