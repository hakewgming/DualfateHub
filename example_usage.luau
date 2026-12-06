-- Example Usage: DUALFATE HUB Dark Obsidian Glassmorphism UI Library
-- Demonstrates the 9 core tabs and full Auto Secret tab layout

local DualfateUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/hakewgming/DualfateHub/main/ui.luau"))()

local Window = DualfateUI:CreateWindow({
	Title = "Dualfate Hub",
	Subtitle = "Blox Fruit Script",
	Image = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/logo.png",
})

-- 9 Core Sidebar Tabs with synced vector line-art icons
local Tabs = {
	Info = Window:CreateTab("Info And Status"),
	AutoSecret = Window:CreateTab("Auto Secret"),
	Farming = Window:CreateTab("Farming"),
	Setting = Window:CreateTab("Setting"),
	Fishing = Window:CreateTab("Fishing"),
	Quest = Window:CreateTab("Quest And Item"),
	SeaEvent = Window:CreateTab("Sea Event"),
	Mirage = Window:CreateTab("Mirage And Race"),
	Volcano = Window:CreateTab("Volcano Event"),
}

-- ============================================================================
-- TAB: AUTO SECRET (Status Card + Settings Card + Control Card)
-- ============================================================================
local StatusCard = Tabs.AutoSecret:CreateSection("Auto Secret Status", "left")
local ProgressBar = StatusCard:CreateProgressBar({
	Text = "Progress: 20 / 40 (50%)",
	Badge = "Queue: 0",
	Ratio = 0.5,
})
local SeaStatus = StatusCard:CreateStatusPill({
	Text = "First Sea Ready",
})
SeaStatus:SetStatus("First Sea Ready", "success")
StatusCard:CreateLabel("Quest: The Tyrant Awakens")
local ErrorBox = StatusCard:CreateAlertBox({
	Text = "", -- Call ErrorBox:SetError("...") to show compact red error card with Copy button
})

local SettingsCard = Tabs.AutoSecret:CreateSection("Auto Secret Settings", "left")
SettingsCard:CreateToggle("PortalTeleport", {
	Text = "Use Portal Fruit Teleport",
	Default = false,
	Callback = function(state)
		print("Portal Teleport:", state)
	end,
})
SettingsCard:CreateToggle("DeadHourHop", {
	Text = "Dead-Hour Server Hop",
	Default = true,
	Callback = function(state)
		print("Dead-Hour Hop:", state)
	end,
})
SettingsCard:CreateToggle("SecretAntiAFK", {
	Text = "Secret Anti-AFK",
	Default = true,
	Callback = function(state)
		print("Anti-AFK:", state)
	end,
})
SettingsCard:CreateToggle("SecretBuso", {
	Text = "Secret Auto Buso Haki",
	Default = true,
	Callback = function(state)
		print("Auto Buso:", state)
	end,
})

local ControlCard = Tabs.AutoSecret:CreateSection("Auto Secret Control", "right")
ControlCard:CreateToggle("AutoSecretMain", {
	Text = "Auto Secret Quest (40/40 Sea 1)",
	Default = false,
	Callback = function(state)
		print("Auto Secret Enabled:", state)
	end,
})
ControlCard:CreateDropdown("SecretWeapon", {
	Text = "Secret Weapon",
	Values = { "Melee", "Sword" },
	Default = "Melee",
	Callback = function(val)
		print("Weapon:", val)
	end,
})
ControlCard:CreateDropdown("SecretTeam", {
	Text = "Secret Team",
	Values = { "Marines", "Pirates" },
	Default = "Marines",
	Callback = function(val)
		print("Team:", val)
	end,
})
ControlCard:CreateDropdown("ManualQueue", {
	Text = "Manual Quest Queue",
	Values = { "The Tyrant Awakens", "Hidden Treasure", "Ancient Relic" },
	Multi = true,
	Default = {},
	Callback = function(selected)
		print("Queue updated:", selected)
	end,
})
ControlCard:CreateButton({
	Text = "Select All Quests",
	Func = function()
		ProgressBar:SetProgress(20, 40, nil, "Queue: 40")
	end,
})
ControlCard:CreateButton({
	Text = "Clear Queue (Auto Mode)",
	Func = function()
		ProgressBar:SetProgress(20, 40, nil, "Queue: 0")
		ErrorBox:Clear()
	end,
})

-- Skeleton for remaining tabs
Tabs.Info:CreateSection("Time Zone"):CreateLabel("Server Ready")
Tabs.Farming:CreateSection("Farming"):CreateToggle("AutoFarmLevel", { Text = "Auto Farm Level", Default = false })
Tabs.Setting:CreateSection("Settings / Configure"):CreateDropdown("Lang", {
	Text = "Language",
	Values = { "Tiếng Việt (Gen Z)", "English" },
	Default = "Tiếng Việt (Gen Z)",
	Callback = function(v)
		DualfateUI:SetLanguage(v == "English" and "en" or "vi")
	end,
})
Tabs.Fishing:CreateSection("Fishing"):CreateToggle("AutoFish", { Text = "Auto Fishing", Default = false })
Tabs.Quest:CreateSection("Quest And Item"):CreateToggle("AutoSaber", { Text = "Auto Saber Sword", Default = false })
Tabs.SeaEvent:CreateSection("Sea Event / Setting Sail"):CreateToggle("AutoSail", { Text = "Auto Sail Boat", Default = false })
Tabs.Mirage:CreateSection("Mystic Island / Full Moon"):CreateToggle("AutoMirage", { Text = "Auto Find Mirage Island", Default = false })
Tabs.Volcano:CreateSection("Volcanic Crafting"):CreateToggle("AutoVolcano", { Text = "Auto Find Prehistoric Island", Default = false })

DualfateUI.ToggleUI(true)
