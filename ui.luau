-- DUALFATE HUB UI Library
-- Dark Obsidian Glassmorphism Design System (PC & Mobile Optimized)
-- Supports live Vietnamese (Gen Z) & English i18n, Safe Area Inset, Zero Memory Leaks

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Library = {}
Library.__index = Library

local DEFAULT_LOGO_URL = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/logo.png"
local LOGO_CACHE_FILE = "DualfateHub_logo_v1.png"
local LOCALES_URL = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/locales.luau"
local LANG_CACHE_FILE = "DualfateHub_lang.txt"

-- ============================================================================
-- LOCALIZATION ENGINE (Vietnamese Gen Z default, live switchable to English)
-- ============================================================================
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

-- ============================================================================
-- DESIGN SYSTEM: DARK OBSIDIAN GLASSMORPHISM
-- ============================================================================
local Theme = {
	BgWindow = Color3.fromRGB(10, 15, 13),       -- #0A0F0D
	BgWindowEnd = Color3.fromRGB(13, 22, 18),
	BgSidebar = Color3.fromRGB(12, 18, 15),
	BgHeader = Color3.fromRGB(13, 21, 17),
	BgCard = Color3.fromRGB(17, 25, 22),         -- #111916
	BgElement = Color3.fromRGB(21, 32, 27),
	BgElementHover = Color3.fromRGB(27, 42, 35),
	BgInput = Color3.fromRGB(12, 19, 16),

	BorderWindow = Color3.fromRGB(16, 185, 129), -- #10B981
	BorderCard = Color3.fromRGB(31, 46, 40),     -- #1F2E28
	BorderElement = Color3.fromRGB(38, 58, 49),

	Accent = Color3.fromRGB(16, 185, 129),       -- #10B981
	AccentBright = Color3.fromRGB(0, 230, 118),  -- #00E676
	AccentDark = Color3.fromRGB(13, 66, 47),
	AccentDeep = Color3.fromRGB(12, 44, 33),

	ErrorBg = Color3.fromRGB(45, 22, 25),        -- #2D1619
	ErrorBorder = Color3.fromRGB(239, 68, 68),   -- #EF4444
	ErrorText = Color3.fromRGB(254, 202, 202),
	WarnBg = Color3.fromRGB(46, 36, 16),
	WarnBorder = Color3.fromRGB(245, 158, 11),
	WarnText = Color3.fromRGB(253, 230, 138),

	ToggleOff = Color3.fromRGB(32, 48, 42),
	Knob = Color3.fromRGB(244, 255, 249),

	TextPrimary = Color3.fromRGB(240, 253, 244),
	TextSecondary = Color3.fromRGB(156, 196, 177),
	TextMuted = Color3.fromRGB(100, 136, 119),
}

-- Crisp Lucide Vector Line-Art Icon Asset IDs (zero missing Unicode boxes)
local Icons = {
	Search = "rbxassetid://10734943674",
	ChevronDown = "rbxassetid://10709790948",
	Alert = "rbxassetid://10709753149",
	Copy = "rbxassetid://10709812159",
	Check = "rbxassetid://10709790644",
	Minimize = "rbxassetid://10734896206",
	Close = "rbxassetid://10747384394",
	ArrowRight = "rbxassetid://10709791437",
}

local TabIcons = {
	["Info And Status"] = "rbxassetid://10723415903",  -- info circle
	["Auto Secret"] = "rbxassetid://10734966248",      -- star
	["Farming"] = "rbxassetid://10734975692",          -- swords
	["Setting"] = "rbxassetid://10734950309",          -- gear
	["Fishing"] = "rbxassetid://10709761530",          -- anchor
	["Quest And Item"] = "rbxassetid://10734943448",   -- scroll
	["Sea Event"] = "rbxassetid://10747376931",        -- waves
	["Mirage And Race"] = "rbxassetid://10734897102",  -- moon
	["Volcano Event"] = "rbxassetid://10723374276",    -- flame / volcano
	["Stats And Esp"] = "rbxassetid://10723346959",    -- eye
	["Fruit And Raid"] = "rbxassetid://10723396107",   -- gem
	["Local Player"] = "rbxassetid://10747373176",     -- user
	["Teleport"] = "rbxassetid://10709811445",         -- compass
	["Shopping"] = "rbxassetid://10734952273",         -- shopping bag
	["Miscellaneous"] = "rbxassetid://10723424838",    -- layers
}

-- ============================================================================
-- UTILITIES & CONNECTION CLEANUP (ZERO MEMORY LEAKS)
-- ============================================================================
local activeConnections = {}

local function TrackConn(conn)
	if conn then
		table.insert(activeConnections, conn)
	end
	return conn
end

local function CleanupConnections()
	for i = #activeConnections, 1, -1 do
		local c = activeConnections[i]
		pcall(function()
			c:Disconnect()
		end)
		activeConnections[i] = nil
	end
	table.clear(i18nBindings)
	table.clear(i18nCallbacks)
end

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

local function CopyToClipboard(str)
	local fn = (type(setclipboard) == "function" and setclipboard)
		or (type(toclipboard) == "function" and toclipboard)
		or (syn and syn.write_clipboard)
	if fn then
		pcall(fn, tostring(str or ""))
		return true
	end
	return false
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
		BackgroundColor3 = Color3.fromRGB(6, 12, 9),
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, math.floor(size * 0.26)) }),
		Create("UIStroke", {
			Color = Theme.Accent,
			Thickness = 1.4,
			Transparency = 0.15,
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
			Create("UICorner", { CornerRadius = UDim.new(0, math.floor(size * 0.2)) }),
		})
	else
		Create("TextLabel", {
			Name = "LogoMonogram",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "DF",
			Font = Enum.Font.GothamBold,
			TextSize = math.floor(size * 0.44),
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

	TrackConn(dragHandle.InputBegan:Connect(function(input)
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
	end))

	TrackConn(dragHandle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end))

	TrackConn(UserInputService.InputChanged:Connect(function(input)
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
	end))
end

local activeScreenGui = nil
local activeMainFrame = nil
local activeFloatBtn = nil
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
		activeMainFrame.BackgroundTransparency = 0.28
		Tween(activeMainFrame, 0.2, { BackgroundTransparency = 0.08 })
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

-- ============================================================================
-- TOAST NOTIFICATIONS
-- ============================================================================
function Library:Notify(opts)
	opts = opts or {}
	local title = opts.Title or "Dualfate Hub"
	local desc = opts.Description or opts.Content or ""
	local duration = opts.Duration or 4.5
	local iconAsset = ResolveLogoAsset(opts.Icon)
	if iconAsset == "" then
		iconAsset = activeLogoAsset
	end

	if not activeNotifyContainer or not activeNotifyContainer.Parent then
		local guiParent = GetGuiParent()
		local existing = guiParent:FindFirstChild("DualfateHub_UI")
		if not existing then
			existing = Create("ScreenGui", {
				Name = "DualfateHub_UI",
				ResetOnSpawn = false,
				IgnoreGuiInset = true,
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
			ZIndex = 60,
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
		Size = UDim2.new(1, 0, 0, 66),
		BackgroundColor3 = Theme.BgCard,
		BackgroundTransparency = 0.06,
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
		Create("Frame", {
			Name = "AccentBar",
			Size = UDim2.new(0, 3, 1, 0),
			BackgroundColor3 = Theme.AccentBright,
			BorderSizePixel = 0,
		}),
	})

	local logoHolder = BuildLogoVisual(toast, 36, iconAsset)
	logoHolder.Position = UDim2.new(0, 12, 0.5, -18)

	Create("TextLabel", {
		Size = UDim2.new(1, -64, 0, 18),
		Position = UDim2.new(0, 58, 0, 10),
		BackgroundTransparency = 1,
		Text = T(tostring(title)),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Theme.AccentBright,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = toast,
	})

	Create("TextLabel", {
		Size = UDim2.new(1, -64, 0, 28),
		Position = UDim2.new(0, 58, 0, 30),
		BackgroundTransparency = 1,
		Text = T(tostring(desc)),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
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
		BackgroundColor3 = Theme.AccentBright,
		BorderSizePixel = 0,
		Parent = progressTrack,
	})

	toast.Position = UDim2.new(1, 40, 0, 0)
	Tween(toast, 0.25, { Position = UDim2.new(0, 0, 0, 0) })
	Tween(progressFill, duration, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)

	task.delay(duration, function()
		if toast and toast.Parent then
			local out = Tween(toast, 0.22, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) })
			out.Completed:Wait()
			if toast and toast.Parent then
				toast:Destroy()
			end
		end
	end)
end

-- ============================================================================
-- WINDOW CREATION
-- ============================================================================
function Library:CreateWindow(config)
	config = config or {}
	local windowTitle = config.Title or "Dualfate Hub"
	local windowSubtitle = config.Subtitle or "Blox Fruit Script"
	local logoAsset = ResolveLogoAsset(config.Image)
	activeLogoAsset = logoAsset

	CleanupConnections()

	local guiParent = GetGuiParent()
	local oldGui = guiParent:FindFirstChild("DualfateHub_UI")
	if oldGui then
		oldGui:Destroy()
	end

	local screenGui = Create("ScreenGui", {
		Name = "DualfateHub_UI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = guiParent,
	})
	activeScreenGui = screenGui

	activeNotifyContainer = Create("Frame", {
		Name = "Notifications",
		Size = UDim2.new(0, 320, 1, -24),
		Position = UDim2.new(1, -336, 0, 12),
		BackgroundTransparency = 1,
		ZIndex = 60,
		Parent = screenGui,
	}, {
		Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 10),
		}),
	})

	local BASE_W, BASE_H = 700, 440

	local mainFrame = Create("Frame", {
		Name = "MainWindow",
		Size = UDim2.fromOffset(BASE_W, BASE_H),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 24),
		BackgroundColor3 = Theme.BgWindow,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		Parent = screenGui,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 12) }),
		Create("UIStroke", {
			Color = Theme.BorderWindow,
			Thickness = 1.25,
			Transparency = 0.3,
		}),
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.BgWindow),
				ColorSequenceKeypoint.new(1, Theme.BgWindowEnd),
			}),
			Rotation = 135,
		}),
	})
	activeMainFrame = mainFrame
	isVisible = false

	-- Safe Area & Responsive Scaling (Never overlaps Roblox TopBar / Chat / 16+ badge)
	local uiScale = Create("UIScale", { Scale = 1, Parent = mainFrame })
	local function UpdateSafeLayout()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		local topLeftInset = GuiService:GetGuiInset()
		local topSafe = math.max(topLeftInset.Y, 52) + 12
		local bottomSafe = 18
		local sideSafe = 24

		local availW = math.max(300, vp.X - sideSafe * 2)
		local availH = math.max(240, vp.Y - topSafe - bottomSafe)
		local s = math.clamp(math.min(1, availW / BASE_W, availH / BASE_H), 0.56, 1)
		uiScale.Scale = s

		local centerY = topSafe + (availH * 0.5)
		mainFrame.Position = UDim2.new(0.5, 0, 0, math.floor(centerY))
	end
	UpdateSafeLayout()
	if workspace.CurrentCamera then
		TrackConn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateSafeLayout))
	end

	-- Top subtle emerald glow accent line
	Create("Frame", {
		Name = "TopAccentLine",
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Theme.AccentBright,
		BorderSizePixel = 0,
		ZIndex = 10,
		Parent = mainFrame,
	}, {
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.AccentDeep),
				ColorSequenceKeypoint.new(0.3, Theme.Accent),
				ColorSequenceKeypoint.new(0.5, Theme.AccentBright),
				ColorSequenceKeypoint.new(0.7, Theme.Accent),
				ColorSequenceKeypoint.new(1, Theme.AccentDeep),
			}),
		}),
	})

	-- ========================================================================
	-- TOP HEADER BAR
	-- ========================================================================
	local header = Create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 56),
		Position = UDim2.fromOffset(0, 2),
		BackgroundColor3 = Theme.BgHeader,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Parent = mainFrame,
	}, {
		Create("Frame", {
			Name = "Divider",
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.new(0, 0, 1, -1),
			BackgroundColor3 = Theme.BorderCard,
			BorderSizePixel = 0,
		}),
	})

	MakeDraggable(header, mainFrame)

	local headerLogo = BuildLogoVisual(header, 36, logoAsset)
	headerLogo.Position = UDim2.new(0, 14, 0.5, -18)

	Create("TextLabel", {
		Name = "TitleLabel",
		Size = UDim2.new(0, 210, 0, 20),
		Position = UDim2.fromOffset(60, 9),
		BackgroundTransparency = 1,
		Text = string.upper(windowTitle),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local subtitleRow = Create("Frame", {
		Size = UDim2.new(0, 220, 0, 16),
		Position = UDim2.fromOffset(60, 31),
		BackgroundTransparency = 1,
		Parent = header,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
		Create("Frame", {
			Name = "StatusDot",
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = Theme.AccentBright,
			BorderSizePixel = 0,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		}),
	})

	local subtitleLabel = Create("TextLabel", {
		Size = UDim2.new(0, 200, 1, 0),
		BackgroundTransparency = 1,
		Text = windowSubtitle,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Theme.TextSecondary,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = subtitleRow,
	})
	BindText(subtitleLabel, windowSubtitle)

	-- Pill Search Bar
	local searchPill = Create("Frame", {
		Name = "SearchPill",
		Size = UDim2.fromOffset(200, 30),
		Position = UDim2.new(1, -284, 0.5, -15),
		BackgroundColor3 = Theme.BgInput,
		BorderSizePixel = 0,
		Parent = header,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", {
			Color = Theme.BorderCard,
			Thickness = 1,
		}),
		Create("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 10, 0.5, -7),
			BackgroundTransparency = 1,
			Image = Icons.Search,
			ImageColor3 = Theme.Accent,
		}),
	})

	local searchStroke = searchPill:FindFirstChildOfClass("UIStroke")
	local searchInput = Create("TextBox", {
		Name = "SearchInput",
		Size = UDim2.new(1, -38, 1, 0),
		Position = UDim2.fromOffset(30, 0),
		BackgroundTransparency = 1,
		Text = "",
		PlaceholderText = T("Search features..."),
		PlaceholderColor3 = Theme.TextMuted,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = searchPill,
	})
	BindPlaceholder(searchInput, "Search features...")

	searchInput.Focused:Connect(function()
		if searchStroke then
			Tween(searchStroke, 0.15, { Color = Theme.Accent })
		end
	end)
	searchInput.FocusLost:Connect(function()
		if searchStroke then
			Tween(searchStroke, 0.15, { Color = Theme.BorderCard })
		end
	end)

	-- Header Icon Buttons (Minimize & Close)
	local function MakeHeaderIconButton(name, iconId, offsetX, hoverBg, hoverIcon, onClick)
		local btn = Create("TextButton", {
			Name = name,
			Size = UDim2.fromOffset(28, 28),
			Position = UDim2.new(1, offsetX, 0.5, -14),
			BackgroundColor3 = Theme.BgElement,
			Text = "",
			AutoButtonColor = false,
			Parent = header,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Create("UIStroke", { Color = Theme.BorderCard, Thickness = 1 }),
		})
		local img = Create("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = iconId,
			ImageColor3 = Theme.TextSecondary,
			Parent = btn,
		})
		btn.MouseEnter:Connect(function()
			Tween(btn, 0.14, { BackgroundColor3 = hoverBg })
			Tween(img, 0.14, { ImageColor3 = hoverIcon })
		end)
		btn.MouseLeave:Connect(function()
			Tween(btn, 0.14, { BackgroundColor3 = Theme.BgElement })
			Tween(img, 0.14, { ImageColor3 = Theme.TextSecondary })
		end)
		btn.MouseButton1Click:Connect(onClick)
		return btn
	end

	MakeHeaderIconButton("MinimizeBtn", Icons.Minimize, -72, Theme.AccentDark, Theme.AccentBright, function()
		SetMenuVisible(false)
	end)
	MakeHeaderIconButton("CloseBtn", Icons.Close, -38, Theme.ErrorBg, Theme.ErrorBorder, function()
		SetMenuVisible(false)
	end)

	-- Floating Compact DF Toggle Button
	local floatBtn = Create("Frame", {
		Name = "FloatingToggle",
		Size = UDim2.fromOffset(50, 50),
		Position = UDim2.new(0, 16, 0.5, -25),
		BackgroundColor3 = Theme.BgWindow,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		ZIndex = 50,
		Parent = screenGui,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 14) }),
		Create("UIStroke", {
			Color = Theme.Accent,
			Thickness = 1.6,
			Transparency = 0.15,
		}),
	})
	activeFloatBtn = floatBtn

	if logoAsset ~= "" then
		Create("ImageLabel", {
			Size = UDim2.new(1, -8, 1, -8),
			Position = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
			Image = logoAsset,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 51,
			Parent = floatBtn,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		})
	else
		Create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "DF",
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextColor3 = Theme.AccentBright,
			ZIndex = 51,
			Parent = floatBtn,
		})
	end

	MakeDraggable(floatBtn, floatBtn, function()
		Library.ToggleUI()
	end)

	TrackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
			Library.ToggleUI()
		end
	end))

	-- ========================================================================
	-- BODY (SIDEBAR + CONTENT AREA)
	-- ========================================================================
	local body = Create("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 1, -58),
		Position = UDim2.fromOffset(0, 58),
		BackgroundTransparency = 1,
		Parent = mainFrame,
	})

	local sidebar = Create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 182, 1, 0),
		BackgroundColor3 = Theme.BgSidebar,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Parent = body,
	}, {
		Create("Frame", {
			Name = "RightBorder",
			Size = UDim2.new(0, 1, 1, 0),
			Position = UDim2.new(1, -1, 0, 0),
			BackgroundColor3 = Theme.BorderCard,
			BorderSizePixel = 0,
		}),
	})

	local tabList = Create("ScrollingFrame", {
		Name = "TabList",
		Size = UDim2.new(1, -12, 1, -64),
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
			PaddingBottom = UDim.new(0, 10),
		}),
	})

	-- Fixed Bottom Profile Card
	local profileCard = Create("Frame", {
		Name = "ProfileCard",
		Size = UDim2.new(1, -14, 0, 44),
		Position = UDim2.new(0, 7, 1, -50),
		BackgroundColor3 = Theme.BgCard,
		BorderSizePixel = 0,
		Parent = sidebar,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Create("UIStroke", { Color = Theme.BorderCard, Thickness = 1 }),
	})

	local avatarImg = Create("ImageLabel", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(0, 8, 0.5, -14),
		BackgroundColor3 = Theme.AccentDeep,
		BorderSizePixel = 0,
		Parent = profileCard,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1.2, Transparency = 0.25 }),
	})

	task.spawn(function()
		pcall(function()
			local thumb = Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			if thumb and avatarImg and avatarImg.Parent then
				avatarImg.Image = thumb
			end
		end)
	end)

	Create("TextLabel", {
		Size = UDim2.new(1, -46, 0, 16),
		Position = UDim2.fromOffset(42, 7),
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
		Size = UDim2.new(1, -46, 0, 14),
		Position = UDim2.fromOffset(42, 23),
		BackgroundTransparency = 1,
		Text = "Dualfate Member",
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = profileCard,
	})
	BindText(memberLbl, "Dualfate Member")

	-- Content Area
	local contentArea = Create("Frame", {
		Name = "ContentArea",
		Size = UDim2.new(1, -182, 1, 0),
		Position = UDim2.fromOffset(182, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = body,
	})

	local pageTitleLabel = Create("TextLabel", {
		Name = "PageTitle",
		Size = UDim2.new(1, -28, 0, 26),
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
		Position = UDim2.fromOffset(14, 37),
		BackgroundColor3 = Theme.BorderCard,
		BorderSizePixel = 0,
		Parent = contentArea,
	})

	local pagesHolder = Create("Frame", {
		Name = "Pages",
		Size = UDim2.new(1, 0, 1, -42),
		Position = UDim2.fromOffset(0, 42),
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
		for _, sec in ipairs(activeTab._sections) do
			if query == "" then
				sec._frame.Visible = true
				for _, item in ipairs(sec._items) do
					item.Frame.Visible = true
				end
			else
				local secMatch = (string.find(string.lower(sec._title), query, 1, true) ~= nil)
					or (string.find(string.lower(T(sec._title)), query, 1, true) ~= nil)
				local anyVisible = false
				for _, item in ipairs(sec._items) do
					local st = item.SearchText or ""
					local match = secMatch
						or (string.find(string.lower(st), query, 1, true) ~= nil)
						or (string.find(string.lower(T(st)), query, 1, true) ~= nil)
					item.Frame.Visible = match
					if match then
						anyVisible = true
					end
				end
				sec._frame.Visible = secMatch or anyVisible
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
			t._activeGrad.Enabled = isTarget
			Tween(t._btn, 0.18, {
				BackgroundColor3 = isTarget and Color3.fromRGB(255, 255, 255) or Theme.BgSidebar,
				BackgroundTransparency = isTarget and 0.1 or 1,
			})
			Tween(t._label, 0.18, {
				TextColor3 = isTarget and Theme.TextPrimary or Theme.TextSecondary,
			})
			Tween(t._icon, 0.18, {
				ImageColor3 = isTarget and Theme.AccentBright or Theme.TextMuted,
			})
			Tween(t._indicator, 0.18, {
				BackgroundTransparency = isTarget and 0 or 1,
				Size = isTarget and UDim2.new(0, 3, 0, 18) or UDim2.new(0, 3, 0, 6),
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

	-- ========================================================================
	-- TABS & SECTIONS
	-- ========================================================================
	function Window:CreateTab(tabName, customIconId)
		tabName = tostring(tabName or "Tab")
		local iconAsset = customIconId or TabIcons[tabName] or TabIcons["Info And Status"]

		local tabBtn = Create("TextButton", {
			Name = "Tab_" .. tabName,
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundColor3 = Theme.BgSidebar,
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Parent = tabList,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		})

		local activeGrad = Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 68, 49)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 34, 26)),
			}),
			Rotation = 0,
			Enabled = false,
			Parent = tabBtn,
		})

		local indicator = Create("Frame", {
			Name = "Indicator",
			Size = UDim2.new(0, 3, 0, 6),
			Position = UDim2.new(0, 2, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Theme.AccentBright,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = tabBtn,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})

		local iconImg = Create("ImageLabel", {
			Name = "Icon",
			Size = UDim2.fromOffset(15, 15),
			Position = UDim2.new(0, 12, 0.5, -7),
			BackgroundTransparency = 1,
			Image = iconAsset,
			ImageColor3 = Theme.TextMuted,
			Parent = tabBtn,
		})

		local nameLabel = Create("TextLabel", {
			Size = UDim2.new(1, -40, 1, 0),
			Position = UDim2.fromOffset(34, 0),
			BackgroundTransparency = 1,
			Text = tabName,
			Font = Enum.Font.GothamMedium,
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
				PaddingBottom = UDim.new(0, 22),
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
			_icon = iconImg,
			_indicator = indicator,
			_activeGrad = activeGrad,
			_page = page,
			_leftCol = leftCol,
			_rightCol = rightCol,
			_sections = {},
			_leftCount = 0,
			_rightCount = 0,
		}

		tabBtn.MouseEnter:Connect(function()
			if activeTab ~= Tab then
				Tween(tabBtn, 0.14, { BackgroundColor3 = Theme.BgElement, BackgroundTransparency = 0.5 })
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

		local function BuildSection(title, forceSide)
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
				Name = "Card_" .. title,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.BgCard,
				BorderSizePixel = 0,
				Parent = targetCol,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
				Create("UIStroke", {
					Color = Theme.BorderCard,
					Thickness = 1,
				}),
			})

			local cardHeader = Create("Frame", {
				Name = "CardHeader",
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundTransparency = 1,
				Parent = card,
			}, {
				Create("Frame", {
					Size = UDim2.fromOffset(6, 6),
					Position = UDim2.new(0, 11, 0.5, -3),
					BackgroundColor3 = Theme.Accent,
					BorderSizePixel = 0,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				}),
				Create("Frame", {
					Size = UDim2.new(1, -20, 0, 1),
					Position = UDim2.new(0, 10, 1, -1),
					BackgroundColor3 = Theme.BorderCard,
					BorderSizePixel = 0,
				}),
			})

			local cardTitle = Create("TextLabel", {
				Size = UDim2.new(1, -30, 1, 0),
				Position = UDim2.fromOffset(23, 0),
				BackgroundTransparency = 1,
				Text = title,
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextColor3 = Theme.AccentBright,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = cardHeader,
			})
			BindText(cardTitle, title)

			local itemsHolder = Create("Frame", {
				Name = "Items",
				Size = UDim2.new(1, 0, 0, 0),
				Position = UDim2.fromOffset(0, 32),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Parent = card,
			}, {
				Create("UIListLayout", {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 7),
				}),
				Create("UIPadding", {
					PaddingLeft = UDim.new(0, 9),
					PaddingRight = UDim.new(0, 9),
					PaddingTop = UDim.new(0, 8),
					PaddingBottom = UDim.new(0, 10),
				}),
			})

			local Section = {
				_title = title,
				_frame = card,
				_items = {},
			}
			table.insert(Tab._sections, Section)

			local function RegisterItem(frame, searchText)
				table.insert(Section._items, {
					Frame = frame,
					SearchText = searchText or "",
				})
			end

			-- ---- Label ----
			function Section:CreateLabel(arg1, arg2)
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
					BackgroundTransparency = 0.25,
					BorderSizePixel = 0,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 7) }),
					Create("UIPadding", {
						PaddingLeft = UDim.new(0, 9),
						PaddingRight = UDim.new(0, 9),
						PaddingTop = UDim.new(0, 6),
						PaddingBottom = UDim.new(0, 6),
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
				BindText(lbl, text)
				RegisterItem(row, text)

				local obj = {}
				function obj:SetText(newText)
					lbl.Text = T(tostring(newText or ""))
				end
				return obj
			end
			Section.AddLabel = Section.CreateLabel

			-- ---- Progress Bar (with Queue/Metric Badge) ----
			function Section:CreateProgressBar(opts)
				opts = opts or {}
				local titleText = tostring(opts.Text or "Progress: 0 / 40 (0%)")
				local badgeText = tostring(opts.Badge or "Queue: 0")
				local initialRatio = math.clamp(tonumber(opts.Ratio) or 0, 0, 1)

				local container = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 48),
					BackgroundColor3 = Theme.BgInput,
					BorderSizePixel = 0,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.BorderCard, Thickness = 1 }),
				})

				local titleLbl = Create("TextLabel", {
					Size = UDim2.new(1, -82, 0, 18),
					Position = UDim2.fromOffset(10, 6),
					BackgroundTransparency = 1,
					Text = titleText,
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = Theme.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = container,
				})

				local badge = Create("TextLabel", {
					Size = UDim2.fromOffset(66, 18),
					Position = UDim2.new(1, -74, 0, 6),
					BackgroundColor3 = Theme.AccentDeep,
					Text = badgeText,
					Font = Enum.Font.GothamBold,
					TextSize = 10,
					TextColor3 = Theme.AccentBright,
					Parent = container,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.45 }),
				})

				local track = Create("Frame", {
					Size = UDim2.new(1, -20, 0, 8),
					Position = UDim2.fromOffset(10, 31),
					BackgroundColor3 = Theme.BgElement,
					BorderSizePixel = 0,
					ClipsDescendants = true,
					Parent = container,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})

				local fill = Create("Frame", {
					Size = UDim2.fromScale(initialRatio, 1),
					BackgroundColor3 = Theme.AccentBright,
					BorderSizePixel = 0,
					Parent = track,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Create("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Theme.Accent),
							ColorSequenceKeypoint.new(1, Theme.AccentBright),
						}),
					}),
				})

				RegisterItem(container, titleText)

				local obj = {}
				function obj:SetProgress(current, maxVal, customTitle, customBadge)
					local m = math.max(1, tonumber(maxVal) or 1)
					local c = math.clamp(tonumber(current) or 0, 0, m)
					local ratio = c / m
					local pct = math.floor(ratio * 100 + 0.5)
					titleLbl.Text = T(customTitle or string.format("Progress: %02d / %d (%d%%)", c, m, pct))
					if customBadge ~= nil then
						badge.Text = T(tostring(customBadge))
					end
					Tween(fill, 0.3, { Size = UDim2.fromScale(ratio, 1) })
				end
				return obj
			end

			-- ---- Status Pill ----
			function Section:CreateStatusPill(opts)
				opts = opts or {}
				local text = tostring(opts.Text or "Ready")

				local pill = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 28),
					BackgroundColor3 = Theme.AccentDeep,
					BorderSizePixel = 0,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.4 }),
				})

				local pillStroke = pill:FindFirstChildOfClass("UIStroke")
				local dot = Create("Frame", {
					Size = UDim2.fromOffset(7, 7),
					Position = UDim2.new(0, 10, 0.5, -3),
					BackgroundColor3 = Theme.AccentBright,
					BorderSizePixel = 0,
					Parent = pill,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				})

				local lbl = Create("TextLabel", {
					Size = UDim2.new(1, -28, 1, 0),
					Position = UDim2.fromOffset(24, 0),
					BackgroundTransparency = 1,
					Text = T(text),
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = Theme.AccentBright,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = pill,
				})

				RegisterItem(pill, text)

				local obj = {}
				function obj:SetStatus(newText, variant)
					lbl.Text = T(tostring(newText or ""))
					if variant == "warning" then
						pill.BackgroundColor3 = Theme.WarnBg
						dot.BackgroundColor3 = Theme.WarnBorder
						lbl.TextColor3 = Theme.WarnText
						if pillStroke then pillStroke.Color = Theme.WarnBorder end
					elseif variant == "error" then
						pill.BackgroundColor3 = Theme.ErrorBg
						dot.BackgroundColor3 = Theme.ErrorBorder
						lbl.TextColor3 = Theme.ErrorText
						if pillStroke then pillStroke.Color = Theme.ErrorBorder end
					else
						pill.BackgroundColor3 = Theme.AccentDeep
						dot.BackgroundColor3 = Theme.AccentBright
						lbl.TextColor3 = Theme.AccentBright
						if pillStroke then pillStroke.Color = Theme.Accent end
					end
				end
				return obj
			end

			-- ---- Error Alert Box (with clean message & Copy Error button) ----
			function Section:CreateAlertBox(opts)
				opts = opts or {}
				local rawError = tostring(opts.Text or "")

				local box = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Theme.ErrorBg,
					BorderSizePixel = 0,
					Visible = rawError ~= "",
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.ErrorBorder, Thickness = 1, Transparency = 0.2 }),
					Create("UIPadding", {
						PaddingLeft = UDim.new(0, 9),
						PaddingRight = UDim.new(0, 9),
						PaddingTop = UDim.new(0, 7),
						PaddingBottom = UDim.new(0, 7),
					}),
				})

				local topRow = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 20),
					BackgroundTransparency = 1,
					Parent = box,
				})

				Create("ImageLabel", {
					Size = UDim2.fromOffset(14, 14),
					Position = UDim2.new(0, 0, 0.5, -7),
					BackgroundTransparency = 1,
					Image = Icons.Alert,
					ImageColor3 = Theme.ErrorBorder,
					Parent = topRow,
				})

				Create("TextLabel", {
					Size = UDim2.new(1, -86, 1, 0),
					Position = UDim2.fromOffset(20, 0),
					BackgroundTransparency = 1,
					Text = T("Error Notice"),
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = Theme.ErrorText,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = topRow,
				})

				local copyBtn = Create("TextButton", {
					Size = UDim2.fromOffset(58, 20),
					Position = UDim2.new(1, -58, 0, 0),
					BackgroundColor3 = Color3.fromRGB(68, 28, 32),
					Text = T("Copy"),
					Font = Enum.Font.GothamBold,
					TextSize = 10,
					TextColor3 = Theme.ErrorText,
					AutoButtonColor = false,
					Parent = topRow,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 5) }),
					Create("UIStroke", { Color = Theme.ErrorBorder, Thickness = 1, Transparency = 0.45 }),
				})

				local msgLbl = Create("TextLabel", {
					Size = UDim2.new(1, 0, 0, 0),
					Position = UDim2.fromOffset(0, 24),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Text = rawError,
					Font = Enum.Font.GothamMedium,
					TextSize = 10,
					TextColor3 = Theme.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Parent = box,
				})

				copyBtn.MouseButton1Click:Connect(function()
					CopyToClipboard(rawError)
					copyBtn.Text = T("Copied")
					task.delay(1.5, function()
						if copyBtn and copyBtn.Parent then
							copyBtn.Text = T("Copy")
						end
					end)
				end)

				local function FormatCompactError(errText)
					local clean = tostring(errText or "")
					clean = clean:gsub("%[string \"[^\"]+\"%]:(%d+):%s*", "Line %1: ")
					if #clean > 160 then
						clean = clean:sub(1, 157) .. "..."
					end
					return clean
				end

				local obj = {}
				function obj:SetError(errText)
					rawError = tostring(errText or "")
					if rawError == "" then
						box.Visible = false
					else
						msgLbl.Text = FormatCompactError(rawError)
						box.Visible = true
					end
				end
				function obj:Clear()
					rawError = ""
					box.Visible = false
				end
				return obj
			end

			-- ---- Toggle Switch ----
			function Section:CreateToggle(id, opts)
				if type(id) == "table" then
					opts = id
					id = opts.Text or "Toggle"
				end
				opts = opts or {}
				local labelText = tostring(opts.Text or id or "Toggle")
				local state = opts.Default == true
				local callback = opts.Callback

				local row = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, 32),
					BackgroundColor3 = Theme.BgElement,
					Text = "",
					AutoButtonColor = false,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.BorderCard, Thickness = 1 }),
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
					Size = UDim2.fromOffset(38, 20),
					Position = UDim2.new(1, -46, 0.5, -10),
					BackgroundColor3 = state and Theme.Accent or Theme.ToggleOff,
					BorderSizePixel = 0,
					Parent = row,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Create("UIStroke", {
						Color = state and Theme.AccentBright or Theme.BorderElement,
						Thickness = 1,
						Transparency = 0.3,
					}),
				})

				local knob = Create("Frame", {
					Size = UDim2.fromOffset(14, 14),
					Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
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
						Position = val and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
					})
					Tween(textLabel, 0.16, {
						TextColor3 = val and Theme.TextPrimary or Theme.TextSecondary,
					})
					if trackStroke then
						trackStroke.Color = val and Theme.AccentBright or Theme.BorderElement
					end
				end

				local obj = { Value = state }
				function obj:SetValue(val)
					state = val == true
					obj.Value = state
					UpdateVisual(state)
					if callback then
						task.spawn(function()
							pcall(callback, state)
						end)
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
					task.spawn(function()
						pcall(callback, state)
					end)
				end

				RegisterItem(row, labelText)
				return obj
			end
			Section.AddToggle = Section.CreateToggle

			-- ---- Action Button ----
			function Section:CreateButton(id, opts)
				if type(id) == "table" then
					opts = id
				end
				opts = opts or {}
				local labelText = tostring(opts.Text or "Button")
				local callback = opts.Func or opts.Callback

				local btn = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, 32),
					BackgroundColor3 = Theme.AccentDeep,
					Text = "",
					AutoButtonColor = false,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.4 }),
				})

				local lbl = Create("TextLabel", {
					Size = UDim2.new(1, -32, 1, 0),
					Position = UDim2.fromOffset(10, 0),
					BackgroundTransparency = 1,
					Text = labelText,
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = Theme.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = btn,
				})
				BindText(lbl, labelText)

				Create("ImageLabel", {
					Size = UDim2.fromOffset(13, 13),
					Position = UDim2.new(1, -21, 0.5, -6),
					BackgroundTransparency = 1,
					Image = Icons.ArrowRight,
					ImageColor3 = Theme.AccentBright,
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
						task.spawn(function()
							pcall(callback)
						end)
					end
				end)

				RegisterItem(btn, labelText)
				return {
					SetText = function(_, t)
						lbl.Text = T(tostring(t))
					end,
				}
			end
			Section.AddButton = Section.CreateButton

			-- ---- Slider ----
			function Section:CreateSlider(id, opts)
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
					Size = UDim2.new(1, 0, 0, 46),
					BackgroundColor3 = Theme.BgElement,
					BorderSizePixel = 0,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.BorderCard, Thickness = 1 }),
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
					Position = UDim2.fromOffset(10, 31),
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
						task.spawn(function()
							pcall(callback, clamped)
						end)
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
					obj:SetValue(minVal + (maxVal - minVal) * pct)
				end

				TrackConn(container.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						draggingSlider = true
						UpdateFromInput(input)
					end
				end))
				TrackConn(UserInputService.InputChanged:Connect(function(input)
					if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
						UpdateFromInput(input)
					end
				end))
				TrackConn(UserInputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						draggingSlider = false
					end
				end))

				if callback then
					task.spawn(function()
						pcall(callback, currentVal)
					end)
				end

				RegisterItem(container, labelText)
				return obj
			end
			Section.AddSlider = Section.CreateSlider

			-- ---- Text Input ----
			function Section:CreateInput(id, opts)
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
					Size = UDim2.new(1, 0, 0, 54),
					BackgroundColor3 = Theme.BgElement,
					BorderSizePixel = 0,
					Parent = itemsHolder,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.BorderCard, Thickness = 1 }),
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
					Position = UDim2.fromOffset(8, 24),
					BackgroundColor3 = Theme.BgInput,
					BorderSizePixel = 0,
					Parent = container,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Create("UIStroke", { Color = Theme.BorderElement, Thickness = 1 }),
				})
				local boxStroke = boxWrap:FindFirstChildOfClass("UIStroke")

				local textBox = Create("TextBox", {
					Size = UDim2.new(1, -12, 1, 0),
					Position = UDim2.fromOffset(6, 0),
					BackgroundTransparency = 1,
					Text = defaultText,
					PlaceholderText = T(placeholder),
					PlaceholderColor3 = Theme.TextMuted,
					Font = Enum.Font.GothamMedium,
					TextSize = 11,
					TextColor3 = Theme.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					ClearTextOnFocus = false,
					Parent = boxWrap,
				})
				BindPlaceholder(textBox, placeholder)

				local obj = { Value = defaultText }
				function obj:SetValue(v)
					textBox.Text = tostring(v or "")
					obj.Value = textBox.Text
					if callback then
						task.spawn(function()
							pcall(callback, obj.Value)
						end)
					end
				end

				textBox.Focused:Connect(function()
					if boxStroke then
						Tween(boxStroke, 0.14, { Color = Theme.Accent })
					end
				end)
				textBox.FocusLost:Connect(function()
					if boxStroke then
						Tween(boxStroke, 0.14, { Color = Theme.BorderElement })
					end
					obj.Value = textBox.Text
					if callback then
						task.spawn(function()
							pcall(callback, textBox.Text)
						end)
					end
				end)

				RegisterItem(container, labelText)
				return obj
			end
			Section.AddInput = Section.CreateInput

			-- ---- Dropdown (Single & Multi, Vector Rotating Chevron) ----
			function Section:CreateDropdown(id, opts)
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
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.BorderCard, Thickness = 1 }),
				})

				local headerBtn = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, 34),
					BackgroundTransparency = 1,
					Text = "",
					AutoButtonColor = false,
					Parent = wrapper,
				})

				local dropLbl = Create("TextLabel", {
					Size = UDim2.new(0.54, -10, 1, 0),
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
					Size = UDim2.new(0.46, -28, 1, 0),
					Position = UDim2.new(0.54, 0, 0, 0),
					BackgroundTransparency = 1,
					Text = FormatSelection(),
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = Theme.AccentBright,
					TextXAlignment = Enum.TextXAlignment.Right,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = headerBtn,
				})

				local chevron = Create("ImageLabel", {
					Size = UDim2.fromOffset(14, 14),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(1, -15, 0.5, 0),
					BackgroundTransparency = 1,
					Image = Icons.ChevronDown,
					ImageColor3 = Theme.Accent,
					Rotation = 0,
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

				local function SetOpen(openState)
					isOpen = openState
					if isOpen then
						local trayHeight = math.min(#values * 27 + 12, 145)
						tray.Visible = true
						tray.Size = UDim2.new(1, -12, 0, trayHeight)
						Tween(chevron, 0.18, { Rotation = 180 })
					else
						tray.Visible = false
						tray.Size = UDim2.new(1, -12, 0, 0)
						Tween(chevron, 0.18, { Rotation = 0 })
					end
				end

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

						Create("TextLabel", {
							Size = UDim2.new(1, -26, 1, 0),
							Position = UDim2.fromOffset(8, 0),
							BackgroundTransparency = 1,
							Text = tostring(val),
							Font = isSelected and Enum.Font.GothamBold or Enum.Font.GothamMedium,
							TextSize = 11,
							TextColor3 = isSelected and Theme.AccentBright or Theme.TextSecondary,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Enum.TextTruncate.AtEnd,
							Parent = optBtn,
						})

						if isSelected then
							Create("ImageLabel", {
								Size = UDim2.fromOffset(12, 12),
								Position = UDim2.new(1, -18, 0.5, -6),
								BackgroundTransparency = 1,
								Image = Icons.Check,
								ImageColor3 = Theme.AccentBright,
								Parent = optBtn,
							})
						end

						optBtn.MouseButton1Click:Connect(function()
							if isMulti then
								selected[val] = not selected[val] and true or nil
								valueLabel.Text = FormatSelection()
								RebuildOptions()
								if callback then
									task.spawn(function()
										pcall(callback, selected)
									end)
								end
							else
								selected = val
								valueLabel.Text = FormatSelection()
								SetOpen(false)
								RebuildOptions()
								if callback then
									task.spawn(function()
										pcall(callback, selected)
									end)
								end
							end
						end)

						table.insert(optionButtons, optBtn)
					end
				end

				RebuildOptions()

				headerBtn.MouseButton1Click:Connect(function()
					SetOpen(not isOpen)
				end)

				table.insert(i18nCallbacks, function()
					if valueLabel and valueLabel.Parent then
						valueLabel.Text = FormatSelection()
					end
				end)

				local obj = { Value = selected }
				function obj:SetValue(v)
					selected = v
					obj.Value = selected
					valueLabel.Text = FormatSelection()
					RebuildOptions()
					if callback then
						task.spawn(function()
							pcall(callback, selected)
						end)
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
			Section.AddDropdown = Section.CreateDropdown

			return Section
		end

		function Tab:CreateSection(title, side)
			return BuildSection(title, side)
		end

		function Tab:AddLeftGroupbox(title)
			return BuildSection(title, nil)
		end

		function Tab:AddRightGroupbox(title)
			return BuildSection(title, "right")
		end

		table.insert(tabs, Tab)
		if #tabs == 1 then
			SelectTab(Tab)
		end
		return Tab
	end
	Window.AddTab = Window.CreateTab

	-- ========================================================================
	-- COMPACT FLOATING MINI PROGRESS HUD (PC & Mobile Safe Area, Draggable)
	-- ========================================================================
	function Window:CreateMiniHUD(opts)
		opts = opts or {}
		local hudTitle = tostring(opts.Title or "AUTO SECRET")

		local topInset = GuiService:GetGuiInset().Y
		local safeY = math.max(topInset, 46) + 8

		local hud = Create("Frame", {
			Name = "MiniProgressHUD",
			Size = UDim2.fromOffset(272, 56),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, safeY),
			BackgroundColor3 = Theme.BgWindow,
			BackgroundTransparency = 0.14,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 45,
			Parent = screenGui,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
			Create("UIStroke", {
				Color = Theme.Accent,
				Thickness = 1.2,
				Transparency = 0.25,
			}),
		})

		local hudScale = Create("UIScale", { Scale = 1, Parent = hud })
		local function UpdateHudScale()
			local cam = workspace.CurrentCamera
			if not cam then
				return
			end
			hudScale.Scale = (cam.ViewportSize.X < 760) and 0.85 or 1
		end
		UpdateHudScale()
		if workspace.CurrentCamera then
			TrackConn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateHudScale))
		end

		MakeDraggable(hud, hud)

		Create("Frame", {
			Size = UDim2.fromOffset(7, 7),
			Position = UDim2.fromOffset(10, 10),
			BackgroundColor3 = Theme.AccentBright,
			BorderSizePixel = 0,
			ZIndex = 46,
			Parent = hud,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})

		local titleLbl = Create("TextLabel", {
			Size = UDim2.new(1, -104, 0, 16),
			Position = UDim2.fromOffset(22, 5),
			BackgroundTransparency = 1,
			Text = hudTitle,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = Theme.TextPrimary,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 46,
			Parent = hud,
		})

		local pctLbl = Create("TextLabel", {
			Size = UDim2.fromOffset(74, 16),
			Position = UDim2.new(1, -82, 0, 5),
			BackgroundTransparency = 1,
			Text = "00/40 | 0%",
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = Theme.AccentBright,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 46,
			Parent = hud,
		})

		local stepLbl = Create("TextLabel", {
			Size = UDim2.new(1, -20, 0, 14),
			Position = UDim2.fromOffset(10, 22),
			BackgroundTransparency = 1,
			Text = "Step: Ready",
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextColor3 = Theme.TextSecondary,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 46,
			Parent = hud,
		})

		local track = Create("Frame", {
			Size = UDim2.new(1, -20, 0, 6),
			Position = UDim2.fromOffset(10, 41),
			BackgroundColor3 = Theme.BgElement,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 46,
			Parent = hud,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})

		local fill = Create("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Theme.AccentBright,
			BorderSizePixel = 0,
			ZIndex = 47,
			Parent = track,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Create("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Theme.Accent),
					ColorSequenceKeypoint.new(1, Theme.AccentBright),
				}),
			}),
		})

		local obj = {}
		function obj:SetVisible(visible)
			hud.Visible = visible == true
		end
		function obj:Update(current, maxVal, subtitleText, stepText)
			local m = math.max(1, tonumber(maxVal) or 40)
			local c = math.clamp(tonumber(current) or 0, 0, m)
			local ratio = c / m
			local pct = math.floor(ratio * 100 + 0.5)
			pctLbl.Text = string.format("%02d/%d | %d%%", c, m, pct)
			if subtitleText and subtitleText ~= "" then
				titleLbl.Text = T(tostring(subtitleText))
			else
				titleLbl.Text = T(hudTitle)
			end
			if stepText and stepText ~= "" then
				stepLbl.Text = T("Step: " .. tostring(stepText))
			end
			Tween(fill, 0.3, { Size = UDim2.fromScale(ratio, 1) })
		end
		return obj
	end

	return Window
end

return Library
