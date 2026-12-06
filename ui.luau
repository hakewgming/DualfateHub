-- Dualfate Hub UI Library
-- Modern Futuristic Cyber-Emerald Theme

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Library = {}
Library.__index = Library

local DEFAULT_LOGO_URL = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/logo.png"
local LOGO_CACHE_FILE = "DualfateHub_logo_v1.png"
local LOCALES_URL = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/locales.luau"
local LANG_CACHE_FILE = "DualfateHub_lang.txt"

local Locales = nil
pcall(function()
	Locales = loadstring(game:HttpGet(LOCALES_URL))()
end)

local currentLang = "vi"
pcall(function()
	if type(isfile) == "function" and type(readfile) == "function" and isfile(LANG_CACHE_FILE) then
		local saved = readfile(LANG_CACHE_FILE)
		if saved == "en" or saved == "vi" then
			currentLang = saved
		end
	end
end)

local i18nBindings = {}
local i18nCallbacks = {}

local function T(text)
	if Locales and type(Locales.Translate) == "function" then
		return Locales.Translate(text, currentLang)
	end
	return text
end

local function BindText(inst, key, transform)
	if not inst then
		return
	end
	local k = tostring(key or "")
	local function apply()
		local translated = T(k)
		inst.Text = transform and transform(translated) or translated
	end
	apply()
	table.insert(i18nBindings, { inst = inst, apply = apply })
end

local function BindPlaceholder(inst, key)
	if not inst then
		return
	end
	local k = tostring(key or "")
	local function apply()
		inst.PlaceholderText = T(k)
	end
	apply()
	table.insert(i18nBindings, { inst = inst, apply = apply })
end

function Library:GetLanguage()
	return currentLang
end

function Library:SetLanguage(lang)
	if lang ~= "vi" and lang ~= "en" then
		return
	end
	currentLang = lang
	pcall(function()
		if type(writefile) == "function" then
			writefile(LANG_CACHE_FILE, lang)
		end
	end)
	for i = #i18nBindings, 1, -1 do
		local b = i18nBindings[i]
		if b.inst and b.inst.Parent then
			pcall(b.apply)
		else
			table.remove(i18nBindings, i)
		end
	end
	for _, fn in ipairs(i18nCallbacks) do
		pcall(fn, lang)
	end
end

local Theme = {
	BgBase = Color3.fromRGB(6, 11, 9),
	BgBaseEnd = Color3.fromRGB(10, 22, 16),
	BgSidebar = Color3.fromRGB(8, 16, 12),
	BgHeader = Color3.fromRGB(9, 20, 15),
	BgCard = Color3.fromRGB(11, 23, 17),
	BgElement = Color3.fromRGB(15, 31, 23),
	BgElementHover = Color3.fromRGB(20, 44, 33),
	BgInput = Color3.fromRGB(8, 17, 13),
	BorderSubtle = Color3.fromRGB(24, 68, 48),
	BorderSoft = Color3.fromRGB(18, 48, 35),
	Accent = Color3.fromRGB(16, 232, 122),
	AccentBright = Color3.fromRGB(82, 255, 168),
	AccentDark = Color3.fromRGB(12, 72, 44),
	AccentDeep = Color3.fromRGB(8, 46, 29),
	ToggleOff = Color3.fromRGB(24, 44, 35),
	Knob = Color3.fromRGB(236, 255, 245),
	TextPrimary = Color3.fromRGB(236, 255, 245),
	TextSecondary = Color3.fromRGB(145, 198, 172),
	TextMuted = Color3.fromRGB(92, 138, 116),
}

local TabGlyphs = {
	["Info And Status"] = "◈",
	["Auto Secret"] = "★",
	["Farming"] = "⚔",
	["Setting"] = "⚙",
	["Fishing"] = "⚓",
	["Quest And Item"] = "✦",
	["Sea Event"] = "≈",
	["Mirage And Race"] = "☾",
	["Volcano Event"] = "▲",
	["Stats And Esp"] = "◎",
	["Fruit And Raid"] = "❖",
	["Local Player"] = "⚡",
	["Teleport"] = "➤",
	["Shopping"] = "◇",
	["Miscellaneous"] = "☰",
}

local function Create(className, props, children)
	local inst = Instance.new(className)
	if props then
		for k, v in pairs(props) do
			inst[k] = v
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	return inst
end

local function Tween(obj, duration, props, style, dir)
	local info = TweenInfo.new(
		duration or 0.2,
		style or Enum.EasingStyle.Quint,
		dir or Enum.EasingDirection.Out
	)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local function GetGuiParent()
	local ok, hui = pcall(function()
		if type(gethui) == "function" then
			return gethui()
		end
		return nil
	end)
	if ok and hui then
		return hui
	end
	local okCore = pcall(function()
		local _ = CoreGui.Name
	end)
	if okCore then
		return CoreGui
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local cachedLogoAsset = nil

local function ResolveLogoAsset(imageProp)
	if cachedLogoAsset then
		return cachedLogoAsset
	end

	if type(imageProp) == "string" and imageProp:match("^rbxassetid://") then
		cachedLogoAsset = imageProp
		return cachedLogoAsset
	end

	local url = (type(imageProp) == "string" and imageProp:match("^https?://")) and imageProp or DEFAULT_LOGO_URL

	local assetFn = (type(getcustomasset) == "function" and getcustomasset)
		or (type(getsynasset) == "function" and getsynasset)

	if assetFn and type(writefile) == "function" then
		local ok, result = pcall(function()
			local hasFile = type(isfile) == "function" and isfile(LOGO_CACHE_FILE)
			if not hasFile then
				local data = game:HttpGet(url)
				if data and #data > 100 then
					writefile(LOGO_CACHE_FILE, data)
				end
			end
			if type(isfile) ~= "function" or isfile(LOGO_CACHE_FILE) then
				return assetFn(LOGO_CACHE_FILE)
			end
			return nil
		end)
		if ok and type(result) == "string" and #result > 0 then
			cachedLogoAsset = result
			return cachedLogoAsset
		end
	end

	return ""
end

local function BuildLogoVisual(parent, size, imageAsset)
	local holder = Create("Frame", {
		Name = "LogoBadge",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Color3.fromRGB(4, 10, 7),
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, math.floor(size * 0.28)) }),
		Create("UIStroke", {
			Color = Theme.Accent,
			Thickness = 1.4,
			Transparency = 0.2,
		}),
	})

	if imageAsset and imageAsset ~= "" then
		Create("ImageLabel", {
			Name = "LogoImage",
			Size = UDim2.new(1, -4, 1, -4),
			Position = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
			Image = imageAsset,
			ScaleType = Enum.ScaleType.Fit,
			Parent = holder,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, math.floor(size * 0.22)) }),
		})
	else
		Create("TextLabel", {
			Name = "LogoMonogram",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "DF",
			Font = Enum.Font.GothamBlack,
			TextSize = math.floor(size * 0.45),
			TextColor3 = Theme.AccentBright,
			Parent = holder,
		})
	end

	return holder
end

local function MakeDraggable(dragHandle, targetFrame, onClick)
	local dragging = false
	local moved = false
	local dragInput = nil
	local startPos = nil
	local startInputPos = nil

	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			startInputPos = input.Position
			startPos = targetFrame.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					local wasMoved = moved
					dragging = false
					if not wasMoved and onClick then
						onClick()
					end
				end
			end)
		end
	end)

	dragHandle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == dragInput then
			local delta = input.Position - startInputPos
			if delta.Magnitude > 5 then
				moved = true
			end
			targetFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

local activeScreenGui = nil
local activeMainFrame = nil
local activeNotifyContainer = nil
local activeLogoAsset = ""
local isVisible = false

local function SetMenuVisible(state)
	isVisible = state
	if not activeMainFrame then
		return
	end
	if state then
		activeMainFrame.Visible = true
		activeMainFrame.BackgroundTransparency = 0.25
		Tween(activeMainFrame, 0.22, { BackgroundTransparency = 0 })
	else
		activeMainFrame.Visible = false
	end
end

function Library.ToggleUI(forceState)
	if type(forceState) == "boolean" then
		SetMenuVisible(forceState)
	else
		SetMenuVisible(not isVisible)
	end
end

function Library:Notify(opts)
	opts = opts or {}
	local title = opts.Title or "Dualfate Hub"
	local desc = opts.Description or opts.Content or ""
	local duration = opts.Duration or 5
	local iconAsset = ResolveLogoAsset(opts.Icon)
	if iconAsset == "" then
		iconAsset = activeLogoAsset
	end

	if not activeNotifyContainer then
		local guiParent = GetGuiParent()
		local existing = guiParent:FindFirstChild("DualfateHub_UI")
		if not existing then
			existing = Create("ScreenGui", {
				Name = "DualfateHub_UI",
				ResetOnSpawn = false,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
				Parent = guiParent,
			})
		end
		activeScreenGui = existing
		activeNotifyContainer = Create("Frame", {
			Name = "Notifications",
			Size = UDim2.new(0, 320, 1, -24),
			Position = UDim2.new(1, -336, 0, 12),
			BackgroundTransparency = 1,
			Parent = existing,
		}, {
			Create("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
				Padding = UDim.new(0, 10),
			}),
		})
	end

	local toast = Create("Frame", {
		Name = "Toast",
		Size = UDim2.new(1, 0, 0, 68),
		BackgroundColor3 = Theme.BgCard,
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = activeNotifyContainer,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Create("UIStroke", {
			Color = Theme.Accent,
			Thickness = 1.2,
			Transparency = 0.35,
		}),
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 28, 20)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 14, 11)),
			}),
			Rotation = 15,
		}),
		Create("Frame", {
			Name = "AccentBar",
			Size = UDim2.new(0, 3, 1, 0),
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
		}),
	})

	local logoHolder = BuildLogoVisual(toast, 38, iconAsset)
	logoHolder.Position = UDim2.new(0, 12, 0.5, -19)

	Create("TextLabel", {
		Size = UDim2.new(1, -66, 0, 20),
		Position = UDim2.new(0, 60, 0, 11),
		BackgroundTransparency = 1,
		Text = T(tostring(title)),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Theme.AccentBright,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = toast,
	})

	Create("TextLabel", {
		Size = UDim2.new(1, -66, 0, 28),
		Position = UDim2.new(0, 60, 0, 31),
		BackgroundTransparency = 1,
		Text = T(tostring(desc)),
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Theme.TextSecondary,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Parent = toast,
	})

	local progressTrack = Create("Frame", {
		Size = UDim2.new(1, -3, 0, 2),
		Position = UDim2.new(0, 3, 1, -2),
		BackgroundColor3 = Theme.AccentDeep,
		BorderSizePixel = 0,
		Parent = toast,
	})

	local progressFill = Create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = progressTrack,
	})

	toast.Position = UDim2.new(1, 40, 0, 0)
	Tween(toast, 0.28, { Position = UDim2.new(0, 0, 0, 0) })
	Tween(progressFill, duration, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)

	task.delay(duration, function()
		if toast and toast.Parent then
			local out = Tween(toast, 0.25, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) })
			out.Completed:Wait()
			if toast and toast.Parent then
				toast:Destroy()
			end
		end
	end)
end

function Library:CreateWindow(config)
	config = config or {}
	local windowTitle = config.Title or "Dualfate Hub"
	local windowSubtitle = config.Subtitle or "Futuristic Script Hub"
	local logoAsset = ResolveLogoAsset(config.Image)
	activeLogoAsset = logoAsset

	local guiParent = GetGuiParent()
	local oldGui = guiParent:FindFirstChild("DualfateHub_UI")
	if oldGui then
		oldGui:Destroy()
	end

	local screenGui = Create("ScreenGui", {
		Name = "DualfateHub_UI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = guiParent,
	})
	activeScreenGui = screenGui

	activeNotifyContainer = Create("Frame", {
		Name = "Notifications",
		Size = UDim2.new(0, 320, 1, -24),
		Position = UDim2.new(1, -336, 0, 12),
		BackgroundTransparency = 1,
		ZIndex = 50,
		Parent = screenGui,
	}, {
		Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 10),
		}),
	})

	local mainFrame = Create("Frame", {
		Name = "MainWindow",
		Size = UDim2.fromOffset(680, 440),
		Position = UDim2.new(0.5, -340, 0.5, -220),
		BackgroundColor3 = Theme.BgBase,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		Parent = screenGui,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 14) }),
		Create("UIStroke", {
			Color = Theme.Accent,
			Thickness = 1.4,
			Transparency = 0.35,
		}),
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.BgBase),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(7, 15, 11)),
				ColorSequenceKeypoint.new(1, Theme.BgBaseEnd),
			}),
			Rotation = 135,
		}),
	})
	activeMainFrame = mainFrame
	isVisible = false

	-- Responsive scale for smaller screens / mobile
	local uiScale = Create("UIScale", { Scale = 1, Parent = mainFrame })
	local function UpdateScale()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		local scaleX = (vp.X - 32) / 680
		local scaleY = (vp.Y - 40) / 440
		local s = math.min(1, scaleX, scaleY)
		uiScale.Scale = math.clamp(s, 0.62, 1)
	end
	UpdateScale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateScale)
	end

	-- Top futuristic neon accent beam
	Create("Frame", {
		Name = "TopNeonBar",
		Size = UDim2.new(1, 0, 0, 2),
		Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 10,
		Parent = mainFrame,
	}, {
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.AccentDeep),
				ColorSequenceKeypoint.new(0.35, Theme.Accent),
				ColorSequenceKeypoint.new(0.5, Theme.AccentBright),
				ColorSequenceKeypoint.new(0.65, Theme.Accent),
				ColorSequenceKeypoint.new(1, Theme.AccentDeep),
			}),
		}),
	})

	-- Header Bar
	local header = Create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 56),
		Position = UDim2.new(0, 0, 0, 2),
		BackgroundColor3 = Theme.BgHeader,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Parent = mainFrame,
	}, {
		Create("Frame", {
			Name = "HeaderDivider",
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.new(0, 0, 1, -1),
			BackgroundColor3 = Theme.BorderSubtle,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		}),
	})

	MakeDraggable(header, mainFrame)

	local headerLogo = BuildLogoVisual(header, 36, logoAsset)
	headerLogo.Position = UDim2.new(0, 14, 0.5, -18)

	Create("TextLabel", {
		Name = "TitleLabel",
		Size = UDim2.new(0, 200, 0, 22),
		Position = UDim2.new(0, 60, 0, 8),
		BackgroundTransparency = 1,
		Text = string.upper(windowTitle),
		Font = Enum.Font.GothamBlack,
		TextSize = 15,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local subtitleRow = Create("Frame", {
		Size = UDim2.new(0, 230, 0, 18),
		Position = UDim2.new(0, 60, 0, 30),
		BackgroundTransparency = 1,
		Parent = header,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
		Create("Frame", {
			Name = "OnlineDot",
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		}),
		(function()
			local subLbl = Create("TextLabel", {
				Size = UDim2.new(0, 190, 1, 0),
				BackgroundTransparency = 1,
				Text = windowSubtitle,
				Font = Enum.Font.GothamMedium,
				TextSize = 11,
				TextColor3 = Theme.TextSecondary,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			BindText(subLbl, windowSubtitle)
			return subLbl
		end)(),
	})

	-- Search Box in Header
	local searchFrame = Create("Frame", {
		Name = "SearchBox",
		Size = UDim2.new(0, 185, 0, 30),
		Position = UDim2.new(1, -270, 0.5, -15),
		BackgroundColor3 = Theme.BgInput,
		BorderSizePixel = 0,
		Parent = header,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("UIStroke", {
			Color = Theme.BorderSubtle,
			Thickness = 1,
			Transparency = 0.25,
		}),
		Create("TextLabel", {
			Size = UDim2.fromOffset(24, 30),
			Position = UDim2.fromOffset(4, 0),
			BackgroundTransparency = 1,
			Text = "⌕",
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = Theme.Accent,
		}),
	})

	local searchInput = Create("TextBox", {
		Name = "Input",
		Size = UDim2.new(1, -32, 1, 0),
		Position = UDim2.fromOffset(26, 0),
		BackgroundTransparency = 1,
		Text = "",
		PlaceholderText = T("Search features..."),
		PlaceholderColor3 = Theme.TextMuted,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = searchFrame,
	})
	BindPlaceholder(searchInput, "Search features...")

	-- Minimize / Hide buttons
	local isMinimized = false
	local savedSize = mainFrame.Size

	local minBtn = Create("TextButton", {
		Name = "MinimizeBtn",
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -72, 0.5, -14),
		BackgroundColor3 = Theme.BgElement,
		Text = "—",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Theme.TextSecondary,
		AutoButtonColor = false,
		Parent = header,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("UIStroke", { Color = Theme.BorderSubtle, Thickness = 1, Transparency = 0.35 }),
	})

	local closeBtn = Create("TextButton", {
		Name = "HideBtn",
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -38, 0.5, -14),
		BackgroundColor3 = Theme.BgElement,
		Text = "×",
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = Theme.TextSecondary,
		AutoButtonColor = false,
		Parent = header,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("UIStroke", { Color = Theme.BorderSubtle, Thickness = 1, Transparency = 0.35 }),
	})

	minBtn.MouseEnter:Connect(function()
		Tween(minBtn, 0.15, { BackgroundColor3 = Theme.AccentDark, TextColor3 = Theme.AccentBright })
	end)
	minBtn.MouseLeave:Connect(function()
		Tween(minBtn, 0.15, { BackgroundColor3 = Theme.BgElement, TextColor3 = Theme.TextSecondary })
	end)
	closeBtn.MouseEnter:Connect(function()
		Tween(closeBtn, 0.15, { BackgroundColor3 = Color3.fromRGB(70, 24, 28), TextColor3 = Color3.fromRGB(255, 130, 130) })
	end)
	closeBtn.MouseLeave:Connect(function()
		Tween(closeBtn, 0.15, { BackgroundColor3 = Theme.BgElement, TextColor3 = Theme.TextSecondary })
	end)

	-- Body Container
	local body = Create("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 1, -58),
		Position = UDim2.new(0, 0, 0, 58),
		BackgroundTransparency = 1,
		Parent = mainFrame,
	})

	minBtn.MouseButton1Click:Connect(function()
		isMinimized = not isMinimized
		if isMinimized then
			savedSize = mainFrame.Size
			body.Visible = false
			Tween(mainFrame, 0.22, { Size = UDim2.fromOffset(680, 58) })
		else
			Tween(mainFrame, 0.22, { Size = savedSize })
			task.delay(0.1, function()
				if not isMinimized then
					body.Visible = true
				end
			end)
		end
	end)

	closeBtn.MouseButton1Click:Connect(function()
		SetMenuVisible(false)
	end)

	-- Floating Toggle HUD Button
	local floatBtn = Create("Frame", {
		Name = "FloatingToggle",
		Size = UDim2.fromOffset(52, 52),
		Position = UDim2.new(0, 18, 0.5, -26),
		BackgroundColor3 = Theme.BgBase,
		BorderSizePixel = 0,
		ZIndex = 40,
		Parent = screenGui,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 14) }),
		Create("UIStroke", {
			Color = Theme.Accent,
			Thickness = 1.8,
			Transparency = 0.15,
		}),
	})

	if logoAsset ~= "" then
		Create("ImageLabel", {
			Size = UDim2.new(1, -8, 1, -8),
			Position = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
			Image = logoAsset,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 41,
			Parent = floatBtn,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		})
	else
		Create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "DF",
			Font = Enum.Font.GothamBlack,
			TextSize = 20,
			TextColor3 = Theme.AccentBright,
			ZIndex = 41,
			Parent = floatBtn,
		})
	end

	MakeDraggable(floatBtn, floatBtn, function()
		Library.ToggleUI()
	end)

	-- Keyboard toggle (RightControl)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
			Library.ToggleUI()
		end
	end)

	-- Sidebar Navigation
	local sidebar = Create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 174, 1, 0),
		BackgroundColor3 = Theme.BgSidebar,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Parent = body,
	}, {
		Create("Frame", {
			Name = "RightBorder",
			Size = UDim2.new(0, 1, 1, 0),
			Position = UDim2.new(1, -1, 0, 0),
			BackgroundColor3 = Theme.BorderSubtle,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
		}),
	})

	local tabList = Create("ScrollingFrame", {
		Name = "TabList",
		Size = UDim2.new(1, -12, 1, -60),
		Position = UDim2.fromOffset(6, 8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = sidebar,
	}, {
		Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		}),
		Create("UIPadding", {
			PaddingBottom = UDim.new(0, 8),
		}),
	})

	-- Player mini profile card at bottom of sidebar
	local profileCard = Create("Frame", {
		Name = "ProfileCard",
		Size = UDim2.new(1, -14, 0, 40),
		Position = UDim2.new(0, 7, 1, -46),
		BackgroundColor3 = Theme.BgCard,
		BorderSizePixel = 0,
		Parent = sidebar,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 9) }),
		Create("UIStroke", { Color = Theme.BorderSubtle, Thickness = 1, Transparency = 0.45 }),
	})

	local avatarImg = Create("ImageLabel", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(0, 7, 0.5, -13),
		BackgroundColor3 = Theme.AccentDeep,
		BorderSizePixel = 0,
		Parent = profileCard,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.35 }),
	})

	task.spawn(function()
		pcall(function()
			local thumb = Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			if thumb then
				avatarImg.Image = thumb
			end
		end)
	end)

	Create("TextLabel", {
		Size = UDim2.new(1, -42, 0, 16),
		Position = UDim2.new(0, 38, 0, 5),
		BackgroundTransparency = 1,
		Text = LocalPlayer.DisplayName,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = profileCard,
	})

	local memberLbl = Create("TextLabel", {
		Size = UDim2.new(1, -42, 0, 14),
		Position = UDim2.new(0, 38, 0, 21),
		BackgroundTransparency = 1,
		Text = "Dualfate Member",
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = profileCard,
	})
	BindText(memberLbl, "Dualfate Member")

	-- Content Container
	local contentArea = Create("Frame", {
		Name = "ContentArea",
		Size = UDim2.new(1, -174, 1, 0),
		Position = UDim2.fromOffset(174, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = body,
	})

	local pageTitleLabel = Create("TextLabel", {
		Name = "PageTitle",
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(14, 8),
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Theme.AccentBright,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = contentArea,
	})

	Create("Frame", {
		Size = UDim2.new(1, -28, 0, 1),
		Position = UDim2.fromOffset(14, 36),
		BackgroundColor3 = Theme.BorderSubtle,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Parent = contentArea,
	})

	local pagesHolder = Create("Frame", {
		Name = "Pages",
		Size = UDim2.new(1, 0, 1, -40),
		Position = UDim2.fromOffset(0, 40),
		BackgroundTransparency = 1,
		Parent = contentArea,
	})

	local Window = {}
	local tabs = {}
	local activeTab = nil

	local function ApplySearchFilter()
		local query = string.lower(searchInput.Text or "")
		if not activeTab then
			return
		end
		for _, gb in ipairs(activeTab._groupboxes) do
			if query == "" then
				gb._frame.Visible = true
				for _, item in ipairs(gb._items) do
					item.Frame.Visible = true
				end
			else
				local gbMatch = (string.find(string.lower(gb._title), query, 1, true) ~= nil)
					or (string.find(string.lower(T(gb._title)), query, 1, true) ~= nil)
				local anyVisible = false
				for _, item in ipairs(gb._items) do
					local st = item.SearchText or ""
					local match = gbMatch
						or (string.find(string.lower(st), query, 1, true) ~= nil)
						or (string.find(string.lower(T(st)), query, 1, true) ~= nil)
					item.Frame.Visible = match
					if match then
						anyVisible = true
					end
				end
				gb._frame.Visible = gbMatch or anyVisible
			end
		end
	end

	searchInput:GetPropertyChangedSignal("Text"):Connect(ApplySearchFilter)

	local function SelectTab(tabObj)
		if activeTab == tabObj then
			return
		end
		for _, t in ipairs(tabs) do
			local isTarget = (t == tabObj)
			t._page.Visible = isTarget
			Tween(t._btn, 0.18, {
				BackgroundColor3 = isTarget and Theme.AccentDeep or Theme.BgSidebar,
				BackgroundTransparency = isTarget and 0 or 1,
			})
			Tween(t._label, 0.18, {
				TextColor3 = isTarget and Theme.AccentBright or Theme.TextSecondary,
			})
			Tween(t._glyph, 0.18, {
				TextColor3 = isTarget and Theme.Accent or Theme.TextMuted,
			})
			Tween(t._indicator, 0.18, {
				BackgroundTransparency = isTarget and 0 or 1,
				Size = isTarget and UDim2.new(0, 3, 0, 20) or UDim2.new(0, 3, 0, 6),
			})
		end
		activeTab = tabObj
		pageTitleLabel.Text = T(tabObj._name)
		ApplySearchFilter()
	end
	table.insert(i18nCallbacks, function()
		if activeTab then
			pageTitleLabel.Text = T(activeTab._name)
		end
	end)

	function Window:AddTab(tabName)
		tabName = tostring(tabName or "Tab")
		local glyph = TabGlyphs[tabName] or "◈"

		local tabBtn = Create("TextButton", {
			Name = "Tab_" .. tabName,
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = Theme.BgSidebar,
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Parent = tabList,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		})

		local indicator = Create("Frame", {
			Name = "Indicator",
			Size = UDim2.new(0, 3, 0, 6),
			Position = UDim2.new(0, 2, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Theme.Accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = tabBtn,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})

		local glyphLabel = Create("TextLabel", {
			Size = UDim2.fromOffset(22, 32),
			Position = UDim2.fromOffset(10, 0),
			BackgroundTransparency = 1,
			Text = glyph,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = Theme.TextMuted,
			Parent = tabBtn,
		})

		local nameLabel = Create("TextLabel", {
			Size = UDim2.new(1, -38, 1, 0),
			Position = UDim2.fromOffset(34, 0),
			BackgroundTransparency = 1,
			Text = tabName,
			Font = Enum.Font.GothamSemibold,
			TextSize = 12,
			TextColor3 = Theme.TextSecondary,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = tabBtn,
		})
		BindText(nameLabel, tabName)

		local page = Create("ScrollingFrame", {
			Name = "Page_" .. tabName,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Theme.Accent,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
			Parent = pagesHolder,
		}, {
			Create("UIPadding", {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 14),
				PaddingTop = UDim.new(0, 6),
				PaddingBottom = UDim.new(0, 16),
			}),
		})

		local columnsHolder = Create("Frame", {
			Name = "Columns",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = page,
		})

		local leftCol = Create("Frame", {
			Name = "LeftColumn",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = columnsHolder,
		}, {
			Create("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 10),
			}),
		})

		local rightCol = Create("Frame", {
			Name = "RightColumn",
			Size = UDim2.new(0.5, -5, 0, 0),
			Position = UDim2.new(0.5, 5, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Visible = false,
			Parent = columnsHolder,
		}, {
			Create("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 10),
			}),
		})

		local Tab = {
			_name = tabName,
			_btn = tabBtn,
			_label = nameLabel,
			_glyph = glyphLabel,
			_indicator = indicator,
			_page = page,
			_leftCol = leftCol,
			_rightCol = rightCol,
			_groupboxes = {},
			_leftCount = 0,
			_rightCount = 0,
		}

		tabBtn.MouseEnter:Connect(function()
			if activeTab ~= Tab then
				Tween(tabBtn, 0.14, { BackgroundColor3 = Theme.BgElement, BackgroundTransparency = 0.45 })
			end
		end)
		tabBtn.MouseLeave:Connect(function()
			if activeTab ~= Tab then
				Tween(tabBtn, 0.14, { BackgroundTransparency = 1 })
			end
		end)
		tabBtn.MouseButton1Click:Connect(function()
			SelectTab(Tab)
		end)

		local function CreateGroupbox(title, forceSide)
			title = tostring(title or "Section")

			local targetCol
			if forceSide == "right" then
				targetCol = rightCol
				Tab._rightCount += 1
			elseif forceSide == "left" then
				targetCol = leftCol
				Tab._leftCount += 1
			else
				if Tab._leftCount <= Tab._rightCount then
					targetCol = leftCol
					Tab._leftCount += 1
				else
					targetCol = rightCol
					Tab._rightCount += 1
				end
			end

			if Tab._rightCount > 0 then
				leftCol.Size = UDim2.new(0.5, -5, 0, 0)
				rightCol.Visible = true
			end

			local card = Create("Frame", {
				Name = "Group_" .. title,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.BgCard,
				BorderSizePixel = 0,
				Parent = targetCol,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
				Create("UIStroke", {
					Color = Theme.BorderSubtle,
					Thickness = 1,
					Transparency = 0.35,
				}),
			})

			-- Card Header
			local cardHeader = Create("Frame", {
				Name = "CardHeader",
				Size = UDim2.new(1, 0, 0, 30),
				BackgroundColor3 = Theme.BgHeader,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				Parent = card,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
				Create("Frame", {
					Size = UDim2.new(0, 6, 0, 6),
					Position = UDim2.new(0, 10, 0.5, -3),
					BackgroundColor3 = Theme.Accent,
					BorderSizePixel = 0,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				}),
				(function()
					local cTitle = Create("TextLabel", {
						Size = UDim2.new(1, -28, 1, 0),
						Position = UDim2.fromOffset(22, 0),
						BackgroundTransparency = 1,
						Text = title,
						Font = Enum.Font.GothamBold,
						TextSize = 12,
						TextColor3 = Theme.AccentBright,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
					})
					BindText(cTitle, title)
					return cTitle
				end)(),
				Create("Frame", {
					Size = UDim2.new(1, -16, 0, 1),
					Position = UDim2.new(0, 8, 1, -1),
					BackgroundColor3 = Theme.BorderSoft,
					BorderSizePixel = 0,
				}),
			})

			local itemsHolder = Create("Frame", {
				Name = "Items",
				Size = UDim2.new(1, 0, 0, 0),
				Position = UDim2.fromOffset(0, 30),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Parent = card,
			}, {
				Create("UIListLayout", {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}),
				Create("UIPadding", {
					PaddingLeft = UDim.new(0, 8),
					PaddingRight = UDim.new(0, 8),
					PaddingTop = UDim.new(0, 7),
					PaddingBottom = UDim.new(0, 8),
				}),
			})

			local Groupbox = {
				_title = title,
				_frame = card,
				_items = {},
			}
			table.insert(Tab._groupboxes, Groupbox)

			local function RegisterItem(frame, searchText)
				table.insert(Groupbox._items, {
					Frame = frame,
					SearchText = searchText or "",
				})
			end

			function Groupbox:AddLabel(arg1, arg2)
				local text = ""
				if type(arg1) == "table" then
					text = tostring(arg1.Text or "")
				elseif type(arg2) == "table" then
					text = tostring(arg2.Text or arg1 or "")
				else
					text = tostring(arg1 or "")
				end

				local row = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Theme.BgInput,
					BackgroundTransparency = 0.35,
					BorderSizePixel = 0,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Create("UIPadding", {
						PaddingLeft = UDim.new(0, 8),
						PaddingRight = UDim.new(0, 8),
						PaddingTop = UDim.new(0, 5),
						PaddingBottom = UDim.new(0, 5),
					}),
				})

				local lbl = Create("TextLabel", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Text = text,
					Font = Enum.Font.GothamMedium,
					TextSize = 11,
					TextColor3 = Theme.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Parent = row,
				})

				RegisterItem(row, text)

				BindText(lbl, text)
				local obj = {}
				function obj:SetText(newText)
					lbl.Text = T(tostring(newText or ""))
				end
				return obj
			end

			function Groupbox:AddToggle(id, opts)
				if type(id) == "table" then
					opts = id
					id = opts.Text or "Toggle"
				end
				opts = opts or {}
				local labelText = tostring(opts.Text or id or "Toggle")
				local state = opts.Default == true
				local callback = opts.Callback

				local row = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, 30),
					BackgroundColor3 = Theme.BgElement,
					Text = "",
					AutoButtonColor = false,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 7) }),
					Create("UIStroke", {
						Color = Theme.BorderSoft,
						Thickness = 1,
						Transparency = 0.3,
					}),
				})

				local textLabel = Create("TextLabel", {
					Size = UDim2.new(1, -56, 1, 0),
					Position = UDim2.fromOffset(10, 0),
					BackgroundTransparency = 1,
					Text = labelText,
					Font = Enum.Font.GothamMedium,
					TextSize = 11,
					TextColor3 = state and Theme.TextPrimary or Theme.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = row,
				})
				BindText(textLabel, labelText)

				local switchTrack = Create("Frame", {
					Size = UDim2.fromOffset(36, 18),
					Position = UDim2.new(1, -44, 0.5, -9),
					BackgroundColor3 = state and Theme.Accent or Theme.ToggleOff,
					BorderSizePixel = 0,
					Parent = row,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Create("UIStroke", {
						Color = state and Theme.AccentBright or Theme.BorderSubtle,
						Thickness = 1,
						Transparency = 0.35,
					}),
				})

				local knob = Create("Frame", {
					Size = UDim2.fromOffset(14, 14),
					Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
					BackgroundColor3 = Theme.Knob,
					BorderSizePixel = 0,
					Parent = switchTrack,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})

				local trackStroke = switchTrack:FindFirstChildOfClass("UIStroke")

				local function UpdateVisual(val)
					Tween(switchTrack, 0.16, {
						BackgroundColor3 = val and Theme.Accent or Theme.ToggleOff,
					})
					Tween(knob, 0.16, {
						Position = val and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
					})
					Tween(textLabel, 0.16, {
						TextColor3 = val and Theme.TextPrimary or Theme.TextSecondary,
					})
					if trackStroke then
						trackStroke.Color = val and Theme.AccentBright or Theme.BorderSubtle
					end
				end

				local obj = { Value = state }
				function obj:SetValue(val)
					state = val == true
					obj.Value = state
					UpdateVisual(state)
					if callback then
						task.spawn(callback, state)
					end
				end

				row.MouseEnter:Connect(function()
					Tween(row, 0.12, { BackgroundColor3 = Theme.BgElementHover })
				end)
				row.MouseLeave:Connect(function()
					Tween(row, 0.12, { BackgroundColor3 = Theme.BgElement })
				end)
				row.MouseButton1Click:Connect(function()
					obj:SetValue(not state)
				end)

				if state and callback then
					task.spawn(callback, state)
				end

				RegisterItem(row, labelText)
				return obj
			end

			function Groupbox:AddButton(id, opts)
				if type(id) == "table" then
					opts = id
				end
				opts = opts or {}
				local labelText = tostring(opts.Text or "Button")
				local callback = opts.Func or opts.Callback

				local btn = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, 30),
					BackgroundColor3 = Theme.AccentDeep,
					Text = "",
					AutoButtonColor = false,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 7) }),
					Create("UIStroke", {
						Color = Theme.Accent,
						Thickness = 1,
						Transparency = 0.45,
					}),
				})

				local lbl = Create("TextLabel", {
					Size = UDim2.new(1, -30, 1, 0),
					Position = UDim2.fromOffset(10, 0),
					BackgroundTransparency = 1,
					Text = labelText,
					Font = Enum.Font.GothamSemibold,
					TextSize = 11,
					TextColor3 = Theme.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = btn,
				})
				BindText(lbl, labelText)

				Create("TextLabel", {
					Size = UDim2.fromOffset(20, 30),
					Position = UDim2.new(1, -24, 0, 0),
					BackgroundTransparency = 1,
					Text = "›",
					Font = Enum.Font.GothamBold,
					TextSize = 16,
					TextColor3 = Theme.Accent,
					Parent = btn,
				})

				btn.MouseEnter:Connect(function()
					Tween(btn, 0.14, { BackgroundColor3 = Theme.AccentDark })
				end)
				btn.MouseLeave:Connect(function()
					Tween(btn, 0.14, { BackgroundColor3 = Theme.AccentDeep })
				end)
				btn.MouseButton1Click:Connect(function()
					Tween(btn, 0.08, { BackgroundColor3 = Theme.Accent })
					task.delay(0.1, function()
						if btn and btn.Parent then
							Tween(btn, 0.16, { BackgroundColor3 = Theme.AccentDeep })
						end
					end)
					if callback then
						task.spawn(callback)
					end
				end)

				RegisterItem(btn, labelText)
				return {
					SetText = function(_, t)
						lbl.Text = tostring(t)
					end,
				}
			end

			function Groupbox:AddSlider(id, opts)
				if type(id) == "table" then
					opts = id
					id = opts.Text or "Slider"
				end
				opts = opts or {}
				local labelText = tostring(opts.Text or id or "Slider")
				local minVal = tonumber(opts.Min) or 0
				local maxVal = tonumber(opts.Max) or 100
				local rounding = tonumber(opts.Rounding) or 0
				local defaultVal = tonumber(opts.Default) or minVal
				local callback = opts.Callback

				local currentVal = math.clamp(defaultVal, minVal, maxVal)

				local container = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 44),
					BackgroundColor3 = Theme.BgElement,
					BorderSizePixel = 0,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 7) }),
					Create("UIStroke", { Color = Theme.BorderSoft, Thickness = 1, Transparency = 0.3 }),
				})

				local sliderLbl = Create("TextLabel", {
					Size = UDim2.new(1, -66, 0, 20),
					Position = UDim2.fromOffset(10, 4),
					BackgroundTransparency = 1,
					Text = labelText,
					Font = Enum.Font.GothamMedium,
					TextSize = 11,
					TextColor3 = Theme.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = container,
				})
				BindText(sliderLbl, labelText)

				local valBadge = Create("TextLabel", {
					Size = UDim2.fromOffset(48, 18),
					Position = UDim2.new(1, -56, 0, 5),
					BackgroundColor3 = Theme.BgInput,
					Text = tostring(currentVal),
					Font = Enum.Font.GothamBold,
					TextSize = 10,
					TextColor3 = Theme.AccentBright,
					Parent = container,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 5) }),
				})

				local barBg = Create("Frame", {
					Size = UDim2.new(1, -20, 0, 6),
					Position = UDim2.new(0, 10, 0, 30),
					BackgroundColor3 = Theme.BgInput,
					BorderSizePixel = 0,
					Parent = container,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})

				local initPct = (maxVal > minVal) and ((currentVal - minVal) / (maxVal - minVal)) or 0
				local barFill = Create("Frame", {
					Size = UDim2.fromScale(initPct, 1),
					BackgroundColor3 = Theme.Accent,
					BorderSizePixel = 0,
					Parent = barBg,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})

				local thumb = Create("Frame", {
					Size = UDim2.fromOffset(12, 12),
					Position = UDim2.new(initPct, -6, 0.5, -6),
					BackgroundColor3 = Theme.AccentBright,
					BorderSizePixel = 0,
					Parent = barBg,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})

				local obj = { Value = currentVal }

				local function RoundVal(n)
					local mult = 10 ^ rounding
					return math.floor(n * mult + 0.5) / mult
				end

				function obj:SetValue(v)
					local clamped = math.clamp(RoundVal(tonumber(v) or minVal), minVal, maxVal)
					currentVal = clamped
					obj.Value = clamped
					local pct = (maxVal > minVal) and ((clamped - minVal) / (maxVal - minVal)) or 0
					barFill.Size = UDim2.fromScale(pct, 1)
					thumb.Position = UDim2.new(pct, -6, 0.5, -6)
					valBadge.Text = tostring(clamped)
					if callback then
						task.spawn(callback, clamped)
					end
				end

				local draggingSlider = false
				local function UpdateFromInput(input)
					local absPos = barBg.AbsolutePosition.X
					local absSize = barBg.AbsoluteSize.X
					if absSize <= 0 then
						return
					end
					local pct = math.clamp((input.Position.X - absPos) / absSize, 0, 1)
					local val = minVal + (maxVal - minVal) * pct
					obj:SetValue(val)
				end

				container.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						draggingSlider = true
						UpdateFromInput(input)
					end
				end)

				UserInputService.InputChanged:Connect(function(input)
					if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
						UpdateFromInput(input)
					end
				end)

				UserInputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						draggingSlider = false
					end
				end)

				if callback then
					task.spawn(callback, currentVal)
				end

				RegisterItem(container, labelText)
				return obj
			end

			function Groupbox:AddInput(id, opts)
				if type(id) == "table" then
					opts = id
					id = opts.Text or "Input"
				end
				opts = opts or {}
				local labelText = tostring(opts.Text or id or "Input")
				local defaultText = tostring(opts.Default or "")
				local placeholder = tostring(opts.Placeholder or "Enter value...")
				local callback = opts.Callback

				local container = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 52),
					BackgroundColor3 = Theme.BgElement,
					BorderSizePixel = 0,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 7) }),
					Create("UIStroke", { Color = Theme.BorderSoft, Thickness = 1, Transparency = 0.3 }),
				})

				local inputLbl = Create("TextLabel", {
					Size = UDim2.new(1, -20, 0, 18),
					Position = UDim2.fromOffset(10, 4),
					BackgroundTransparency = 1,
					Text = labelText,
					Font = Enum.Font.GothamMedium,
					TextSize = 11,
					TextColor3 = Theme.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = container,
				})
				BindText(inputLbl, labelText)

				local boxWrap = Create("Frame", {
					Size = UDim2.new(1, -16, 0, 24),
					Position = UDim2.fromOffset(8, 23),
					BackgroundColor3 = Theme.BgInput,
					BorderSizePixel = 0,
					Parent = container,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Create("UIStroke", { Color = Theme.BorderSubtle, Thickness = 1, Transparency = 0.4 }),
				})
				local boxStroke = boxWrap:FindFirstChildOfClass("UIStroke")

				local textBox = Create("TextBox", {
					Size = UDim2.new(1, -12, 1, 0),
					Position = UDim2.fromOffset(6, 0),
					BackgroundTransparency = 1,
					Text = defaultText,
					PlaceholderText = placeholder,
					PlaceholderColor3 = Theme.TextMuted,
					Font = Enum.Font.Gotham,
					TextSize = 11,
					TextColor3 = Theme.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					ClearTextOnFocus = false,
					Parent = boxWrap,
				})

				local obj = { Value = defaultText }
				function obj:SetValue(v)
					textBox.Text = tostring(v or "")
					obj.Value = textBox.Text
					if callback then
						task.spawn(callback, obj.Value)
					end
				end

				textBox.Focused:Connect(function()
					if boxStroke then
						Tween(boxStroke, 0.14, { Color = Theme.Accent, Transparency = 0.1 })
					end
				end)
				textBox.FocusLost:Connect(function()
					if boxStroke then
						Tween(boxStroke, 0.14, { Color = Theme.BorderSubtle, Transparency = 0.4 })
					end
					obj.Value = textBox.Text
					if callback then
						task.spawn(callback, textBox.Text)
					end
				end)

				RegisterItem(container, labelText)
				return obj
			end

			function Groupbox:AddDropdown(id, opts)
				if type(id) == "table" then
					opts = id
					id = opts.Text or "Dropdown"
				end
				opts = opts or {}
				local labelText = tostring(opts.Text or id or "Dropdown")
				local values = opts.Values or {}
				local isMulti = opts.Multi == true
				local callback = opts.Callback

				local selected = nil
				if isMulti then
					selected = {}
					if type(opts.Default) == "table" then
						for k, v in pairs(opts.Default) do
							if type(k) == "number" then
								selected[v] = true
							elseif v then
								selected[k] = true
							end
						end
					end
				else
					if type(opts.Default) == "number" then
						selected = values[opts.Default] or values[1] or ""
					elseif opts.Default ~= nil then
						selected = opts.Default
					else
						selected = values[1] or ""
					end
				end

				local function FormatSelection()
					if isMulti then
						local list = {}
						for _, v in ipairs(values) do
							if selected[v] then
								table.insert(list, tostring(v))
							end
						end
						if #list == 0 then
							return T("None")
						end
						return table.concat(list, ", ")
					else
						return tostring(selected ~= nil and selected ~= "" and selected or T("Select..."))
					end
				end

				local wrapper = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Theme.BgElement,
					BorderSizePixel = 0,
					ClipsDescendants = true,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 7) }),
					Create("UIStroke", { Color = Theme.BorderSoft, Thickness = 1, Transparency = 0.3 }),
				})

				local headerBtn = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, 34),
					BackgroundTransparency = 1,
					Text = "",
					AutoButtonColor = false,
					Parent = wrapper,
				})

				local dropLbl = Create("TextLabel", {
					Size = UDim2.new(0.55, -10, 1, 0),
					Position = UDim2.fromOffset(10, 0),
					BackgroundTransparency = 1,
					Text = labelText,
					Font = Enum.Font.GothamMedium,
					TextSize = 11,
					TextColor3 = Theme.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = headerBtn,
				})
				BindText(dropLbl, labelText)

				local valueLabel = Create("TextLabel", {
					Size = UDim2.new(0.45, -24, 1, 0),
					Position = UDim2.new(0.55, 0, 0, 0),
					BackgroundTransparency = 1,
					Text = FormatSelection(),
					Font = Enum.Font.GothamSemibold,
					TextSize = 11,
					TextColor3 = Theme.AccentBright,
					TextXAlignment = Enum.TextXAlignment.Right,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = headerBtn,
				})

				local arrow = Create("TextLabel", {
					Size = UDim2.fromOffset(18, 34),
					Position = UDim2.new(1, -22, 0, 0),
					BackgroundTransparency = 1,
					Text = "v",
					Font = Enum.Font.GothamBold,
					TextSize = 12,
					TextColor3 = Theme.Accent,
					Parent = headerBtn,
				})

				local tray = Create("ScrollingFrame", {
					Name = "Tray",
					Size = UDim2.new(1, -12, 0, 0),
					Position = UDim2.fromOffset(6, 34),
					BackgroundColor3 = Theme.BgInput,
					BorderSizePixel = 0,
					ScrollBarThickness = 2,
					ScrollBarImageColor3 = Theme.Accent,
					CanvasSize = UDim2.new(0, 0, 0, 0),
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					Visible = false,
					Parent = wrapper,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Create("UIListLayout", {
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 3),
					}),
					Create("UIPadding", {
						PaddingLeft = UDim.new(0, 4),
						PaddingRight = UDim.new(0, 4),
						PaddingTop = UDim.new(0, 4),
						PaddingBottom = UDim.new(0, 6),
					}),
				})

				local isOpen = false
				local optionButtons = {}

				local function RebuildOptions()
					for _, b in ipairs(optionButtons) do
						b:Destroy()
					end
					table.clear(optionButtons)

					for _, val in ipairs(values) do
						local isSelected = isMulti and (selected[val] == true) or (selected == val)
						local optBtn = Create("TextButton", {
							Size = UDim2.new(1, 0, 0, 24),
							BackgroundColor3 = isSelected and Theme.AccentDark or Theme.BgCard,
							Text = "",
							AutoButtonColor = false,
							Parent = tray,
						}, {
							Create("UICorner", { CornerRadius = UDim.new(0, 5) }),
						})

						local optText = Create("TextLabel", {
							Size = UDim2.new(1, -24, 1, 0),
							Position = UDim2.fromOffset(8, 0),
							BackgroundTransparency = 1,
							Text = tostring(val),
							Font = isSelected and Enum.Font.GothamBold or Enum.Font.Gotham,
							TextSize = 11,
							TextColor3 = isSelected and Theme.AccentBright or Theme.TextSecondary,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Enum.TextTruncate.AtEnd,
							Parent = optBtn,
						})

						local check = Create("TextLabel", {
							Size = UDim2.fromOffset(18, 24),
							Position = UDim2.new(1, -20, 0, 0),
							BackgroundTransparency = 1,
							Text = isSelected and "✓" or "",
							Font = Enum.Font.GothamBold,
							TextSize = 11,
							TextColor3 = Theme.Accent,
							Parent = optBtn,
						})

						optBtn.MouseButton1Click:Connect(function()
							if isMulti then
								selected[val] = not selected[val] and true or nil
								valueLabel.Text = FormatSelection()
								RebuildOptions()
								if callback then
									task.spawn(callback, selected)
								end
							else
								selected = val
								valueLabel.Text = FormatSelection()
								isOpen = false
								tray.Visible = false
								tray.Size = UDim2.new(1, -12, 0, 0)
								arrow.Text = "v"
								RebuildOptions()
								if callback then
									task.spawn(callback, selected)
								end
							end
						end)

						table.insert(optionButtons, optBtn)
					end
				end

				RebuildOptions()

				headerBtn.MouseButton1Click:Connect(function()
					isOpen = not isOpen
					if isOpen then
						local trayHeight = math.min(#values * 27 + 12, 145)
						tray.Visible = true
						tray.Size = UDim2.new(1, -12, 0, trayHeight)
						arrow.Text = "^"
					else
						tray.Visible = false
						tray.Size = UDim2.new(1, -12, 0, 0)
						arrow.Text = "v"
					end
				end)

				local obj = { Value = selected }
				function obj:SetValue(v)
					selected = v
					obj.Value = selected
					valueLabel.Text = FormatSelection()
					RebuildOptions()
					if callback then
						task.spawn(callback, selected)
					end
				end
				function obj:SetValues(newValues)
					values = newValues or {}
					RebuildOptions()
				end

				if callback then
					if (isMulti and next(selected) ~= nil) or (not isMulti and selected ~= nil and selected ~= "") then
						task.spawn(function()
							pcall(callback, selected)
						end)
					end
				end

				RegisterItem(wrapper, labelText)
				return obj
			end

			return Groupbox
		end

		function Tab:AddLeftGroupbox(title)
			return CreateGroupbox(title, nil)
		end

		function Tab:AddRightGroupbox(title)
			return CreateGroupbox(title, "right")
		end

		table.insert(tabs, Tab)
		if #tabs == 1 then
			SelectTab(Tab)
		end
		return Tab
	end

	return Window
end

return Library
