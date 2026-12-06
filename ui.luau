-- ============================================================================
-- DUALFATE HUB — Z SERIES (Cyber Blade & Twin Eclipse UI Library)
-- Mobile-First App Navigation | 3-Step Onboarding | Interactive Dynamic Island
-- High-End / Low-End Performance Modes | Live VI (Gen Z) & EN i18n
-- ============================================================================

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Library = {}
Library.__index = Library

local DEFAULT_LOGO_URL = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/logo_df.png"
local LOGO_CACHE_FILE = "DualfateHub_logo_df_v2.png"
local LOCALES_URL = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/locales.luau"
local LANG_CACHE_FILE = "DualfateHub_lang.txt"

-- ============================================================================
-- OFFICIAL Z-SERIES BRAND ASSETS (CockpitBG, Hypercar, LogoDF)
-- Supports https:// URLs (auto-cached via getcustomasset) OR rbxassetid:// IDs
-- ============================================================================
local CAR_CACHE_DIR = "DualfateHub"
local ASSETS = {
	CockpitBG = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/cockpit_bg.png",
	Hypercar = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/hypercar.png",
	LogoDF = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/logo_df.png",
}
Library.ASSETS = ASSETS

local CarAssets = {
	Rear = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/car_rear.png",
	Side = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/car_side.png",
	Front = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/car_front.png",
}
Library.CarAssets = CarAssets

local cachedNamedAssets = {}
local function ResolveNamedAsset(key)
	if cachedNamedAssets[key] then
		return cachedNamedAssets[key]
	end
	local src = ASSETS[key]
	if type(src) ~= "string" or src == "" then
		return ""
	end
	if string.sub(src, 1, 13) == "rbxassetid://" or string.sub(src, 1, 13) == "rbxthumb://" then
		cachedNamedAssets[key] = src
		return src
	end
	if string.sub(src, 1, 4) == "http" then
		local ok, resolved = pcall(function()
			local customFn = (type(getcustomasset) == "function" and getcustomasset)
				or (type(getsynasset) == "function" and getsynasset)
			if not customFn or type(writefile) ~= "function" then
				return ""
			end
			if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CAR_CACHE_DIR) then
				pcall(makefolder, CAR_CACHE_DIR)
			end
			local filePath = CAR_CACHE_DIR .. "/asset_" .. string.lower(key) .. "_v1.png"
			if not (type(isfile) == "function" and isfile(filePath)) then
				local bytes = game:HttpGet(src)
				if type(bytes) == "string" and #bytes > 100 then
					writefile(filePath, bytes)
				end
			end
			if type(isfile) == "function" and isfile(filePath) then
				return customFn(filePath)
			end
			return ""
		end)
		if ok and type(resolved) == "string" and resolved ~= "" then
			cachedNamedAssets[key] = resolved
			return resolved
		end
	end
	return ""
end

-- ============================================================================
-- 1. LOCALIZATION ENGINE (Vietnamese Gen Z default + live English toggle)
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

local perfMode = "high" -- "high" | "low"
local i18nBindings = {}
local i18nCallbacks = {}

local ExtraVI = {
	["HOME"] = "TRANG CHỦ",
	["FEATURES"] = "TÍNH NĂNG",
	["INFO"] = "THÔNG TIN",
	["Quick Access"] = "Truy Cập Nhanh",
	["Back"] = "Quay lại",
	["Hub Overview & Live Server Status"] = "Tổng quan Hub & Trạng thái Server",
	["High-End Mode"] = "Cấu Hình Máy Mạnh",
	["Low-End Mode"] = "Cấu Hình Máy Yếu",
	["Search features..."] = "Tìm kiếm tính năng...",
}

local CategoryDesc = {
	["Auto Secret"] = { vi = "40/40 Nhiệm vụ ẩn Sea 1", en = "40/40 Sea 1 Secret Quests" },
	["Farming"] = { vi = "Cày cấp, Boss, Mastery", en = "Level, Boss & Mastery" },
	["Setting"] = { vi = "Ngôn ngữ, đánh nhanh, cấu hình", en = "Language, Fast Attack, Config" },
	["Fishing"] = { vi = "Auto câu cá & bán cá", en = "Auto Fishing & Sell" },
	["Quest And Item"] = { vi = "Kiếm hiếm, Võ, CDK, TTK", en = "Swords, Melee, CDK & TTK" },
	["Sea Event"] = { vi = "Thuyền, Sea Beast, Leviathan", en = "Boats, Sea Beast & Leviathan" },
	["Mirage And Race"] = { vi = "Đảo Bí Ẩn, Trăng Tròn, Tộc V4", en = "Mirage Island & Race V4" },
	["Volcano Event"] = { vi = "Đảo Tiền Sử & Chế tạo", en = "Prehistoric Island & Craft" },
	["Stats And Esp"] = { vi = "Cộng điểm & Soi Map ESP", en = "Auto Stats & Map ESP" },
	["Fruit And Raid"] = { vi = "Quay trái, Shop & Đi Raid", en = "Gacha, Fruit Shop & Raids" },
	["Local Player"] = { vi = "Fly, AimBot, PvP, Buff", en = "Fly, AimBot, PvP & Buffs" },
	["Teleport"] = { vi = "Bay đảo, Sea & NPC", en = "Islands, Worlds & NPCs" },
	["Shopping"] = { vi = "Mua Võ, Kiếm, Điểm F", en = "Melee, Weapons & Frags" },
	["Miscellaneous"] = { vi = "Server Hop, Đồ hoạ, Tiện ích", en = "Server Hop, Graphics & Misc" },
}

local function T(text)
	if type(text) ~= "string" then
		return tostring(text or "")
	end
	if currentLang == "vi" and ExtraVI[text] then
		return ExtraVI[text]
	end
	if Locales and type(Locales.Translate) == "function" then
		return Locales.Translate(text, currentLang)
	end
	return text
end

local function BindText(inst, key, transform)
	if not inst then return end
	local k = tostring(key or "")
	local function apply()
		local translated = T(k)
		inst.Text = transform and transform(translated) or translated
	end
	apply()
	table.insert(i18nBindings, { inst = inst, apply = apply })
end

local function BindPlaceholder(inst, key)
	if not inst then return end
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
	if lang ~= "vi" and lang ~= "en" then return end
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
-- 2. DESIGN SYSTEM: CINEMATIC AAA × DARK LUXURY × CRIMSON ENERGY
-- ============================================================================
local Theme = {
	BgDeep = Color3.fromRGB(8, 9, 13),           -- #08090D Obsidian Black
	BgWindow = Color3.fromRGB(17, 19, 27),       -- #11131B Secondary Background
	BgIsland = Color3.fromRGB(8, 9, 13),         -- #08090D
	BgCard = Color3.fromRGB(26, 29, 39),         -- #1A1D27 Premium Card
	BgDropdown = Color3.fromRGB(22, 25, 34),     -- #161922
	BgElement = Color3.fromRGB(32, 36, 48),      -- #202430
	BgElementHover = Color3.fromRGB(38, 43, 58), -- #262B3A
	BgInput = Color3.fromRGB(14, 16, 23),        -- #0E1017

	BorderMain = Color3.fromRGB(42, 46, 61),     -- #2A2E3D Metallic Border
	BorderSoft = Color3.fromRGB(53, 59, 78),     -- #353B4E

	Accent = Color3.fromRGB(229, 45, 80),        -- #E52D50 Primary Crimson Accent
	AccentNeon = Color3.fromRGB(255, 82, 109),   -- #FF526D Energy Accent
	AccentDark = Color3.fromRGB(155, 28, 54),    -- #9B1C36 Deep Crimson
	AccentDeep = Color3.fromRGB(54, 13, 24),     -- #360D18 Dark Crimson Surface

	Silver = Color3.fromRGB(220, 224, 234),      -- Metallic Silver
	SilverBright = Color3.fromRGB(244, 246, 250),-- #F4F6FA Primary Bright

	ErrorBg = Color3.fromRGB(48, 16, 24),
	ErrorBorder = Color3.fromRGB(229, 45, 80),
	ErrorText = Color3.fromRGB(254, 202, 202),
	WarnBg = Color3.fromRGB(46, 36, 16),
	WarnBorder = Color3.fromRGB(245, 158, 11),
	WarnText = Color3.fromRGB(253, 230, 138),

	ToggleOff = Color3.fromRGB(42, 46, 61),      -- #2A2E3D
	Knob = Color3.fromRGB(244, 246, 250),        -- #F4F6FA

	TextPrimary = Color3.fromRGB(244, 246, 250), -- #F4F6FA Primary Text
	TextSecondary = Color3.fromRGB(165, 169, 181),-- #A5A9B5 Secondary Text
	TextMuted = Color3.fromRGB(110, 115, 130),   -- #6E7382 Muted Text
}

local Icons = {
	Search = "rbxassetid://10734943674",
	ChevronDown = "rbxassetid://10709790948",
	ChevronLeft = "rbxassetid://10709791281",
	ArrowRight = "rbxassetid://10709791437",
	Alert = "rbxassetid://10709753149",
	Check = "rbxassetid://10709790644",
	Minimize = "rbxassetid://10734896206",
	Close = "rbxassetid://10747384394",
	Zap = "rbxassetid://10747383819",
}

local TabIcons = {
	["Info And Status"] = "rbxassetid://10723415903",
	["Auto Secret"] = "rbxassetid://10734966248",
	["Farming"] = "rbxassetid://10734975692",
	["Setting"] = "rbxassetid://10734950309",
	["Fishing"] = "rbxassetid://10709761530",
	["Quest And Item"] = "rbxassetid://10734943448",
	["Sea Event"] = "rbxassetid://10747376931",
	["Mirage And Race"] = "rbxassetid://10734897102",
	["Volcano Event"] = "rbxassetid://10723374276",
	["Stats And Esp"] = "rbxassetid://10723346959",
	["Fruit And Raid"] = "rbxassetid://10723396107",
	["Local Player"] = "rbxassetid://10747373176",
	["Teleport"] = "rbxassetid://10709811445",
	["Shopping"] = "rbxassetid://10734952273",
	["Miscellaneous"] = "rbxassetid://10723424838",
}

-- ============================================================================
-- 3. UTILITIES & ZERO-LEAK CONNECTION MANAGER
-- ============================================================================
local activeConnections = {}

local function TrackConn(conn)
	if conn then table.insert(activeConnections, conn) end
	return conn
end

local function CleanupConnections()
	for i = #activeConnections, 1, -1 do
		pcall(function() activeConnections[i]:Disconnect() end)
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

-- ============================================================================
-- 3B. CINEMATIC AAA MOTION ENGINE (Exact Timings + Auto-Cancel + Reduced Motion)
-- ============================================================================
local reducedMotion = false
function Library:SetReducedMotion(enabled)
	reducedMotion = enabled == true
end
function Library:GetReducedMotion()
	return reducedMotion
end

local AnimPresets = {
	Open = TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	Close = TweenInfo.new(0.22, Enum.EasingStyle.Cubic, Enum.EasingDirection.In),
	PageTransition = TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	Hover = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Click = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Toggle = TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
	Slider = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Collapse = TweenInfo.new(0.26, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut),
	-- Backwards-compatible aliases
	BounceOpen = TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	SmoothClose = TweenInfo.new(0.22, Enum.EasingStyle.Cubic, Enum.EasingDirection.In),
	MicroTap = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	SlidePage = TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	LowEnd = TweenInfo.new(0.10, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
}
Library.AnimPresets = AnimPresets

-- Tracks running tweens per Instance + Property so conflicting tweens are ALWAYS cancelled first
local activeTweens = setmetatable({}, { __mode = "k" })

local function CancelTweensFor(obj, props)
	local map = activeTweens[obj]
	if not map then return end
	for propName in pairs(props) do
		local oldTw = map[propName]
		if oldTw then
			pcall(function() oldTw:Cancel() end)
			map[propName] = nil
		end
	end
end

local function PlayTween(obj, presetInfo, props)
	if not obj or not props then return nil end
	CancelTweensFor(obj, props)
	local info = (perfMode == "low" or reducedMotion) and AnimPresets.LowEnd or (presetInfo or AnimPresets.PageTransition)
	local ok, t = pcall(function()
		return TweenService:Create(obj, info, props)
	end)
	if not ok or not t then return nil end
	local map = activeTweens[obj]
	if not map then
		map = {}
		activeTweens[obj] = map
	end
	for propName in pairs(props) do
		map[propName] = t
	end
	t.Completed:Connect(function()
		local m = activeTweens[obj]
		if not m then return end
		for propName in pairs(props) do
			if m[propName] == t then m[propName] = nil end
		end
	end)
	t:Play()
	return t
end

local function Tween(obj, duration, props, style, dir)
	if not obj or not props then return nil end
	if perfMode == "low" or reducedMotion then
		return PlayTween(obj, AnimPresets.LowEnd, props)
	end
	local info = TweenInfo.new(
		duration or 0.20,
		style or Enum.EasingStyle.Quart,
		dir or Enum.EasingDirection.Out
	)
	return PlayTween(obj, info, props)
end

-- Micro-Interaction Tap Bounce (Press -> 0.975 in 90ms, Release -> 1.0 in 160ms + Crimson Border Illumination)
local function AttachTapBounce(btn, strokeObj, getRestColor)
	if not btn then return end
	local tapScale = btn:FindFirstChild("TapBounceScale")
	if not tapScale then
		tapScale = Create("UIScale", { Name = "TapBounceScale", Scale = 1, Parent = btn })
	end
	local function onPress()
		if not reducedMotion then
			PlayTween(tapScale, AnimPresets.Click, { Scale = 0.975 })
		end
		if strokeObj then
			PlayTween(strokeObj, AnimPresets.Click, { Color = Theme.AccentNeon })
		end
	end
	local function onRelease()
		PlayTween(tapScale, AnimPresets.Hover, { Scale = 1 })
		if strokeObj and getRestColor then
			PlayTween(strokeObj, AnimPresets.Hover, { Color = getRestColor() })
		end
	end
	btn.MouseButton1Down:Connect(onPress)
	btn.MouseButton1Up:Connect(onRelease)
	btn.MouseLeave:Connect(function()
		if tapScale.Scale ~= 1 then
			PlayTween(tapScale, AnimPresets.Hover, { Scale = 1 })
		end
	end)
end

-- Staggered Cascade Entrance (45ms per card: Scale 0.94 -> 1.0 + Transparency 1 -> orig; High-End only)
local cascadeTokens = setmetatable({}, { __mode = "k" })
local function CascadeChildren(container)
	if perfMode == "low" or reducedMotion or not container or not container.Parent then return end
	local tok = (cascadeTokens[container] or 0) + 1
	cascadeTokens[container] = tok
	local idx = 0
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiObject") and child.Visible then
			idx += 1
			if idx > 16 then break end
			local sc = child:FindFirstChildOfClass("UIScale")
			if not sc then
				sc = Create("UIScale", { Name = "TapBounceScale", Scale = 1, Parent = child })
			end
			local targetBg = child:GetAttribute("OrigBgTrans")
			if targetBg == nil then
				targetBg = child.BackgroundTransparency
				child:SetAttribute("OrigBgTrans", targetBg)
			end
			sc.Scale = 0.94
			if targetBg < 0.95 then
				child.BackgroundTransparency = 1
			end
			local delaySec = (idx - 1) * 0.045
			task.delay(delaySec, function()
				if cascadeTokens[container] == tok and sc and sc.Parent then
					PlayTween(sc, AnimPresets.PageTransition, { Scale = 1 })
					if targetBg < 0.95 then
						PlayTween(child, AnimPresets.PageTransition, { BackgroundTransparency = targetBg })
					end
				end
			end)
		end
	end
end

-- Shared Rotating Crimson Border Illumination Manager (High-End only; pauses completely when Hub is closed)
local rotatingStrokeGrads = setmetatable({}, { __mode = "k" })
local strokeRotConn = nil

local function EnsureStrokeRotLoop()
	if strokeRotConn then return end
	strokeRotConn = TrackConn(RunService.RenderStepped:Connect(function(dt)
		if perfMode ~= "high" or reducedMotion or not isVisible then return end
		for grad in pairs(rotatingStrokeGrads) do
			if grad and grad.Parent then
				grad.Rotation = (grad.Rotation + dt * 75) % 360
			else
				rotatingStrokeGrads[grad] = nil
			end
		end
	end))
end

local function SetStrokeGlow(strokeObj, enabled, accentColor)
	if not strokeObj then return end
	local existing = strokeObj:FindFirstChild("NeonRotGrad")
	if not enabled or perfMode == "low" or reducedMotion then
		if existing then
			rotatingStrokeGrads[existing] = nil
			existing:Destroy()
		end
		return
	end
	local col = accentColor or Theme.Accent
	if not existing then
		existing = Create("UIGradient", {
			Name = "NeonRotGrad",
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, col),
				ColorSequenceKeypoint.new(0.35, Theme.AccentNeon),
				ColorSequenceKeypoint.new(0.7, col),
				ColorSequenceKeypoint.new(1, Theme.BorderMain),
			}),
			Parent = strokeObj,
		})
	end
	rotatingStrokeGrads[existing] = true
	EnsureStrokeRotLoop()
end

local function GetGuiParent()
	local ok, hui = pcall(function()
		return (type(gethui) == "function") and gethui() or nil
	end)
	if ok and hui then return hui end
	local okCore = pcall(function() local _ = CoreGui.Name end)
	if okCore then return CoreGui end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function CopyToClipboard(str)
	local fn = (type(setclipboard) == "function" and setclipboard)
		or (type(toclipboard) == "function" and toclipboard)
		or (syn and syn.write_clipboard)
	if fn then pcall(fn, tostring(str or "")) return true end
	return false
end

local cachedLogoAsset = nil
local function ResolveLogoAsset(imageProp)
	if cachedLogoAsset then return cachedLogoAsset end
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
				if data and #data > 100 then writefile(LOGO_CACHE_FILE, data) end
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

local function BuildLogoBadge(parent, size, imageAsset, isCircle)
	local radius = isCircle and UDim.new(1, 0) or UDim.new(0, math.floor(size * 0.28))
	local holder = Create("Frame", {
		Name = "DFLogo",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Theme.BgDeep,
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		Create("UICorner", { CornerRadius = radius }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1.4, Transparency = 0.15 }),
	})
	if imageAsset and imageAsset ~= "" then
		Create("ImageLabel", {
			Size = UDim2.new(1, -6, 1, -6),
			Position = UDim2.fromOffset(3, 3),
			BackgroundTransparency = 1,
			Image = imageAsset,
			ScaleType = Enum.ScaleType.Fit,
			Parent = holder,
		}, {
			Create("UICorner", { CornerRadius = radius }),
		})
	else
		Create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "DF",
			Font = Enum.Font.GothamBold,
			TextSize = math.floor(size * 0.42),
			TextColor3 = Theme.SilverBright,
			Parent = holder,
		})
	end
	return holder
end

-- ============================================================================
-- SUPERCAR 2D TWEENING & 3-ANGLE FRAME CYCLING ENGINE
-- ============================================================================
local cachedCarAssets = {}

local function ResolveCarAsset(key)
	if cachedCarAssets[key] then
		return cachedCarAssets[key]
	end
	local src = CarAssets[key]
	if type(src) ~= "string" or src == "" then
		return ""
	end
	if src:match("^rbxassetid://") then
		cachedCarAssets[key] = src
		return src
	end
	local assetFn = (type(getcustomasset) == "function" and getcustomasset)
		or (type(getsynasset) == "function" and getsynasset)
	if src:match("^https?://") and assetFn and type(writefile) == "function" then
		local ok, resolved = pcall(function()
			if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CAR_CACHE_DIR) then
				makefolder(CAR_CACHE_DIR)
			end
			local filePath = CAR_CACHE_DIR .. "/car_" .. string.lower(key) .. ".png"
			local hasFile = type(isfile) == "function" and isfile(filePath)
			if not hasFile then
				local data = game:HttpGet(src)
				if data and #data > 100 then
					writefile(filePath, data)
				end
			end
			if type(isfile) ~= "function" or isfile(filePath) then
				return assetFn(filePath)
			end
			return nil
		end)
		if ok and type(resolved) == "string" and #resolved > 0 then
			cachedCarAssets[key] = resolved
			return resolved
		end
	end
	return ""
end

local function BuildCarShowcase(parent, sizeUDim, posUDim, zBase)
	zBase = zBase or 3
	local container = Create("Frame", {
		Name = "CarShowcase",
		Size = sizeUDim,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = posUDim,
		BackgroundTransparency = 1,
		ClipsDescendants = false,
		ZIndex = zBase,
		Parent = parent,
	})

	-- 360-degree continuously rotating Metallic Silver & Neon Red Eclipse Ring behind the supercar
	local ringSize = math.floor(math.min(sizeUDim.X.Offset, sizeUDim.Y.Offset) * 0.92)
	local eclipseRing = Create("Frame", {
		Name = "EclipseRing",
		Size = UDim2.fromOffset(ringSize, ringSize),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Theme.Silver,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = zBase,
		Parent = container,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1.8, Transparency = 0.22 }),
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.SilverBright),
				ColorSequenceKeypoint.new(0.5, Theme.Accent),
				ColorSequenceKeypoint.new(1, Theme.BgDeep),
			}),
			Rotation = 0,
		}),
	})

	local carImg = Create("ImageLabel", {
		Name = "SupercarImage",
		Size = UDim2.fromScale(1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = zBase + 2,
		Parent = container,
	})

	-- Laser Light Streak UIGradient (Metallic White-Silver + Neon Red LED #FF2A4B) sweeping every 2.5s
	local laserGrad = Create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.4, Theme.SilverBright),
			ColorSequenceKeypoint.new(0.5, Theme.Accent),
			ColorSequenceKeypoint.new(0.6, Theme.Silver),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
		}),
		Rotation = -18,
		Offset = Vector2.new(-1, 0),
		Parent = carImg,
	})

	-- Resolve all 3 angles asynchronously so UI opens instantly
	local frames = { "", "", "" }
	local orderKeys = { "Rear", "Side", "Front" }
	task.spawn(function()
		for i, k in ipairs(orderKeys) do
			frames[i] = ResolveCarAsset(k)
			if i == 1 and frames[1] ~= "" and carImg and carImg.Parent then
				carImg.Image = frames[1]
			end
		end
	end)

	-- Effect 1: 3D-Simulation Frame Cycling (Rear -> Side -> Front every 1.2s)
	local slideOffsetX = 0
	task.spawn(function()
		local idx = 1
		while container and container.Parent do
			task.wait(1.2)
			if not container or not container.Parent then break end
			if perfMode == "low" then
				if frames[1] ~= "" and carImg.Image == "" then carImg.Image = frames[1] end
				continue
			end
			local nextIdx = (idx % 3) + 1
			local nextImg = frames[nextIdx]
			if nextImg and nextImg ~= "" then
				-- Fade out slightly + slide 10px right
				slideOffsetX = 10
				local outTw = TweenService:Create(carImg, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
					ImageTransparency = 0.6,
				})
				outTw:Play()
				task.wait(0.22)
				if not container or not container.Parent then break end
				idx = nextIdx
				carImg.Image = nextImg
				slideOffsetX = -10
				local inTw = TweenService:Create(carImg, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
					ImageTransparency = 0,
				})
				inTw:Play()
				slideOffsetX = 0
			end
		end
	end)

	-- Effect 2: Idling Bob (±3px) + Tilt (±0.8 deg) + 360° Rotating Eclipse Ring
	TrackConn(RunService.RenderStepped:Connect(function(dt)
		if not container or not container.Parent then return end
		if not container.Visible or perfMode == "low" then
			carImg.Position = UDim2.fromScale(0.5, 0.5)
			carImg.Rotation = 0
			return
		end
		local t = os.clock()
		local bobY = math.sin(t * 3) * 3
		local tilt = math.sin(t * 3) * 0.8
		carImg.Position = UDim2.new(0.5, slideOffsetX, 0.5, bobY)
		carImg.Rotation = tilt
		eclipseRing.Rotation = (eclipseRing.Rotation + dt * 55) % 360
	end))

	-- Effect 3: Laser Light Streak sweeping Offset (-1 -> 1) every 2.5s
	task.spawn(function()
		while container and container.Parent do
			if perfMode == "high" and container.Visible then
				laserGrad.Offset = Vector2.new(-1, 0)
				local sweep = TweenService:Create(laserGrad, TweenInfo.new(0.95, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut), {
					Offset = Vector2.new(1, 0),
				})
				sweep:Play()
			end
			task.wait(2.5)
		end
	end)

	return container
end

local function MakeDraggable(dragHandle, targetFrame, onClick, onDragEnd)
	local dragging, moved = false, false
	local dragInput, startPos, startInputPos = nil, nil, nil
	TrackConn(dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, moved = true, false
			startInputPos = input.Position
			startPos = targetFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					local wasMoved = moved
					dragging = false
					if not wasMoved then
						if onClick then onClick() end
					elseif onDragEnd then
						onDragEnd()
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
			if delta.Magnitude > 5 then moved = true end
			targetFrame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end))
end

local activeScreenGui = nil
local activeMainFrame = nil
local activeMainScale = nil
local activeBaseSafeScale = 1
local activeFloatBtn = nil
local activeSafeCenterPos = UDim2.new(0.5, 0, 0.5, 0)
local activeNotifyContainer = nil
local activeLogoAsset = ""
local onboardingDone = false
local isVisible = false
local menuVisToken = 0

local function GetFloatCenterUDim()
	if activeFloatBtn and activeFloatBtn.Parent then
		local p = activeFloatBtn.AbsolutePosition
		local s = activeFloatBtn.AbsoluteSize
		return UDim2.fromOffset(math.floor(p.X + s.X * 0.5), math.floor(p.Y + s.Y * 0.5))
	end
	return activeSafeCenterPos
end

local function SetMenuVisible(state)
	isVisible = state
	if not activeMainFrame then return end
	if state and not onboardingDone then
		return
	end
	menuVisToken += 1
	local myTok = menuVisToken
	local baseS = activeBaseSafeScale or 1
	local floatPos = GetFloatCenterUDim()
	if state then
		activeMainFrame.Visible = true
		activeMainFrame.BackgroundTransparency = 1
		if perfMode == "high" then
			activeMainFrame.Position = floatPos
			activeMainFrame.Size = UDim2.fromOffset(48, 48)
			if activeMainScale then activeMainScale.Scale = baseS * 0.72 end
			PlayTween(activeMainFrame, AnimPresets.BounceOpen, {
				Position = activeSafeCenterPos,
				Size = UDim2.fromOffset(560, 340),
				BackgroundTransparency = 0.04,
			})
			if activeMainScale then
				PlayTween(activeMainScale, AnimPresets.BounceOpen, { Scale = baseS })
			end
		else
			activeMainFrame.Position = activeSafeCenterPos
			activeMainFrame.Size = UDim2.fromOffset(560, 340)
			if activeMainScale then activeMainScale.Scale = baseS end
			PlayTween(activeMainFrame, AnimPresets.LowEnd, { BackgroundTransparency = 0 })
		end
	else
		local closeTw = nil
		if perfMode == "high" then
			closeTw = PlayTween(activeMainFrame, AnimPresets.SmoothClose, {
				Position = floatPos,
				Size = UDim2.fromOffset(48, 48),
				BackgroundTransparency = 1,
			})
			if activeMainScale then
				PlayTween(activeMainScale, AnimPresets.SmoothClose, { Scale = baseS * 0.65 })
			end
		else
			closeTw = PlayTween(activeMainFrame, AnimPresets.LowEnd, { BackgroundTransparency = 1 })
		end
		if closeTw then
			closeTw.Completed:Connect(function(stState)
				if stState == Enum.PlaybackState.Completed and menuVisToken == myTok and not isVisible and activeMainFrame then
					activeMainFrame.Visible = false
					activeMainFrame.Size = UDim2.fromOffset(560, 340)
					activeMainFrame.Position = activeSafeCenterPos
				end
			end)
		else
			activeMainFrame.Visible = false
		end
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
-- 4. UNIFIED DYNAMIC ISLAND NOTIFICATION BRIDGE (ShowNotify / Notify)
-- ============================================================================
local activeIslandNotifyFn = nil
local pendingIslandNotify = nil

function Library:ShowNotify(opts)
	opts = opts or {}
	local title = opts.Title or "Dualfate Hub"
	local desc = opts.Description or opts.Content or ""
	local duration = opts.Duration or 2.8
	local badge = opts.Badge

	if activeIslandNotifyFn and onboardingDone then
		activeIslandNotifyFn(title, desc, duration, badge)
	else
		pendingIslandNotify = {
			Title = title,
			Desc = desc,
			Duration = duration,
			Badge = badge,
		}
	end
end
Library.Notify = Library.ShowNotify

-- ============================================================================
-- 5. ONBOARDING FLOW (Language -> Performance -> Cyber Blade & Twin Eclipse Intro)
-- ============================================================================
local function RunOnboardingFlow(screenGui, logoAsset, onComplete)
	local env = type(getgenv) == "function" and getgenv() or _G
	local alreadyPlayedIntro = (env and env.DualfateIntroPlayed == true)

	local overlay = Create("Frame", {
		Name = "OnboardingOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.BgDeep,
		BackgroundTransparency = 1,
		ZIndex = 90,
		Parent = screenGui,
	})

	-- 0–250ms: Obsidian black screen fade-in
	TweenService:Create(overlay, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.14,
	}):Play()

	if not alreadyPlayedIntro then
		task.wait(0.25)
		-- 250–2200ms: Cinematic Logo Reveal -> Crimson Energy Ring -> Wordmark -> Glow Settle
		local introStage = Create("Frame", {
			Name = "CinematicIntroStage",
			Size = UDim2.fromOffset(260, 175),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundTransparency = 1,
			ZIndex = 92,
			Parent = overlay,
		})

		local energyRing = Create("Frame", {
			Name = "CrimsonEnergyRing",
			Size = UDim2.fromOffset(92, 92),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 56),
			BackgroundTransparency = 1,
			ZIndex = 93,
			Parent = introStage,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Create("UIStroke", {
				Color = Theme.Accent,
				Thickness = 2.2,
				Transparency = 1,
			}),
		})
		local ringStroke = energyRing:FindFirstChildOfClass("UIStroke")
		if ringStroke then
			Create("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Theme.AccentNeon),
					ColorSequenceKeypoint.new(0.5, Theme.Accent),
					ColorSequenceKeypoint.new(1, Theme.BgDeep),
				}),
				Parent = ringStroke,
			})
		end

		local introLogo = Create("ImageLabel", {
			Name = "IntroLogoDF",
			Size = UDim2.fromOffset(72, 72),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 56),
			BackgroundTransparency = 1,
			Image = "",
			ImageTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 95,
			Parent = introStage,
		})
		local introLogoScale = Create("UIScale", { Scale = 0.65, Parent = introLogo })
		task.spawn(function()
			local df = ResolveNamedAsset("LogoDF")
			if df == "" then df = logoAsset end
			if df ~= "" and introLogo and introLogo.Parent then introLogo.Image = df end
		end)

		local wordmark = Create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 26),
			Position = UDim2.fromOffset(0, 126),
			BackgroundTransparency = 1,
			Text = "DUALFATE",
			Font = Enum.Font.GothamBold,
			TextSize = 22,
			TextColor3 = Theme.TextPrimary,
			TextTransparency = 1,
			ZIndex = 95,
			Parent = introStage,
		})
		local submark = Create("TextLabel", {
			Size = UDim2.new(1, 0, 0, 14),
			Position = UDim2.fromOffset(0, 148),
			BackgroundTransparency = 1,
			Text = "Z SERIES • CRIMSON EDITION",
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = Theme.AccentNeon,
			TextTransparency = 1,
			ZIndex = 95,
			Parent = introStage,
		})

		-- 250–850ms: Logo scale reveal
		TweenService:Create(introLogo, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { ImageTransparency = 0 }):Play()
		TweenService:Create(introLogoScale, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.wait(0.6)

		-- 850–1450ms: Crimson energy ring rotation + illumination
		if ringStroke then
			TweenService:Create(ringStroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0.1 }):Play()
		end
		TweenService:Create(energyRing, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Rotation = 360 }):Play()
		task.wait(0.6)

		-- 1450–1900ms: DUALFATE wordmark reveal
		TweenService:Create(wordmark, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 114), TextTransparency = 0 }):Play()
		TweenService:Create(submark, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 140), TextTransparency = 0 }):Play()
		task.wait(0.45)

		-- 1900–2200ms: Glow settle & transition to Language panel
		if ringStroke then
			TweenService:Create(ringStroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		end
		TweenService:Create(introLogo, TweenInfo.new(0.3, Enum.EasingStyle.Cubic, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
		TweenService:Create(wordmark, TweenInfo.new(0.3, Enum.EasingStyle.Cubic, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
		TweenService:Create(submark, TweenInfo.new(0.3, Enum.EasingStyle.Cubic, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
		task.wait(0.3)
		introStage:Destroy()
		if env then env.DualfateIntroPlayed = true end
	else
		task.wait(0.12)
	end

	local function MakeChoiceCard(parent, titleText, subText, pos, onClick)
		local st = Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1.2 })
		local btn = Create("TextButton", {
			Size = UDim2.new(0.47, 0, 0, 68),
			Position = pos,
			BackgroundColor3 = Theme.BgCard,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 93,
			Parent = parent,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 12) }),
			st,
		})
		Create("TextLabel", {
			Size = UDim2.new(1, -16, 0, 22),
			Position = UDim2.fromOffset(8, 13),
			BackgroundTransparency = 1,
			Text = titleText,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = Theme.SilverBright,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 94,
			Parent = btn,
		})
		Create("TextLabel", {
			Size = UDim2.new(1, -16, 0, 18),
			Position = UDim2.fromOffset(8, 37),
			BackgroundTransparency = 1,
			Text = subText,
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextColor3 = Theme.TextSecondary,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 94,
			Parent = btn,
		})
		AttachTapBounce(btn, st, function() return Theme.BorderMain end)
		btn.MouseEnter:Connect(function()
			Tween(st, 0.14, { Color = Theme.Accent })
			Tween(btn, 0.14, { BackgroundColor3 = Theme.AccentDeep })
		end)
		btn.MouseLeave:Connect(function()
			Tween(st, 0.14, { Color = Theme.BorderMain })
			Tween(btn, 0.14, { BackgroundColor3 = Theme.BgCard })
		end)
		btn.MouseButton1Click:Connect(onClick)
		return btn
	end

	-- UNIFIED SINGLE ONBOARDING CARD (Step 1: Language -> Slide + Fade -> Step 2: Performance)
	local onboardCard = Create("Frame", {
		Name = "UnifiedOnboardingCard",
		Size = UDim2.fromOffset(368, 162),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 20),
		BackgroundColor3 = Theme.BgDeep,
		BackgroundTransparency = 0.04,
		ClipsDescendants = true,
		ZIndex = 91,
		Parent = overlay,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 14) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1.3, Transparency = 0.2 }),
	})
	PlayTween(onboardCard, AnimPresets.BounceOpen, { Position = UDim2.new(0.5, 0, 0.5, 0) })

	-- Panel 1: Language Selection
	local langPanel = Create("Frame", {
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		ZIndex = 92,
		Parent = onboardCard,
	})
	Create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 16),
		BackgroundTransparency = 1,
		Text = "SELECT LANGUAGE / CHỌN NGÔN NGỮ",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Theme.Accent,
		ZIndex = 93,
		Parent = langPanel,
	})
	Create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 16),
		Position = UDim2.fromOffset(12, 40),
		BackgroundTransparency = 1,
		Text = "DUALFATE HUB • Z SERIES",
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextColor3 = Theme.TextMuted,
		ZIndex = 93,
		Parent = langPanel,
	})

	local chosenLang = nil
	MakeChoiceCard(langPanel, "Tiếng Việt", "Việt hoá Gen Z chuẩn", UDim2.new(0.03, 0, 0, 72), function()
		chosenLang = "vi"
	end)
	MakeChoiceCard(langPanel, "English", "International English", UDim2.new(0.50, 0, 0, 72), function()
		chosenLang = "en"
	end)

	while not chosenLang and overlay.Parent do
		task.wait(0.05)
	end
	if not overlay.Parent then return end
	Library:SetLanguage(chosenLang)

	-- Panel 2: Performance Mode (Slides in smoothly from right inside the SAME Onboarding Card)
	local perfPanel = Create("Frame", {
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(1, 0),
		BackgroundTransparency = 1,
		ZIndex = 92,
		Parent = onboardCard,
	})
	Create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 16),
		BackgroundTransparency = 1,
		Text = "CHỌN CẤU HÌNH / PERFORMANCE",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Theme.Accent,
		ZIndex = 93,
		Parent = perfPanel,
	})
	Create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 16),
		Position = UDim2.fromOffset(12, 40),
		BackgroundTransparency = 1,
		Text = (chosenLang == "vi") and "Tối ưu FPS và chống văng cho thiết bị của bạn" or "Optimize visuals and stability for your device",
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextColor3 = Theme.TextMuted,
		ZIndex = 93,
		Parent = perfPanel,
	})

	local chosenPerf = nil
	MakeChoiceCard(perfPanel, "MÁY YẾU / LOW-END", "Tắt Blur & Glow • Siêu mượt", UDim2.new(0.03, 0, 0, 72), function()
		chosenPerf = "low"
	end)
	MakeChoiceCard(perfPanel, "MÁY MẠNH / HIGH-END", "Full Blur • Neon • Morph", UDim2.new(0.50, 0, 0, 72), function()
		chosenPerf = "high"
	end)

	PlayTween(langPanel, AnimPresets.SlidePage, { Position = UDim2.fromScale(-1, 0) })
	PlayTween(perfPanel, AnimPresets.SlidePage, { Position = UDim2.fromScale(0, 0) })

	while not chosenPerf and overlay.Parent do
		task.wait(0.05)
	end
	if not overlay.Parent then return end
	perfMode = chosenPerf
	onboardCard:Destroy()

	-- STEP 3: SPLASH INTRO (Vignette + Lighting BlurEffect [High-End] + ASSETS.Hypercar + Morph)
	local introBlur = nil
	if perfMode == "high" then
		pcall(function()
			local oldBlur = Lighting:FindFirstChild("DualfateIntroBlur")
			if oldBlur then oldBlur:Destroy() end
			introBlur = Instance.new("BlurEffect")
			introBlur.Name = "DualfateIntroBlur"
			introBlur.Size = 0
			introBlur.Parent = Lighting
			TweenService:Create(introBlur, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = 14 }):Play()
		end)
	end

	local splash = Create("Frame", {
		Size = UDim2.fromOffset(360, 236),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundTransparency = 1,
		ZIndex = 92,
		Parent = overlay,
	})

	local splashCar = Create("ImageLabel", {
		Name = "SplashHypercar",
		Size = UDim2.fromOffset(250, 112),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 62),
		BackgroundTransparency = 1,
		Image = "",
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 96,
		Parent = splash,
	})
	task.spawn(function()
		local cAsset = ResolveNamedAsset("Hypercar")
		if cAsset ~= "" and splashCar and splashCar.Parent then
			splashCar.Image = cAsset
			PlayTween(splashCar, AnimPresets.BounceOpen, { ImageTransparency = 0 })
		end
	end)

	local splashTitle = Create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.fromOffset(0, 130),
		BackgroundTransparency = 1,
		Text = "DUALFATE",
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		TextColor3 = Theme.SilverBright,
		ZIndex = 96,
		Parent = splash,
	})

	local splashSub = Create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 155),
		BackgroundTransparency = 1,
		Text = "HUB - Z SERIES",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Theme.Accent,
		ZIndex = 96,
		Parent = splash,
	})

	local loadTrack = Create("Frame", {
		Size = UDim2.new(0.76, 0, 0, 3),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 186),
		BackgroundColor3 = Theme.BgCard,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 95,
		Parent = splash,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local loadFill = Create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 96,
		Parent = loadTrack,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.Accent),
				ColorSequenceKeypoint.new(1, Theme.Silver),
			}),
		}),
	})

	local barTw = TweenService:Create(loadFill, TweenInfo.new(1.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) })
	barTw:Play()
	barTw.Completed:Wait()

	-- Morph Hypercar smoothly toward Home Banner right-hand position while fading BlurEffect & Vignette
	if perfMode == "high" then
		TweenService:Create(splashCar, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(180, 82),
			Position = UDim2.new(0.76, 0, 0, 48),
			ImageTransparency = 0.85,
		}):Play()
		TweenService:Create(splashTitle, TweenInfo.new(0.28, Enum.EasingStyle.Quint), { TextTransparency = 1 }):Play()
		TweenService:Create(splashSub, TweenInfo.new(0.28, Enum.EasingStyle.Quint), { TextTransparency = 1 }):Play()
		TweenService:Create(loadTrack, TweenInfo.new(0.25, Enum.EasingStyle.Quint), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(overlay, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		if introBlur then
			pcall(function()
				TweenService:Create(introBlur, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = 0 }):Play()
			end)
		end
		task.wait(0.38)
	end

	if introBlur then
		pcall(function() introBlur:Destroy() end)
	end
	overlay:Destroy()
	onboardingDone = true
	if onComplete then onComplete(perfMode) end
end

-- ============================================================================
-- 6. MAIN WINDOW (APP-STYLE 560x340 + DYNAMIC ISLAND + FLOATING BUTTON)
-- ============================================================================
function Library:CreateWindow(config)
	config = config or {}
	local windowTitle = config.Title or "Dualfate Hub"
	local logoAsset = ResolveLogoAsset(config.Image)
	activeLogoAsset = logoAsset
	onboardingDone = false

	CleanupConnections()

	local guiParent = GetGuiParent()
	local oldGui = guiParent:FindFirstChild("DualfateHub_UI")
	if oldGui then oldGui:Destroy() end

	local screenGui = Create("ScreenGui", {
		Name = "DualfateHub_UI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = guiParent,
	})
	activeScreenGui = screenGui

	-- ========================================================================
	-- INDEPENDENT DYNAMIC ISLAND (Top-Center: All Features + Unified Alerts)
	-- ========================================================================
	local islandExpanded = false
	local islandCollapseToken = 0
	local islandAlertToken = 0
	local islandState = {
		miniHudActive = false,
		taskTitle = nil,
		taskBadge = nil,
		taskStep = nil,
		taskRatio = 0,
		customTitle = nil,
		customBadge = nil,
		customStep = nil,
		customRatio = 0,
		activeFeatures = {},
		alertActive = false,
	}

	local islandBtn = Create("TextButton", {
		Name = "DynamicIsland",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(238, 30),
		BackgroundColor3 = Theme.BgIsland,
		BackgroundTransparency = 0.04,
		Text = "",
		AutoButtonColor = false,
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 75,
		Parent = screenGui,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 15) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1.2, Transparency = 0.25 }),
	})

	local islandDot = Create("Frame", {
		Size = UDim2.fromOffset(8, 8),
		Position = UDim2.fromOffset(11, 11),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 76,
		Parent = islandBtn,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local islandTitle = Create("TextLabel", {
		Size = UDim2.new(1, -104, 0, 20),
		Position = UDim2.fromOffset(26, 5),
		BackgroundTransparency = 1,
		Text = "Dualfate Hub",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Theme.SilverBright,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 76,
		Parent = islandBtn,
	})

	local islandPct = Create("TextLabel", {
		Size = UDim2.fromOffset(72, 20),
		Position = UDim2.new(1, -80, 0, 5),
		BackgroundTransparency = 1,
		Text = "READY",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 76,
		Parent = islandBtn,
	})

	local islandStep = Create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 18),
		Position = UDim2.fromOffset(12, 29),
		BackgroundTransparency = 1,
		Text = "Ready",
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextColor3 = Theme.TextSecondary,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = false,
		ZIndex = 76,
		Parent = islandBtn,
	})

	local islandTrack = Create("Frame", {
		Size = UDim2.new(1, -24, 0, 4),
		Position = UDim2.fromOffset(12, 54),
		BackgroundColor3 = Theme.BgElement,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 76,
		Parent = islandBtn,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local islandFill = Create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 77,
		Parent = islandTrack,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.Accent),
				ColorSequenceKeypoint.new(1, Theme.Silver),
			}),
		}),
	})

	-- Ultra-thin 2px persistent bottom Progress Bar (visible even when Dynamic Island is collapsed!)
	local islandBottomTrack = Create("Frame", {
		Name = "IslandBottomProgress",
		Size = UDim2.new(1, -24, 0, 2),
		Position = UDim2.new(0, 12, 1, -2),
		BackgroundColor3 = Theme.BgElement,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 78,
		Parent = islandBtn,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local islandBottomFill = Create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 79,
		Parent = islandBottomTrack,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.Accent),
				ColorSequenceKeypoint.new(1, Theme.Silver),
			}),
		}),
	})

	local function SetIslandExpanded(exp, autoCollapseSec, customWidth)
		islandExpanded = exp == true
		islandCollapseToken += 1
		local myToken = islandCollapseToken
		if islandExpanded then
			islandStep.Visible = true
			islandTrack.Visible = true
			local targetW = customWidth or 306
			if perfMode == "high" then
				islandStep.Position = UDim2.fromOffset(12, 22)
				islandStep.TextTransparency = 1
				islandTrack.Position = UDim2.fromOffset(12, 48)
				PlayTween(islandStep, AnimPresets.SlidePage, { Position = UDim2.fromOffset(12, 29), TextTransparency = 0 })
				PlayTween(islandTrack, AnimPresets.SlidePage, { Position = UDim2.fromOffset(12, 54) })
			else
				islandStep.Position = UDim2.fromOffset(12, 29)
				islandStep.TextTransparency = 0
				islandTrack.Position = UDim2.fromOffset(12, 54)
			end
			PlayTween(islandBtn, AnimPresets.BounceOpen, { Size = UDim2.fromOffset(targetW, 66) })
			if autoCollapseSec and autoCollapseSec > 0 then
				task.delay(autoCollapseSec, function()
					if islandCollapseToken == myToken and islandExpanded then
						SetIslandExpanded(false)
					end
				end)
			end
		else
			PlayTween(islandStep, AnimPresets.LowEnd, { TextTransparency = 1 })
			PlayTween(islandBtn, AnimPresets.MicroTap, { Size = UDim2.fromOffset(238, 30) })
			task.delay(0.18, function()
				if islandCollapseToken == myToken and not islandExpanded and islandStep and islandStep.Parent then
					islandStep.Visible = false
					islandTrack.Visible = false
				end
			end)
		end
	end

	local function RefreshIslandIdle()
		if islandState.alertActive then return end
		local ratio = 0
		if islandState.miniHudActive and islandState.taskTitle then
			islandTitle.Text = islandState.taskTitle
			islandPct.Text = islandState.taskBadge or "ACTIVE"
			islandStep.Text = islandState.taskStep or ((currentLang == "vi") and "Đang chạy Auto Secret..." or "Running Auto Secret...")
			ratio = islandState.taskRatio or 0
		elseif islandState.customTitle then
			islandTitle.Text = T(islandState.customTitle)
			islandPct.Text = islandState.customBadge or "LIVE"
			islandStep.Text = T(islandState.customStep or "Active")
			ratio = islandState.customRatio or 1
		elseif #islandState.activeFeatures > 0 then
			local count = #islandState.activeFeatures
			local latest = T(islandState.activeFeatures[count])
			islandTitle.Text = latest
			islandPct.Text = string.format("%d ON", count)
			local preview = {}
			for i = count, math.max(1, count - 2), -1 do
				table.insert(preview, T(islandState.activeFeatures[i]))
			end
			local prefix = (currentLang == "vi") and "Đang bật: " or "Active: "
			islandStep.Text = prefix .. table.concat(preview, " • ")
			ratio = 1
		else
			islandTitle.Text = "Dualfate Hub"
			islandPct.Text = "READY"
			islandStep.Text = (currentLang == "vi") and "Sẵn sàng • Mở Menu để bật chức năng" or "Ready • Open Menu to enable features"
			ratio = 0
		end
		Tween(islandFill, 0.25, { Size = UDim2.fromScale(ratio, 1) })
		Tween(islandBottomFill, 0.28, { Size = UDim2.fromScale(ratio, 1) })
	end

	local function PushIslandAlert(title, desc, duration, badgeOverride)
		if not islandBtn or not islandBtn.Parent then return end
		duration = math.clamp(tonumber(duration) or 2.8, 1.2, 8)
		islandAlertToken += 1
		local myAlertTok = islandAlertToken
		islandState.alertActive = true
		if onboardingDone then
			islandBtn.Visible = true
		end

		local cleanTitle = T(tostring(title or "Dualfate Hub"))
		local cleanDesc = T(tostring(desc or ""))
		if cleanDesc == "" then
			cleanDesc = (currentLang == "vi") and "Thông báo hệ thống" or "System notification"
		end

		islandTitle.Text = cleanTitle
		islandPct.Text = badgeOverride
			or (islandState.miniHudActive and islandState.taskBadge)
			or (#islandState.activeFeatures > 0 and string.format("%d ON", #islandState.activeFeatures))
			or "ALERT"
		islandStep.Text = cleanDesc

		-- Countdown bar animation (1.0 -> 0.0 over duration)
		CancelTweensFor(islandFill, { Size = true })
		islandFill.Size = UDim2.fromScale(1, 1)
		local timerTw = TweenService:Create(islandFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
		local map = activeTweens[islandFill]
		if not map then
			map = {}
			activeTweens[islandFill] = map
		end
		map.Size = timerTw
		timerTw:Play()

		SetIslandExpanded(true, nil, 314)

		task.delay(duration, function()
			if islandAlertToken == myAlertTok then
				islandState.alertActive = false
				SetIslandExpanded(false)
				RefreshIslandIdle()
			end
		end)
	end

	local function OnFeatureToggled(featureName, isEnabled)
		local list = islandState.activeFeatures
		for i = #list, 1, -1 do
			if list[i] == featureName then
				table.remove(list, i)
			end
		end
		if isEnabled then
			table.insert(list, featureName)
		end
		if onboardingDone then
			local statusMsg = isEnabled
				and ((currentLang == "vi") and ("Đã bật • " .. tostring(#list) .. " chức năng đang chạy") or ("Enabled • " .. tostring(#list) .. " active"))
				or ((currentLang == "vi") and "Đã tắt chức năng" or "Disabled")
			PushIslandAlert(featureName, statusMsg, 2.0, isEnabled and "ON" or "OFF")
		else
			RefreshIslandIdle()
		end
	end

	activeIslandNotifyFn = PushIslandAlert

	islandBtn.MouseButton1Click:Connect(function()
		if islandState.alertActive then
			islandAlertToken += 1
			islandState.alertActive = false
			SetIslandExpanded(false)
			RefreshIslandIdle()
		else
			RefreshIslandIdle()
			SetIslandExpanded(not islandExpanded, not islandExpanded and 4 or nil)
		end
	end)

	-- Gentle pulsing dot for Dynamic Island (High-End mode only)
	task.spawn(function()
		while islandBtn and islandBtn.Parent do
			if islandBtn.Visible and perfMode == "high" then
				Tween(islandDot, 0.6, { BackgroundTransparency = 0.65 }, Enum.EasingStyle.Sine)
				task.wait(0.65)
				Tween(islandDot, 0.6, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine)
				task.wait(0.65)
			else
				islandDot.BackgroundTransparency = 0
				task.wait(0.8)
			end
		end
	end)

	-- ========================================================================
	-- MAIN WINDOW (560x340, #0A0B0D -> #111318 Carbon Black, 16px Radius, Mobile Safe Scaling)
	-- ========================================================================
	local BASE_W, BASE_H = 560, 340

	local mainFrame = Create("Frame", {
		Name = "MainWindow",
		Size = UDim2.fromOffset(BASE_W, BASE_H),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 22),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		Parent = screenGui,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 16) }),
		Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1.2 }),
		Create("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.BgDeep),
				ColorSequenceKeypoint.new(1, Theme.BgWindow),
			}),
			Rotation = 135,
		}),
	})
	activeMainFrame = mainFrame
	isVisible = false

	local uiScale = Create("UIScale", { Scale = 1, Parent = mainFrame })
	activeMainScale = uiScale
	activeBaseSafeScale = 1
	local function UpdateSafeLayout()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local topSafe = math.max(GuiService:GetGuiInset().Y, 46) + 12
		local availW = math.max(280, vp.X - 28)
		local availH = math.max(210, vp.Y - topSafe - 16)
		local s = math.clamp(math.min(1, availW / BASE_W, availH / BASE_H), 0.62, 1)
		activeBaseSafeScale = s
		activeSafeCenterPos = UDim2.new(0.5, 0, 0, math.floor(topSafe + availH * 0.5))
		if isVisible then
			uiScale.Scale = s
			mainFrame.Position = activeSafeCenterPos
		end
	end
	UpdateSafeLayout()
	if workspace.CurrentCamera then
		TrackConn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateSafeLayout))
	end

	-- ========================================================================
	-- TOP BAR (44px: LogoDF | 3 App Tabs | Enlarged Minimize Hitbox)
	-- ========================================================================
	local topBar = Create("Frame", {
		Name = "TopBar",
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Theme.BgDeep,
		BorderSizePixel = 0,
		Parent = mainFrame,
	}, {
		Create("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.new(0, 0, 1, -1),
			BackgroundColor3 = Theme.BorderMain,
			BorderSizePixel = 0,
		}),
	})
	MakeDraggable(topBar, mainFrame)

	-- Top-left small LogoDF next to DUALFATE title
	local topLogoImg = Create("ImageLabel", {
		Name = "HeaderLogoDF",
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(0, 10, 0.5, -14),
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		Parent = topBar,
	})

	Create("TextLabel", {
		Size = UDim2.fromOffset(92, 22),
		Position = UDim2.new(0, 44, 0.5, -11),
		BackgroundTransparency = 1,
		Text = "DUALFATE",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Theme.SilverBright,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = topBar,
	})

	-- 4 Horizontal App Navigation Tabs (HOME | FEATURES | SETTINGS | INFO)
	local navHolder = Create("Frame", {
		Size = UDim2.fromOffset(316, 44),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 14, 0, 0),
		BackgroundTransparency = 1,
		Parent = topBar,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
	})

	-- Enlarged Minimize Hitbox (36x34) for effortless Mobile tapping
	local minBtn = Create("TextButton", {
		Name = "MinimizeBtn",
		Size = UDim2.fromOffset(36, 34),
		Position = UDim2.new(1, -42, 0.5, -17),
		BackgroundColor3 = Theme.BgCard,
		Text = "",
		AutoButtonColor = false,
		Parent = topBar,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
		Create("ImageLabel", {
			Size = UDim2.fromOffset(16, 16),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = Icons.Minimize,
			ImageColor3 = Theme.Silver,
		}),
	})
	AttachTapBounce(minBtn, minBtn:FindFirstChildOfClass("UIStroke"))
	minBtn.MouseButton1Click:Connect(function()
		SetMenuVisible(false)
	end)

	-- Floating Toggle ImageButton (ASSETS.LogoDF + Draggable + Edge Snapping)
	local floatBtn = Create("ImageButton", {
		Name = "FloatingToggle",
		Size = UDim2.fromOffset(48, 48),
		Position = UDim2.new(0, 12, 0.36, 0),
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		AutoButtonColor = false,
		ZIndex = 60,
		Parent = screenGui,
	})
	activeFloatBtn = floatBtn

	task.spawn(function()
		local dfImg = ResolveNamedAsset("LogoDF")
		if dfImg == "" then dfImg = logoAsset end
		if dfImg ~= "" then
			if floatBtn and floatBtn.Parent then floatBtn.Image = dfImg end
			if topLogoImg and topLogoImg.Parent then topLogoImg.Image = dfImg end
		end
	end)

	local floatScale = Create("UIScale", { Name = "FloatBounceScale", Scale = 1, Parent = floatBtn })
	local floatBounceToken = 0
	TrackConn(floatBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			floatBounceToken += 1
			PlayTween(floatScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.88 })
		end
	end))
	TrackConn(floatBtn.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			floatBounceToken += 1
			local myTok = floatBounceToken
			if perfMode == "high" then
				PlayTween(floatScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.06 })
				task.delay(0.095, function()
					if floatBounceToken == myTok and floatScale and floatScale.Parent then
						PlayTween(floatScale, AnimPresets.MicroTap, { Scale = 1 })
					end
				end)
			else
				PlayTween(floatScale, AnimPresets.LowEnd, { Scale = 1 })
			end
		end
	end))

	-- Edge Snapping: snaps FloatingToggle cleanly to nearest left/right edge so it never covers Mobile HUD
	local function SnapFloatToEdge()
		local cam = workspace.CurrentCamera
		if not cam or not floatBtn or not floatBtn.Parent then return end
		local vp = cam.ViewportSize
		local absPos = floatBtn.AbsolutePosition
		local sz = floatBtn.AbsoluteSize
		local centerX = absPos.X + sz.X * 0.5
		local targetX = (centerX < vp.X * 0.5) and 10 or math.max(10, vp.X - sz.X - 10)
		local targetY = math.clamp(absPos.Y, 54, math.max(60, vp.Y - sz.Y - 115))
		PlayTween(floatBtn, AnimPresets.BounceOpen, { Position = UDim2.fromOffset(math.floor(targetX), math.floor(targetY)) })
	end

	MakeDraggable(floatBtn, floatBtn, function()
		Library.ToggleUI()
	end, SnapFloatToEdge)

	TrackConn(UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.RightControl then
			Library.ToggleUI()
		end
	end))

	-- ========================================================================
	-- BODY PAGES CONTAINER (Page 1: HOME, Page 2: FEATURES, Page 3: INFO)
	-- ========================================================================
	local body = Create("Frame", {
		Name = "Body",
		Size = UDim2.new(1, 0, 1, -44),
		Position = UDim2.fromOffset(0, 44),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = mainFrame,
	})

	local homePage = Create("ScrollingFrame", {
		Name = "HomePage",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = true,
		Parent = body,
	}, {
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 14),
		}),
	})

	local featuresPage = Create("Frame", {
		Name = "FeaturesPage",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Visible = false,
		Parent = body,
	})

	local infoPage = Create("ScrollingFrame", {
		Name = "InfoPage",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		Visible = false,
		Parent = body,
	}, {
		Create("UIGridLayout", {
			CellSize = UDim2.new(0.485, 0, 0, 52),
			CellPadding = UDim2.new(0.03, 0, 0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 16),
		}),
	})

	-- 4 Horizontal App Navigation Tabs (HOME | FEATURES | SETTINGS | INFO)
	local navPages = {
		{ id = "HOME", key = "HOME", frame = homePage, idx = 1 },
		{ id = "FEATURES", key = "FEATURES", frame = featuresPage, idx = 2 },
		{ id = "SETTINGS", key = "Setting", frame = featuresPage, idx = 3 },
		{ id = "INFO", key = "INFO", frame = infoPage, idx = 4 },
	}
	local navButtons = {}
	local activeTopNav = "HOME"

	local navIndicator = Create("Frame", {
		Name = "NavSlidingUnderline",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 14 - 117, 1, -2),
		Size = UDim2.fromOffset(56, 2),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = topBar,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local function SwitchTopNav(targetId)
		local changed = (activeTopNav ~= targetId)
		activeTopNav = targetId
		for _, entry in ipairs(navPages) do
			local isAct = (entry.id == targetId)
			if entry.id ~= "SETTINGS" then
				entry.frame.Visible = (entry.id == targetId) or (targetId == "SETTINGS" and entry.id == "FEATURES")
			end
			local nb = navButtons[entry.id]
			if nb then
				Tween(nb.label, 0.16, { TextColor3 = isAct and Theme.TextPrimary or Theme.TextMuted })
			end
			if isAct then
				local targetX = 14 + (entry.idx - 2.5) * 78
				PlayTween(navIndicator, AnimPresets.PageTransition, { Position = UDim2.new(0.5, math.floor(targetX), 1, -2) })
				if changed then
					if entry.id == "SETTINGS" then
						-- Jump directly to the real Setting category (preserves all config keys & callbacks)
						for _, cat in ipairs(categories) do
							if cat._name == "Setting" then
								activeCategory = cat
								for _, c in ipairs(categories) do
									for _, sec in ipairs(c._sections) do
										if sec._pillBtn then sec._pillBtn.Visible = (c == cat) end
										if sec._page then sec._page.Visible = false end
									end
								end
								gridView.Visible = false
								detailView.Visible = true
								if perfMode == "high" and not reducedMotion then
									detailView.Position = UDim2.new(0.14, 0, 0, 0)
									PlayTween(detailView, AnimPresets.PageTransition, { Position = UDim2.fromScale(0, 0) })
								else
									detailView.Position = UDim2.fromScale(0, 0)
								end
								local pickSec = cat._activeSection or cat._sections[1]
								if pickSec then cat:_selectSection(pickSec) end
								break
							end
						end
					elseif entry.id == "FEATURES" and gridView and gridView.Visible and gridScroll then
						CascadeChildren(gridScroll)
					elseif entry.id == "INFO" then
						CascadeChildren(infoPage)
					end
				end
			end
		end
	end

	for _, entry in ipairs(navPages) do
		local btn = Create("TextButton", {
			Size = UDim2.fromOffset(72, 42),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Parent = navHolder,
		})
		local lbl = Create("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = entry.key,
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = Theme.TextMuted,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = btn,
		})
		BindText(lbl, entry.key)

		btn.MouseButton1Click:Connect(function()
			SwitchTopNav(entry.id)
		end)
		navButtons[entry.id] = { btn = btn, label = lbl }
	end
	SwitchTopNav("HOME")

	-- ========================================================================
	-- PAGE 1: HOME DASHBOARD (CockpitBG + Hypercar Hero Card + Live Telemetry)
	-- ========================================================================
	local banner = Create("Frame", {
		Name = "DashboardBanner",
		Size = UDim2.new(1, 0, 0, 118),
		BackgroundColor3 = Theme.BgDeep,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = homePage,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 12) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1.2, Transparency = 0.35 }),
	})

	-- CockpitBG full hero background (ScaleType = Crop, ImageTransparency = 0.2)
	local cockpitBgImg = Create("ImageLabel", {
		Name = "CockpitBG",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = "",
		ImageTransparency = 0.2,
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 1,
		Parent = banner,
	}, { Create("UICorner", { CornerRadius = UDim.new(0, 12) }) })

	-- Left-side darkening gradient overlay so player avatar & white text stay razor sharp
	Create("Frame", {
		Name = "LeftReadabilityGrad",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(10, 11, 13),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = banner,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 12) }),
		Create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.08),
				NumberSequenceKeypoint.new(0.45, 0.22),
				NumberSequenceKeypoint.new(0.75, 0.68),
				NumberSequenceKeypoint.new(1, 0.92),
			}),
		}),
	})

	-- Hypercar positioned on right half facing inward toward player info
	local heroCar = Create("ImageLabel", {
		Name = "HeroHypercar",
		Size = UDim2.new(0.56, 0, 0.92, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1.02, 0, 0.55, 0),
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 3,
		Parent = banner,
	}, {
		-- Subtle bottom fade so lower tires blend seamlessly into carbon cockpit floor
		Create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.78, 0),
				NumberSequenceKeypoint.new(1, 0.38),
			}),
		}),
	})

	task.spawn(function()
		local bgAsset = ResolveNamedAsset("CockpitBG")
		if bgAsset ~= "" and cockpitBgImg and cockpitBgImg.Parent then
			cockpitBgImg.Image = bgAsset
		end
		local carAsset = ResolveNamedAsset("Hypercar")
		if carAsset ~= "" and heroCar and heroCar.Parent then
			heroCar.Image = carAsset
		end
	end)

	-- Subtle High-End idling float on Hero Hypercar (paused completely when menu is closed or Reduced Motion)
	TrackConn(RunService.RenderStepped:Connect(function()
		if perfMode == "high" and not reducedMotion and isVisible and heroCar and heroCar.Parent then
			local t = os.clock()
			heroCar.Position = UDim2.new(1.02, 0, 0.55, math.sin(t * 2.4) * 2.2)
		end
	end))

	local dashAvatar = Create("ImageLabel", {
		Size = UDim2.fromOffset(58, 58),
		Position = UDim2.new(0, 14, 0.5, -29),
		BackgroundColor3 = Theme.BgDeep,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = banner,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1.6, Transparency = 0.15 }),
	})
	task.spawn(function()
		pcall(function()
			local thumb = Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
			if thumb and dashAvatar and dashAvatar.Parent then dashAvatar.Image = thumb end
		end)
	end)

	local function ReadPlayerLevel()
		local ok, lv = pcall(function()
			local data = LocalPlayer:FindFirstChild("Data")
			local lvObj = data and data:FindFirstChild("Level")
			return lvObj and tonumber(lvObj.Value) or nil
		end)
		return (ok and lv) and ("Lv. " .. tostring(lv)) or "Lv. --"
	end

	local profileNameLbl = Create("TextLabel", {
		Size = UDim2.new(0.54, -20, 0, 20),
		Position = UDim2.fromOffset(82, 12),
		BackgroundTransparency = 1,
		Text = LocalPlayer.DisplayName .. "  •  " .. ReadPlayerLevel(),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
		Parent = banner,
	})

	-- Live Level listener (updates Profile header automatically on level up)
	task.spawn(function()
		pcall(function()
			local data = LocalPlayer:WaitForChild("Data", 8)
			local lvObj = data and data:WaitForChild("Level", 8)
			if lvObj and profileNameLbl and profileNameLbl.Parent then
				profileNameLbl.Text = LocalPlayer.DisplayName .. "  •  Lv. " .. tostring(lvObj.Value)
				TrackConn(lvObj.Changed:Connect(function(newVal)
					if profileNameLbl and profileNameLbl.Parent then
						profileNameLbl.Text = LocalPlayer.DisplayName .. "  •  Lv. " .. tostring(newVal)
					end
				end))
			end
		end)
	end)

	Create("TextLabel", {
		Size = UDim2.new(0.52, -20, 0, 13),
		Position = UDim2.fromOffset(82, 32),
		BackgroundTransparency = 1,
		Text = "@" .. tostring(LocalPlayer.Name),
		Font = Enum.Font.GothamMedium,
		TextSize = 9,
		TextColor3 = Theme.TextSecondary,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
		Parent = banner,
	})

	local isSea1 = (game.PlaceId == 2753915549 or game.PlaceId == 85211729168715)
	local isSea2 = (game.PlaceId == 4442272183 or game.PlaceId == 79091703265657)
	local seaShort = isSea1 and "Sea 1" or (isSea2 and "Sea 2" or "Sea 3")
	local seaName = isSea1 and "First Sea Ready"
		or isSea2 and "Game: Blox Fruits (Sea 2)"
		or "Game: Blox Fruits (Sea 3)"

	local seaBadge = Create("TextLabel", {
		Size = UDim2.fromOffset(156, 19),
		Position = UDim2.fromOffset(82, 48),
		BackgroundColor3 = Theme.AccentDeep,
		Text = T(seaName),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = Theme.AccentNeon,
		ZIndex = 4,
		Parent = banner,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.3 }),
	})
	BindText(seaBadge, seaName)

	-- Live Telemetry (FPS • Ping • Sea)
	local telemetryLbl = Create("TextLabel", {
		Name = "LiveTelemetry",
		Size = UDim2.new(0.55, -20, 0, 15),
		Position = UDim2.fromOffset(82, 72),
		BackgroundTransparency = 1,
		Text = string.format("FPS: --  •  Ping: --ms  •  %s", seaShort),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
		Parent = banner,
	})

	local perfBadge = Create("TextLabel", {
		Size = UDim2.fromOffset(195, 14),
		Position = UDim2.fromOffset(82, 91),
		BackgroundTransparency = 1,
		Text = "DUALFATE • Z SERIES",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Theme.AccentNeon,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
		Parent = banner,
	})

	-- Live FPS & Ping Telemetry updater (1s cadence; zero work when Hub is closed)
	local fpsFrames, fpsLast = 0, os.clock()
	TrackConn(RunService.RenderStepped:Connect(function()
		if not isVisible then return end
		fpsFrames += 1
		local now = os.clock()
		if now - fpsLast >= 1 then
			local fps = math.floor(fpsFrames / (now - fpsLast) + 0.5)
			fpsFrames = 0
			fpsLast = now
			local ping = 0
			pcall(function()
				ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
			end)
			if telemetryLbl and telemetryLbl.Parent then
				telemetryLbl.Text = string.format("FPS: %d  •  Ping: %dms  •  %s", fps, ping, seaShort)
			end
		end
	end))

	local quickTitle = Create("TextLabel", {
		Size = UDim2.new(0.6, 0, 0, 22),
		Position = UDim2.fromOffset(0, 126),
		BackgroundTransparency = 1,
		Text = "Quick Access",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Theme.AccentNeon,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = homePage,
	})
	BindText(quickTitle, "Quick Access")

	-- Compact Reduced Motion Toggle Pill on Dashboard
	local rmStroke = Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 })
	local rmPill = Create("TextButton", {
		Name = "ReducedMotionPill",
		Size = UDim2.fromOffset(124, 20),
		Position = UDim2.new(1, -124, 0, 127),
		BackgroundColor3 = Theme.BgCard,
		Text = "Motion: Full",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Theme.TextSecondary,
		AutoButtonColor = false,
		Parent = homePage,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		rmStroke,
	})
	AttachTapBounce(rmPill, rmStroke, function() return reducedMotion and Theme.Accent or Theme.BorderMain end)
	rmPill.MouseButton1Click:Connect(function()
		Library:SetReducedMotion(not reducedMotion)
		rmPill.Text = reducedMotion and "Motion: Reduced" or "Motion: Full"
		rmPill.TextColor3 = reducedMotion and Theme.AccentNeon or Theme.TextSecondary
		rmStroke.Color = reducedMotion and Theme.Accent or Theme.BorderMain
	end)

	local quickGrid = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 118),
		Position = UDim2.fromOffset(0, 152),
		BackgroundTransparency = 1,
		Parent = homePage,
	}, {
		Create("UIGridLayout", {
			CellSize = UDim2.new(0.49, -2, 0, 36),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	-- ========================================================================
	-- PAGE 2: FEATURES (Global Search + 3-Col Category Grid + Slide-In Sub-Pages)
	-- ========================================================================
	local gridView = Create("Frame", {
		Name = "GridView",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		Parent = featuresPage,
	})

	local searchBar = Create("Frame", {
		Name = "GlobalSearch",
		Size = UDim2.new(1, -28, 0, 34),
		Position = UDim2.fromOffset(14, 10),
		BackgroundColor3 = Theme.BgCard,
		BorderSizePixel = 0,
		Parent = gridView,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
		Create("ImageLabel", {
			Size = UDim2.fromOffset(15, 15),
			Position = UDim2.new(0, 12, 0.5, -7),
			BackgroundTransparency = 1,
			Image = Icons.Search,
			ImageColor3 = Theme.Accent,
		}),
	})
	local searchInput = Create("TextBox", {
		Size = UDim2.new(1, -42, 1, 0),
		Position = UDim2.fromOffset(34, 0),
		BackgroundTransparency = 1,
		Text = "",
		PlaceholderText = T("Search features..."),
		PlaceholderColor3 = Theme.TextMuted,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = searchBar,
	})
	BindPlaceholder(searchInput, "Search features...")

	local gridScroll = Create("ScrollingFrame", {
		Name = "CategoryGrid",
		Size = UDim2.new(1, 0, 1, -52),
		Position = UDim2.fromOffset(0, 52),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = gridView,
	}, {
		Create("UIGridLayout", {
			CellSize = UDim2.new(0.32, 0, 0, 74),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 2),
			PaddingBottom = UDim.new(0, 18),
		}),
	})

	-- Sub-Page Container (Strictly hides GridView to prevent any UI bleed-through)
	local detailView = Create("Frame", {
		Name = "DetailView",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Visible = false,
		Parent = featuresPage,
	})

	-- Single compact 32px row combining [< Quay lại] + horizontal Sub-Tabs
	local detailTopRow = Create("Frame", {
		Name = "DetailTopRow",
		Size = UDim2.new(1, -28, 0, 32),
		Position = UDim2.fromOffset(14, 8),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = detailView,
	})

	local backBtn = Create("TextButton", {
		Size = UDim2.fromOffset(82, 28),
		Position = UDim2.fromOffset(0, 2),
		BackgroundColor3 = Theme.BgCard,
		Text = "",
		AutoButtonColor = false,
		Parent = detailTopRow,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
		Create("ImageLabel", {
			Size = UDim2.fromOffset(13, 13),
			Position = UDim2.new(0, 7, 0.5, -6),
			BackgroundTransparency = 1,
			Image = Icons.ChevronLeft,
			ImageColor3 = Theme.AccentNeon,
		}),
	})
	local backLbl = Create("TextLabel", {
		Size = UDim2.new(1, -24, 1, 0),
		Position = UDim2.fromOffset(22, 0),
		BackgroundTransparency = 1,
		Text = "Back",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Theme.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = backBtn,
	})
	BindText(backLbl, "Back")

	local subTabsBar = Create("ScrollingFrame", {
		Name = "SubTabsBar",
		Size = UDim2.new(1, -90, 0, 30),
		Position = UDim2.fromOffset(90, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		Parent = detailTopRow,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
	})

	local subPagesHolder = Create("Frame", {
		Name = "SubPagesHolder",
		Size = UDim2.new(1, 0, 1, -46),
		Position = UDim2.fromOffset(0, 46),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = detailView,
	})

	local activeDropdownCloseFn = nil
	local function CloseActiveDropdown()
		if activeDropdownCloseFn then
			pcall(activeDropdownCloseFn)
			activeDropdownCloseFn = nil
		end
	end

	local categories = {}
	local activeCategory = nil
	local quickAccessSet = {
		["Auto Secret"] = true,
		["Farming"] = true,
		["Quest And Item"] = true,
		["Sea Event"] = true,
		["Setting"] = true,
		["Fruit And Raid"] = true,
	}

	local function CloseCategoryDetail()
		CloseActiveDropdown()
		activeCategory = nil
		detailView.Visible = false
		gridView.Visible = true
		if perfMode == "high" then
			gridView.Position = UDim2.new(-0.14, 0, 0, 0)
			PlayTween(gridView, AnimPresets.SlidePage, { Position = UDim2.fromScale(0, 0) })
			CascadeChildren(gridScroll)
		else
			gridView.Position = UDim2.fromScale(0, 0)
		end
	end

	AttachTapBounce(backBtn, backBtn:FindFirstChildOfClass("UIStroke"))
	backBtn.MouseButton1Click:Connect(CloseCategoryDetail)

	local function OpenCategoryDetail(catObj, targetSec)
		CloseActiveDropdown()
		if catObj._isInfoTab then
			SwitchTopNav("INFO")
			return
		end
		SwitchTopNav("FEATURES")
		activeCategory = catObj

		-- Hide all sub-tab pills and sub-pages from other categories
		for _, c in ipairs(categories) do
			for _, sec in ipairs(c._sections) do
				if sec._pillBtn then sec._pillBtn.Visible = (c == catObj) end
				if sec._page then sec._page.Visible = false end
			end
		end

		-- Strictly hide GridView so it never bleeds through behind DetailView
		gridView.Visible = false
		detailView.Visible = true
		if perfMode == "high" then
			detailView.Position = UDim2.new(0.14, 0, 0, 0)
			PlayTween(detailView, AnimPresets.SlidePage, { Position = UDim2.fromScale(0, 0) })
		else
			detailView.Position = UDim2.fromScale(0, 0)
		end

		local pickSec = targetSec or catObj._activeSection or catObj._sections[1]
		if pickSec then
			catObj:_selectSection(pickSec)
		end
	end

	-- Deep Smart Search Results Panel (shows direct interactive Toggles & jump links)
	local searchResultsScroll = Create("ScrollingFrame", {
		Name = "DeepSearchResults",
		Size = UDim2.new(1, -28, 1, -56),
		Position = UDim2.fromOffset(14, 50),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		Visible = false,
		Parent = gridView,
	}, {
		Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}),
		Create("UIPadding", { PaddingBottom = UDim.new(0, 12) }),
	})

	-- Global Deep Smart Search across Categories, Sub-Tabs & Direct Interactive Controls
	searchInput:GetPropertyChangedSignal("Text"):Connect(function()
		local q = string.lower((searchInput.Text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
		if q == "" then
			searchResultsScroll.Visible = false
			gridScroll.Visible = true
			for _, cat in ipairs(categories) do
				if cat._gridCard then cat._gridCard.Visible = true end
			end
			return
		end

		gridScroll.Visible = false
		searchResultsScroll.Visible = true
		for _, ch in ipairs(searchResultsScroll:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end

		local resultCount = 0
		for _, cat in ipairs(categories) do
			if not cat._isInfoTab then
				for _, sec in ipairs(cat._sections) do
					for _, item in ipairs(sec._items) do
						if resultCount >= 24 then break end
						local st = item.SearchText or ""
						local trSt = T(st)
						if st ~= "" and (
							string.find(string.lower(st), q, 1, true)
							or string.find(string.lower(trSt), q, 1, true)
							or string.find(string.lower(cat._name), q, 1, true)
							or string.find(string.lower(T(cat._name)), q, 1, true)
						) then
							resultCount += 1
							local meta = item.Meta
							if meta and meta.Kind == "Toggle" and meta.ToggleObj then
								local tObj = meta.ToggleObj
								local rStroke = Create("UIStroke", { Color = tObj.Value and Theme.Accent or Theme.BorderMain, Thickness = 1 })
								local rBtn = Create("TextButton", {
									Size = UDim2.new(1, 0, 0, 38),
									BackgroundColor3 = Theme.BgCard,
									Text = "",
									AutoButtonColor = false,
									LayoutOrder = resultCount,
									Parent = searchResultsScroll,
								}, {
									Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
									rStroke,
								})
								Create("TextLabel", {
									Size = UDim2.new(1, -66, 0, 16),
									Position = UDim2.fromOffset(10, 4),
									BackgroundTransparency = 1,
									Text = trSt,
									Font = Enum.Font.GothamBold,
									TextSize = 11,
									TextColor3 = Theme.SilverBright,
									TextXAlignment = Enum.TextXAlignment.Left,
									TextTruncate = Enum.TextTruncate.AtEnd,
									Parent = rBtn,
								})
								Create("TextLabel", {
									Size = UDim2.new(1, -66, 0, 13),
									Position = UDim2.fromOffset(10, 20),
									BackgroundTransparency = 1,
									Text = T(cat._name) .. " › " .. T(sec._title),
									Font = Enum.Font.GothamMedium,
									TextSize = 9,
									TextColor3 = Theme.TextMuted,
									TextXAlignment = Enum.TextXAlignment.Left,
									TextTruncate = Enum.TextTruncate.AtEnd,
									Parent = rBtn,
								})
								local sTrack = Create("Frame", {
									Size = UDim2.fromOffset(36, 18),
									Position = UDim2.new(1, -46, 0.5, -9),
									BackgroundColor3 = tObj.Value and Theme.Accent or Theme.ToggleOff,
									BorderSizePixel = 0,
									Parent = rBtn,
								}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
								local sKnob = Create("Frame", {
									Size = UDim2.fromOffset(12, 12),
									Position = tObj.Value and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6),
									BackgroundColor3 = Theme.Knob,
									BorderSizePixel = 0,
									Parent = sTrack,
								}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
								AttachTapBounce(rBtn, rStroke, function() return tObj.Value and Theme.Accent or Theme.BorderMain end)
								rBtn.MouseButton1Click:Connect(function()
									local nv = not tObj.Value
									tObj:SetValue(nv)
									PlayTween(sTrack, AnimPresets.MicroTap, { BackgroundColor3 = nv and Theme.Accent or Theme.ToggleOff })
									PlayTween(sKnob, AnimPresets.MicroTap, { Position = nv and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6) })
									Tween(rStroke, 0.14, { Color = nv and Theme.Accent or Theme.BorderMain })
									if OnFeatureToggled then OnFeatureToggled(st, nv) end
								end)
							else
								local rStroke = Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 })
								local rBtn = Create("TextButton", {
									Size = UDim2.new(1, 0, 0, 36),
									BackgroundColor3 = Theme.BgCard,
									Text = "",
									AutoButtonColor = false,
									LayoutOrder = resultCount,
									Parent = searchResultsScroll,
								}, {
									Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
									rStroke,
								})
								Create("TextLabel", {
									Size = UDim2.new(1, -38, 0, 16),
									Position = UDim2.fromOffset(10, 4),
									BackgroundTransparency = 1,
									Text = trSt,
									Font = Enum.Font.GothamBold,
									TextSize = 11,
									TextColor3 = Theme.TextPrimary,
									TextXAlignment = Enum.TextXAlignment.Left,
									TextTruncate = Enum.TextTruncate.AtEnd,
									Parent = rBtn,
								})
								Create("TextLabel", {
									Size = UDim2.new(1, -38, 0, 12),
									Position = UDim2.fromOffset(10, 20),
									BackgroundTransparency = 1,
									Text = T(cat._name) .. " › " .. T(sec._title),
									Font = Enum.Font.GothamMedium,
									TextSize = 9,
									TextColor3 = Theme.TextMuted,
									TextXAlignment = Enum.TextXAlignment.Left,
									TextTruncate = Enum.TextTruncate.AtEnd,
									Parent = rBtn,
								})
								Create("ImageLabel", {
									Size = UDim2.fromOffset(13, 13),
									Position = UDim2.new(1, -22, 0.5, -6),
									BackgroundTransparency = 1,
									Image = Icons.ArrowRight,
									ImageColor3 = Theme.Accent,
									Parent = rBtn,
								})
								AttachTapBounce(rBtn, rStroke)
								rBtn.MouseButton1Click:Connect(function()
									searchInput.Text = ""
									OpenCategoryDetail(cat, sec)
								end)
							end
						end
					end
					if resultCount >= 24 then break end
				end
			end
			if resultCount >= 24 then break end
		end

		if resultCount == 0 then
			Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 36),
				BackgroundTransparency = 1,
				Text = (currentLang == "vi") and "Không tìm thấy tính năng phù hợp..." or "No matching features found...",
				Font = Enum.Font.GothamMedium,
				TextSize = 11,
				TextColor3 = Theme.TextMuted,
				Parent = searchResultsScroll,
			})
		end
	end)

	-- ========================================================================
	-- BUILD REUSABLE CONTROLS INSIDE ANY CONTAINER (Section / SubTab / Info)
	-- ========================================================================
	local function AttachControlMethods(Section, itemsHolder)
		local function RegisterItem(frame, searchText, meta)
			table.insert(Section._items, { Frame = frame, SearchText = searchText or "", Meta = meta })
		end

		function Section:CreateLabel(arg1, arg2)
			local text = (type(arg1) == "table" and tostring(arg1.Text or ""))
				or (type(arg2) == "table" and tostring(arg2.Text or arg1 or ""))
				or tostring(arg1 or "")

			local row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.BgCard,
				BorderSizePixel = 0,
				Parent = itemsHolder,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1, Transparency = 0.35 }),
				Create("UIPadding", {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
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

			return {
				SetText = function(_, newText)
					lbl.Text = T(tostring(newText or ""))
				end,
			}
		end
		Section.AddLabel = Section.CreateLabel

		function Section:CreateProgressBar(opts)
			opts = opts or {}
			local titleText = tostring(opts.Text or "Progress: 0 / 40 (0%)")
			local badgeText = tostring(opts.Badge or "Queue: 0")
			local initialRatio = math.clamp(tonumber(opts.Ratio) or 0, 0, 1)

			local container = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 48),
				BackgroundColor3 = Theme.BgCard,
				BorderSizePixel = 0,
				Parent = itemsHolder,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
			})

			local titleLbl = Create("TextLabel", {
				Size = UDim2.new(1, -86, 0, 18),
				Position = UDim2.fromOffset(10, 6),
				BackgroundTransparency = 1,
				Text = T(titleText),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = Theme.TextPrimary,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = container,
			})

			local badge = Create("TextLabel", {
				Size = UDim2.fromOffset(70, 18),
				Position = UDim2.new(1, -78, 0, 6),
				BackgroundColor3 = Theme.AccentDeep,
				Text = T(badgeText),
				Font = Enum.Font.GothamBold,
				TextSize = 10,
				TextColor3 = Theme.AccentNeon,
				Parent = container,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.4 }),
			})

			local track = Create("Frame", {
				Size = UDim2.new(1, -20, 0, 7),
				Position = UDim2.fromOffset(10, 32),
				BackgroundColor3 = Theme.BgInput,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Parent = container,
			}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

			local fill = Create("Frame", {
				Size = UDim2.fromScale(initialRatio, 1),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderSizePixel = 0,
				Parent = track,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Create("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Theme.Accent),
						ColorSequenceKeypoint.new(1, Theme.Silver),
					}),
				}),
			})

			RegisterItem(container, titleText)

			return {
				SetProgress = function(_, current, maxVal, customTitle, customBadge)
					local m = math.max(1, tonumber(maxVal) or 1)
					local c = math.clamp(tonumber(current) or 0, 0, m)
					local ratio = c / m
					local pct = math.floor(ratio * 100 + 0.5)
					titleLbl.Text = T(customTitle or string.format("Progress: %02d / %d (%d%%)", c, m, pct))
					if customBadge ~= nil then badge.Text = T(tostring(customBadge)) end
					Tween(fill, 0.28, { Size = UDim2.fromScale(ratio, 1) })
				end,
			}
		end

		function Section:CreateIslandQuestPicker(opts)
			opts = opts or {}
			local onToggleQuest = opts.OnToggleQuest
			local onToggleIsland = opts.OnToggleIsland
			local onSelectAll = opts.OnSelectAll
			local onClearAll = opts.OnClearAll

			local root = Create("Frame", {
				Name = "IslandQuestPicker",
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Parent = itemsHolder,
			}, {
				Create("UIListLayout", {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 8),
				}),
			})

			-- Top Summary & Quick Action Bar
			local topBarCard = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 62),
				BackgroundColor3 = Theme.BgCard,
				BorderSizePixel = 0,
				LayoutOrder = 1,
				Parent = root,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
			})

			local summaryLbl = Create("TextLabel", {
				Size = UDim2.new(1, -20, 0, 18),
				Position = UDim2.fromOffset(10, 6),
				BackgroundTransparency = 1,
				Text = "Đang tải danh sách đảo & nhiệm vụ...",
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = Theme.SilverBright,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = topBarCard,
			})

			local actionsRow = Create("Frame", {
				Size = UDim2.new(1, -20, 0, 26),
				Position = UDim2.fromOffset(10, 29),
				BackgroundTransparency = 1,
				Parent = topBarCard,
			}, {
				Create("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = UDim.new(0, 6),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			})

			local function MakeActionBtn(txt, isAccent, order, onClick)
				local bStroke = Create("UIStroke", {
					Color = isAccent and Theme.Accent or Theme.BorderMain,
					Thickness = 1,
					Transparency = isAccent and 0.25 or 0,
				})
				local b = Create("TextButton", {
					Size = UDim2.new(0.49, -2, 1, 0),
					BackgroundColor3 = isAccent and Theme.AccentDeep or Theme.BgElement,
					Text = txt,
					Font = Enum.Font.GothamBold,
					TextSize = 10,
					TextColor3 = isAccent and Theme.SilverBright or Theme.TextSecondary,
					AutoButtonColor = false,
					LayoutOrder = order,
					Parent = actionsRow,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
					bStroke,
				})
				AttachTapBounce(b, bStroke, function() return isAccent and Theme.Accent or Theme.BorderMain end)
				b.MouseButton1Click:Connect(function()
					if onClick then onClick() end
				end)
				return b
			end

			MakeActionBtn("Chọn tất cả chưa xong", true, 1, function()
				if onSelectAll then onSelectAll() end
			end)
			MakeActionBtn("Bỏ chọn tất cả", false, 2, function()
				if onClearAll then onClearAll() end
			end)

			local listHolder = Create("Frame", {
				Name = "IslandList",
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = 2,
				Parent = root,
			}, {
				Create("UIListLayout", {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 8),
				}),
			})

			local lastFingerprint = ""

			local function BuildStarsText(doneCount, totalCount)
				local out = ""
				for i = 1, totalCount do
					out = out .. (i <= doneCount and "★" or "☆")
				end
				return string.format("%s (%d/%d)", out, doneCount, totalCount)
			end

			local function Render(groups)
				if type(groups) ~= "table" then return end

				-- Compute fingerprint to avoid unnecessary UI rebuilds
				local fpParts = {}
				local totalQuests, doneQuests, selectedQuests = 0, 0, 0
				for _, g in ipairs(groups) do
					fpParts[#fpParts + 1] = g.island .. ":" .. tostring(g.doneCount)
					for _, q in ipairs(g.quests or {}) do
						totalQuests += 1
						if q.completed then doneQuests += 1 end
						if q.selected then selectedQuests += 1 end
						fpParts[#fpParts + 1] = (q.completed and "1" or "0") .. (q.selected and "S" or "N")
					end
				end
				local fp = table.concat(fpParts, "|")
				if fp == lastFingerprint then return end
				lastFingerprint = fp

				local remain = math.max(0, totalQuests - doneQuests)
				summaryLbl.Text = string.format(
					"Còn lại: %d/%d nhiệm vụ (Đã ẩn %d xong)  •  Đang chọn: %d",
					remain, totalQuests, doneQuests, selectedQuests
				)

				for _, ch in ipairs(listHolder:GetChildren()) do
					if ch:IsA("GuiObject") then ch:Destroy() end
				end

				local shownIslands = 0
				for idx, g in ipairs(groups) do
					-- Filter only incomplete quests (strictly hide completed quests)
					local pendingQuests = {}
					local allPendingSelected = true
					for _, q in ipairs(g.quests or {}) do
						if not q.completed then
							pendingQuests[#pendingQuests + 1] = q
							if not q.selected then allPendingSelected = false end
						end
					end

					if #pendingQuests > 0 then
						shownIslands += 1
						local card = Create("Frame", {
							Name = "IslandCard_" .. tostring(g.island),
							Size = UDim2.new(1, 0, 0, 0),
							AutomaticSize = Enum.AutomaticSize.Y,
							BackgroundColor3 = Theme.BgCard,
							BorderSizePixel = 0,
							LayoutOrder = idx,
							Parent = listHolder,
						}, {
							Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
							Create("UIStroke", {
								Color = allPendingSelected and Theme.Accent or Theme.BorderMain,
								Thickness = 1,
							}),
							Create("UIPadding", {
								PaddingLeft = UDim.new(0, 10),
								PaddingRight = UDim.new(0, 10),
								PaddingTop = UDim.new(0, 8),
								PaddingBottom = UDim.new(0, 8),
							}),
							Create("UIListLayout", {
								SortOrder = Enum.SortOrder.LayoutOrder,
								Padding = UDim.new(0, 5),
							}),
						})

						-- Island Header Row: Island Name + 3-Star Meter + Select Island Button
						local hdr = Create("Frame", {
							Size = UDim2.new(1, 0, 0, 22),
							BackgroundTransparency = 1,
							LayoutOrder = 1,
							Parent = card,
						})

						Create("TextLabel", {
							Size = UDim2.new(1, -155, 1, 0),
							BackgroundTransparency = 1,
							Text = tostring(g.island),
							Font = Enum.Font.GothamBold,
							TextSize = 12,
							TextColor3 = Theme.SilverBright,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Enum.TextTruncate.AtEnd,
							Parent = hdr,
						})

						Create("TextLabel", {
							Size = UDim2.fromOffset(72, 18),
							Position = UDim2.new(1, -152, 0.5, -9),
							BackgroundTransparency = 1,
							Text = BuildStarsText(g.doneCount or 0, g.totalCount or 3),
							Font = Enum.Font.GothamBold,
							TextSize = 10,
							TextColor3 = Theme.Accent,
							TextXAlignment = Enum.TextXAlignment.Right,
							Parent = hdr,
						})

						local islStroke = Create("UIStroke", {
							Color = allPendingSelected and Theme.Accent or Theme.BorderSoft,
							Thickness = 1,
						})
						local islBtn = Create("TextButton", {
							Size = UDim2.fromOffset(72, 20),
							Position = UDim2.new(1, -72, 0.5, -10),
							BackgroundColor3 = allPendingSelected and Theme.AccentDeep or Theme.BgElement,
							Text = allPendingSelected and "✓ Đã chọn" or "+ Chọn đảo",
							Font = Enum.Font.GothamBold,
							TextSize = 9,
							TextColor3 = allPendingSelected and Theme.SilverBright or Theme.TextSecondary,
							AutoButtonColor = false,
							Parent = hdr,
						}, {
							Create("UICorner", { CornerRadius = UDim.new(0, 5) }),
							islStroke,
						})
						AttachTapBounce(islBtn, islStroke, function()
							return allPendingSelected and Theme.Accent or Theme.BorderSoft
						end)
						islBtn.MouseButton1Click:Connect(function()
							if onToggleIsland then onToggleIsland(g.island, not allPendingSelected) end
						end)

						-- Individual Incomplete Quest Rows (Star 1 / Star 2 / Star 3)
						for qIdx, q in ipairs(pendingQuests) do
							local isSel = q.selected == true
							local qStroke = Create("UIStroke", {
								Color = isSel and Theme.Accent or Theme.BorderMain,
								Thickness = 1,
							})
							local qRow = Create("TextButton", {
								Size = UDim2.new(1, 0, 0, 30),
								BackgroundColor3 = isSel and Theme.AccentDeep or Theme.BgInput,
								Text = "",
								AutoButtonColor = false,
								LayoutOrder = qIdx + 1,
								Parent = card,
							}, {
								Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
								qStroke,
							})

							Create("TextLabel", {
								Size = UDim2.fromOffset(48, 18),
								Position = UDim2.new(0, 7, 0.5, -9),
								BackgroundColor3 = isSel and Theme.Accent or Theme.BgCard,
								Text = "★ Sao " .. tostring(q.starIndex or qIdx),
								Font = Enum.Font.GothamBold,
								TextSize = 9,
								TextColor3 = isSel and Theme.SilverBright or Theme.TextSecondary,
								Parent = qRow,
							}, { Create("UICorner", { CornerRadius = UDim.new(0, 4) }) })

							Create("TextLabel", {
								Size = UDim2.new(1, -90, 1, 0),
								Position = UDim2.fromOffset(62, 0),
								BackgroundTransparency = 1,
								Text = tostring(q.name),
								Font = isSel and Enum.Font.GothamBold or Enum.Font.GothamMedium,
								TextSize = 11,
								TextColor3 = isSel and Theme.SilverBright or Theme.TextPrimary,
								TextXAlignment = Enum.TextXAlignment.Left,
								TextTruncate = Enum.TextTruncate.AtEnd,
								Parent = qRow,
							})

							local chk = Create("Frame", {
								Size = UDim2.fromOffset(16, 16),
								Position = UDim2.new(1, -24, 0.5, -8),
								BackgroundColor3 = isSel and Theme.Accent or Theme.ToggleOff,
								BorderSizePixel = 0,
								Parent = qRow,
							}, { Create("UICorner", { CornerRadius = UDim.new(0, 4) }) })

							if isSel then
								Create("ImageLabel", {
									Size = UDim2.fromOffset(11, 11),
									AnchorPoint = Vector2.new(0.5, 0.5),
									Position = UDim2.fromScale(0.5, 0.5),
									BackgroundTransparency = 1,
									Image = Icons.Check,
									ImageColor3 = Theme.SilverBright,
									Parent = chk,
								})
							end

							AttachTapBounce(qRow, qStroke, function()
								return isSel and Theme.Accent or Theme.BorderMain
							end)
							qRow.MouseButton1Click:Connect(function()
								if onToggleQuest then onToggleQuest(q.name) end
							end)
						end
					end
				end

				if shownIslands == 0 then
					Create("Frame", {
						Size = UDim2.new(1, 0, 0, 46),
						BackgroundColor3 = Theme.AccentDeep,
						BorderSizePixel = 0,
						Parent = listHolder,
					}, {
						Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
						Create("UIStroke", { Color = Theme.Accent, Thickness = 1 }),
						Create("TextLabel", {
							Size = UDim2.fromScale(1, 1),
							BackgroundTransparency = 1,
							Text = "🎉 Đã hoàn thành toàn bộ 40/40 nhiệm vụ Secret!",
							Font = Enum.Font.GothamBold,
							TextSize = 12,
							TextColor3 = Theme.SilverBright,
						}),
					})
				end
			end

			return {
				UpdateGroups = function(_, groups)
					Render(groups)
				end,
				ForceRefresh = function(_, groups)
					lastFingerprint = ""
					Render(groups)
				end,
			}
		end

		function Section:CreateEventTrackerBoard()
			local root = Create("Frame", {
				Name = "EventTrackerBoard",
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Parent = itemsHolder,
			}, {
				Create("UIListLayout", {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 8),
				}),
			})

			-- Top 2-Column Live Summary Cards (Boss :00 Countdown | Red Chat Alert)
			local topGrid = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 62),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				Parent = root,
			}, {
				Create("UIGridLayout", {
					CellSize = UDim2.new(0.488, 0, 1, 0),
					CellPadding = UDim2.new(0.024, 0, 0, 0),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			})

			local function MakeStatCard(headerText, initVal, initSub, order)
				local stStroke = Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 })
				local card = Create("Frame", {
					BackgroundColor3 = Theme.BgCard,
					BorderSizePixel = 0,
					ClipsDescendants = true,
					LayoutOrder = order,
					Parent = topGrid,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					stStroke,
				})
				Create("TextLabel", {
					Size = UDim2.new(1, -18, 0, 14),
					Position = UDim2.fromOffset(10, 6),
					BackgroundTransparency = 1,
					Text = headerText,
					Font = Enum.Font.GothamBold,
					TextSize = 9,
					TextColor3 = Theme.Accent,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = card,
				})
				local valLbl = Create("TextLabel", {
					Size = UDim2.new(1, -18, 0, 20),
					Position = UDim2.fromOffset(10, 21),
					BackgroundTransparency = 1,
					Text = initVal,
					Font = Enum.Font.GothamBold,
					TextSize = 14,
					TextColor3 = Theme.SilverBright,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = card,
				})
				local subLbl = Create("TextLabel", {
					Size = UDim2.new(1, -18, 0, 14),
					Position = UDim2.fromOffset(10, 42),
					BackgroundTransparency = 1,
					Text = initSub,
					Font = Enum.Font.GothamMedium,
					TextSize = 9,
					TextColor3 = Theme.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = card,
				})
				return { card = card, stroke = stStroke, val = valLbl, sub = subLbl }
			end

			local bossStat = MakeStatCard("BOSS :00 TIẾP THEO", "--:--", "Đang quét đồng hồ...", 1)
			local redStat = MakeStatCard("THÔNG BÁO ĐỎ (SERVER)", "Chưa có sự kiện", "Đang quét Chat Đỏ...", 2)

			-- Helper to build a clean Event Section Card (Boss :00 or Random/Spawn)
			local function MakeEventSection(titleText, order)
				local secCard = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Theme.BgCard,
					BorderSizePixel = 0,
					LayoutOrder = order,
					Parent = root,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
					Create("UIPadding", {
						PaddingLeft = UDim.new(0, 10),
						PaddingRight = UDim.new(0, 10),
						PaddingTop = UDim.new(0, 8),
						PaddingBottom = UDim.new(0, 8),
					}),
					Create("UIListLayout", {
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 6),
					}),
				})

				local hdr = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 20),
					BackgroundTransparency = 1,
					LayoutOrder = 1,
					Parent = secCard,
				})
				Create("TextLabel", {
					Size = UDim2.new(1, -90, 1, 0),
					BackgroundTransparency = 1,
					Text = titleText,
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = Theme.SilverBright,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = hdr,
				})
				local countPill = Create("TextLabel", {
					Size = UDim2.fromOffset(78, 18),
					Position = UDim2.new(1, -78, 0.5, -9),
					BackgroundColor3 = Theme.AccentDeep,
					Text = "0/0 Xong",
					Font = Enum.Font.GothamBold,
					TextSize = 9,
					TextColor3 = Theme.Accent,
					Parent = hdr,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.4 }),
				})

				local grid = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					LayoutOrder = 2,
					Parent = secCard,
				}, {
					Create("UIGridLayout", {
						CellSize = UDim2.new(0.488, 0, 0, 40),
						CellPadding = UDim2.new(0.024, 0, 0, 6),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
				})

				return { countPill = countPill, grid = grid }
			end

			local bossSec = MakeEventSection("Boss Theo Giờ (:00)", 2)
			local rndSec = MakeEventSection("Sự Kiện Ngẫu Nhiên & Spawn", 3)

			local function RenderTiles(gridFrame, items, emptyText)
				for _, ch in ipairs(gridFrame:GetChildren()) do
					if ch:IsA("GuiObject") then ch:Destroy() end
				end
				if not items or #items == 0 then
					Create("Frame", {
						Size = UDim2.new(1, 0, 0, 34),
						BackgroundColor3 = Theme.BgInput,
						BorderSizePixel = 0,
						Parent = gridFrame,
					}, {
						Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
						Create("TextLabel", {
							Size = UDim2.fromScale(1, 1),
							BackgroundTransparency = 1,
							Text = emptyText,
							Font = Enum.Font.GothamBold,
							TextSize = 10,
							TextColor3 = Theme.Accent,
						}),
					})
					return
				end
				for i, item in ipairs(items) do
					local lvl = item.level or "wait"
					local isLive = (lvl == "live")
					local isSoon = (lvl == "soon")
					local isCd = (lvl == "cd")
					local badgeBg = isLive and Theme.Accent
						or (isSoon and Theme.AccentDark)
						or (isCd and Theme.WarnBg)
						or Theme.BgElement
					local badgeTxt = isLive and Theme.SilverBright
						or (isSoon and Theme.SilverBright)
						or (isCd and Theme.WarnText)
						or Theme.TextSecondary
					local tileStroke = isLive and Theme.Accent
						or (isCd and Theme.WarnBorder)
						or Theme.BorderMain

					local tile = Create("Frame", {
						BackgroundColor3 = isLive and Theme.AccentDeep or Theme.BgInput,
						BorderSizePixel = 0,
						ClipsDescendants = true,
						LayoutOrder = i,
						Parent = gridFrame,
					}, {
						Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
						Create("UIStroke", { Color = tileStroke, Thickness = 1 }),
					})

					Create("TextLabel", {
						Size = UDim2.new(1, -76, 0, 16),
						Position = UDim2.fromOffset(8, 5),
						BackgroundTransparency = 1,
						Text = tostring(item.name or ""),
						Font = Enum.Font.GothamBold,
						TextSize = 10,
						TextColor3 = Theme.TextPrimary,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Parent = tile,
					})

					Create("TextLabel", {
						Size = UDim2.new(1, -76, 0, 13),
						Position = UDim2.fromOffset(8, 22),
						BackgroundTransparency = 1,
						Text = tostring(item.island or ""),
						Font = Enum.Font.GothamMedium,
						TextSize = 9,
						TextColor3 = Theme.TextMuted,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Parent = tile,
					})

					Create("TextLabel", {
						Size = UDim2.fromOffset(64, 18),
						Position = UDim2.new(1, -70, 0.5, -9),
						BackgroundColor3 = badgeBg,
						Text = tostring(item.badge or "CHỜ"),
						Font = Enum.Font.GothamBold,
						TextSize = 8,
						TextColor3 = badgeTxt,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Parent = tile,
					}, { Create("UICorner", { CornerRadius = UDim.new(0, 5) }) })
				end
			end

			local lastListFP = ""

			return {
				Update = function(_, tr)
					if type(tr) ~= "table" then return end
					-- Update live countdown & red alert cards every tick (lightweight text only)
					bossStat.val.Text = tostring(tr.bossCountdown or "--:--")
					bossStat.sub.Text = tostring(tr.bossSub or "")
					bossStat.stroke.Color = tr.hasBossLive and Theme.Accent or Theme.BorderMain
					bossStat.val.TextColor3 = tr.hasBossLive and Theme.Accent or Theme.SilverBright

					redStat.val.Text = tostring(tr.redTitle or "Chưa có sự kiện")
					redStat.sub.Text = tostring(tr.redSub or "")
					redStat.stroke.Color = tr.hasRedAlert and Theme.Accent or Theme.BorderMain
					redStat.val.TextColor3 = tr.hasRedAlert and Theme.Accent or Theme.SilverBright

					bossSec.countPill.Text = string.format("%d/%d Xong", tr.bossDone or 0, tr.bossTotal or 0)
					rndSec.countPill.Text = string.format("%d/%d Xong", tr.rndDone or 0, tr.rndTotal or 0)

					-- Rebuild tiles only when items/badges change
					local fp = {}
					for _, it in ipairs(tr.bossItems or {}) do
						fp[#fp + 1] = "B:" .. tostring(it.name) .. ":" .. tostring(it.badge)
					end
					for _, it in ipairs(tr.randomItems or {}) do
						fp[#fp + 1] = "R:" .. tostring(it.name) .. ":" .. tostring(it.badge)
					end
					local joined = table.concat(fp, "|")
					if joined ~= lastListFP then
						lastListFP = joined
						RenderTiles(bossSec.grid, tr.bossItems, "✓ Đã xong toàn bộ Boss :00!")
						RenderTiles(rndSec.grid, tr.randomItems, "✓ Đã xong toàn bộ Sự Kiện!")
					end
				end,
			}
		end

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
				Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.35 }),
			})
			local pillStroke = pill:FindFirstChildOfClass("UIStroke")
			local dot = Create("Frame", {
				Size = UDim2.fromOffset(7, 7),
				Position = UDim2.new(0, 10, 0.5, -3),
				BackgroundColor3 = Theme.AccentNeon,
				BorderSizePixel = 0,
				Parent = pill,
			}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

			local lbl = Create("TextLabel", {
				Size = UDim2.new(1, -28, 1, 0),
				Position = UDim2.fromOffset(24, 0),
				BackgroundTransparency = 1,
				Text = T(text),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = Theme.AccentNeon,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = pill,
			})
			RegisterItem(pill, text)

			return {
				SetStatus = function(_, newText, variant)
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
						dot.BackgroundColor3 = Theme.AccentNeon
						lbl.TextColor3 = Theme.AccentNeon
						if pillStroke then pillStroke.Color = Theme.Accent end
					end
				end,
			}
		end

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
				Create("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }),
			})
			local topRow = Create("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Parent = box })
			Create("ImageLabel", { Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 0, 0.5, -7), BackgroundTransparency = 1, Image = Icons.Alert, ImageColor3 = Theme.ErrorBorder, Parent = topRow })
			Create("TextLabel", { Size = UDim2.new(1, -84, 1, 0), Position = UDim2.fromOffset(20, 0), BackgroundTransparency = 1, Text = T("Error Notice"), Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.ErrorText, TextXAlignment = Enum.TextXAlignment.Left, Parent = topRow })
			local copyBtn = Create("TextButton", {
				Size = UDim2.fromOffset(56, 20), Position = UDim2.new(1, -56, 0, 0),
				BackgroundColor3 = Color3.fromRGB(68, 28, 32), Text = T("Copy"),
				Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.ErrorText, AutoButtonColor = false, Parent = topRow,
			}, { Create("UICorner", { CornerRadius = UDim.new(0, 5) }) })
			local msgLbl = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1, Text = rawError, Font = Enum.Font.GothamMedium, TextSize = 10,
				TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Parent = box,
			})
			copyBtn.MouseButton1Click:Connect(function()
				CopyToClipboard(rawError)
				copyBtn.Text = T("Copied")
				task.delay(1.5, function() if copyBtn and copyBtn.Parent then copyBtn.Text = T("Copy") end end)
			end)
			return {
				SetError = function(_, errText)
					rawError = tostring(errText or "")
					if rawError == "" then box.Visible = false
					else
						local clean = rawError:gsub("%[string \"[^\"]+\"%]:(%d+):%s*", "Line %1: ")
						msgLbl.Text = (#clean > 160) and (clean:sub(1, 157) .. "...") or clean
						box.Visible = true
					end
				end,
				Clear = function() rawError = "" box.Visible = false end,
			}
		end

		function Section:CreateToggle(id, opts)
			if type(id) == "table" then opts = id id = opts.Text or "Toggle" end
			opts = opts or {}
			local labelText = tostring(opts.Text or id or "Toggle")
			local state = opts.Default == true
			local callback = opts.Callback

			local rowStroke = Create("UIStroke", { Color = state and Theme.Accent or Theme.BorderMain, Thickness = 1 })
			local row = Create("TextButton", {
				Size = UDim2.new(1, 0, 0, 38),
				BackgroundColor3 = Theme.BgCard,
				Text = "",
				AutoButtonColor = false,
				Parent = itemsHolder,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
				rowStroke,
			})

			local textLabel = Create("TextLabel", {
				Size = UDim2.new(1, -60, 1, 0),
				Position = UDim2.fromOffset(12, 0),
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

			local track = Create("Frame", {
				Size = UDim2.fromOffset(38, 20),
				Position = UDim2.new(1, -48, 0.5, -10),
				BackgroundColor3 = state and Theme.Accent or Theme.ToggleOff,
				BorderSizePixel = 0,
				Parent = row,
			}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

			local knob = Create("Frame", {
				Size = UDim2.fromOffset(14, 14),
				Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
				BackgroundColor3 = Theme.Knob,
				BorderSizePixel = 0,
				Parent = track,
			}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

			local toggleToken = 0
			local obj = { Value = state }
			function obj:SetValue(val)
				state = val == true
				obj.Value = state
				toggleToken += 1
				local myTok = toggleToken
				local targetPos = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
				PlayTween(track, AnimPresets.MicroTap, { BackgroundColor3 = state and Theme.Accent or Theme.ToggleOff })
				Tween(textLabel, 0.16, { TextColor3 = state and Theme.TextPrimary or Theme.TextSecondary })
				Tween(rowStroke, 0.16, { Color = state and Theme.Accent or Theme.BorderMain })
				SetStrokeGlow(rowStroke, state, Theme.Accent)
				if perfMode == "high" then
					-- Squash & Stretch mid-travel then spring settle on target side
					local midPos = state and UDim2.new(0.5, -8, 0.5, -6) or UDim2.new(0.5, -12, 0.5, -6)
					PlayTween(knob, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = UDim2.fromOffset(20, 12),
						Position = midPos,
					})
					task.delay(0.075, function()
						if toggleToken == myTok and knob and knob.Parent then
							PlayTween(knob, AnimPresets.MicroTap, {
								Size = UDim2.fromOffset(14, 14),
								Position = targetPos,
							})
						end
					end)
				else
					PlayTween(knob, AnimPresets.LowEnd, { Size = UDim2.fromOffset(14, 14), Position = targetPos })
				end
				if callback then task.spawn(function() pcall(callback, state) end) end
			end

			if state then SetStrokeGlow(rowStroke, true, Theme.Accent) end
			AttachTapBounce(row, rowStroke, function() return state and Theme.Accent or Theme.BorderMain end)
			row.MouseEnter:Connect(function()
				Tween(row, 0.12, { BackgroundColor3 = Theme.BgElementHover })
				Tween(rowStroke, 0.12, { Color = Theme.Accent })
			end)
			row.MouseLeave:Connect(function()
				Tween(row, 0.12, { BackgroundColor3 = Theme.BgCard })
				Tween(rowStroke, 0.12, { Color = state and Theme.Accent or Theme.BorderMain })
			end)
			row.MouseButton1Click:Connect(function()
				obj:SetValue(not state)
				if OnFeatureToggled then
					OnFeatureToggled(labelText, state)
				end
			end)

			if state and callback then task.spawn(function() pcall(callback, state) end) end
			RegisterItem(row, labelText, { Kind = "Toggle", ToggleObj = obj, Label = labelText })
			return obj
		end
		Section.AddToggle = Section.CreateToggle

		function Section:CreateButton(id, opts)
			if type(id) == "table" then opts = id end
			opts = opts or {}
			local labelText = tostring(opts.Text or "Button")
			local callback = opts.Func or opts.Callback

			local btn = Create("TextButton", {
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundColor3 = Theme.AccentDeep,
				Text = "",
				AutoButtonColor = false,
				Parent = itemsHolder,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 9) }),
				Create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.35 }),
			})

			local lbl = Create("TextLabel", {
				Size = UDim2.new(1, -34, 1, 0),
				Position = UDim2.fromOffset(12, 0),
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
				Position = UDim2.new(1, -22, 0.5, -6),
				BackgroundTransparency = 1,
				Image = Icons.ArrowRight,
				ImageColor3 = Theme.AccentNeon,
				Parent = btn,
			})

			local btnStroke = btn:FindFirstChildOfClass("UIStroke")
			AttachTapBounce(btn, btnStroke, function() return Theme.Accent end)
			btn.MouseEnter:Connect(function() Tween(btn, 0.12, { BackgroundColor3 = Theme.AccentDark }) end)
			btn.MouseLeave:Connect(function() Tween(btn, 0.12, { BackgroundColor3 = Theme.AccentDeep }) end)
			btn.MouseButton1Click:Connect(function()
				Tween(btn, 0.08, { BackgroundColor3 = Theme.Accent })
				task.delay(0.1, function() if btn and btn.Parent then Tween(btn, 0.16, { BackgroundColor3 = Theme.AccentDeep }) end end)
				if callback then task.spawn(function() pcall(callback) end) end
			end)

			RegisterItem(btn, labelText)
			return { SetText = function(_, t) lbl.Text = T(tostring(t)) end }
		end
		Section.AddButton = Section.CreateButton

		function Section:CreateSlider(id, opts)
			if type(id) == "table" then opts = id id = opts.Text or "Slider" end
			opts = opts or {}
			local labelText = tostring(opts.Text or id or "Slider")
			local minVal = tonumber(opts.Min) or 0
			local maxVal = tonumber(opts.Max) or 100
			local rounding = tonumber(opts.Rounding) or 0
			local defaultVal = tonumber(opts.Default) or minVal
			local callback = opts.Callback
			local currentVal = math.clamp(defaultVal, minVal, maxVal)

			local container = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 48),
				BackgroundColor3 = Theme.BgCard,
				BorderSizePixel = 0,
				Parent = itemsHolder,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 9) }),
				Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
			})

			local sliderLbl = Create("TextLabel", {
				Size = UDim2.new(1, -68, 0, 20),
				Position = UDim2.fromOffset(12, 5),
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

			local valLbl = Create("TextLabel", {
				Size = UDim2.fromOffset(50, 18),
				Position = UDim2.new(1, -58, 0, 5),
				BackgroundColor3 = Theme.BgInput,
				Text = tostring(currentVal),
				Font = Enum.Font.GothamBold,
				TextSize = 10,
				TextColor3 = Theme.AccentNeon,
				Parent = container,
			}, { Create("UICorner", { CornerRadius = UDim.new(0, 5) }) })

			local barBg = Create("Frame", {
				Size = UDim2.new(1, -24, 0, 5),
				Position = UDim2.fromOffset(12, 33),
				BackgroundColor3 = Theme.ToggleOff,
				BorderSizePixel = 0,
				Parent = container,
			}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

			local initPct = (maxVal > minVal) and ((currentVal - minVal) / (maxVal - minVal)) or 0
			local barFill = Create("Frame", {
				Size = UDim2.fromScale(initPct, 1),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderSizePixel = 0,
				Parent = barBg,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Create("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Theme.Accent),
						ColorSequenceKeypoint.new(1, Theme.Silver),
					}),
				}),
			})

			local thumb = Create("Frame", {
				Size = UDim2.fromOffset(12, 12),
				Position = UDim2.new(initPct, -6, 0.5, -6),
				BackgroundColor3 = Theme.Knob,
				BorderSizePixel = 0,
				Parent = barBg,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Create("UIStroke", { Color = Theme.Accent, Thickness = 1.4 }),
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
				valLbl.Text = tostring(clamped)
				if callback then task.spawn(function() pcall(callback, clamped) end) end
			end

			local draggingSlider = false
			local function UpdateFromInput(input)
				local absSize = barBg.AbsoluteSize.X
				if absSize <= 0 then return end
				local pct = math.clamp((input.Position.X - barBg.AbsolutePosition.X) / absSize, 0, 1)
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

			if callback then task.spawn(function() pcall(callback, currentVal) end) end
			RegisterItem(container, labelText)
			return obj
		end
		Section.AddSlider = Section.CreateSlider

		function Section:CreateInput(id, opts)
			if type(id) == "table" then opts = id id = opts.Text or "Input" end
			opts = opts or {}
			local labelText = tostring(opts.Text or id or "Input")
			local defaultText = tostring(opts.Default or "")
			local placeholder = tostring(opts.Placeholder or "Enter value...")
			local callback = opts.Callback

			local container = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 56),
				BackgroundColor3 = Theme.BgCard,
				BorderSizePixel = 0,
				Parent = itemsHolder,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 9) }),
				Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
			})

			local inputLbl = Create("TextLabel", {
				Size = UDim2.new(1, -24, 0, 18),
				Position = UDim2.fromOffset(12, 5),
				BackgroundTransparency = 1,
				Text = labelText,
				Font = Enum.Font.GothamMedium,
				TextSize = 11,
				TextColor3 = Theme.TextSecondary,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = container,
			})
			BindText(inputLbl, labelText)

			local boxWrap = Create("Frame", {
				Size = UDim2.new(1, -20, 0, 24),
				Position = UDim2.fromOffset(10, 25),
				BackgroundColor3 = Theme.BgInput,
				BorderSizePixel = 0,
				Parent = container,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Create("UIStroke", { Color = Theme.BorderSoft, Thickness = 1 }),
			})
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
				if callback then task.spawn(function() pcall(callback, obj.Value) end) end
			end
			textBox.FocusLost:Connect(function()
				obj.Value = textBox.Text
				if callback then task.spawn(function() pcall(callback, textBox.Text) end) end
			end)

			RegisterItem(container, labelText)
			return obj
		end
		Section.AddInput = Section.CreateInput

		function Section:CreateDropdown(id, opts)
			if type(id) == "table" then opts = id id = opts.Text or "Dropdown" end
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
						if type(k) == "number" then selected[v] = true elseif v then selected[k] = true end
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
						if selected[v] then table.insert(list, tostring(v)) end
					end
					return (#list == 0) and T("None") or table.concat(list, ", ")
				end
				return tostring(selected ~= nil and selected ~= "" and selected or T("Select..."))
			end

			local wrapper = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 38),
				BackgroundColor3 = Theme.BgDropdown,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Parent = itemsHolder,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 9) }),
				Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
			})

			local headerBtn = Create("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Parent = wrapper,
			})

			local dropLbl = Create("TextLabel", {
				Size = UDim2.new(0.54, -12, 1, 0),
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
				Size = UDim2.new(0.46, -24, 1, 0),
				Position = UDim2.new(0.54, 0, 0, 0),
				BackgroundTransparency = 1,
				Text = FormatSelection(),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = Theme.AccentNeon,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = headerBtn,
			})

			local chevron = Create("ImageLabel", {
				Size = UDim2.fromOffset(13, 13),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -13, 0.5, 0),
				BackgroundTransparency = 1,
				Image = Icons.ChevronDown,
				ImageColor3 = Theme.Accent,
				Parent = headerBtn,
			})

			-- Floating popover tray parented to screenGui so UIGridLayout never clips it
			local tray = Create("ScrollingFrame", {
				Name = "DropdownPopover",
				Size = UDim2.fromOffset(220, 0),
				BackgroundColor3 = Theme.BgDeep,
				BorderSizePixel = 0,
				ScrollBarThickness = 2,
				ScrollBarImageColor3 = Theme.Accent,
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				Visible = false,
				ZIndex = 80,
				Parent = screenGui,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Create("UIStroke", { Color = Theme.Accent, Thickness = 1.2, Transparency = 0.25 }),
				Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }),
				Create("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 6) }),
			})

			local isOpen = false
			local dropAnimToken = 0
			local optButtons = {}
			AttachTapBounce(headerBtn, headerBtn:FindFirstChildOfClass("UIStroke"))
			local function SetOpen(st)
				if st then
					CloseActiveDropdown()
				end
				isOpen = st
				dropAnimToken += 1
				local myTok = dropAnimToken
				if isOpen then
					local absPos = headerBtn.AbsolutePosition
					local absSize = headerBtn.AbsoluteSize
					local h = math.min(#values * 27 + 12, 140)
					local w = math.max(160, absSize.X)
					tray.Position = UDim2.fromOffset(absPos.X, absPos.Y + absSize.Y + 4)
					tray.Size = UDim2.fromOffset(w, 0)
					tray.Visible = true
					PlayTween(tray, AnimPresets.BounceOpen, { Size = UDim2.fromOffset(w, h) })
					PlayTween(chevron, AnimPresets.MicroTap, { Rotation = 180 })
					activeDropdownCloseFn = function()
						if isOpen then SetOpen(false) end
					end
				else
					PlayTween(chevron, AnimPresets.MicroTap, { Rotation = 0 })
					local curW = tray.Size.X.Offset
					local tw = PlayTween(tray, AnimPresets.SmoothClose, { Size = UDim2.fromOffset(curW, 0) })
					if tw then
						tw.Completed:Connect(function(stState)
							if stState == Enum.PlaybackState.Completed and dropAnimToken == myTok and not isOpen then
								tray.Visible = false
							end
						end)
					else
						tray.Visible = false
					end
				end
			end

			local function RebuildOptions()
				for _, b in ipairs(optButtons) do b:Destroy() end
				table.clear(optButtons)
				for _, val in ipairs(values) do
					local isSel = isMulti and (selected[val] == true) or (selected == val)
					local optBtn = Create("TextButton", {
						Size = UDim2.new(1, 0, 0, 24),
						BackgroundColor3 = isSel and Theme.AccentDark or Theme.BgCard,
						Text = "",
						AutoButtonColor = false,
						Parent = tray,
					}, { Create("UICorner", { CornerRadius = UDim.new(0, 5) }) })

					Create("TextLabel", {
						Size = UDim2.new(1, -24, 1, 0),
						Position = UDim2.fromOffset(8, 0),
						BackgroundTransparency = 1,
						Text = tostring(val),
						Font = isSel and Enum.Font.GothamBold or Enum.Font.GothamMedium,
						TextSize = 11,
						TextColor3 = isSel and Theme.AccentNeon or Theme.TextSecondary,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Parent = optBtn,
					})
					if isSel then
						Create("ImageLabel", {
							Size = UDim2.fromOffset(12, 12),
							Position = UDim2.new(1, -18, 0.5, -6),
							BackgroundTransparency = 1,
							Image = Icons.Check,
							ImageColor3 = Theme.AccentNeon,
							Parent = optBtn,
						})
					end
					optBtn.MouseButton1Click:Connect(function()
						if isMulti then
							selected[val] = not selected[val] and true or nil
							valueLabel.Text = FormatSelection()
							RebuildOptions()
							if callback then task.spawn(function() pcall(callback, selected) end) end
						else
							selected = val
							valueLabel.Text = FormatSelection()
							SetOpen(false)
							RebuildOptions()
							if callback then task.spawn(function() pcall(callback, selected) end) end
						end
					end)
					table.insert(optButtons, optBtn)
				end
			end
			RebuildOptions()

			headerBtn.MouseButton1Click:Connect(function() SetOpen(not isOpen) end)
			table.insert(i18nCallbacks, function()
				if valueLabel and valueLabel.Parent then valueLabel.Text = FormatSelection() end
			end)

			local obj = { Value = selected }
			function obj:SetValue(v)
				selected = v
				obj.Value = selected
				valueLabel.Text = FormatSelection()
				RebuildOptions()
				if callback then task.spawn(function() pcall(callback, selected) end) end
			end
			function obj:SetValues(newValues)
				values = newValues or {}
				RebuildOptions()
			end
			if callback and ((isMulti and next(selected) ~= nil) or (not isMulti and selected ~= nil and selected ~= "")) then
				task.spawn(function() pcall(callback, selected) end)
			end
			RegisterItem(wrapper, labelText)
			return obj
		end
		Section.AddDropdown = Section.CreateDropdown
	end

	-- ========================================================================
	-- WINDOW API: CreateTab (Category Grid Card + Sub-Tabs) & CreateMiniHUD
	-- ========================================================================
	local Window = {}

	function Window:CreateTab(tabName, customIconId)
		tabName = tostring(tabName or "Tab")
		local isInfoTab = (tabName == "Info And Status")
		local iconAsset = customIconId or TabIcons[tabName] or TabIcons["Info And Status"]

		local Category = {
			_name = tabName,
			_isInfoTab = isInfoTab,
			_sections = {},
			_activeSection = nil,
			_gridCard = nil,
		}

		if not isInfoTab then
			-- Category Card in 3-Column Grid (Page 2: FEATURES)
			local card = Create("TextButton", {
				Name = "Cat_" .. tabName,
				BackgroundColor3 = Theme.BgCard,
				Text = "",
				AutoButtonColor = false,
				Parent = gridScroll,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 11) }),
				Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
			})
			local cardStroke = card:FindFirstChildOfClass("UIStroke")

			local iconBox = Create("Frame", {
				Size = UDim2.fromOffset(26, 26),
				Position = UDim2.fromOffset(10, 9),
				BackgroundColor3 = Theme.AccentDeep,
				BorderSizePixel = 0,
				Parent = card,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(0, 7) }),
				Create("ImageLabel", {
					Size = UDim2.fromOffset(14, 14),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					BackgroundTransparency = 1,
					Image = iconAsset,
					ImageColor3 = Theme.AccentNeon,
				}),
			})

			local cardTitle = Create("TextLabel", {
				Size = UDim2.new(1, -18, 0, 16),
				Position = UDim2.fromOffset(10, 39),
				BackgroundTransparency = 1,
				Text = tabName,
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = Theme.TextPrimary,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = card,
			})
			BindText(cardTitle, tabName)

			local descEntry = CategoryDesc[tabName]
			local descLbl = Create("TextLabel", {
				Size = UDim2.new(1, -18, 0, 14),
				Position = UDim2.fromOffset(10, 55),
				BackgroundTransparency = 1,
				Text = descEntry and descEntry[currentLang] or "",
				Font = Enum.Font.GothamMedium,
				TextSize = 9,
				TextColor3 = Theme.TextMuted,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = card,
			})
			if descEntry then
				table.insert(i18nCallbacks, function(lang)
					if descLbl and descLbl.Parent then
						descLbl.Text = descEntry[lang] or descEntry.en or ""
					end
				end)
			end

			AttachTapBounce(card, cardStroke)
			card.MouseEnter:Connect(function()
				if cardStroke then Tween(cardStroke, 0.14, { Color = Theme.AccentNeon }) end
				Tween(card, 0.14, { BackgroundColor3 = Theme.BgElementHover })
			end)
			card.MouseLeave:Connect(function()
				if cardStroke then Tween(cardStroke, 0.14, { Color = Theme.BorderMain }) end
				Tween(card, 0.14, { BackgroundColor3 = Theme.BgCard })
			end)
			card.MouseButton1Click:Connect(function()
				OpenCategoryDetail(Category)
			end)
			Category._gridCard = card

			-- Add Quick Access Card on Home Dashboard for core categories
			if quickAccessSet[tabName] then
				local qBtn = Create("TextButton", {
					BackgroundColor3 = Theme.BgCard,
					Text = "",
					AutoButtonColor = false,
					Parent = quickGrid,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 9) }),
					Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
					Create("ImageLabel", {
						Size = UDim2.fromOffset(14, 14),
						Position = UDim2.new(0, 10, 0.5, -7),
						BackgroundTransparency = 1,
						Image = iconAsset,
						ImageColor3 = Theme.AccentNeon,
					}),
					Create("ImageLabel", {
						Size = UDim2.fromOffset(12, 12),
						Position = UDim2.new(1, -20, 0.5, -6),
						BackgroundTransparency = 1,
						Image = Icons.ArrowRight,
						ImageColor3 = Theme.TextMuted,
					}),
				})
				local qStroke = qBtn:FindFirstChildOfClass("UIStroke")
				local qLbl = Create("TextLabel", {
					Size = UDim2.new(1, -54, 1, 0),
					Position = UDim2.fromOffset(32, 0),
					BackgroundTransparency = 1,
					Text = tabName,
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = Theme.TextPrimary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = qBtn,
				})
				BindText(qLbl, tabName)
				AttachTapBounce(qBtn, qStroke)
				qBtn.MouseEnter:Connect(function()
					if qStroke then Tween(qStroke, 0.14, { Color = Theme.Accent }) end
				end)
				qBtn.MouseLeave:Connect(function()
					if qStroke then Tween(qStroke, 0.14, { Color = Theme.BorderMain }) end
				end)
				qBtn.MouseButton1Click:Connect(function()
					OpenCategoryDetail(Category)
				end)
			end
		end

		function Category:_selectSection(secObj)
			Category._activeSection = secObj
			for _, s in ipairs(Category._sections) do
				local isAct = (s == secObj)
				if s._page then s._page.Visible = isAct end
				if isAct and s._page then
					CascadeChildren(s._page)
				end
				if s._pillBtn then
					Tween(s._pillBtn, 0.15, {
						BackgroundColor3 = isAct and Theme.AccentDark or Theme.BgCard,
					})
					if s._pillLbl then
						Tween(s._pillLbl, 0.15, { TextColor3 = isAct and Theme.AccentNeon or Theme.TextSecondary })
					end
					if s._pillStroke then
						s._pillStroke.Color = isAct and Theme.Accent or Theme.BorderMain
					end
				end
			end
		end

		function Category:CreateSubTab(title)
			title = tostring(title or "Section")

			if isInfoTab then
				local cardIndex = #Category._sections + 1
				local infoStroke = Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 })
				local infoCard = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 52),
					BackgroundColor3 = Theme.BgCard,
					BorderSizePixel = 0,
					ClipsDescendants = true,
					LayoutOrder = 100 + cardIndex,
					Parent = infoPage,
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					infoStroke,
				})

				local headerLbl = Create("TextLabel", {
					Size = UDim2.new(1, -20, 0, 18),
					Position = UDim2.fromOffset(10, 6),
					BackgroundTransparency = 1,
					Text = title,
					Font = Enum.Font.GothamBold,
					TextSize = 11,
					TextColor3 = Theme.SilverBright,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = infoCard,
				})
				BindText(headerLbl, title)

				local statusPill = Create("Frame", {
					Size = UDim2.new(1, -20, 0, 21),
					Position = UDim2.fromOffset(10, 26),
					BackgroundColor3 = Color3.fromRGB(28, 32, 42),
					BorderSizePixel = 0,
					Parent = infoCard,
				}, { Create("UICorner", { CornerRadius = UDim.new(0, 6) }) })

				local pillDot = Create("Frame", {
					Size = UDim2.fromOffset(6, 6),
					Position = UDim2.new(0, 7, 0.5, -3),
					BackgroundColor3 = Theme.TextMuted,
					BorderSizePixel = 0,
					Parent = statusPill,
				}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

				local valLbl = Create("TextLabel", {
					Size = UDim2.new(1, -22, 1, 0),
					Position = UDim2.fromOffset(18, 0),
					BackgroundTransparency = 1,
					Text = (currentLang == "vi") and "Chưa có" or "Hidden",
					Font = Enum.Font.GothamBold,
					TextSize = 10,
					TextColor3 = Theme.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = statusPill,
				})

				local function ApplyInfoState(raw)
					local s = tostring(raw or "")
					local trimmed = s:gsub("^%s+", ""):gsub("%s+$", "")
					local stripped = trimmed:gsub("^[Ss]tatus:%s*", ""):gsub("^Trạng Thái:%s*", "")
					-- Strip big ugly red X emoji if present
					stripped = stripped:gsub("❌", ""):gsub("✖", ""):gsub("^%s+", ""):gsub("%s+$", "")
					local lower = string.lower(stripped)
					local isInactive = (stripped == "")
						or lower:find("chưa", 1, true)
						or lower:find("not ", 1, true)
						or lower:find("none", 1, true)
						or lower:find("false", 1, true)
						or lower:find("ẩn", 1, true)
						or lower:find("no ", 1, true)
						or lower == "off"
						or lower == "x"

					if isInactive then
						valLbl.Text = (stripped == "" or lower == "x")
							and ((currentLang == "vi") and "Chưa có" or "Hidden")
							or T(stripped)
						valLbl.TextColor3 = Theme.TextSecondary
						statusPill.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
						pillDot.BackgroundColor3 = Theme.TextMuted
						infoStroke.Color = Theme.BorderMain
						SetStrokeGlow(infoStroke, false)
						infoCard.LayoutOrder = 100 + cardIndex
					else
						valLbl.Text = T(stripped)
						-- Pick neon accent color by event type (gold for Full Moon/Kitsune, red for Boss, emerald-cyan for Mirage/Ready)
						local titleLower = string.lower(title)
						local neonCol = Theme.Accent
						local pillBg = Theme.AccentDeep
						if titleLower:find("moon", 1, true) or titleLower:find("trăng", 1, true) or titleLower:find("kitsune", 1, true) then
							neonCol = Color3.fromRGB(245, 158, 11)
							pillBg = Color3.fromRGB(48, 34, 12)
						elseif titleLower:find("mirage", 1, true) or titleLower:find("bí ẩn", 1, true) then
							neonCol = Color3.fromRGB(56, 189, 248)
							pillBg = Color3.fromRGB(14, 38, 52)
						end
						valLbl.TextColor3 = Theme.SilverBright
						statusPill.BackgroundColor3 = pillBg
						pillDot.BackgroundColor3 = neonCol
						infoStroke.Color = neonCol
						SetStrokeGlow(infoStroke, true, neonCol)
						-- Push active events directly to the top of InfoPage
						infoCard.LayoutOrder = 10 + cardIndex
					end
				end

				local sec = { _title = title, _items = {} }
				function sec:CreateLabel(arg1)
					local initText = (type(arg1) == "table" and arg1.Text) or arg1 or ""
					ApplyInfoState(initText)
					return {
						SetText = function(_, newText)
							ApplyInfoState(newText)
						end,
					}
				end
				sec.AddLabel = sec.CreateLabel
				table.insert(Category._sections, sec)
				return sec
			end

			-- Horizontal Sub-Tab Pill inside DetailTopRow (same 32px row as Back button)
			local pillBtn = Create("TextButton", {
				Size = UDim2.new(0, 0, 0, 26),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = Theme.BgCard,
				Text = "",
				AutoButtonColor = false,
				Visible = false,
				Parent = subTabsBar,
			}, {
				Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Create("UIStroke", { Color = Theme.BorderMain, Thickness = 1 }),
				Create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
			})
			local pillStroke = pillBtn:FindFirstChildOfClass("UIStroke")
			local pillLbl = Create("TextLabel", {
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Text = title,
				Font = Enum.Font.GothamBold,
				TextSize = 10,
				TextColor3 = Theme.TextSecondary,
				Parent = pillBtn,
			})
			BindText(pillLbl, title)

			-- Sub-Page: 2-Column UIGridLayout (CellSize 0.485 x 38) for controls
			-- Multi-line status/tracker cards automatically switch to clean vertical list
			local isTallStatusSection = (
				title == "Auto Secret Status"
				or title == "Secret Events & Spawn Tracker"
				or title == "Bảng Điều Khiển"
				or title == "Chọn Thủ Công"
				or title == "Theo Dõi Sự Kiện"
			)
			local subLayout = isTallStatusSection
				and Create("UIListLayout", {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 7),
				})
				or Create("UIGridLayout", {
					CellSize = UDim2.new(0.485, 0, 0, 38),
					CellPadding = UDim2.new(0.03, 0, 0, 8),
					SortOrder = Enum.SortOrder.LayoutOrder,
				})

			local subPage = Create("ScrollingFrame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = Theme.Accent,
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ClipsDescendants = true,
				Visible = false,
				Parent = subPagesHolder,
			}, {
				subLayout,
				Create("UIPadding", {
					PaddingLeft = UDim.new(0, 14),
					PaddingRight = UDim.new(0, 14),
					PaddingTop = UDim.new(0, 4),
					PaddingBottom = UDim.new(0, 20),
				}),
			})

			local sec = {
				_title = title,
				_pillBtn = pillBtn,
				_pillLbl = pillLbl,
				_pillStroke = pillStroke,
				_page = subPage,
				_items = {},
			}
			AttachControlMethods(sec, subPage)

			pillBtn.MouseButton1Click:Connect(function()
				CloseActiveDropdown()
				Category:_selectSection(sec)
			end)

			table.insert(Category._sections, sec)
			if #Category._sections == 1 then
				Category._activeSection = sec
			end
			return sec
		end

		Category.CreateSection = Category.CreateSubTab
		Category.AddLeftGroupbox = Category.CreateSubTab
		Category.AddRightGroupbox = Category.CreateSubTab

		table.insert(categories, Category)
		return Category
	end
	Window.AddTab = Window.CreateTab

	-- Dynamic Island Controller (Unified for Auto Secret + All Hub Features)
	function Window:SetIslandStatus(title, badge, step, ratio)
		islandState.customTitle = title and tostring(title) or nil
		islandState.customBadge = badge and tostring(badge) or nil
		islandState.customStep = step and tostring(step) or nil
		if ratio ~= nil then
			islandState.customRatio = math.clamp(tonumber(ratio) or 0, 0, 1)
		end
		RefreshIslandIdle()
	end

	function Window:CreateMiniHUD(opts)
		opts = opts or {}
		local defaultTitle = tostring(opts.Title or "Auto Secret")
		local lastStep = ""
		return {
			SetVisible = function(_, vis)
				islandState.miniHudActive = (vis == true)
				if not islandState.miniHudActive then
					islandState.taskTitle = nil
					islandState.taskBadge = nil
					islandState.taskStep = nil
					islandState.taskRatio = 0
				end
				RefreshIslandIdle()
			end,
			Update = function(_, current, maxVal, subtitleText, stepText)
				local m = math.max(1, tonumber(maxVal) or 40)
				local c = math.clamp(tonumber(current) or 0, 0, m)
				local ratio = c / m
				local pct = math.floor(ratio * 100 + 0.5)
				islandState.miniHudActive = true
				islandState.taskTitle = T(tostring((subtitleText and subtitleText ~= "") and subtitleText or defaultTitle))
				islandState.taskBadge = string.format("%02d/%d | %d%%", c, m, pct)
				islandState.taskRatio = ratio
				if stepText and stepText ~= "" then
					local translatedStep = T("Step: " .. tostring(stepText))
					islandState.taskStep = translatedStep
					local lower = tostring(stepText):lower()
					if translatedStep ~= lastStep and (lower:find("boss", 1, true) or lower:find("alert", 1, true) or lower:find("preempt", 1, true)) then
						PushIslandAlert(islandState.taskTitle, translatedStep, 3.5, islandState.taskBadge)
					end
					lastStep = translatedStep
				end
				RefreshIslandIdle()
			end,
			Expand = function(_, seconds)
				SetIslandExpanded(true, seconds or 4)
			end,
		}
	end

	-- Launch Cinematic Onboarding Flow asynchronously without blocking script setup
	task.spawn(function()
		RunOnboardingFlow(screenGui, logoAsset, function(selectedPerf)
			perfBadge.Text = (selectedPerf == "low")
				and ("Z SERIES • " .. T("Low-End Mode"))
				or ("Z SERIES • " .. T("High-End Mode"))
			if selectedPerf == "low" then
				reducedMotion = true
			end
			islandBtn.Visible = true
			RefreshIslandIdle()
			if pendingIslandNotify then
				local p = pendingIslandNotify
				pendingIslandNotify = nil
				PushIslandAlert(p.Title, p.Desc, p.Duration, p.Badge)
			end
			SetMenuVisible(true)
			-- AAA Main Hub Staggered Entrance (~650ms total; skipped in Low-End / Reduced Motion)
			if perfMode == "high" and not reducedMotion then
				task.delay(0.18, function()
					if topBar and topBar.Parent then
						topBar.Position = UDim2.fromOffset(0, -10)
						PlayTween(topBar, AnimPresets.PageTransition, { Position = UDim2.fromOffset(0, 0) })
					end
				end)
				task.delay(0.26, function()
					if banner and banner.Parent then
						banner.Position = UDim2.fromOffset(0, 12)
						PlayTween(banner, AnimPresets.PageTransition, { Position = UDim2.fromOffset(0, 0) })
					end
					if quickGrid and quickGrid.Parent then
						CascadeChildren(quickGrid)
					end
				end)
			end
		end)
	end)

	return Window
end

return Library
