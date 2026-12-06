-- First Sea Secret Quest Automation
-- Standalone build: automatic progression, manual quest ordering, progress tracking,
-- prerequisite handling, movement support, and saved settings.
-- Set SCRIPT_URL below to the published raw URL to enable reloads after server hops.

local sharedEnv = (type(getgenv) == "function" and getgenv()) or _G
local currentJobId = tostring(game.JobId)

if sharedEnv.SecretQuestJobLock == currentJobId then
    warn("[SecretQuest] An instance is already running in this server.")
    return sharedEnv.DualfateSecretAPI
end

sharedEnv.SecretQuestJobLock = currentJobId
sharedEnv.SecretQuestLoaded = true
sharedEnv.SecretQuestJobId = currentJobId

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")

local localPlayer = Players.LocalPlayer
local CommF = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")

getgenv = getgenv or function() return _G end
getgc = getgc or function() return {} end
islclosure = islclosure or function() return false end
getupvalues = getupvalues or (debug and debug.getupvalues) or function() return {} end
getconstants = getconstants or (debug and debug.getconstants) or function() return {} end
getconnections = getconnections or function() return {} end

-- Runtime and saved preferences
local Runtime = {
    Version = "1.0.0",
    Enabled = false,
    Mode = "IDLE",
    Step = "Idle",
    Status = "Ready",
    LastNotice = "",
    CurrentTween = nil,
    TweenGoal = nil,
    LastMeaningfulProgress = tick(),
    LastSoftRecovery = 0,
    LastSignature = "",
    FinaleLastRequest = 0,
    XMark = { treeSince = nil, hits = 0, lastHit = 0 },
}

local SETTINGS_DIR = "SecretQuest"
local SETTINGS_FILE = SETTINGS_DIR .. "/settings_" .. tostring(localPlayer.UserId) .. ".json"
local DEFAULT_TWEEN_SPEED = 200
local SCRIPT_URL = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/DualfateHub.lua"
local autoExecSetFile

local Settings = {
    ["Auto Secret Quest"] = false,
    ["Select Weapon"] = "Melee",
    ["Select Team"] = "Marines",
    ["Tween Speed"] = DEFAULT_TWEEN_SPEED,
    ["Use Portal Fruit Teleport"] = false,
    ["Auto Buy Boat Travel"] = false,
    ["Step Notifications"] = true,
    ["Allow Auto Server Hop"] = false,
    ["Hidden Hop Dead Hour"] = true,
    ["Select Bait"] = "Basic Bait",
    ["Anti AFK"] = true,
    ["Auto Turn On Buso"] = true,
    ["Auto Turn On Observation"] = true,
    ["Auto Turn On V3"] = true,
    ["Auto Turn On V4"] = true,
}

local Config = {
    Weapon = Settings["Select Weapon"],
    Raid = { Enabled = false },
}

local function loadSettings()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then
        return
    end

    pcall(function()
        if not isfile(SETTINGS_FILE) then
            return
        end

        local saved = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        if type(saved) ~= "table" then
            return
        end

        for key, value in pairs(saved) do
            if Settings[key] ~= nil then
                Settings[key] = value
            end
        end
    end)

    if Settings["Select Weapon"] ~= "Sword" then
        Settings["Select Weapon"] = "Melee"
    end
    if Settings["Select Team"] ~= "Pirates" then
        Settings["Select Team"] = "Marines"
    end
    Settings["Tween Speed"] = DEFAULT_TWEEN_SPEED
    Settings["Auto Secret Quest"] = false
    Config.Weapon = Settings["Select Weapon"]
end

loadSettings()

local function getQueueOnTeleport()
    local g = (type(getgenv) == "function" and getgenv()) or _G
    return (g and rawget(g, "queue_on_teleport"))
        or (syn and syn.queue_on_teleport)
        or queueonteleport
        or (fluxus and fluxus.queue_on_teleport)
end

autoExecSetFile = function(enabled)
    if not enabled then
        Runtime.AutoExecQueuedJob = nil
        return true
    end

    if type(SCRIPT_URL) ~= "string" or SCRIPT_URL == "" then
        return false
    end
    if Runtime.AutoExecQueuedJob == tostring(game.JobId) then
        return true
    end

    local queue = getQueueOnTeleport()
    if type(queue) ~= "function" then
        return false
    end

    local loader = "task.spawn(function() "
        .. "repeat task.wait(0.5) until game:IsLoaded(); "
        .. "local ok, err = pcall(function() "
        .. "local source = game:HttpGet(" .. string.format("%q", SCRIPT_URL) .. "); "
        .. "local fn, compileError = loadstring(source); "
        .. "if not fn then error(compileError or 'Unable to compile script') end; "
        .. "fn() end); "
        .. "if not ok then warn('[SecretQuest] Reload failed: ' .. tostring(err)) end; "
        .. "end)"

    local ok = pcall(queue, loader)
    if ok then
        Runtime.AutoExecQueuedJob = tostring(game.JobId)
    end
    return ok
end

SaveSettings = function(key, value)
    Settings[key] = value

    pcall(function()
        if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder(SETTINGS_DIR) then
            makefolder(SETTINGS_DIR)
        end
        if type(writefile) == "function" then
            writefile(SETTINGS_FILE, HttpService:JSONEncode(Settings))
        end
    end)

    if key == "Auto Secret Quest" then
        pcall(autoExecSetFile, value == true)
    end
end

if Settings["Auto Secret Quest"] then
    pcall(autoExecSetFile, true)
end

QuestLog = function(scope, text)
    print(("[SecretQuest/%s] %s"):format(tostring(scope), tostring(text)))
end

QuestNotify = function(title, text, kind, opts)
    Runtime.LastNotice = tostring(text or "")
    print(("[SecretQuest][%s][%s] %s"):format(tostring(kind or "info"), tostring(title or "AutoQuest"), tostring(text or "")))
    local dfLib = sharedEnv.DualfateLib
    if dfLib and type(dfLib.Notify) == "function" then
        pcall(function()
            dfLib:Notify({
                Title = tostring(title or "Dualfate Secret Quest"),
                Description = tostring(text or ""),
                Icon = "https://raw.githubusercontent.com/hakewgming/DualfateHub/main/assets/logo.png",
                Duration = (opts and opts.Duration) or 4,
            })
        end)
    end
end

FormatMagnetTime = function(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local m = math.floor(seconds / 60)
    local s = seconds % 60
    return string.format("%02d:%02d", m, s)
end

local teamSelectionAttempted = false
-- Team selection
local function EnsureSelectedTeam(force)
    local current = localPlayer and localPlayer.Team and localPlayer.Team.Name or nil
    if current == "Pirates" or current == "Marines" then
        return true
    end
    if teamSelectionAttempted and not force then
        return false
    end

    teamSelectionAttempted = true
    local ok = pcall(function()
        CommF:InvokeServer("SetTeam", Settings["Select Team"])
    end)
    return ok
end

task.spawn(function()
    task.wait(0.5)
    while true do
        EnsureSelectedTeam(false)
        task.wait(2)
    end
end)

-- Character movement and travel
local tbl3 = { LastCall = 0 }
local TweenManager = { PauseUntil = 0 }
local MOVE_PROXY_NAME = "SecretQuest_OptimizedTweenPart"
local MoveState = {
    Tween = nil,
    Goal = nil,
    Proxy = nil,
    Active = false,
    Hold = false,
    HoldCFrame = nil,
    HoldWasAnchored = nil,
    Token = 0,
    Root = nil,
}

local function getCharacter()
    local c = localPlayer.Character or localPlayer.CharacterAdded:Wait()
    local hrp = c:WaitForChild("HumanoidRootPart")
    local hum = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid")
    return c, hrp, hum
end

local function getTweenProxy()
    local p = workspace:FindFirstChild(MOVE_PROXY_NAME)
    if p and p:IsA("BasePart") then
        MoveState.Proxy = p
        return p
    end
    p = Instance.new("Part")
    p.Name = MOVE_PROXY_NAME
    p.Size = Vector3.one
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.CastShadow = false
    p.Massless = true
    p.Transparency = 1
    p.Parent = workspace
    MoveState.Proxy = p
    return p
end

local HiddenDescendantCache = setmetatable({}, {__mode = "k"})

local function HiddenGetDescendantsCached(root, copyArray)
    if not root then
        return {}
    end
    local entry = HiddenDescendantCache[root]
    if not entry then
        entry = {dirty = true, items = {}}
        HiddenDescendantCache[root] = entry
        pcall(function() root.DescendantAdded:Connect(function() entry.dirty = true end) end)
        pcall(function() root.DescendantRemoving:Connect(function() entry.dirty = true end) end)
    end
    if entry.dirty then
        local ok, descendants = pcall(root.GetDescendants, root)
        entry.items = ok and descendants or {}
        entry.dirty = false
    end
    return copyArray and table.clone(entry.items) or entry.items
end

local function addFloatForce(hrp)
    if not hrp then
        return
    end
    local force = hrp:FindFirstChild("FloatForce")
    if not force then
        force = Instance.new("BodyVelocity")
        force.Name = "FloatForce"
        force.Velocity = Vector3.zero
        force.MaxForce = Vector3.new(100000,100000,100000)
        force.P = 10000
        force.Parent = hrp
    else
        if force.Velocity.Magnitude > 0.01 then
            force.Velocity = Vector3.zero
        end
        local wantedForce = Vector3.new(100000,100000,100000)
        if force.MaxForce ~= wantedForce then
            force.MaxForce = wantedForce
        end
    end
end

local function removeFloatForce()
    local c = localPlayer.Character
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    if hrp then
        local force = hrp:FindFirstChild("FloatForce")
        if force then pcall(function() force:Destroy() end) end
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end
end

local NoclipCharacter = nil
local NoclipDescendantConnection = nil
local NoclipLastScan = 0
local NoclipScanInterval = 0.75
local NoclipOriginalCollision = setmetatable({}, {__mode = "k"})

local function disableNoclipPart(part)
    if not part or not part:IsA("BasePart") then
        return
    end
    if NoclipOriginalCollision[part] == nil then
        NoclipOriginalCollision[part] = part.CanCollide
    end
    if part.CanCollide then
        part.CanCollide = false
    end
end

local function clearCharacterNoclip()
    if NoclipDescendantConnection then
        pcall(function() NoclipDescendantConnection:Disconnect() end)
        NoclipDescendantConnection = nil
    end
    for part, original in pairs(NoclipOriginalCollision) do
        if part and part.Parent and original ~= nil then
            pcall(function() part.CanCollide = original end)
        end
    end
    table.clear(NoclipOriginalCollision)
    NoclipCharacter = nil
    NoclipLastScan = 0
end

local function setCharacterNoclip(character)
    if not character then
        return
    end
    if NoclipCharacter ~= character then
        clearCharacterNoclip()
        NoclipCharacter = character
        NoclipLastScan = 0
        NoclipDescendantConnection = character.DescendantAdded:Connect(function(part)
            task.defer(disableNoclipPart, part)
        end)
    end
    local now = os.clock()
    if now - NoclipLastScan < NoclipScanInterval then
        return
    end
    NoclipLastScan = now
    for _,part in ipairs(character:GetDescendants()) do
        disableNoclipPart(part)
    end
end

local function stopMove(keepForce)
    MoveState.Token += 1

    local tw = MoveState.Tween
    local holdRoot = MoveState.Root
    local wasHolding = MoveState.Hold
    local previousAnchored = MoveState.HoldWasAnchored

    if wasHolding and holdRoot and holdRoot.Parent then
        pcall(function()
            holdRoot.Anchored = previousAnchored == true
            holdRoot.AssemblyLinearVelocity = Vector3.zero
            holdRoot.AssemblyAngularVelocity = Vector3.zero
        end)
    end

    MoveState.Tween = nil
    Runtime.CurrentTween = nil
    Runtime.TweenGoal = nil
    MoveState.Active = false
    MoveState.Hold = false
    MoveState.HoldCFrame = nil
    MoveState.HoldWasAnchored = nil
    MoveState.Root = nil

    if tw then
        pcall(function()
            tw:Cancel()
            tw:Destroy()
        end)
    end

    if not keepForce then
        removeFloatForce()
    end
end

local function cancelTween()
    stopMove(false)
end

TweenManager.CancelTweenOnly = cancelTween
TweenManager.CancelCurrent = cancelTween
StopTweenNow = cancelTween

local function beginPositionHold(cf)
    stopMove(true)
    local c, hrp, hum = getCharacter()
    if not hrp or not hum or hum.Health <= 0 then
        removeFloatForce()
        return false
    end

    MoveState.Token += 1
    MoveState.Active = true
    MoveState.Hold = true
    MoveState.HoldCFrame = cf or hrp.CFrame
    MoveState.HoldWasAnchored = hrp.Anchored
    MoveState.Root = hrp

    setCharacterNoclip(c)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    hrp.CFrame = MoveState.HoldCFrame
    hrp.Anchored = true
    return true
end

local function releasePositionHold()
    if MoveState.Hold then
        stopMove(false)
    end
end

RunService.Stepped:Connect(function()
    if not MoveState.Active then
        if Settings["Auto Secret Quest"] then
            local c = localPlayer.Character
            if c then
                setCharacterNoclip(c)
            end
        end
        return
    end

    local c = localPlayer.Character
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 or (MoveState.Root and MoveState.Root ~= hrp) then
        stopMove(false)
        return
    end

    setCharacterNoclip(c)

    if hrp.AssemblyLinearVelocity.Magnitude > 0.01 then
        hrp.AssemblyLinearVelocity = Vector3.zero
    end
    if hrp.AssemblyAngularVelocity.Magnitude > 0.01 then
        hrp.AssemblyAngularVelocity = Vector3.zero
    end

    if MoveState.Hold and MoveState.HoldCFrame then

        if not hrp.Anchored then
            hrp.Anchored = true
        end
        hrp.CFrame = MoveState.HoldCFrame
    elseif MoveState.Proxy and MoveState.Proxy.Parent then
        addFloatForce(hrp)
        hrp.CFrame = MoveState.Proxy.CFrame
    end
end)

local PORTAL_SEA1_POINTS = {
    Colosseum = Vector3.new(-2143.4133, 152.07433, -3025.5461),
    Desert = Vector3.new(1330.683, 103.55368, 4489.306),
    Fountain = Vector3.new(5420.3364, 431.04068, 4396.387),
    Jungle = Vector3.new(-1340.2195, 136.02054, -101.374214),
    ["Marine Fortress"] = Vector3.new(-5180.2383, 281.34344, 4383.0317),
    ["Middle Town"] = Vector3.new(-703.1675, 9.5518875, 1575.1864),
    ["Pirate Village"] = Vector3.new(-807.6621, 27.802052, 4119.3013),
    Prison = Vector3.new(5270.5693, 163.50847, 844.7282),
    Sky = Vector3.new(-4808.769, 721.32635, -2668.8179),
    Snow = Vector3.new(1394.464, 39.044888, -1321.639),
    ["Starter Island"] = Vector3.new(1038.2997, 112.136505, 1287.8345),
    ["Starter Marine"] = Vector3.new(-3096.5193, 231.44356, 2087.5193),
    Underwater = Vector3.new(61147.977, 20.57084, 1366.0984),
    ["Upper Sky"] = Vector3.new(-7950.0366, 5815.6846, -1968.3374),
    Volcano = Vector3.new(-5513.9785, 64.494316, 8577.4),
}

local function getPortalTool()
    local character = localPlayer.Character
    return (character and character:FindFirstChild("Portal-Portal"))
        or localPlayer.Backpack:FindFirstChild("Portal-Portal")
end

local function isPortalFruitReady()
    local data = localPlayer:FindFirstChild("Data")
    local devilFruit = data and data:FindFirstChild("DevilFruit")
    if not devilFruit or devilFruit.Value ~= "Portal-Portal" then
        return false
    end

    local tool = getPortalTool()
    if not tool then
        return false
    end

    local level = tool:FindFirstChild("Level")
    if level and tonumber(level.Value) and tonumber(level.Value) <= 200 then
        return false
    end

    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and tool.Parent ~= character then
        pcall(function() humanoid:EquipTool(tool) end)
        return false
    end

    local main = localPlayer.PlayerGui:FindFirstChild("Main")
    local skills = main and main:FindFirstChild("Skills")
    local fruitSkills = skills and skills:FindFirstChild("Portal-Portal")
    local cSkill = fruitSkills and fruitSkills:FindFirstChild("C")
    if not cSkill or not cSkill:IsA("Frame") then
        return false
    end

    local title = cSkill:FindFirstChild("Title")
    local cooldown = cSkill:FindFirstChild("Cooldown")
    if not title or not title:IsA("TextLabel") then
        return false
    end
    if title.TextColor3 ~= Color3.new(1,1,1) then
        return false
    end

    if cooldown and cooldown:IsA("GuiObject") then
        local sz = cooldown.Size
        if sz ~= UDim2.new(0,0,1,-1) and sz ~= UDim2.new(1,0,1,-1) then
            return false
        end
    end
    return true
end

local function activatePortalGateway(destination)
    local tool = getPortalTool()
    local character = localPlayer.Character
    local hrp = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not tool or not humanoid or not hrp then
        return false
    end

    beginPositionHold(hrp.CFrame)

    if tool.Parent ~= character then
        pcall(function() humanoid:EquipTool(tool) end)
        task.wait(0.15)
    end

    local main = localPlayer.PlayerGui:FindFirstChild("Main")
    local gateway = main and main:FindFirstChild("Gateway")
    if not gateway then
        releasePositionHold()
        return false
    end

    pcall(function()
        VirtualInputManager:SendKeyEvent(true,"C",false,game)
        task.wait(0.03)
        VirtualInputManager:SendKeyEvent(false,"C",false,game)
    end)

    local deadline = tick()+3
    while not gateway.Visible and tick()<deadline do
        task.wait(0.05)
    end
    if not gateway.Visible then
        releasePositionHold()
        return false
    end

    local mainContent = gateway:FindFirstChild("MainContent")
    local scrolling = mainContent and mainContent:FindFirstChild("ScrollingFrame")
    local button = scrolling and scrolling:FindFirstChild(tostring(destination))
    if not button or not button:IsA("GuiButton") then
        releasePositionHold()
        return false
    end

    local fired = false
    if type(getconnections)=="function" then
        for _,connection in pairs(getconnections(button.MouseButton1Click)) do
            if connection.Function then
                local ok = pcall(connection.Function)
                fired = fired or ok
            end
        end
    end
    if not fired and type(firesignal)=="function" then
        fired = pcall(firesignal,button.MouseButton1Click)
    end

    if not fired then
        releasePositionHold()
        return false
    end

    Runtime.Status = "Portal C locked - waiting for teleport"
    local waitStart = tick()
    local sawTeleporting = false

    while tick() - waitStart < 2.25 do
        if localPlayer:HasTag("Teleporting") then
            sawTeleporting = true
            break
        end

        local currentCharacter = localPlayer.Character
        local currentRoot = currentCharacter and currentCharacter:FindFirstChild("HumanoidRootPart")
        if not currentRoot or currentRoot ~= MoveState.Root then
            break
        end

        task.wait(0.03)
    end

    releasePositionHold()

    if sawTeleporting then
        Runtime.Status = "Portal C teleporting"
    else
        Runtime.Status = "Portal C selection sent"
    end

    return true
end

local function portalFruitTravel(goal,distance)
    if not Settings["Use Portal Fruit Teleport"] or distance<3000 then
        return false
    end
    if tick()<(Runtime.PortalRetryAfter or 0) then
        return false
    end
    if not isPortalFruitReady() then
        return false
    end

    local bestName,bestPoint,bestDistance
    for name,point in pairs(PORTAL_SEA1_POINTS) do
        local d=(goal.Position-point).Magnitude
        if d<=3000 and (not bestDistance or d<bestDistance) then
            bestName,bestPoint,bestDistance=name,point,d
        end
    end
    if not bestName then
        return false
    end

    cancelTween()
    Runtime.Status="Portal C → "..bestName
    local ok=activatePortalGateway(bestName)
    if not ok then
        Runtime.PortalRetryAfter=tick()+3
        return false
    end

    local deadline=tick()+5
    while tick()<deadline do
        task.wait(0.15)
        local c=localPlayer.Character
        local hrp=c and c:FindFirstChild("HumanoidRootPart")
        if hrp and (hrp.Position-bestPoint).Magnitude<500 then
            hrp.AssemblyLinearVelocity=Vector3.zero
            hrp.AssemblyAngularVelocity=Vector3.zero
            Runtime.Status="Portal arrived: "..bestName
            return true
        end
    end

    Runtime.PortalRetryAfter=tick()+4
    Runtime.Status="Portal timeout; fallback Tween"
    return false
end

local function startProxyTween(goal,speed)
    local c,hrp,hum=getCharacter()
    if not hrp or not hum or hum.Health<=0 then
        return false
    end

    local dist=(hrp.Position-goal.Position).Magnitude
    if dist<=5 then
        stopMove(true)
        hrp.CFrame=goal
        hrp.AssemblyLinearVelocity=Vector3.zero
        hrp.AssemblyAngularVelocity=Vector3.zero
        removeFloatForce()
        return true
    end

    if MoveState.Active and not MoveState.Hold and MoveState.Goal and MoveState.Tween
        and (MoveState.Goal.Position-goal.Position).Magnitude<3 then
        return true
    end

    stopMove(true)
    local proxy=getTweenProxy()
    proxy.CFrame=hrp.CFrame

    local token=MoveState.Token+1
    MoveState.Token=token
    MoveState.Active=true
    MoveState.Hold=false
    MoveState.HoldCFrame=nil
    MoveState.Goal=goal
    MoveState.Root=hrp

    addFloatForce(hrp)
    setCharacterNoclip(c)

    local actualSpeed=math.clamp(tonumber(speed) or DEFAULT_TWEEN_SPEED,30,220)
    local duration=math.max(dist/actualSpeed,0.05)
    local tw=TweenService:Create(proxy,TweenInfo.new(duration,Enum.EasingStyle.Linear,Enum.EasingDirection.Out),{CFrame=goal})
    MoveState.Tween=tw
    Runtime.CurrentTween=tw
    Runtime.TweenGoal=goal
    tbl3.LastCall=tick()

    tw.Completed:Connect(function(playback)
        if MoveState.Token~=token or MoveState.Tween~=tw then
            return
        end
        local cc=localPlayer.Character
        local root=cc and cc:FindFirstChild("HumanoidRootPart")
        if root and playback==Enum.PlaybackState.Completed then
            root.CFrame=goal
            root.AssemblyLinearVelocity=Vector3.zero
            root.AssemblyAngularVelocity=Vector3.zero
        end
        MoveState.Tween=nil
        Runtime.CurrentTween=nil
        Runtime.TweenGoal=nil
        MoveState.Active=false
        MoveState.Goal=nil
        MoveState.Root=nil
        removeFloatForce()
        pcall(function() tw:Destroy() end)
    end)

    tw:Play()
    return true
end

-- [UPGRADED] Toggleable Auto Buy Boat near island for faster long-distance travel
local function findMyNearbyBoat(maxDist)
    local boatsFolder = workspace:FindFirstChild("Boats")
    if not boatsFolder then return nil, nil end
    local c = localPlayer.Character
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil, nil end
    local bestBoat, bestSeat, bestDist = nil, nil, maxDist or 600
    for _, boat in ipairs(boatsFolder:GetChildren()) do
        if boat:IsA("Model") then
            local owner = boat:FindFirstChild("Owner")
            local isMine = (owner and tostring(owner.Value) == localPlayer.Name) or not owner
            local seat = boat:FindFirstChildWhichIsA("VehicleSeat", true)
            if isMine and seat and (not seat.Occupant or seat.Occupant.Parent == c) then
                local d = (seat.Position - hrp.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    bestBoat = boat
                    bestSeat = seat
                end
            end
        end
    end
    return bestBoat, bestSeat
end

local function findNearestBoatDealer(maxDist)
    local npcs = workspace:FindFirstChild("NPCs")
    if not npcs then return nil end
    local c = localPlayer.Character
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local bestNpc, bestDist = nil, maxDist or 550
    for _, npc in ipairs(npcs:GetChildren()) do
        if npc:IsA("Model") and string.find(string.lower(npc.Name), "boat dealer", 1, true) then
            local pos = npc:GetPivot().Position
            local d = (pos - hrp.Position).Magnitude
            if d < bestDist then
                bestDist = d
                bestNpc = npc
            end
        end
    end
    return bestNpc
end

local function boatFastTravel(goal, rawDist)
    local globalBoatOn = (type(getgenv) == "function" and getgenv().AutoBuyBoatTravel == true) or _G.AutoBuyBoatTravel == true
    if not globalBoatOn and Settings["Auto Buy Boat Travel"] ~= true then
        return false
    end
    if rawDist < 1200 or goal.Position.X > 30000 then
        return false
    end
    if tick() < (Runtime.BoatTravelCooldown or 0) then
        return false
    end

    local c, hrp, hum = getCharacter()
    if not hrp or not hum or hum.Health <= 0 then
        return false
    end

    local boat, seat = findMyNearbyBoat(500)
    if not boat then
        local dealer = findNearestBoatDealer(550)
        if not dealer then
            return false
        end
        Runtime.Status = "Boat Travel: Buying boat near island"
        local dealerPos = dealer:GetPivot().Position
        if (hrp.Position - dealerPos).Magnitude > 14 then
            startProxyTween(CFrame.new(dealerPos + Vector3.new(0, 3, 4)), DEFAULT_TWEEN_SPEED)
            local t0 = tick()
            while Settings["Auto Secret Quest"] and (globalBoatOn or Settings["Auto Buy Boat Travel"]) and tick() - t0 < 8 do
                if (hrp.Position - dealerPos).Magnitude <= 16 then break end
                task.wait(0.15)
            end
            cancelTween()
        end
        if not Settings["Auto Secret Quest"] then
            return false
        end
        pcall(function()
            CommF:InvokeServer("BuyBoat", "Dinghy")
        end)
        task.wait(0.6)
        boat, seat = findMyNearbyBoat(600)
        if not boat or not seat then
            Runtime.BoatTravelCooldown = tick() + 12
            return false
        end
    end

    Runtime.Status = "Boat Travel: Flying boat to destination"
    cancelTween()
    hrp.CFrame = seat.CFrame + Vector3.new(0, 2, 0)
    task.wait(0.2)

    for _, p in ipairs(boat:GetDescendants()) do
        if p:IsA("BasePart") then
            pcall(function() p.CanCollide = false end)
        end
    end

    local bv = Instance.new("BodyVelocity")
    bv.Name = "DualfateBoatFlyBV"
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Velocity = Vector3.zero
    bv.Parent = seat

    local bg = Instance.new("BodyGyro")
    bg.Name = "DualfateBoatFlyBG"
    bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    bg.P = 10000
    bg.CFrame = seat.CFrame
    bg.Parent = seat

    local targetAir = Vector3.new(goal.Position.X, math.max(goal.Position.Y + 15, 65), goal.Position.Z)
    local boatSpeed = 350
    local startT = tick()

    while Settings["Auto Secret Quest"]
        and ((type(getgenv) == "function" and getgenv().AutoBuyBoatTravel == true) or Settings["Auto Buy Boat Travel"] == true)
        and boat and boat.Parent
        and seat and seat.Parent
        and hum and hum.Health > 0
        and tick() - startT < 35 do
        local curPos = seat.Position
        local diff = targetAir - curPos
        local rem = diff.Magnitude
        if rem <= 60 then
            break
        end
        local dir = diff.Unit
        local step = math.min(rem, boatSpeed * 0.05)
        local nextCF = CFrame.new(curPos + dir * step, targetAir)
        pcall(function()
            bg.CFrame = nextCF
            bv.Velocity = Vector3.zero
            boat:PivotTo(nextCF)
            seat.AssemblyLinearVelocity = Vector3.zero
            seat.AssemblyAngularVelocity = Vector3.zero
        end)
        task.wait(0.05)
    end

    pcall(function() bv:Destroy() end)
    pcall(function() bg:Destroy() end)

    -- Stand up and delete the boat cleanly upon arrival
    if hum and hum.Sit then
        hum.Sit = false
        task.wait(0.1)
    end
    if boat and boat.Parent then
        pcall(function()
            boat:Destroy()
        end)
    end
    Runtime.BoatTravelCooldown = tick() + 4
    return false -- Let ToTarget finish final positioning cleanly without the boat
end

ToTarget=function(goal,speed)
    if typeof(goal)~="CFrame" then
        return false
    end
    if Runtime.HopInProgress then
        return false
    end
    if tick()<(TweenManager.PauseUntil or 0) then
        return false
    end
    local c,hrp,hum=getCharacter()
    if hum.Health<=0 then
        return false
    end

    if hum.Sit then
        hum.Sit=false
        task.wait()
    end

    local rawDist=(hrp.Position-goal.Position).Magnitude
    if portalFruitTravel(goal,rawDist) then
        return true
    end
    if boatFastTravel(goal,rawDist) then
        return true
    end

    local hereUnder=hrp.Position.X>30000
    local goalUnder=goal.Position.X>30000
    if goalUnder and not hereUnder then
        local stand=Vector3.new(4050,6,-1815)
        if (hrp.Position-stand).Magnitude<=12 then
            cancelTween()
            pcall(function()
                CommF:InvokeServer("requestEntrance",Vector3.new(61163.85,11.6796875,1819.7842))
            end)
            task.wait(1)
            return true
        end
        goal=CFrame.new(stand)
    elseif hereUnder and not goalUnder then
        local stand=Vector3.new(61170,1,1952)
        if (hrp.Position-stand).Magnitude<=12 then
            cancelTween()
            pcall(function()
                CommF:InvokeServer("requestEntrance",Vector3.new(3864.6885,6.74402,-1926.2141))
            end)
            task.wait(1)
            return true
        end
        goal=CFrame.new(stand)
    end

    Runtime.Status="Stable tween "..math.floor((hrp.Position-goal.Position).Magnitude).." studs"
    return startProxyTween(goal,speed)
end

Runtime.WaterWalkOriginalSize = Runtime.WaterWalkOriginalSize or nil

local function ApplyWalkOnWater()
    pcall(function()
        local map = workspace:FindFirstChild("Map")
        local water = map and map:FindFirstChild("WaterBase-Plane")
        if water and water:IsA("BasePart") then
            Runtime.WaterWalkOriginalSize = Runtime.WaterWalkOriginalSize or water.Size
            local targetSize = Vector3.new(1000, 112, 1000)
            if water.Size ~= targetSize then
                water.Size = targetSize
            end
        end
    end)
end

task.spawn(function()
    while true do
        ApplyWalkOnWater()
        task.wait(0.2)
    end
end)

-- Inventory, equipment, and combat support
local WeaponCache = {}
NameWeapon = function(kind, returnTool)
    local activeFruit = ""
    if kind == "Blox Fruit" then pcall(function() activeFruit = tostring(localPlayer.Data.DevilFruit.Value) end) end

    local function normalizeToolName(value)
        return string.lower((tostring(value or ""):gsub("[%s%-]+", "")))
    end

    local function matches(tool)
        if not tool:IsA("Tool") then
            return false
        end
        if kind ~= "Blox Fruit" then
            return tool.ToolTip == kind
        end
        if tool:FindFirstChild("EatRemote") then
            return false
        end
        if tool.ToolTip == "Blox Fruit" then
            return true
        end
        local toolName = normalizeToolName(tool.Name)
        local fruitName = normalizeToolName(activeFruit)
        return activeFruit ~= "" and (toolName == fruitName or fruitName:sub(1, #toolName) == toolName or toolName:sub(1, #fruitName) == fruitName)
    end

    local function scan(container)
        if not container then
            return nil
        end
        for _, tool in ipairs(container:GetChildren()) do
            if matches(tool) then
                return tool
            end
        end
    end
    local tool = scan(localPlayer.Character) or scan(localPlayer:FindFirstChild("Backpack"))
    if tool then
        return returnTool and tool or tool.Name
    end
    return nil
end

local function equipTool(tool)
    if not tool then
        return nil
    end
    local c, _, hum = getCharacter()
    if tool.Parent ~= c then
        pcall(hum.EquipTool, hum, tool)
        task.wait(0.12)
    end
    return tool
end

local ItemReplicationService, ItemConfig
pcall(function()
    local irsMod = ReplicatedStorage:WaitForChild("ItemReplicationService", 5)
    local cfgMod = ReplicatedStorage:WaitForChild("ItemConfig", 5)
    if irsMod then
        ItemReplicationService = require(irsMod)
    end
    if cfgMod then
        ItemConfig = require(cfgMod)
    end
end)

SecretQuestGetStoredFruitKeys = function()
    if not ItemReplicationService or not ItemConfig then
        return nil, "inventory_replication_unavailable"
    end
    local ok, stored = pcall(function()
        local out = {}
        local keys = ItemReplicationService.KEYS
        for _, item in ItemReplicationService:GetItems(keys.QUANTITY) do
            if item.Value and item.Value > 0 then
                local okConfig, cfg = pcall(function() return ItemConfig.match(item.ItemId):unwrap() end)
                if okConfig and cfg and cfg.Display and cfg.Display.Category == "Blox Fruit" then
                    local storageKey = cfg.Index and cfg.Index.StorageKey
                    local name = storageKey or cfg.Display.Name or ("ItemId_" .. tostring(item.ItemId))
                    out[tostring(name)] = (out[tostring(name)] or 0) + item.Value
                end
            end
        end
        return out
    end)
    if not ok then
        return nil, "inventory_replication_read_failed"
    end
    return stored
end

GetInventoryItems = function()
    local out = {}
    if ItemReplicationService and ItemConfig then
        local ok = pcall(function()
            local KEYS = ItemReplicationService.KEYS
            for _,it in ItemReplicationService:GetItems(KEYS.QUANTITY) do
                if it.Value and it.Value > 0 then
                    local ok2, cfg = pcall(function() return ItemConfig.match(it.ItemId):unwrap() end)
                    if ok2 and cfg and cfg.Display then
                        local cat = cfg.Display.Category
                        local storage = cfg.Index and cfg.Index.StorageKey
                        local name = cat == "Blox Fruit" and (storage or cfg.Display.Name or ("ItemId_"..it.ItemId)) or (cfg.Display.Name or storage or ("ItemId_"..it.ItemId))
                        local mastery = ItemReplicationService:ReadItem(KEYS.MASTERY, it.ItemId, it.NetworkedUID) or 0
                        table.insert(out, {Name=name,
                            Type=cat,
                            Count=it.Value,
                            Mastery=mastery,
                            ItemId=it.ItemId,
                            UID=it.NetworkedUID
                        })
                    end
                end
            end
        end)
        if ok then
            return out
        end
    end

    for _,container in ipairs({localPlayer.Backpack, localPlayer.Character}) do
        if container then
            for _,tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") then
                    table.insert(out, {Name=tool.Name, Type=tool.ToolTip, Count=1})
                end
            end
        end
    end
    return out
end

TakeFruitInventory = function()
    for _,it in ipairs(GetInventoryItems()) do
        if it.Type == "Blox Fruit" then
            return it.Name
        end
    end
end

SizePart = function(model)
    local root = model and model:FindFirstChild("HumanoidRootPart")
    if root then
        pcall(function()
            root.CanCollide = false
            root.Size = Vector3.new(28,28,28)
            root.Transparency = 1
        end)
    end
end
BringMob = function() end

UsedualFlock = function()
    local wanted = Settings["Select Weapon"] == "Sword" and "Sword" or "Melee"
    local tool = NameWeapon(wanted, true)
    if not tool then
        for _,it in ipairs(GetInventoryItems()) do
            if it.Type == wanted then
                pcall(function() CommF:InvokeServer("LoadItem", it.Name) end)
                task.wait(0.25)
                tool = NameWeapon(wanted, true)
                if tool then
                    break
                end
            end
        end
    end
    return equipTool(tool)
end

local Net
pcall(function()
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local netMod = modules and modules:FindFirstChild("Net")
    if netMod then
        Net = require(netMod)
    end
end)
local RegisterAttack
pcall(function()
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local netFolder = modules and modules:FindFirstChild("Net")
    RegisterAttack = netFolder and netFolder:FindFirstChild("RE/RegisterAttack")
end)
local RegisterHit
pcall(function() RegisterHit = Net and Net:RemoteEvent("RegisterHit", true) end)

local function SecretQuestEquipSelectedCombatWeapon(category)
    local tool = EquipHiddenWeapon(category or Settings["Select Weapon"], false)
    if not tool and category ~= "Melee" then
        tool = EquipHiddenWeapon("Melee", false)
    end
    if tool then
        return equipTool(tool), "equipped"
    end
    return nil, "weapon_not_available"
end

local function SecretQuestQueueBasicAttack(target)
    if not target or not target.Parent then
        return false, "target_missing"
    end
    local env = (type(getgenv) == "function" and getgenv()) or _G
    if env and type(env.ClickM1) == "function" then
        env.ClickM1(target)
        return true, "basic_attack_queued"
    end
    return false, "basic_attack_handler_unavailable"
end

getgenv().ClickM1 = function(target)
    local tool = UsedualFlock()
    if tool then pcall(function() tool:Activate() end) end
    local root = target and target:FindFirstChild("HumanoidRootPart")
    local attackRemote = RegisterAttack or (HiddenModules and HiddenModules.RegisterAttack)
    local hitRemote = RegisterHit or (HiddenModules and HiddenModules.RegisterHit)
    if root and attackRemote and hitRemote then
        RegisterAttack = attackRemote
        RegisterHit = hitRemote
        pcall(function() attackRemote:FireServer(0.3) end)
        pcall(function() hitRemote:FireServer(root, {{target, root}}) end)
    elseif type(mouse1click) == "function" then
        pcall(mouse1click)
    end
end

DetectRod = function()
    local c = localPlayer.Character
    local rodData = c and c:FindFirstChild("FishingRodData", true)
    if rodData then
        return rodData.Parent
    end
    for _,tool in ipairs(localPlayer.Backpack:GetChildren()) do
        if tool:FindFirstChild("FishingRodData") then
            return tool
        end
    end
end

local FishingRequest = ReplicatedStorage:FindFirstChild("FishReplicated") and ReplicatedStorage.FishReplicated:FindFirstChild("FishingRequest")
local FishingRemote
pcall(function() FishingRemote = Net and Net:RemoteEvent("FishingRemote", true) end)
local fishingListenerInstalled = false
RunFishingCycle = function()
    local c, hrp = getCharacter()
    local rod = DetectRod()
    if not rod or not FishingRequest then
        return
    end
    if rod.Parent == localPlayer.Backpack then equipTool(rod); task.wait(0.4); return end
    local state = rod:GetAttribute("ServerState")
    if not fishingListenerInstalled and FishingRemote then
        fishingListenerInstalled = true
        FishingRemote.OnClientEvent:Connect(function(plr, action)
            if plr == localPlayer and action == "SpawnFishOnBob" and Settings["Auto Secret Quest"] then
                task.spawn(function()
                    task.wait(0.2)
                    pcall(function() FishingRequest:InvokeServer("Catching", true, {fastBite=true}) end)
                    task.wait(1.7)
                    pcall(function() FishingRequest:InvokeServer("Catch",1,1,1) end)
                    pcall(function() FishingRequest:InvokeServer("Catch",1,0,1) end)
                end)
            end
        end)
    end
    if not state or state == "ReeledIn" then
        pcall(function() FishingRequest:InvokeServer("StartCasting") end)
        task.wait(0.35)
        local water = HiddenEvent and HiddenEvent.fishWater or (hrp.Position + hrp.CFrame.LookVector * 60)
        pcall(function() FishingRequest:InvokeServer("CastLineAtLocation", water, 98, true) end)
    elseif state == "Biting" then
        pcall(function() FishingRequest:InvokeServer("Catching", true, {fastBite=true}) end)
    end
end

local ActionHandlers = setmetatable({}, {__mode="k"})

local function FindActionHandler(scriptName, constant)
    local c = localPlayer.Character
    local scriptObj = c and c:FindFirstChild(scriptName)
    if not scriptObj then
        return nil
    end
    if ActionHandlers[scriptObj] then
        return ActionHandlers[scriptObj]
    end
    for _,fn in ipairs(getgc(false)) do
        if type(fn)=="function" and islclosure(fn) then
            local ok, env = pcall(getfenv, fn)
            if ok and type(env)=="table" and rawget(env,"script")==scriptObj then
                local ok2, constants = pcall(getconstants, fn)
                if ok2 and type(constants) == "table" then
                    for _,v in ipairs(constants) do
                        if v == constant then ActionHandlers[scriptObj]=fn; return fn end
                    end
                end
            end
        end
    end
end

local function PressGameAction(action, scriptName, constant)
    local fn = FindActionHandler(scriptName, constant)
    if not fn then
        return false
    end
    return pcall(fn, action, Enum.UserInputState.Begin, {UserInputState=Enum.UserInputState.Begin,
        UserInputType=Enum.UserInputType.Keyboard,
        KeyCode=Enum.KeyCode.Unknown
    })
end

local function HasBusoOn()
    local c=localPlayer.Character
    if not c then
        return false
    end
    return c:FindFirstChild("HasBuso") ~= nil or c:FindFirstChild("_BusoLayer1", true) ~= nil
end

local function ObservationOn()
    local blur = Lighting:FindFirstChild("Blur")
    return blur and blur.Enabled or false
end

local function TurnOnV3()
    local c=localPlayer.Character
    local transformed=c and c:FindFirstChild("RaceTransformed")
    if transformed and transformed.Value then
        return
    end
    local ce=ReplicatedStorage.Remotes:FindFirstChild("CommE")
    if ce then pcall(function() ce:FireServer("ActivateAbility") end) end
end

local function TurnOnV4()
    local c=localPlayer.Character
    local energy=c and c:FindFirstChild("RaceEnergy")
    local transformed=c and c:FindFirstChild("RaceTransformed")
    if not energy or energy.Value < 1 or not transformed or transformed.Value then
        return
    end
    local awakening=(c and c:FindFirstChild("Awakening")) or localPlayer.Backpack:FindFirstChild("Awakening")
    if awakening and awakening:FindFirstChild("RemoteFunction") then pcall(function() awakening.RemoteFunction:InvokeServer(true) end) end
end

localPlayer.Idled:Connect(function()
    if not Settings["Anti AFK"] then
        return
    end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.zero)
    end)
end)

    -- Secret quest task engine
HiddenEvent = {
        progress = {},
        checked = 0,
        current = nil,
        step = "Idle",
        handlers = {},
        skipped = {},
        lastNotify = {},
    }

    GetHiddenProgress = function(arg)
        local flag

        if arg then
            flag = arg
        else
            local checked = HiddenEvent.checked
            flag = os.clock() - checked > 15
        end

        if flag then
            HiddenEvent.checked = os.clock()

            local ok, result = pcall(function()
                return ReplicatedStorage.Modules.Net["RF/RequestBonusMomentReplication"]:InvokeServer({ Type = "GetMomentProgress" })
            end)

            if ok and type(result) == "table" and type(result.Data) == "table" then
                ReportHiddenDone(HiddenEvent.progress, result.Data)
                HiddenEvent.progress = result.Data
            end
        end

        return HiddenEvent.progress
    end

    ReportHiddenDone = function(arg, arg2)
        local done = 0

        for k, v6 in pairs(arg2) do
            if type(v6) == "table" and v6.Completed then
                done += 1
                local flag = type(arg) == "table" and arg[k]

                if type(flag) == "table" and not flag.Completed then
                    HiddenNotify((tostring(k):match("([^/]+)$") or tostring(k)) .. " completed", "done" .. tostring(k), "reward", { SubContent = done .. "/39 secret quests", Duration = 8 })
end
            end
        end

        HiddenEvent.done = done
    end

    HiddenNotify = function(arg, key, arg2, arg3)
        key = key or arg
        if os.clock() - (HiddenEvent.lastNotify[key] or 0) < 20 then
            return
        end
        HiddenEvent.lastNotify[key] = os.clock()
        local tbl9 = arg3 or {}
        tbl9.Key = key
        QuestNotify("Hidden Event", arg, arg2 or "info", tbl9)
    end

    SetHiddenStep = function(step)
        if step ~= HiddenEvent.step then
            local stepShape = tostring(step):gsub("%d+", "#")

            if stepShape ~= HiddenEvent.stepShape then
                HiddenEvent.stepShape = stepShape
                QuestLog("Hidden", step)
            end
        end

        HiddenEvent.step = step
    end

    HiddenModules = setmetatable({}, { __index = function(arg, arg2)
        local handlers = {
            Controller = function()
                return require(ReplicatedStorage.Controllers.BonusMomentsController)
            end,
            Guide = function()
                return require(ReplicatedStorage.BonusMomentsGuide)
            end,
            Map = function()
                return require(ReplicatedStorage.Definitions.Map)
            end,
            NpcList = function()
                return require(ReplicatedStorage.NPCManager.NPCList)
            end,
            Dialogues = function()
                return require(ReplicatedStorage.DialoguesList)
            end,
            RegisterAttack = function()
                local modules = ReplicatedStorage:FindFirstChild("Modules")
                local net = modules and modules:FindFirstChild("Net")
                return net and net:WaitForChild("RE/RegisterAttack", 5) or nil
            end,
            RegisterHit = function()
                local modules = ReplicatedStorage:FindFirstChild("Modules")
                local net = modules and modules:FindFirstChild("Net")
                return net and require(net):RemoteEvent("RegisterHit", true) or nil
            end,
        }

        local loader = handlers[arg2]
        if not loader then
            return nil
        end
        local ok, v6 = pcall(loader)
        if ok and v6 ~= nil then
            rawset(arg, arg2, v6)
            return v6
        end
        return nil
    end })

    GetHiddenIsland = function(arg)
        HiddenEvent.islands = HiddenEvent.islands or {}

        if HiddenEvent.islands[arg] == nil then
            local mapModule = HiddenModules.Map
            local v6 = mapModule and mapModule.findCurrentMap and mapModule.findCurrentMap()
            local v7 = pairs
            local islands = v6 and v6.Islands or {}

            for _, island in v7(islands) do
                if island.Index and island.Index.Key == arg then
                    HiddenEvent.islands[arg] = island
                end
            end
        end

        return HiddenEvent.islands[arg]
    end

    GetHiddenMoment = function(arg)
        local controller = HiddenModules.Controller
        local moments = controller and controller.GetLoadedMoments and controller:GetLoadedMoments()
        return moments and moments[arg] or nil
    end

    GetHiddenQuestDefinition = function(name)
        for _, quest in ipairs(HiddenQuests or {}) do
            if quest.Name == name then
                return quest
            end
        end
        return nil
    end

    IsHiddenTaskLockValid = function(progress)
        local name = HiddenEvent.taskLock
        if not name then
            return false
        end

        local quest = GetHiddenQuestDefinition(name)
        if not quest then
            HiddenEvent.taskLock = nil
            HiddenEvent.taskLockSince = nil
            return false
        end

        local key = "Sea1/" .. quest.Island .. "/" .. quest.Name
        if progress and progress[key] == true then
            HiddenEvent.taskLock = nil
            HiddenEvent.taskLockSince = nil
            return false
        end

        local moment = GetHiddenMoment(name)

        if moment and moment.Active ~= false then
            HiddenEvent.taskLockSince = HiddenEvent.taskLockSince or tick()
            return true
        end

        if tick() - (HiddenEvent.taskLockSince or tick()) <= 15 then
            return true
        end

        HiddenEvent.taskLock = nil
        HiddenEvent.taskLockSince = nil
        return false
    end

    LockHiddenTask = function(name)
        if not name then
            return
        end
        if HiddenEvent.taskLock ~= name then
            HiddenEvent.taskLock = name
            HiddenEvent.taskLockSince = tick()
            print("[SecretQuest][Priority] LOCK " .. tostring(name))
        end
    end

    UnlockHiddenTask = function(name, reason)
        if HiddenEvent.taskLock == name then
            print("[SecretQuest][Priority] UNLOCK " .. tostring(name) .. (reason and (" | " .. tostring(reason)) or ""))
            HiddenEvent.taskLock = nil
            HiddenEvent.taskLockSince = nil
        end
    end

    HiddenRelease = function()
        local anchored = HiddenEvent.anchored

        if anchored and anchored.Parent then
            anchored.Anchored = false
        end

        HiddenEvent.anchored = nil
    end

    HiddenMove = function(arg)
        HiddenRelease()

        if Settings["Auto Secret Quest"] then
            ToTarget(arg)
        end
    end

    HiddenGoTo = function(arg, arg2)
        if localPlayer:DistanceFromCharacter(arg) <= (arg2 or 8) then
            cancelTween()
            return true
        end
        HiddenMove(CFrame.new(arg))
        return false
    end

    HiddenGoToIsland = function(arg)
        local v6 = GetHiddenIsland(arg)
        if not v6 then
            return
        end
        SetHiddenStep("Travel to " .. arg)
        local position = v6.TeleportPoints[1].Position
        local v7 = nil

        for _, child in ipairs(workspace._WorldOrigin.Locations:GetChildren()) do
            if child.Name == v6.Reference.Location then
                local magnitude = (child.Position - v6.World.Position).Magnitude

                if not v7 or magnitude < v7 then
                    position = child.Position
                    v7 = magnitude
                end
            end
        end

        return HiddenGoTo(position + Vector3.new(0, 30, 0), 150)
    end

    HiddenHold = function(arg)
        local humanoidRootPart = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            return
        end

        if (humanoidRootPart.Position - arg.Position).Magnitude > 3 then
            HiddenMove(arg)
            return
        end

        cancelTween()
        if HiddenEvent.anchored ~= humanoidRootPart then
            humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
            humanoidRootPart.Anchored = true
            HiddenEvent.anchored = humanoidRootPart
        end

        HiddenEvent.holdTime = tick()
        TweenHoldUntil = tick() + 1
    end

    SweepHiddenTrigger = function(arg, arg2, arg3)
        HiddenRelease()
        local character = localPlayer.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        character = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoidRootPart or not character then
            return
        end
        HiddenEvent.walking = true
        local floatForce = humanoidRootPart:FindFirstChild("FloatForce")
        local maxForce = floatForce and floatForce.MaxForce

        if floatForce then
            floatForce.MaxForce = Vector3.zero
        end

        clearCharacterNoclip()
        humanoidRootPart.CFrame = CFrame.new(arg2)
        humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
        task.wait(0.4)
        character:MoveTo(arg3)
        local now = tick()

        while true do
            task.wait(0.1)
            tbl3.LastCall = tick()
            TweenHoldUntil = tick() + 1
            if not ((humanoidRootPart.Position - arg3).Magnitude < 6 or tick() - now > 6 or not humanoidRootPart.Parent) then
                continue
            end
            break
        end

        if floatForce and floatForce.Parent then
            floatForce.MaxForce = maxForce
        end

        HiddenEvent.walking = false
    end

    HiddenDialoguePriority = {
        "not this time",
        "help hasan",
        "return the hat",
        "you're welcome",
        "hand over",
        "claim",
        "reward",
        "i'll get it",
        "accept",
        "let's go",
        "start",
        "yes",
        "sure",
        "okay",
        "go on",
        "continue",
        "so go get it back",
    }

    HiddenDialogueAvoid = {
        "walk away",
        "leave",
        "nevermind",
        "never mind",
        "not now",
        "maybe later",
        "no thanks",
        "no, ",
        "cancel",
        "skip",
        "bye",
        "goodbye",
        "forget it",
        "i'll pass",
        "decline",
        "quit",
        "exit",
        "stop",
    }

    PickHiddenDialogue = function(arg)
        local DialogueController = require(ReplicatedStorage.DialogueController)
        if not DialogueController.Active then
            return false
        end
        local ok, result = pcall(DialogueController.getActiveDialogue)
        ok = ok and result and result._pageStack and result._pageStack[#result._pageStack]
        if not ok then
            return false
        end
        local options2 = ok._options or {}
        if #options2 == 0 then
            pcall(DialogueController.advance)
            return false
        end
        local v6 = ipairs
        arg = arg or {}

        for _, v7 in v6(arg) do
            for _, v8 in ipairs(options2) do
                if string.find(string.lower(type(v8._text) == "table" and table.concat(v8._text, " ") or tostring(v8._text)), string.lower(v7), 1, true) then
                    pcall(DialogueController.select, v8)
                    return true
                end
            end
        end

        return false
    end

    -- [UPGRADED] Click/advance visible Blox Fruits PlayerGui dialogue boxes (including narration "..." boxes)
    local function AdvancePlayerGuiDialogue()
        local pg = localPlayer and localPlayer:FindFirstChild("PlayerGui")
        if not pg then return false end

        local dialogueRoots = {}
        local mainGui = pg:FindFirstChild("Main")
        if mainGui then
            local d1 = mainGui:FindFirstChild("Dialogue")
            if d1 and d1:IsA("GuiObject") and d1.Visible then
                table.insert(dialogueRoots, d1)
            end
        end
        for _, child in ipairs(pg:GetChildren()) do
            if child:IsA("ScreenGui") and child.Enabled then
                local lname = child.Name:lower()
                if lname:find("dialogue", 1, true) or lname:find("dialog", 1, true) then
                    table.insert(dialogueRoots, child)
                end
            end
        end

        if #dialogueRoots == 0 then
            return false
        end

        local function fireButton(btn)
            local ok = false
            if type(getconnections) == "function" then
                for _, conn in ipairs(getconnections(btn.MouseButton1Click)) do
                    if conn.Function then pcall(conn.Function); ok = true end
                end
                for _, conn in ipairs(getconnections(btn.Activated)) do
                    if conn.Function then pcall(conn.Function); ok = true end
                end
            end
            if not ok and type(firesignal) == "function" then
                ok = pcall(firesignal, btn.MouseButton1Click) or pcall(firesignal, btn.Activated)
            end
            return ok
        end

        local bestOption, fallbackOption, clickBox = nil, nil, nil
        for _, root in ipairs(dialogueRoots) do
            for _, d in ipairs(root:GetDescendants()) do
                if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 10 and d.AbsoluteSize.Y > 10 then
                    local txt = ""
                    if d:IsA("TextButton") then
                        txt = string.lower(d.Text or "")
                    else
                        local tl = d:FindFirstChildWhichIsA("TextLabel")
                        if tl then txt = string.lower(tl.Text or "") end
                    end
                    local lname = string.lower(d.Name)
                    if lname:find("cancel", 1, true) or txt == "nevermind" or txt == "cancel" or txt == "no" then
                        -- skip cancel buttons unless nothing else exists
                    else
                        local matchedPrio = false
                        for _, kw in ipairs(HiddenDialoguePriority or {}) do
                            if txt ~= "" and txt:find(string.lower(kw), 1, true) then
                                matchedPrio = true
                                break
                            end
                        end
                        if matchedPrio and not bestOption then
                            bestOption = d
                        elseif (lname:find("option", 1, true) or lname:find("continue", 1, true) or lname:find("next", 1, true) or txt == "continue" or txt == "next" or txt == "ok" or txt == "yes") and not fallbackOption then
                            fallbackOption = d
                        elseif not clickBox then
                            clickBox = d
                        end
                    end
                end
            end
        end

        local chosen = bestOption or fallbackOption or clickBox
        if chosen then
            fireButton(chosen)
            return true
        end

        -- Narration box with no GuiButton (e.g. "..." chest/story narration): tap center of visible dialogue frame
        local box = dialogueRoots[1]
        if box and box:IsA("GuiObject") and box.AbsoluteSize.X > 40 and box.AbsoluteSize.Y > 20 then
            local cx = box.AbsolutePosition.X + box.AbsoluteSize.X * 0.5
            local cy = box.AbsolutePosition.Y + box.AbsoluteSize.Y * 0.5 + 36
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                task.wait(0.03)
                VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
            end)
            return true
        end

        return false
    end

    AutoHiddenDialogue = function()
        if tick() < (HiddenEvent.talking or 0) then
            HiddenEvent.strayDialogue = nil
            return
        end

        if PickHiddenDialogue(HiddenDialoguePriority) then
            HiddenEvent.strayDialogue = nil
            return
        end

        local okCtrl, DialogueController = pcall(require, ReplicatedStorage.DialogueController)
        if okCtrl and DialogueController and DialogueController.Active then
            local ok, result = pcall(DialogueController.getActiveDialogue)
            local pageStack = ok and result and result._pageStack and result._pageStack[#result._pageStack]
            local opts = pageStack and (pageStack._options or {}) or {}

            if #opts == 0 then
                -- Narration / typewriter page: advance immediately
                pcall(DialogueController.advance)
                pcall(AdvancePlayerGuiDialogue)
                HiddenEvent.strayDialogue = nil
                return
            end

            if tick() > (HiddenEvent.dialogueBusy or 0) then
                -- Try first non-cancel option if dialogue stays open > 0.8s
                HiddenEvent.strayDialogue = HiddenEvent.strayDialogue or tick()
                local elapsed = tick() - HiddenEvent.strayDialogue
                if elapsed > 0.8 and elapsed <= 1.6 then
                    pcall(DialogueController.select, opts[1])
                elseif elapsed > 1.6 then
                    HiddenEvent.strayDialogue = nil
                    pcall(DialogueController.close)
                end
            end
            return
        end

        -- Fallback: even if DialogueController.Active is false, advance any visible PlayerGui narration dialogue
        if AdvancePlayerGuiDialogue() then
            HiddenEvent.strayDialogue = nil
        else
            HiddenEvent.strayDialogue = nil
        end
    end

    HiddenDialogueLoop = function()
        local lastAutoPromptAt = 0
        while true do
            if Settings["Auto Secret Quest"] then
                pcall(AutoHiddenDialogue)
                if tick() - lastAutoPromptAt >= 1.5 then
                    pcall(function()
                        local pg = localPlayer and localPlayer:FindFirstChild("PlayerGui")
                        local ppGui = pg and pg:FindFirstChild("ProximityPrompts")
                        if ppGui then
                            local hasVisiblePrompt = false
                            for _, d in ipairs(ppGui:GetDescendants()) do
                                if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 10 then
                                    hasVisiblePrompt = true
                                    break
                                end
                            end
                            if hasVisiblePrompt then
                                local c = localPlayer.Character
                                local hrp = c and c:FindFirstChild("HumanoidRootPart")
                                if hrp and type(FindHiddenPromptNear) == "function" and type(HoldHiddenPrompt) == "function" then
                                    local nearPrompt = FindHiddenPromptNear({ workspace }, hrp.Position, 18)
                                    if nearPrompt then
                                        lastAutoPromptAt = tick()
                                        HoldHiddenPrompt(nearPrompt)
                                    end
                                end
                            end
                        end
                    end)
                end
                task.wait(0.3)
            else
                task.wait(0.5)
            end
        end
    end

    HiddenMaterialMobs = {
        ["Yeti Fur"] = { mobs = { "Snow Bandit", "Snowman" }, center = Vector3.new(1350, 60, -1300) },
        Leather = { mobs = { "Brute", "Pirate" }, center = Vector3.new(-1436, 28, 4357) },
        ["Scrap Metal"] = { mobs = { "Brute", "Pirate" }, center = Vector3.new(-1436, 28, 4357) },
        ["Magma Ore"] = { mobs = { "Military Soldier", "Military Spy" }, center = Vector3.new(-5300, 20, 8500) },
        ["Angel Wings"] = { mobs = { "Shanda" }, center = Vector3.new(-7783, 5576, -519) },
        ["Fish Tail"] = { mobs = { "Fishman Warrior", "Fishman Commando" }, center = Vector3.new(61000, 23, 1300) },
    }

    CountHiddenMaterial = function(arg)
        local v6, v7, v8 = ipairs(GetInventoryItems() or {})
        local n = 0

        for _, v9 in v6, v7, v8 do
            if tostring(v9.Name) == arg then
                n = tonumber(v9.Count) or tonumber(v9.Amount) or 1
            end
        end

        return n
    end

    FarmHiddenMaterial = function(arg, arg2)
        local v6 = HiddenMaterialMobs[arg]
        if not v6 then
            return
        end
        arg2 = arg2 or 1
        local now = tick()
        local now2 = tick()
        local str2

        while true do

            local center = v6.center
            if arg == "Angel Wings" then
                pcall(function()
                    local spawnFolder = ReplicatedStorage:FindFirstChild("FortBuilderReplicatedSpawnPositionsFolder")
                    local marker = spawnFolder and spawnFolder:FindFirstChild("Shanda")
                    if marker then
                        center = marker:GetPivot().Position
                    end
                end)
            end
            local v7 = FindHiddenEnemy(v6.mobs, center, 1500)

            if not v7 then
                HiddenGoTo(center, 120)
                str2 = "Look for " .. v6.mobs[1] .. " to farm " .. arg
                task.wait(0.2)
            else
                str2 = "Farm " .. arg .. " from " .. v7.Name
                HiddenEvent.stallGrace = tick() + 20
                SizePart(v7)
                BringMob(v7)
                UsedualFlock()
                HiddenMove(GetHiddenFarmCFrame(v7))
                getgenv().ClickM1(v7, true)
                task.wait()
            end

            local flag

            if tick() - now2 > 4 then
                local now3 = tick()

                if not (arg2 <= CountHiddenMaterial(arg)) then
                    now2 = now3
                    flag = tick() - now > 45 or not Settings["Auto Secret Quest"]

                    if flag then
                        break
                    else
                        continue
                    end
                end
            else
                flag = tick() - now > 45 or not Settings["Auto Secret Quest"]

                if flag then
                    break
                else
                    continue
                end
            end

            break
        end

        return str2
    end

    FindHiddenWaterSpot = function()
        local humanoidRootPart = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            return
        end
        local GetWaterHeightAtLocation = require(ReplicatedStorage.Util.GetWaterHeightAtLocation)
        local raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
        raycastParams.FilterDescendantsInstances = { localPlayer.Character, workspace.Characters, workspace.Enemies }

        local function fn(arg)
            local ok, result = pcall(GetWaterHeightAtLocation, arg)
            return ok and tonumber(result)
        end

        local function fn2(arg, arg2)
            local hit = workspace:Raycast(Vector3.new(arg.X, arg2 + 200, arg.Z), Vector3.new(0, -500, 0), raycastParams)
            return hit and hit.Position or nil
        end

        for i_ = 15, 400, 15 do
            for i_2 = 0, 11 do
                local v6 = math.rad(i_2 * 30)
                local sin = math.sin
                local vector = Vector3.new(math.cos(v6), 0, sin(v6))
                local n = humanoidRootPart.Position + vector * i_
                local v7 = fn(n)

                if v7 then
                    local v8 = fn2(n, v7)

                    if v8 and v8.Y >= v7 - 1 then
                        local n3 = n + vector * 14
                        local v9 = fn(n3)
                        local v10 = v9 and fn2(n3, v9)
                        if v9 and (not v10 or v10.Y < v9 - 2) then
                            return Vector3.new(v8.X, v8.Y + 3, v8.Z), Vector3.new(n3.X, v9, n3.Z)
                        end
                    end
                end
            end
        end
    end

    TalkFishermanDialogue = function(arg, arg2, arg3)
        local DialogueController = require(ReplicatedStorage.DialogueController)
        HiddenEvent.dialogueBusy = tick() + (arg3 or 20) + 4
        pcall(DialogueController.close)
        task.wait(0.4)
        local fisherman = HiddenModules.NpcList.List.Fisherman
        if not fisherman then
            return false
        end
        local ok, result = pcall(fisherman.DialogueCallback)
        if not ok or not result then
            return false
        end
        task.spawn(pcall, DialogueController.start, result)
        local now = tick()
        local n = 1

        while true do
            task.wait(0.4)
            local ok2, result2 = pcall(DialogueController.getActiveDialogue)
            local pageStack = ok2 and result2 and result2._pageStack and result2._pageStack[#result2._pageStack]

            if pageStack then
                local options2 = pageStack._options or {}

                if #options2 == 0 then
                    pcall(DialogueController.advance)
                else
                    local v6 = nil

                    for _, v7 in ipairs(options2) do
                        local v8 = string.lower(type(v7._text) == "table" and table.concat(v7._text, " ") or tostring(v7._text))
                        local v9 = ipairs
                        local tbl9 = arg or {}

                        for _, v10 in v9(tbl9) do
                            if not v6 and string.find(v8, string.lower(v10), 1, true) then
                                v6 = v7
                            end
                        end
                    end

                    pcall(DialogueController.select, v6 or options2[1])
                    n += 1
                end
            end

            local flag = arg2 and arg2() or n > 6

            if not flag then
                flag = tick() - now > (arg3 or 15)
            end

            if not flag then
                continue
            end
            break
        end

        task.wait(0.5)
        pcall(DialogueController.close)
        return arg2 and arg2() or true
    end

    GoToFisherman = function()
        local fisherman = workspace.NPCs:FindFirstChild("Fisherman")
        fisherman = fisherman and fisherman:GetPivot().Position or Vector3.new(1065, 6, -1083)
        if localPlayer:DistanceFromCharacter(fisherman) <= 12 then
            return true
        end

        if Settings["Auto Secret Quest"] then
            return HiddenSettle(fisherman + Vector3.new(0, 1.5, 4), 10)
        end
        ToTarget(CFrame.new(fisherman + Vector3.new(0, 1.5, 4)))
        return false
    end

    CountFishingBait = function(arg)
        local v6 = ipairs
        local tbl9 = GetInventoryItems() or {}

        for _, v7 in v6(tbl9) do
            if tostring(v7.Name) == arg then
                return tonumber(v7.Count) or tonumber(v7.Amount) or 1
            end
        end

        return 0
    end

    BuyHiddenFishingGear = function(arg)
        local selectBait = arg or Settings["Select Bait"] or "Basic Bait"
        if DetectRod() and CountFishingBait(selectBait) > 0 then
            return true
        end

        if not GoToFisherman() then
            return false
        end

        if tick() - (HiddenEvent.rodAsked or 0) < 20 then
            return DetectRod() ~= nil
        end
        HiddenEvent.rodAsked = tick()

        if not DetectRod() then
            TalkFishermanDialogue({ "Thanks" }, function()
                return DetectRod() ~= nil
            end, 15)
        end

        if DetectRod() and CountFishingBait(selectBait) <= 0 then
            local v6 = CountFishingBait(selectBait)

            TalkFishermanDialogue({ "Bait", selectBait, "Craft", "Buy", "Confirm", "Yes" }, function()
                return CountFishingBait(selectBait) > v6
            end, 20)
        end

        return DetectRod() ~= nil
    end

    RunHiddenFishing = function()
        if not DetectRod() then
            if not BuyHiddenFishingGear() then
                HiddenNotify("Getting a Fishing Rod from the Fisherman for Chef's Kiss", "chefrod", "start")
                return "Get a Fishing Rod from the Fisherman"
            end
            DetectRod()
        end

        local selectBait = Settings["Select Bait"] or "Basic Bait"
        local fishingData = localPlayer.Data:FindFirstChild("FishingData")
        fishingData = fishingData and fishingData:GetAttribute("SelectedBait")

        if not fishingData or fishingData == "None" then
            if CountFishingBait(selectBait) > 0 then
                CommF:InvokeServer("LoadItem", selectBait, { "Usables" })
                task.wait(0.5)
            elseif not BuyHiddenFishingGear(selectBait) then
                return "Buy fishing bait from the Fisherman"
            end
        end

        local fishSpot = HiddenEvent.fishSpot

        if fishSpot then
            fishSpot = tick() - (HiddenEvent.fishSpotAt or 0) > 120
        end

        if fishSpot then
            HiddenEvent.fishSpot = nil
        end

        if not HiddenEvent.fishSpot then
            local v6 = HiddenEvent
            local v7 = HiddenEvent
            local v8, v9 = FindHiddenWaterSpot()
            v6.fishSpot = v8
            v7.fishWater = v9
            HiddenEvent.fishSpotAt = tick()
        end

        local fishSpot2 = HiddenEvent.fishSpot
        if not fishSpot2 then
            return "Looking for a shore to fish from"
        end

        if localPlayer:DistanceFromCharacter(fishSpot2) > 10 then
            HiddenMove(CFrame.new(fishSpot2, HiddenEvent.fishWater or fishSpot2 + Vector3.new(0, 0, 5)))
            return "Go to the shore to fish"
        end
        HiddenHold(CFrame.new(fishSpot2, HiddenEvent.fishWater or fishSpot2 + Vector3.new(0, 0, 5)))
        pcall(RunFishingCycle)
        task.wait(0.4)
        return "Fishing at the shore for Chef's Kiss"
    end

    GetHiddenFishCount = function()
        local tbl9 = {}

        for _, child in ipairs(ReplicatedStorage.FishReplicated.FishData:GetChildren()) do
            tbl9[child.Name] = true
        end

        local v6, v7, v8 = ipairs(GetInventoryItems() or {})
        local n = 0

        for _, v9 in v6, v7, v8 do
            if tbl9[tostring(v9.Name)] then
                n += tonumber(v9.Count) or 1
            end
        end

        return n
    end

    PrepareHiddenChef = function(arg)
        if arg["Sea1/Pirate Village/Chef's Kiss"] == true then
            return
        end

        if CountHiddenMaterial("Yeti Fur") < 1 then
            HiddenEvent.current = "Chef's Kiss"
            HiddenEvent.prepUntil = tick() + 60
            SetHiddenStep(FarmHiddenMaterial("Yeti Fur", 1) or "Farm Yeti Fur for Chef's Kiss")
            return true
        end

        if GetHiddenFishCount() < 1 then
            HiddenEvent.current = "Chef's Kiss"
            HiddenEvent.prepUntil = tick() + 60
            SetHiddenStep(RunHiddenFishing() or "Fishing for Chef's Kiss")
            return true
        end

        HiddenEvent.prepUntil = nil
    end

    GatherChefIngredients = function()
        local text = HiddenEvent.chefMissing and HiddenEvent.chefMissing.text or ""
        local v6 = string.lower(text)

        for k in pairs(HiddenMaterialMobs) do
            if string.find(text, k, 1, true) and CountHiddenMaterial(k) < 1 then
                local v7 = FarmHiddenMaterial(k)
                if v7 then
                    return v7
                end
            end
        end

        local flag = string.find(v6, "fish", 1, true) ~= nil

        if not flag then
            for _, child in ipairs(ReplicatedStorage.FishReplicated.FishData:GetChildren()) do
                if string.find(text, child.Name, 1, true) then
                    flag = true
                    break
                end
            end
        end

        if flag then
            local v7 = RunHiddenFishing()
            if v7 then
                return v7
            end
        end

        if string.find(v6, "material", 1, true) or string.find(v6, "ingredient", 1, true) then
            for k in pairs(HiddenMaterialMobs) do
                if CountHiddenMaterial(k) > 0 then
                    return
                end
            end

            local v7 = FarmHiddenMaterial("Yeti Fur", 1)
            if v7 then
                return v7
            end
        end
    end

    ResetHiddenMomentFlag = function(arg, arg2, arg3)
        for _, v6 in pairs(getgc()) do
            if type(v6) == "function" and islclosure(v6) and debug.info(v6, "n") == arg2 and string.find(tostring(debug.info(v6, "s")), arg, 1, true) then
                local ok, result = pcall(debug.getupvalues, v6)

                if ok and type(result[arg3]) == "boolean" then
                    pcall(debug.setupvalue, v6, arg3, false)
                end
            end
        end
    end

    TalkHiddenQuestNpc = function(arg, arg2)
        pcall(function()
            local v6 = HiddenModules.NpcList.List[arg].DialogueCallback()

            if type(v6) == "table" and type(v6.Get) == "function" then
                v6:Get()
            end
        end)

        task.wait(0.6)
        local v6 = GetHiddenDialogueKey(arg)

        if v6 then
            pcall(HiddenModules.Guide.interactQuestGiver, v6)
        end

        return RunHiddenDialogue(arg2, 10)
    end

    RunHiddenDialogue = function(arg, arg2)
        local DialogueController = require(ReplicatedStorage.DialogueController)
        local now = tick()
        HiddenEvent.dialogueBusy = tick() + (arg2 or 12) + 2
        local flag = false

        while true do
            task.wait(0.3)
            HiddenEvent.stallGrace = tick() + 20

            if PickHiddenDialogue(arg) then
                flag = true
            end

            local flag2 = flag and not DialogueController.Active

            if not flag2 then
                flag2 = tick() - now > (arg2 or 12)
            end

            if not flag2 then
                continue
            end
            break
        end

        if flag and DialogueController.Active then
            task.wait(1)
            pcall(DialogueController.close)
        end

        return flag
    end

    HiddenSettle = function(arg, arg2)
        if not HiddenGoTo(arg, arg2) then
            HiddenEvent.arrived = nil
            return false
        end
        HiddenHold(CFrame.new(arg))
        HiddenEvent.arrived = HiddenEvent.arrived or tick()

        if not game:GetService("CollectionService"):HasTag(localPlayer, "Teleporting") then
            HiddenEvent.teleportTag = nil
        else
            HiddenEvent.teleportTag = HiddenEvent.teleportTag or tick()
        end

        local arrived = HiddenEvent.arrived
        local flag = tick() - arrived > 1.5

        if flag then
            flag = not HiddenEvent.teleportTag

            if not flag then
                local teleportTag = HiddenEvent.teleportTag
                flag = tick() - teleportTag > 6
            end
        end

        return flag
    end

    ListenHiddenMoment = function(arg, arg2)
        return ReplicatedStorage.Remotes.BonusMomentsRemoteEvent.OnClientEvent:Connect(function(arg3, arg4, ...)
            if arg3 == arg then
                arg2(arg4, ...)
            end
        end)
    end

    HitHiddenPart = function(arg)
        if localPlayer:DistanceFromCharacter(arg.Position) > 12 then
            HiddenMove(arg.CFrame * CFrame.new(0, 0, 6))
            return
        end
        HiddenHold(localPlayer.Character.HumanoidRootPart.CFrame)
        EquipHiddenWeapon("Melee")

        if os.clock() - (HiddenEvent.lastHit or 0) >= 0.4 then
            HiddenEvent.lastHit = os.clock()
            HiddenModules.RegisterAttack:FireServer(0.3)
            HiddenModules.RegisterHit:FireServer(arg)
        end
    end

    IsHiddenEnemyMine = function(arg)
        local attribute = arg:GetAttribute("LocalEnemy")
        if attribute and attribute ~= localPlayer.Name then
            return false
        end
        local num = tonumber(arg:GetAttribute("BossEngagedWith"))
        if num and num ~= localPlayer.UserId and not arg:GetAttribute("BossIndicatorAwakened") then
            return false
        end
        return true
    end

    IsHiddenTarget = function(arg)
        local humanoid = arg and arg.Parent and arg:FindFirstChildWhichIsA("Humanoid")
        return humanoid ~= nil and humanoid.Health > 0 and arg:FindFirstChild("HumanoidRootPart") ~= nil and IsHiddenEnemyMine(arg)
    end

    FindHiddenEnemyNear = function(arg, arg2)
        local huge = math.huge
        local v6 = nil

        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if IsHiddenTarget(child) and (child:GetPivot().Position - arg).Magnitude <= arg2 then
                local v7 = localPlayer:DistanceFromCharacter(child:GetPivot().Position)

                if v7 < huge then
                    huge = v7
                    v6 = child
                end
            end
        end

        return v6
    end

    FindHiddenEnemy = function(arg, arg2, arg3)
        local huge = math.huge
        local v6 = nil

        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if table.find(arg, child.Name) and IsHiddenTarget(child) and (child:GetPivot().Position - arg2).Magnitude <= arg3 then
                local v7 = localPlayer:DistanceFromCharacter(child:GetPivot().Position)

                if v7 < huge then
                    huge = v7
                    v6 = child
                end
            end
        end

        return v6
    end

    HiddenDodge = { untilTime = 0, target = nil, animations = {}, connection = nil, watching = false }
    IsHiddenDodging = function()return HiddenDodge.target~=nil and tick()<HiddenDodge.untilTime;end
    TriggerHiddenDodge = function(c)if HiddenDodge.target then HiddenDodge.untilTime=math.max(HiddenDodge.untilTime,tick()+math.clamp(c,0.3,8));end;end

    IsHiddenBoss = function(arg)
        if arg:GetAttribute("BossIndicatorAwakened") then
            return true
        end
        local v6 = ipairs
        local tbl9 = HiddenQuests or {}

        for _, v7 in v6(tbl9) do
            if v7.BossNames and table.find(v7.BossNames, arg.Name) then
                return true
            end
        end

        return false
    end

    OnHiddenEnemyAnimation = function(track)
        if track.Looped then
            return
        end

        local animationId = track.Animation and track.Animation.AnimationId or ""
        local now = tick()
        local record = HiddenDodge.animations[animationId]

        if not record or now - record.since > 20 then
            record = {count = 0, since = now}
            HiddenDodge.animations[animationId] = record
        end

        record.count += 1
        if record.count > 4 then
            return
        end

        task.wait(0.05)
        if track.IsPlaying and track.Length >= 0.9 then
            TriggerHiddenDodge(track.Length / math.max(track.Speed, 0.1) + 0.3)
        end
    end

    OnHiddenEnemySkill = function(object)
        if not HiddenDodge.target then
            return
        end
        if not object:IsA("BodyGyro") and not object:IsA("BodyPosition")
            and not string.find(object.Name, "KiBlast", 1, true) then
            return
        end

        local model = object.Parent
        while model and model.Parent ~= workspace.Enemies do
            model = model.Parent
        end

        local root = model and model:FindFirstChild("HumanoidRootPart")
        if not root then
            return
        end
        if model ~= HiddenDodge.target and localPlayer:DistanceFromCharacter(root.Position) > 70 then
            return
        end

        local startedAt = tick()
        TriggerHiddenDodge(1)
        while object.Parent and HiddenDodge.target and tick() - startedAt < 8 do
            TriggerHiddenDodge(0.5)
            task.wait(0.2)
        end
    end

    WatchHiddenEnemy = function(target)
        if HiddenDodge.target == target then
            return
        end
        StopHiddenDodge()
        HiddenDodge.target = target
        local humanoid = target:FindFirstChildOfClass("Humanoid")

        if humanoid then
            humanoid = humanoid:FindFirstChildOfClass("Animator") or humanoid
        end

        if humanoid then
            HiddenDodge.connection = humanoid.AnimationPlayed:Connect(OnHiddenEnemyAnimation)
        end

        if not HiddenDodge.watching then
            HiddenDodge.watching = true
            workspace.Enemies.DescendantAdded:Connect(OnHiddenEnemySkill)
        end
    end

    StopHiddenDodge = function()
        if HiddenDodge.connection then
            HiddenDodge.connection:Disconnect()
            HiddenDodge.connection = nil
        end

        table.clear(HiddenDodge.animations)
        HiddenDodge.target = nil
        HiddenDodge.untilTime = 0
    end
GetHiddenFarmCFrame = function(character)
    local root = character.HumanoidRootPart
    local useFruit = Settings["Select Weapon"] == "Blox Fruit"
    local height = HiddenEvent.farmHeight or (useFruit and (getgenv().YPosFruit or 20) or 20)
    local verticalOffset = height

    if IsHiddenDodging() then
        verticalOffset = verticalOffset + (IsHiddenBoss(character) and 40 or 25)
    end

    local horizontalOffset = useFruit and -7 or 7
    return root.CFrame * CFrame.new(horizontalOffset, verticalOffset, 0)
end

    -- [UPGRADED] Auto-Transform Buddha helper (if player owns Buddha-Buddha fruit)
    local function TryTransformBuddha()
        local c = localPlayer.Character
        if not c or c:GetAttribute("Transformed") then
            return
        end
        local buddhaTool = c:FindFirstChild("Buddha-Buddha") or localPlayer.Backpack:FindFirstChild("Buddha-Buddha")
        local hum = c:FindFirstChildOfClass("Humanoid")
        if buddhaTool and hum then
            if buddhaTool.Parent ~= c then
                pcall(function() hum:EquipTool(buddhaTool) end)
                task.wait(0.1)
            end
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Z, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Z, false, game)
            end)
        end
    end

    -- [UPGRADED] KillHiddenEnemy with Safe Mode (HP < 30% retreat) & Auto-Buddha
    KillHiddenEnemy = function(fighting)
        local now = tick()
        local v6 = IsHiddenBoss(fighting)
        local n = v6 and 180 or 45
        HiddenEvent.fighting = fighting
        WatchHiddenEnemy(fighting)

        if v6 then
            pcall(TryTransformBuddha)
        end

        while true do
            task.wait()

            if not fighting:FindFirstChild("HumanoidRootPart") then
                break
            else
                -- Safe Mode: hover high to regenerate when HP drops below 30%
                local myChar = localPlayer.Character
                local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
                local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                if myHum and myRoot and myHum.MaxHealth > 0 and (myHum.Health / myHum.MaxHealth) < 0.30 then
                    Runtime.Status = "Safe Mode: HP < 30%, healing safely in air"
                    local safePos = myRoot.CFrame + Vector3.new(0, 160, 0)
                    local safeStart = tick()
                    while Settings["Auto Secret Quest"]
                        and myHum.Parent and myHum.Health > 0
                        and (myHum.Health / myHum.MaxHealth) < 0.65
                        and tick() - safeStart < 25
                        and IsHiddenTarget(fighting) do
                        HiddenMove(safePos)
                        task.wait(0.25)
                    end
                    if not Settings["Auto Secret Quest"] or not IsHiddenTarget(fighting) then
                        break
                    end
                end

                SizePart(fighting)

                if not v6 then
                    BringMob(fighting)
                end

                UsedualFlock()
                local humanoidRootPart = fighting:FindFirstChild("HumanoidRootPart")

                if humanoidRootPart then
                    local cFrame = humanoidRootPart.CFrame
                    getgenv().AimPos = cFrame
                end

                HiddenMove(GetHiddenFarmCFrame(fighting))
                getgenv().ClickM1(fighting, true)
                local manualNoLongerAllowsCurrent = HiddenEvent.manualAllowedTasks ~= nil
                    and not HiddenEvent.manualAllowedTasks[HiddenEvent.current]
                if not (not IsHiddenTarget(fighting) or not Settings["Auto Secret Quest"] or manualNoLongerAllowsCurrent or tick() - now > n) then
                    continue
                end
                break
            end
        end

        HiddenEvent.fighting = nil
        StopHiddenDodge()
    end

    GetHiddenDialogueKey = function(arg)
        local v6 = HiddenModules.NpcList.List[arg]
        local tbl9 = {}
        local fn = nil

        fn = function(arg2, arg3)
            if type(arg2) ~= "function" or tbl9[arg2] or arg3 > 3 then
                return nil
            end
            tbl9[arg2] = true
            local ok, result = pcall(getconstants, arg2)
            local v7 = ipairs
            local tbl10 = ok and type(result) == "table" and result or {}

            for _, v8 in v7(tbl10) do
                if type(v8) == "string" and HiddenModules.Dialogues and rawget(HiddenModules.Dialogues, v8) ~= nil then
                    return v8
                end
            end

            local ok2, result2 = pcall(getupvalues, arg2)
            local v8 = pairs
            result2 = ok2 and type(result2) == "table" and result2 or {}

            for _, v9 in v8(result2) do
                local flag = fn(v9, arg3 + 1) or type(v9) == "table" and fn(rawget(v9, "original"), arg3 + 1)
                if flag then
                    return flag
                end
            end
        end

        return fn(v6 and v6.DialogueCallback, 0)
    end

    FindHiddenNpc = function(arg, arg2)
        for _, v6 in ipairs({ workspace.NPCs, ReplicatedStorage.NPCs }) do
            for _, child in ipairs(v6:GetChildren()) do
                if child:IsA("Model") and (child:GetPivot().Position - arg).Magnitude <= arg2 then
                    return child
                end
            end
        end
    end

    ClaimHiddenReward = function()
        local guide = HiddenModules.Guide
        local v6 = guide and guide.getRewardTracker and guide.getRewardTracker()
        local target = v6 and v6.Options and v6.Options.Target
        HiddenEvent.rewardSeen = HiddenEvent.rewardSeen or {}

        if typeof(target) == "Vector3" then
            HiddenEvent.rewardSeen[tostring(target)] = { position = target, time = tick() }
        end

        local rewardLock = HiddenEvent.rewardLock
        local v7 = rewardLock and HiddenEvent.rewardSeen[tostring(rewardLock)]
        local flag = not v7
        local flag2

        if flag then
            flag2 = flag
        else
            local time_ = v7.time
            flag2 = tick() - time_ > 8
        end

        if not flag2 then
            flag2 = tick() < (HiddenEvent.skipped["Reward:" .. tostring(rewardLock)] or 0)
        end

        if flag2 then
            local v8 = nil
            rewardLock = nil

            for k, v9 in pairs(HiddenEvent.rewardSeen) do
                local v10 = localPlayer:DistanceFromCharacter(v9.position)
                local time_ = v9.time
                local flag3 = tick() - time_ <= 8

                if flag3 then
                    flag3 = tick() >= (HiddenEvent.skipped["Reward:" .. k] or 0)
                end

                if flag3 and (not v8 or v10 < v8) then
                    rewardLock = v9.position
                    v8 = v10
                end
            end

            HiddenEvent.rewardLock = rewardLock
        end

        if typeof(rewardLock) ~= "Vector3" then
            return false
        end
        local reward = tostring(rewardLock)
        local v8 = FindHiddenNpc(rewardLock, 15)
        HiddenEvent.current = "Claim Reward"
        SetHiddenStep("Talk to " .. (v8 and v8.Name or "the quest giver") .. " for reward")
        if not v8 then
            HiddenGoTo(rewardLock + Vector3.new(0, 5, 0), 20)
            return true
        end

        if HiddenSettle(rewardLock + Vector3.new(0, 1.5, 4), 10) then
            HiddenEvent.dialogueBusy = tick() + 12

            pcall(function()
                local v9 = HiddenModules.NpcList.List[v8.Name].DialogueCallback()

                if type(v9) == "table" and type(v9.Get) == "function" then
                    v9:Get()
                end
            end)

            task.wait(1)
            local v9 = HiddenModules.Guide.getRewardTracker()
            local v10 = GetHiddenDialogueKey(v8.Name)

            if v10 and v9 and v9.Options and v9.Options.Target == rewardLock then
                HiddenModules.Guide.interactQuestGiver(v10)
            end

            HiddenEvent.checked = 0
            HiddenEvent.rewardSeen[tostring(rewardLock)] = nil
            HiddenEvent.rewardLock = nil
            local flag3 = false

            for i_ = 1, 8 do
                task.wait(0.5)
                local v11 = HiddenModules.Guide.getRewardTracker()
                flag3 = flag3 or v11 and v11.Options and v11.Options.Target == rewardLock
            end

            if flag3 then
                HiddenEvent.skipped["Reward:" .. reward] = tick() + 300
                HiddenNotify("Could not claim the reward from " .. v8.Name .. ", retry later", nil, "warning")
            else
                HiddenNotify("Claimed reward from " .. v8.Name, nil, "reward")
            end
        end

        return true
    end

    EquipHiddenWeapon = function(arg, allowAutoBuy)
        local character = localPlayer.Character
        local v6 = NameWeapon(arg, true)

        if arg == "Blox Fruit" then

            if not v6 then
                if os.clock() - (HiddenEvent.fruitEquipAttempt or 0) >= 0.75 then
                    HiddenEvent.fruitEquipAttempt = os.clock()
                    local resolvedTool = nil
                    pcall(function()
                        local methods = FunctionsHandler and FunctionsHandler.LocalPlayerController and FunctionsHandler.LocalPlayerController.Methods
                        if methods and methods.EquipTool then
                            resolvedTool = methods.EquipTool:Call("Blox Fruit")
                        end
                    end)
                    if typeof(resolvedTool) == "Instance" and resolvedTool:IsA("Tool") then
                        v6 = resolvedTool
                    end
                end
                if not v6 then
                    task.wait(0.12)
                    v6 = NameWeapon(arg, true)
                end
            end
            local deadline = os.clock() + 0.45
            while not v6 and os.clock() < deadline do
                task.wait(0.08)
                v6 = NameWeapon(arg, true)
            end
        else
            local flag = not v6 and os.clock() - (HiddenEvent.loadedWeapon or 0) > 5
            if flag then
                HiddenEvent.loadedWeapon = os.clock()
                for _, v7 in ipairs(GetInventoryItems()) do
                    if v7.Type == arg then
                        CommF:InvokeServer("LoadItem", v7.Name)
                        task.wait(0.5)
                        v6 = NameWeapon(arg, true)
                        break
                    end
                end
            end
        end

        local flag2 = not v6 and arg == "Gun" and allowAutoBuy ~= false

        if flag2 then
            flag2 = os.clock() - (HiddenEvent.boughtGun or 0) > 30
        end

        if flag2 then
            HiddenEvent.boughtGun = os.clock()
            QuestNotify("Hidden Event", "No gun in backpack or inventory, buying a Slingshot for the quest", "info", { Key = "hiddenbuygun" })

            pcall(function()
                CommF:InvokeServer("BuyItem", "Slingshot")
            end)

            task.wait(1)

            for _, v7 in ipairs(GetInventoryItems()) do
                if v7.Type == "Gun" then
                    CommF:InvokeServer("LoadItem", v7.Name)
                    task.wait(0.5)
                    break
                end
            end

            v6 = NameWeapon(arg, true)
        end

        if v6 and v6.Parent ~= character then
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid then pcall(function() humanoid:EquipTool(v6) end) end
        end

        return v6
    end

    GetHiddenState = function(arg, arg2)
        HiddenEvent.states = HiddenEvent.states or {}
        local tbl9 = HiddenEvent.states[arg]

        if not tbl9 then
            tbl9 = {}
            HiddenEvent.states[arg] = tbl9

            ListenHiddenMoment(arg, function(arg3, ...)
                local v6 = tbl9
                local v7 = table.pack(...)
                local v8 = arg2
                v7.n = 3 + v7.n - 1
                table.move(v7, 1, v7.n, 3, v7)
                v7[1] = v6
                v7[2] = arg3
                v8(table.unpack(v7, 1, v7.n))
            end)
        end

        return tbl9
    end

    FindTaggedPartNear = function(arg, arg2)
        for _, v6 in ipairs(game:GetService("CollectionService"):GetTagged("M1HitRegistry")) do
            if (v6.Position - arg).Magnitude <= arg2 then
                return v6
            end
        end
    end

    GetPrisonLocation = function(arg)
        local bonusMomentLocations = workspace.Map.Prison:FindFirstChild("BonusMoment_Locations", true)
        bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild(arg, true)
        return bonusMomentLocations and bonusMomentLocations:GetPivot().Position
    end

    FindHiddenEnemyMatch = function(arg, arg2, arg3)
        local huge = math.huge
        local v6 = nil

        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if IsHiddenTarget(child) and (child:GetPivot().Position - arg2).Magnitude <= arg3 then
                for _, v7 in ipairs(arg) do
                    if string.find(child.Name, v7, 1, true) then
                        local v8 = localPlayer:DistanceFromCharacter(child:GetPivot().Position)

                        if v8 < huge then
                            huge = v8
                            v6 = child
                        end

                        break
                    end
                end
            end
        end

        return v6
    end

    FindHiddenPromptNear = function(arg, arg2, arg3)
        local v6, v7, v8 = ipairs(arg)
        local v9 = nil
        local v10 = nil

        for _, v11 in v6, v7, v8 do
            for _, descendant in ipairs(HiddenGetDescendantsCached(v11)) do
                if descendant:IsA("ProximityPrompt") and descendant.Enabled then
                    local parent = descendant.Parent
                    local worldPosition = parent:IsA("Attachment") and parent.WorldPosition or parent:IsA("BasePart") and parent.Position or parent:IsA("Model") and parent:GetPivot().Position
                    local magnitude = worldPosition and (worldPosition - arg2).Magnitude

                    if magnitude and magnitude <= arg3 and (not v9 or magnitude < v9) then
                        v9 = magnitude
                        v10 = descendant
                    end
                end
            end
        end

        return v10
    end

    -- [UPGRADED] Bulletproof Mobile & PC ProximityPrompt trigger (supports both Tap & Hold)
    local function TriggerMobilePromptUI(holdDuration)
        local pg = localPlayer and localPlayer:FindFirstChild("PlayerGui")
        local ppGui = pg and pg:FindFirstChild("ProximityPrompts")
        if not ppGui then
            return false
        end
        local holdTime = math.max(0.08, (tonumber(holdDuration) or 0) + 0.18)
        for _, d in ipairs(ppGui:GetDescendants()) do
            if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 10 and d.AbsoluteSize.Y > 10 then
                local fired = false
                if type(getconnections) == "function" then
                    for _, conn in ipairs(getconnections(d.InputBegan)) do
                        if conn.Function then pcall(conn.Function); fired = true end
                    end
                    for _, conn in ipairs(getconnections(d.MouseButton1Down)) do
                        if conn.Function then pcall(conn.Function); fired = true end
                    end
                    if fired then
                        task.wait(holdTime)
                    end
                    for _, conn in ipairs(getconnections(d.MouseButton1Up)) do
                        if conn.Function then pcall(conn.Function) end
                    end
                    for _, conn in ipairs(getconnections(d.MouseButton1Click)) do
                        if conn.Function then pcall(conn.Function) end
                    end
                    for _, conn in ipairs(getconnections(d.Activated)) do
                        if conn.Function then pcall(conn.Function) end
                    end
                end
                if not fired then
                    local cx = d.AbsolutePosition.X + d.AbsoluteSize.X * 0.5
                    local cy = d.AbsolutePosition.Y + d.AbsoluteSize.Y * 0.5 + 36
                    pcall(function()
                        VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                        task.wait(holdTime)
                        VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
                    end)
                end
                return true
            end
        end
        return false
    end

    HoldHiddenPrompt = function(arg)
        if not arg or not arg.Parent then
            return
        end
        local dur = tonumber(arg.HoldDuration) or 0
        pcall(function()
            arg.RequiresLineOfSight = false
        end)

        -- Method 1: Native executor fireproximityprompt (instant for both tap & hold on Mobile/PC)
        if type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, arg)
            if dur > 0 then
                task.wait(0.1)
                pcall(fireproximityprompt, arg, dur + 0.2)
            end
        end

        -- Method 2: Roblox ProximityPrompt InputHoldBegin / InputHoldEnd (handles both tap=0 and hold>0)
        pcall(function()
            arg:InputHoldBegin()
            task.wait(dur > 0 and (dur + 0.25) or 0.08)
            arg:InputHoldEnd()
        end)

        -- Method 3: Mobile ProximityPrompts ScreenGui direct touch/press-and-hold fallback
        if arg and arg.Parent and arg.Enabled then
            pcall(TriggerMobilePromptUI, dur)
        end
    end

    FindTaggedPartIn = function(arg)
        if not arg then
            return nil
        end
        local v6 = nil
        local v7 = nil

        for _, v8 in ipairs(game:GetService("CollectionService"):GetTagged("M1HitRegistry")) do
            if v8:IsDescendantOf(arg) then
                local v9 = localPlayer:DistanceFromCharacter(v8.Position)

                if not v6 or v9 < v6 then
                    v6 = v9
                    v7 = v8
                end
            end
        end

        return v7
    end

    GetNpcPosition = function(arg)
        local v6 = workspace.NPCs:FindFirstChild(arg) or ReplicatedStorage.NPCs:FindFirstChild(arg)
        if v6 then
            return v6:GetPivot().Position
        end
        local v7 = require(ReplicatedStorage.NPCManager).getNPCsByName(arg)[1]
        local instance = v7 and v7._modelState and v7._modelState._instance
        return instance and instance:GetPivot().Position
    end

    HoistHiddenFlag = function(arg, arg2)
        local humanoidRootPart = localPlayer.Character.HumanoidRootPart
        local tbl9 = {}
        local flag = false

        local v6 = ListenHiddenMoment("Fortress Flagpole", function(arg3, arg4, arg5, arg6)
            if arg3 == "Shell" and typeof(arg4) == "Vector3" then
                table.insert(tbl9, { position = arg4, time = tick() + (arg5 or 1.4), radius = arg6 or 9 })
            elseif arg3 == "Completed" then
                flag = true
            end
        end)

        arg:FireServer("Hoist")
        local now = tick()
        local v7 = arg2

        while Settings["Auto Secret Quest"] and not flag and tick() - now < 100 and humanoidRootPart.Parent do
            task.wait(0.05)
            local flag2 = false

            for _, v8 in ipairs(tbl9) do
                local vector = Vector3.new(v7.X - v8.position.X, 0, v7.Z - v8.position.Z)

                if not flag2 then
                    local n = v8.time + 0.5
                    flag2 = tick() < n and vector.Magnitude < v8.radius + 4
                end
            end

            if flag2 then
                local v8 = nil

                for i_ = 0, 330, 30 do
                    for _, v9 in ipairs({ 2, 7, 12, 15 }) do
                        local n = arg2 + Vector3.new(math.cos(math.rad(i_)) * v9, 0, math.sin(math.rad(i_)) * v9)
                        local v10, v11, v12 = ipairs(tbl9)
                        local huge = math.huge

                        for _, v13 in v10, v11, v12 do
                            local n3 = v13.time + 0.5

                            if tick() < n3 then
                                local radius = v13.radius
                                huge = math.min(huge, Vector3.new(n.X - v13.position.X, 0, n.Z - v13.position.Z).Magnitude - radius)
                            end
                        end

                        if not v8 or huge > v8 then
                            v8 = huge
                            v7 = n
                        end
                    end
                end
            end

            if (humanoidRootPart.Position - v7).Magnitude > 1.5 then
                humanoidRootPart.CFrame = CFrame.new(v7)
            end

            humanoidRootPart.AssemblyLinearVelocity = Vector3.zero

            for i_ = #tbl9, 1, -1 do
                if tbl9[i_].time + 1.5 < tick() then
                    table.remove(tbl9, i_)
                end
            end
        end

        v6:Disconnect()
        HiddenEvent.checked = 0
    end

    TalkHiddenNpc = function(arg, arg2)
        local DialogueController = require(ReplicatedStorage.DialogueController)
        HiddenEvent.talking = tick() + 25

        local function fn()
            local v6 = DialogueController.getActiveDialogue()
            return v6 and v6._pageStack[#v6._pageStack]
        end

        pcall(DialogueController.close)
        task.wait(0.3)
        task.spawn(pcall, DialogueController.start, HiddenModules.NpcList.List[arg].DialogueCallback())
        local now = tick()
        local n = 0

        while true do
            if tick() - now < 20 and n < #arg2 then
                task.wait(0.4)
                local v6 = fn()

                if v6 then
                    local options2 = v6._options or {}

                    if #options2 == 0 then
                        pcall(DialogueController.advance)
                        continue
                    else
                        local v7 = nil

                        for _, v8 in ipairs(options2) do
                            if table.concat(v8._text or {}, " ") == arg2[n + 1] then
                                v7 = v8
                            end
                        end

                        if v7 then
                            n += 1
                            DialogueController.select(v7)
                            task.wait(1)
                            continue
                        end
                    end
                else
                    continue
                end
            end

            break
        end

        task.wait(1)
        pcall(DialogueController.close)
        return n == #arg2
    end

    RunHiddenTempleIntel = function(arg)
        local v6 = GetHiddenState("Temple Intel", function(arg2, arg3, arg4, arg5)
            if arg3 == "Reveal" then
                arg2.revealed = tick()
                arg2.solved = arg5 == true
            elseif arg3 == "Storm" then
                arg2.storm = arg4 == true
            elseif arg3 == "Clear" or arg3 == "Dropped" then
                arg2.storm = false
                arg2.solved = false
                arg2.carrying = false
            end
        end)

        if not rawget(arg, "HiddenGuard") then
            local fireServer = arg.FireServer
            arg.HiddenGuard = true

            arg.FireServer = function(arg2, arg3, ...)
                if arg3 == "Struck" then
                    return
                end
                local v7 = table.pack(...)
                local v8 = fireServer
                v7.n = 3 + v7.n - 1
                table.move(v7, 1, v7.n, 3, v7)
                v7[1] = arg2
                v7[2] = arg3
                return v8(table.unpack(v7, 1, v7.n))
            end
        end

        if v6.carrying or v6.storm then
            local v7 = GetNpcPosition("Sky Quest Giver 2")

            if v7 and HiddenSettle(v7 + Vector3.new(0, 1.5, 4), 10) then
                TalkHiddenNpc("Sky Quest Giver 2", { "The old temple", "Hand over the Intel" })
                HiddenEvent.checked = 0
                v6.carrying = false
            end

            return "Bring the Intel back to Sky Quest Giver 2"
        end

        local flag = not v6.revealed

        if not flag then
            local revealed = v6.revealed
            flag = tick() - revealed > 6
        end

        if flag then
            if HiddenSettle(Vector3.new(-7389.5, 5599, 339) + Vector3.new(0, 6, 0), 10) then
                local arrived = HiddenEvent.arrived

                if tick() - arrived > 9 then
                    HiddenEvent.arrived = nil
                    local v7 = GetNpcPosition("Sky Quest Giver 2")
                    local now = tick()

                    while Settings["Auto Secret Quest"] and tick() - now < 60 do
                        task.wait(0.3)
                        if v7 and HiddenSettle(v7 + Vector3.new(0, 1.5, 4), 10) then
                            TalkHiddenNpc("Sky Quest Giver 2", { "The old temple", "I'll get it" })
                            return "Accept The old temple quest"
                        end
                    end

                    return "Accept The old temple quest"
                end
            end

            return "Enter the old temple"
        end

        if not HiddenSettle(Vector3.new(-7389.5, 5599, 339) + Vector3.new(0, 6, 0), 10) then
            HiddenEvent.stallGrace = tick() + 5
            return "Go back into the old temple"
        end

        if not v6.solved then
            arg:FireServer("Solved")
            task.wait(2)
            return "Turn the coils"
        end

        if arg:InvokeServer("TakeIntel") == true then
            v6.carrying = true
            HiddenNotify("Took the Intel, running back", nil, "found")
        end

        return "Take the Intel"
    end

    RunHiddenLookout = function(arg)
        local response = arg:InvokeServer("StartAttempt")
        if type(response) ~= "table" or type(response.Token) ~= "string" or type(response.Manifest) ~= "table" then
            return "Captain is not ready for lookout duty", true
        end
        local response2

        while Settings["Auto Secret Quest"] do
            local str2 = "/4: watching " .. #response.Manifest .. " ships"
            SetHiddenStep("Lookout round " .. tostring(response.Round) .. str2)
            local now = tick()

            while true do
                response2 = arg:InvokeServer("ObservationFinished", response.Token)
                local v6 = nil

                if type(response2) ~= "table" then
                    response2 = v6
                    break
                else
                    if response2.Ready == false then
                        task.wait(math.clamp(tonumber(response2.RetryAfter) or 1, 0.2, 5))
                        response2 = nil
                        if not (tick() - now > 120) then
                            continue
                        end
                    end

                    break
                end
            end

            if not response2 then
                arg:InvokeServer("AbortAttempt", response.Token)
                return "Lookout observation failed, retrying", true
            end
            local n = 0

            for _, v6 in ipairs(response.Manifest) do
                if v6.Boat == response2.TargetBoat and v6.FlagColor == response2.TargetFlagColor then
                    n += 1
                end
            end

            local response3 = arg:InvokeServer("SubmitAnswer", response.Token, n)
            if type(response3) ~= "table" then
                return "Lookout answer was rejected", true
            end

            if response3.Correct ~= true then
                if type(response3.FinaleToken) == "string" then
                    arg:InvokeServer("FinishFinale", response3.FinaleToken)
                end

                HiddenNotify("Lookout miscounted (" .. n .. " " .. tostring(response2.TargetFlagColor) .. " " .. tostring(response2.TargetBoat) .. "), retrying", nil, "warning")
                return "Lookout miscount, retrying"
            end

            if type(response3.NextRound) == "table" and type(response3.NextRound.Token) == "string" then
                response = response3.NextRound
                task.wait(1.25)
                continue
            end

            if type(response3.FinaleToken) == "string" then
                arg:InvokeServer("FinishFinale", response3.FinaleToken)
            end

            HiddenModules.Guide.interactQuestGiver("TravelDressrosa")
            HiddenEvent.checked = 0
            HiddenNotify("Lookout duty complete", nil, "success")
            return "Lookout duty complete"
        end

        return "Lookout stopped"
    end

    BuildHiddenSnowman = function(arg)
        if not HiddenSettle(Vector3.new(1300, 60, -1450), 40) then
            return "Go to the Frozen Village square"
        end
        local tbl9 = {}
        local flag = false

        local Snowman = ListenHiddenMoment("Snowman", function(arg2, arg3)
            if arg2 == "Setup" and type(arg3) == "table" then
                for k, v6 in pairs(arg3) do
                    tbl9[k] = v6
                end
            elseif arg2 == "Alive" then
                flag = true
            end
        end)

        arg:FireServer("Init")
        task.wait(3)
        if not next(tbl9) then
            Snowman:Disconnect()
            return "Waiting for snow piles on Frozen Village", true
        end
        local humanoidRootPart = localPlayer.Character.HumanoidRootPart
        local snowmanBallRemote = ReplicatedStorage.Remotes.SnowmanBallRemote
        local snowmanStackRemote = ReplicatedStorage.Remotes.SnowmanStackRemote
        local tbl10 = {}
        local tbl11 = {}
        HiddenEvent.snowSequence = (HiddenEvent.snowSequence or 0) + 1000

        local function fn()
            local v6 = HiddenEvent
            v6.snowSequence = v6.snowSequence + 1
            local tbl12 = {}

            for _, v7 in ipairs(tbl10) do
                table.insert(tbl12, { i = v7.i, c = v7.c, d = v7.d })
            end

            snowmanBallRemote:FireServer(HiddenEvent.snowSequence, tbl12)
        end

        local function fn2(arg2)
            local now = tick()
            HiddenEvent.arrived = nil

            while Settings["Auto Secret Quest"] and tick() - now < 60 do
                task.wait(0.1)
                fn()
                if HiddenSettle(arg2, 8) then
                    return true
                end
            end
        end

        local n = 0
        local cframe = nil

        for k, v6 in pairs(tbl9) do
            if not (not Settings["Auto Secret Quest"] or not fn2(v6.Position + Vector3.new(0, 3, 0))) then
                SetHiddenStep("Roll snowball " .. n + 1 .. "/3")
                arg:FireServer("GrabSnowball", k)
                n += 1
                local tbl12 = { i = n, c = humanoidRootPart.CFrame, d = 5 }
                table.insert(tbl10, tbl12)
                local n3 = humanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
                local vector = n3.Magnitude < 0.1 and Vector3.new(0, 0, -1) or n3.Unit

                for i_ = 3.5, 315, 3.5 do
                    task.wait(0.066666666666666666)
                    tbl12.d = math.clamp(i_ / 300, 0, 1) * 10 + 5
                    tbl12.c = CFrame.new(humanoidRootPart.Position + vector * (tbl12.d / 2 + 2.5))
                    fn()
                end

                if not cframe then
                    cframe = CFrame.new(tbl12.c.Position - Vector3.new(0, tbl12.d / 2, 0))
                else
                    SetHiddenStep("Stack snowball " .. n .. "/3")
                    fn2(cframe.Position + Vector3.new(0, 3, 12))
                    tbl12.c = CFrame.new(cframe.Position + Vector3.new(0, 7.5, 0))
                    fn()
                    task.wait(0.2)
                    table.insert(tbl11, 15)

                    if #tbl11 == 1 then
                        table.insert(tbl11, 15)
                    end

                    tbl10 = {}
                    fn()
                    snowmanStackRemote:FireServer(tbl11, cframe)
                end

                task.wait(1)
                continue
            end

            break
        end

        local now = tick()

        while true do
            task.wait(0.5)
            if not (flag or tick() - now > 8) then
                continue
            end
            break
        end

        Snowman:Disconnect()

        if flag then
            task.wait(2)
            arg:FireServer("Finished")
            HiddenEvent.checked = 0
            HiddenNotify("Snowman is alive again", nil, "found")
            return "Snowman built"
        end

        tbl10 = {}
        fn()
        return "Snowman failed, retrying", true
    end

    FaceHiddenTarget = function(arg)
        local humanoidRootPart = localPlayer.Character.HumanoidRootPart
        humanoidRootPart.CFrame = CFrame.lookAt(humanoidRootPart.Position, Vector3.new(arg.X, humanoidRootPart.Position.Y, arg.Z))
        workspace.CurrentCamera.CFrame = CFrame.lookAt(humanoidRootPart.Position + Vector3.new(0, 2, 0), arg)
    end

    GetHiddenFruitM1 = function()
        local v6 = NameWeapon("Blox Fruit")
        local character = localPlayer.Character

        if v6 then
            v6 = character and character:FindFirstChild(v6) or localPlayer.Backpack:FindFirstChild(v6)
        end

        return v6
    end

    NotifyHiddenFruitM1 = function(arg)
        if os.clock() - (HiddenEvent.fruitNotified or -300) < 300 then
            return
        end
        HiddenEvent.fruitNotified = os.clock()
        local value = localPlayer.Data.DevilFruit.Value
        QuestNotify("Hidden Event", (value == "" and "You have no Blox Fruit" or value .. " has no M1 attack") .. ", please eat a Blox Fruit that has M1 (left click) for " .. arg, "warning", { Duration = 10 })
    end

    FindHiddenFruitTool = function()
        for _, v6 in ipairs({ localPlayer.Backpack, localPlayer.Character }) do
            for _, child in ipairs(v6:GetChildren()) do
                if child:IsA("Tool") and child:FindFirstChild("EatRemote") then
                    return child
                end
            end
        end
    end

    EnsureHiddenFruit = function(arg)
        if GetHiddenFruitM1() then
            return true
        end

        if localPlayer.Data.DevilFruit.Value ~= "" then
            return false, "your eaten fruit has no M1 attack"
        end
        local v6 = FindHiddenFruitTool()

        if not v6 then
            local v7 = TakeFruitInventory()
            if not v7 then
                return false, "no Blox Fruit in backpack or inventory, skipping this quest"
            end
            QuestNotify("Hidden Event", "Loading " .. v7 .. " from inventory to eat for " .. tostring(arg), "info", { Key = "hiddenloadfruit" })
            game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("LoadFruit", v7)
            local now = tick()

            while true do
                task.wait(0.3)
                v6 = FindHiddenFruitTool()
                if not (v6 or tick() - now > 4) then
                    continue
                end
                break
            end

            if not v6 then
                return false, "could not load a Blox Fruit from inventory, skipping this quest"
            end
        end

        pcall(function()
            localPlayer.Character.Humanoid:EquipTool(v6)
        end)

        task.wait(0.4)
        local eatRemote = v6:FindFirstChild("EatRemote")

        if eatRemote then
            pcall(function()
                eatRemote:InvokeServer("Eat")
            end)
        end

        local now = tick()

        while true do
            task.wait(0.3)
            if not (localPlayer.Data.DevilFruit.Value ~= "" or tick() - now > 4) then
                continue
            end
            break
        end

        if localPlayer.Data.DevilFruit.Value == "" then
            return false, "could not eat the Blox Fruit, skipping this quest"
        end
        QuestNotify("Hidden Event", "Ate " .. tostring(localPlayer.Data.DevilFruit.Value) .. " for " .. tostring(arg), "success", { Key = "hiddenatefruit" })
        task.wait(1.5)
        if not GetHiddenFruitM1() then
            return false, "the eaten fruit has no M1 attack"
        end
        return true
    end

    UseHiddenSkillAt = function(arg, fastMode)
        local fruitTool = EquipHiddenWeapon("Blox Fruit", false)
        if not fruitTool then
            return false, "no_active_blox_fruit_tool_found"
        end
        local fruitName = ""
        pcall(function() fruitName = tostring(localPlayer.Data.DevilFruit.Value) end)
        if fruitName == "" then
            return false, "no_eaten_blox_fruit"
        end
        local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
        local mainGui = playerGui and playerGui:FindFirstChild("Main")
        local skillsRoot = mainGui and mainGui:FindFirstChild("Skills")
        local skills = skillsRoot and skillsRoot:FindFirstChild(fruitName)
        if skillsRoot and not skills then

            local function normalizeFruit(value)
                return string.lower((tostring(value or ""):gsub("[%s%-]+", "")))
            end
            local activeKey = normalizeFruit(fruitName)
            for _, candidate in ipairs(skillsRoot:GetChildren()) do
                local key = normalizeFruit(candidate.Name)
                if key == activeKey or key:sub(1, #activeKey) == activeKey or activeKey:sub(1, #key) == key then
                    skills = candidate
                    break
                end
            end
        end
        local v6 = nil
        local hasSkillControls = false

        for _, v7 in ipairs({ "Z", "X", "C", "V" }) do
            local v8 = skills and skills:FindFirstChild(v7)
            if v8 then
                hasSkillControls = true
                local title = v8:FindFirstChild("Title")
                local cooldown = v8:FindFirstChild("Cooldown")
                if (not title or not title:IsA("TextLabel") or title.TextColor3.R > 0.9) and (not cooldown or cooldown.Size.X.Scale <= 0) then
                    v6 = v7
                    break
                end
            end
        end

        if not v6 and not hasSkillControls then
            HiddenEvent.skillIndex = (HiddenEvent.skillIndex or 0) % 4 + 1
            v6 = ({ "Z", "X", "C", "V" })[HiddenEvent.skillIndex]
        end

        if not v6 then
            task.wait(fastMode and 0.12 or 0.5)
            return true, "skills_on_cooldown"
        end
        FaceHiddenTarget(arg.Position)

        pcall(function()
            VirtualInputManager:SendKeyEvent(true, v6, false, game)
        end)

        task.wait(0.1)

        pcall(function()
            VirtualInputManager:SendKeyEvent(false, v6, false, game)
        end)

        task.wait(fastMode and 0.12 or 1.5)
        return true, "skill_cast"
    end

    UseHiddenFruitM1At = function(targetRoot, fastMode)
        if not targetRoot or not targetRoot.Parent then
            return false, "target_root_missing"
        end
        local targetModel = targetRoot.Parent
        local raidState = _G.TiroState
        if not (Config and Config.Weapon == "Blox Fruit" and Config.Raid and Config.Raid.Enabled == true
            and raidState and raidState.RaidPhase == "active" and raidState.RaidHasStarted == true
            and tonumber(raidState.RaidIslandIndex) == 5 and raidState.RaidCurrentTarget == targetModel) then
            return false, "fruit_m1_outside_active_island5_raid"
        end

        local fruitTool = EquipHiddenWeapon("Blox Fruit", false)
        if not fruitTool then
            return false, "no_active_blox_fruit_tool_found"
        end
        local character = localPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid or not character then
            return false, "character_not_ready"
        end
        if fruitTool.Parent ~= character then
            pcall(function() humanoid:EquipTool(fruitTool) end)
            task.wait(0.08)
        end
        if fruitTool.Parent ~= character then
            return false, "active_fruit_tool_not_equipped"
        end

        local remote = fruitTool:FindFirstChild("LeftClickRemote")
        if not remote then
            return false, "fruit_left_click_remote_missing"
        end
        if not remote:IsA("RemoteEvent") then
            return false, "fruit_left_click_remote_not_event"
        end
        local characterRoot = character:FindFirstChild("HumanoidRootPart")
        if not characterRoot then
            return false, "character_root_missing"
        end
        if not targetRoot.Parent then
            return false, "target_disappeared_before_m1"
        end
        local delta = targetRoot.Position - characterRoot.Position
        if delta.Magnitude <= 0.001 then
            return false, "target_direction_zero"
        end
        pcall(function() FaceHiddenTarget(targetRoot.Position) end)

        local ok, err = pcall(function() remote:FireServer(delta.Unit, 1) end)
        if not ok then
            return false, "fruit_left_click_remote_error:" .. tostring(err)
        end
        return true, "fruit_left_click_remote_sent"
    end

    ShootHiddenGunAt = function(arg, allowAutoBuy, fastMode)
        local Gun = EquipHiddenWeapon("Gun", allowAutoBuy)
        if not Gun then
            return false, "no_owned_gun_found"
        end
        FaceHiddenTarget(arg.Position)
        task.wait(fastMode and 0.015 or 0.1)
        local camera = workspace.CurrentCamera
        if not camera then
            return false, "camera_unavailable"
        end
        local point = camera:WorldToViewportPoint(arg.Position)
        local shootGun
        pcall(function() shootGun = getupvalues(require(ReplicatedStorage.Controllers.CombatController).Attack)[9] end)

        local shotSent = false
        if type(shootGun) == "function" and debug.info(shootGun, "n") == "shootGun" and Gun.Parent == localPlayer.Character then
            local guiInset = game:GetService("GuiService"):GetGuiInset()
            local ok = pcall(shootGun, Gun, {
                UserInputType = Enum.UserInputType.Touch,
                Position = Vector3.new(point.X - guiInset.X, point.Y - guiInset.Y, 0),
            })
            shotSent = ok
        end
        if not shotSent then
            local ok = pcall(function() Gun:Activate() end)
            if not ok then
                return false, "gun_activation_failed"
            end
        end

        task.wait(fastMode and 0.12 or 1.2)
        return true, shotSent and "gun_shot_touch" or "gun_activated_without_mouse"
    end

    SecretQuestCombatWeaponAttack = function(targetRoot, fastMode, weaponChoice)
        if not targetRoot or not targetRoot.Parent then
            return false, "target_root_missing"
        end
        local selected = weaponChoice or (Config and Config.Weapon) or Settings["Select Weapon"] or "Melee"
        if selected == "Use Sword" then
            selected = "Sword"
        end
        local sharedEnv = type(getgenv) == "function" and getgenv() or nil
        local equipFn = (sharedEnv and sharedEnv.SecretQuestEquipSelectedCombatWeapon) or SecretQuestEquipSelectedCombatWeapon
        local equipped, equipDetail
        if type(equipFn) == "function" then
            equipped, equipDetail = equipFn(selected)
        end
        if not equipped then
            return false, equipDetail or "weapon_not_equipped"
        end

        if selected == "Blox Fruit" then

            local raidState = _G.TiroState
            local raidEnabled = Config and Config.Raid and Config.Raid.Enabled == true
            local activeRaid = raidEnabled and raidState and raidState.RaidPhase == "active" and raidState.RaidHasStarted == true
            if activeRaid and tonumber(raidState.RaidIslandIndex) == 5 then
                if raidState.RaidCurrentTarget ~= targetRoot.Parent then
                    return false, "fruit_m1_restricted_to_selected_island5_target"
                end
                return UseHiddenFruitM1At(targetRoot, fastMode)
            end
            if raidEnabled and not activeRaid then
                return false, "raid_not_active_for_fruit_m1"
            end
            return true, "fruit_m1_delegated_to_global_v1_02_worker"
        elseif selected == "Gun" then
            return ShootHiddenGunAt(targetRoot, false, fastMode)
        end

        local queueFn = (sharedEnv and sharedEnv.SecretQuestQueueBasicAttack) or SecretQuestQueueBasicAttack
        if type(queueFn) == "function" then
            return queueFn(targetRoot.Parent)
        end
        return false, "basic_attack_controller_unavailable"
    end

    pcall(function()
        local sharedEnv = type(getgenv) == "function" and getgenv() or nil
        if sharedEnv then
            sharedEnv.SecretQuestEquipSelectedCombatWeapon = SecretQuestEquipSelectedCombatWeapon
            sharedEnv.SecretQuestQueueBasicAttack = SecretQuestQueueBasicAttack
            sharedEnv.EquipHiddenWeapon = EquipHiddenWeapon
            sharedEnv.NameWeapon = NameWeapon
            sharedEnv.SecretQuestCombatWeaponAttack = SecretQuestCombatWeaponAttack
        end
    end)

    GetHiddenRaidHint = function()
        local flag = not HiddenEvent.hint

        if not flag then
            local time_ = HiddenEvent.hint.time
            flag = tick() - time_ > 20
        end

        if flag then
            local ok, result = pcall(function()
                return ReplicatedStorage.Modules.Net["RF/RequestNextRaidHint"]:InvokeServer()
            end)

            HiddenEvent.hint = { time = tick(), data = ok and type(result) == "table" and result or {} }

            if HiddenEvent.hint.data.Island and tonumber(HiddenEvent.hint.data.Seconds) then
                HiddenEvent.expectedBoss = {
                    key = os.date("!%Y%m%d%H", os.time() + tonumber(HiddenEvent.hint.data.Seconds) + 5),
                    hint = HiddenEvent.hint.data,
                }
            end
        end

        local expectedBoss = HiddenEvent.expectedBoss
        if not HiddenEvent.hint.data.Island and expectedBoss and expectedBoss.key == os.date("!%Y%m%d%H") and os.date("!*t").min < 8 then
            return { Island = expectedBoss.hint.Island, Boss = expectedBoss.hint.Boss, State = "Triggered", Seconds = 0 }
        end
        return HiddenEvent.hint.data
    end

    FindHiddenBoss = function(arg, arg2)
        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            local position = child:GetPivot().Position

            if IsHiddenTarget(child) and ((position - arg2).Magnitude < 1500 or localPlayer:DistanceFromCharacter(position) < 1500) then
                for _, v6 in ipairs(arg) do
                    if string.find(child.Name, v6, 1, true) then
                        return child
                    end
                end
            end
        end
    end

    GetChargedClouds = function()
        return GetHiddenState("Electric Fighting Teacher", function(arg, arg2, arg3, arg4)
            if arg2 == "Charge" and typeof(arg3) == "Instance" then
                arg[arg3] = arg[arg3] or {}

                if typeof(arg4) == "Instance" and not table.find(arg[arg3], arg4) then
                    table.insert(arg[arg3], arg4)
                end
            elseif arg2 == "Split" and typeof(arg3) == "Instance" and type(arg4) == "table" then
                arg[arg3] = arg[arg3] or {}

                for _, v6 in ipairs(arg4) do
                    table.insert(arg[arg3], v6)
                end
            elseif arg2 == "Break" and typeof(arg3) == "Instance" then
                arg[arg3] = nil
            end
        end)
    end

    HitChargedCloud = function()
        for k, v6 in pairs(GetChargedClouds()) do
            local M1HitRegistry = nil

            for _, v7 in ipairs(v6) do
                if v7.Parent and v7:HasTag("M1HitRegistry") then
                    M1HitRegistry = v7
                    break
                else
                    M1HitRegistry = nil
                end
            end

            M1HitRegistry = M1HitRegistry or k.Parent and k:HasTag("M1HitRegistry") and k
            if M1HitRegistry then
                HitHiddenPart(M1HitRegistry)
                return true
            end
            GetChargedClouds()[k] = nil
        end
    end

    local function SecretQuestSendMobileTouchTap(x, y, holdDuration)
        local input = game:GetService("VirtualInputManager")
        if not input or type(input.SendTouchEvent) ~= "function" then
            return false, "touch_input_unavailable"
        end
        local touchId = 0
        local pressOK = pcall(function()
            input:SendTouchEvent(touchId, Enum.UserInputState.Begin.Value, x, y)
        end)
        if not pressOK then
            return false, "touch_press_failed"
        end
        task.wait(math.max(0.01, tonumber(holdDuration) or 0.04))
        local releaseOK = pcall(function()
            input:SendTouchEvent(touchId, Enum.UserInputState.End.Value, x, y)
        end)
        if not releaseOK then
            return false, "touch_release_failed"
        end
        return true, "touch_tap_sent"
    end

    PlayHiddenBellTune = function(arg, arg2)
        for i_, note in ipairs(arg.notes) do
            local str2 = tostring(note)
            local n = arg.start + (i_ - 1) * arg.beat
            local v6 = workspace
            local n3 = n + arg.good

            if v6:GetServerTimeNow() <= n3 then
                if str2 == "Fruit" and not GetHiddenFruitM1() then
                    pcall(EnsureHiddenFruit, "Echoes Through the Clouds")
                end

                local v7 = EquipHiddenWeapon(str2 == "Fruit" and "Blox Fruit" or str2)

                while true do
                    task.wait()

                    if v7 and v7.Parent ~= localPlayer.Character then
                        pcall(localPlayer.Character.Humanoid.EquipTool, localPlayer.Character.Humanoid, v7)
                    end

                    if not (workspace:GetServerTimeNow() >= n - 0.08 or not Settings["Auto Secret Quest"]) then
                        continue
                    end
                    break
                end

                FaceHiddenTarget(arg2.Position)

                if str2 == "Gun" and v7 then
                    local v8 = workspace.CurrentCamera:WorldToViewportPoint(arg2.Position)
                    local v9 = getupvalues(require(ReplicatedStorage.Controllers.CombatController).Attack)[9]

                    if type(v9) == "function" and v7.Parent == localPlayer.Character then
                        local guiInset = game:GetService("GuiService"):GetGuiInset()

                        pcall(v9, v7, {
                            UserInputType = Enum.UserInputType.Touch,
                            Position = Vector3.new(v8.X - guiInset.X, v8.Y - guiInset.Y, 0),
                        })
                    else
                        local touchSent = SecretQuestSendMobileTouchTap(v8.X, v8.Y, 0.035)
                        if not touchSent then pcall(function() v7:Activate() end) end
                    end
                elseif str2 == "Fruit" and v7 then
                    pcall(function()
                        VirtualInputManager:SendKeyEvent(true, "Z", false, game)
                    end)

                    pcall(function()
                        VirtualInputManager:SendKeyEvent(false, "Z", false, game)
                    end)
                elseif str2 == "Fruit" then
                    NotifyHiddenFruitM1("Echoes Through the Clouds")
                end

                if str2 ~= "Gun" then
                    HiddenModules.RegisterAttack:FireServer(0.3)
                    HiddenModules.RegisterHit:FireServer(arg2)
                end
            end
        end

        HiddenEvent.bellQuiet = tick() + 6
        task.wait(1)
    end

    FindHiddenRaidShip = function(arg)
        local v6 = nil
        local v7

        local function fn(arg2)
            for _, child in ipairs(arg2:GetChildren()) do
                if child:IsA("Model") and child ~= workspace.Map then
                    local v8 = string.lower(child.Name)

                    if string.find(v8, "ship", 1, true) or string.find(v8, "brigade", 1, true) or string.find(v8, "galleon", 1, true) or string.find(v8, "boat", 1, true) then
                        local ok, result = pcall(function()
                            return child:GetPivot().Position
                        end)

                        if ok then
                            local magnitude = (result - arg).Magnitude

                            if magnitude < 2500 and (not v7 or magnitude < v7) then
                                v6 = child
                                v7 = magnitude
                            end
                        end
                    end
                end
            end
        end

        fn(workspace)
        fn(workspace.Map)
        fn(workspace.Enemies)
        return v6
    end

    ListHiddenRaidShips = function(arg)
        local tbl9 = {}

        local function fn(arg2)
            for _, child in ipairs(arg2:GetChildren()) do
                if child:IsA("Model") and child ~= workspace.Map then
                    local v6 = string.lower(child.Name)

                    if string.find(v6, "brigade", 1, true) or string.find(v6, "ship", 1, true) or string.find(v6, "galleon", 1, true) then
                        local ok, result = pcall(function()
                            return child:GetPivot().Position
                        end)

                        if ok and (result - arg).Magnitude < 3000 then
                            table.insert(tbl9, { model = child, pos = result, dist = (result - arg).Magnitude })
                        end
                    end
                end
            end
        end

        fn(workspace.Enemies)
        fn(workspace)
        fn(workspace.Map)

        table.sort(tbl9, function(arg2, arg3)
            return arg2.dist < arg3.dist
        end)

        return tbl9
    end

    ListenHiddenRaidChat = function()
        if HiddenEvent.raidChat then
            return
        end
        local tbl9 = {}

        for _, descendant in ipairs(ReplicatedStorage:GetDescendants()) do
            if (descendant:IsA("RemoteEvent") or descendant:IsA("UnreliableRemoteEvent")) and string.find(descendant.Name, "Chat", 1, true) then
                table.insert(tbl9, descendant)
            end
        end

        if #tbl9 == 0 then
            return
        end
        HiddenEvent.raidChat = true

        local function fn(...)
            local str2 = ""

            local function fn2(arg)
                if type(arg) == "string" then
                    str2 ..= " " .. arg
                elseif type(arg) == "table" then
                    for _, v6 in pairs(arg) do
                        if type(v6) == "string" then
                            str2 ..= " " .. v6
                        end
                    end
                end
            end

            for _, v6 in ipairs({ ... }) do
                fn2(v6)
            end

            str2 = string.lower(str2)

            if string.find(str2, "pirate sails", 1, true) or string.find(str2, "fleet will be", 1, true) or string.find(str2, "lookouts have spotted", 1, true) then
                HiddenEvent.raidWarn = tick()
                HiddenNotify("Pirate fleet spotted, manning the fortress cannons", "raidwarn" .. math.floor(tick() / 60), "found")
            end
        end

        for _, v6 in ipairs(tbl9) do
            v6.OnClientEvent:Connect(fn)
        end
    end

    GetCannonAimState = function(arg)
        if HiddenEvent.cannonState and HiddenEvent.cannonState.seat == arg then
            return HiddenEvent.cannonState
        end

        if tick() - (HiddenEvent.cannonScanAt or 0) < 3 then
            return nil
        end
        HiddenEvent.cannonScanAt = tick()

        for _, v6 in pairs(getgc(true)) do
            if type(v6) == "table" and rawget(v6, "targetYaw") ~= nil and rawget(v6, "seat") == arg then
                HiddenEvent.cannonState = v6
                return v6
            end
        end
    end

    SetCannonAim = function(arg, arg2)
        local center = arg.center
        local position = arg.seat.Position
        local vector = Vector3.new(arg2.X - center.X, 0, arg2.Z - center.Z)
        if vector.Magnitude < 40 then
            return
        end
        local vector2 = Vector3.new(arg2.X - position.X, 0, arg2.Z - position.Z)
        local restForward = vector2.Magnitude <= 0.01 and arg.restForward or vector2.Unit
        local n = math.clamp(arg2.Y - position.Y, -300, 60)
        local n3 = position + restForward * math.clamp(vector2.Magnitude, 8, 700) + Vector3.new(0, n, 0)
        local restForward2 = arg.restForward
        local targetYaw = (math.atan2(vector.Unit.X, vector.Unit.Z) - math.atan2(restForward2.X, restForward2.Z) + 3.1415926535897931) % 6.2831853071795862 - 3.1415926535897931
        local n4 = math.max(Vector3.new(n3.X - position.X, 0, n3.Z - position.Z).Magnitude, 8) / 180
        local targetPitch = math.clamp(math.atan2((n3.Y - position.Y + 2.25 + 0.5 * workspace.Gravity * n4 * n4) / n4, 180), 0, 1.1344640137963142)
        arg.targetYaw = targetYaw
        arg.targetPitch = targetPitch
        arg.yaw = targetYaw
        arg.pitch = targetPitch
        arg.yawVel = 0
        local model = arg.model
        local parent

        if model then
            parent = model
        else
            parent = arg.seat and arg.seat.Parent
        end

        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        remotes = remotes and remotes:FindFirstChild("MarineBusterAim")
        local flag = parent and remotes

        if flag then
            flag = tick() - (HiddenEvent.cannonRelay or 0) > 0.05
        end

        if flag then
            HiddenEvent.cannonRelay = tick()

            pcall(function()
                remotes:FireServer(parent, targetYaw, targetPitch)
            end)
        end
    end

    AimHiddenCannon = function(cannonTarget)
        local bonusMomentLocations = workspace.Map.MarineBase:FindFirstChild("BonusMoment_Locations")
        local humanoid = localPlayer.Character:FindFirstChildOfClass("Humanoid")
        local seatPart = humanoid and humanoid.SeatPart

        if not seatPart or seatPart.Parent.Name ~= "MarineBusterCannon" then
            local v6 = ipairs
            bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:GetChildren() or {}
            local v7 = nil
            seatPart = nil

            for _, bonusMomentLocation in v6(bonusMomentLocations) do
                local seat = bonusMomentLocation.Name == "MarineBusterCannon" and bonusMomentLocation:FindFirstChild("Seat")
                local flag

                if seat then
                    flag = not seat.Occupant or seat.Occupant.Parent == localPlayer.Character
                else
                    flag = seat
                end

                if flag then
                    local magnitude = (seat.Position - cannonTarget).Magnitude

                    if not v7 or magnitude < v7 then
                        v7 = magnitude
                        seatPart = seat
                    end
                end
            end

            if not seatPart then
                return false
            end

            if localPlayer:DistanceFromCharacter(seatPart.Position) > 10 then
                HiddenMove(seatPart.CFrame * CFrame.new(0, 4, 0))
                return true
            end
            HiddenRelease()
            TweenManager.CancelTweenOnly()
            localPlayer.Character.HumanoidRootPart.CFrame = seatPart.CFrame * CFrame.new(0, 2, 0)
            task.wait(0.2)
            seatPart:Sit(humanoid)
            task.wait(0.6)
            HiddenEvent.cannonState = nil
        end

        local v6 = GetCannonAimState(seatPart)
        if not v6 then
            return false
        end
        HiddenEvent.cannonTarget = cannonTarget

        if not HiddenEvent.cannonLoop then
            HiddenEvent.cannonLoop = game:GetService("RunService").RenderStepped:Connect(function(...) end)
        end

        pcall(SetCannonAim, v6, cannonTarget)
        task.wait(0.2)
        return true
    end

    FireHiddenCannon = function(arg)
        local bonusMomentLocations = workspace.Map.MarineBase:FindFirstChild("BonusMoment_Locations")
        local v6 = ipairs
        bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:GetChildren() or {}
        local v7 = nil
        local v8 = nil

        for _, bonusMomentLocation in v6(bonusMomentLocations) do
            local seat = bonusMomentLocation.Name == "MarineBusterCannon" and bonusMomentLocation:FindFirstChild("Seat")

            if seat and (not seat.Occupant or seat.Occupant.Parent == localPlayer.Character) then
                local magnitude = (seat.Position - arg).Magnitude

                if not v7 or magnitude < v7 then
                    v7 = magnitude
                    v8 = seat
                end
            end
        end

        if not v8 then
            return false
        end
        local humanoid = localPlayer.Character:FindFirstChildOfClass("Humanoid")

        if humanoid.SeatPart ~= v8 then
            if localPlayer:DistanceFromCharacter(v8.Position) > 8 then
                HiddenMove(v8.CFrame * CFrame.new(0, 3, 0))
                return true
            end
            HiddenRelease()
            TweenManager.CancelTweenOnly()
            localPlayer.Character.HumanoidRootPart.CFrame = v8.CFrame * CFrame.new(0, 2, 0)
            task.wait(0.2)
            v8:Sit(humanoid)
            task.wait(0.5)
        end

        local currentCamera = workspace.CurrentCamera
        currentCamera.CFrame = CFrame.lookAt(v8.Position + Vector3.new(0, 12, 0) + (v8.Position - arg).Unit * 10, arg)
        task.wait(0.1)
        local v9, v10 = currentCamera:WorldToViewportPoint(arg)

        if not v10 then
            return false
        end
        local touchSent = SecretQuestSendMobileTouchTap(v9.X, v9.Y, 0.05)
        if not touchSent then
            return false
        end

        task.wait(0.6)
        return true
    end

    ShootHiddenCannon = function(arg)
        local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
        humanoid = humanoid and humanoid.SeatPart
        if not humanoid or humanoid.Parent.Name ~= "MarineBusterCannon" then
            return false
        end

        if tick() - (HiddenEvent.cannonShot or 0) < 1.2 then
            return true
        end
        local currentCamera = workspace.CurrentCamera
        local v6, v7 = currentCamera:WorldToViewportPoint(arg)

        if not v7 then
            currentCamera.CFrame = CFrame.lookAt(humanoid.Position + Vector3.new(0, 10, 0) + (humanoid.Position - arg).Unit * 8, arg)
            task.wait(0.12)
            v6, v7 = currentCamera:WorldToViewportPoint(arg)
        end

        if not v7 then
            return false
        end
        local touchSent = SecretQuestSendMobileTouchTap(v6.X, v6.Y, 0.06)
        if not touchSent then
            return false
        end
        HiddenEvent.cannonShot = tick()
        return true
    end

    LeaveHiddenCannon = function()
        local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")

        if humanoid and humanoid.SeatPart and humanoid.SeatPart.Parent.Name == "MarineBusterCannon" then
            humanoid.Sit = false
            humanoid.Jump = true
        end
    end

    AttackHiddenSpot = function(arg)
        if localPlayer:DistanceFromCharacter(arg.Position) > 10 then
            HiddenMove(arg.CFrame * CFrame.new(0, 4, 4))
            return
        end
        HiddenHold(arg.CFrame * CFrame.new(0, 4, 4))
        EquipHiddenWeapon("Melee")

        if os.clock() - (HiddenEvent.lastHit or 0) >= 0.4 then
            HiddenEvent.lastHit = os.clock()
            HiddenModules.RegisterAttack:FireServer(0.3)
            HiddenModules.RegisterHit:FireServer(arg)
        end
    end

    RunMagmaOreCave = function()
        local magmaCave = workspace.Map:FindFirstChild("MagmaCave")
        local humanoidRootPart = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not magmaCave or not humanoidRootPart then
            return
        end
        local bonusMomentLocations = magmaCave:FindFirstChild("BonusMoment_Locations")
        bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChildWhichIsA("BasePart")
        if not bonusMomentLocations or (humanoidRootPart.Position - bonusMomentLocations.Position).Magnitude > 1500 then
            return
        end

        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if child.Name == "Magma Drill" and IsHiddenTarget(child) then
                KillHiddenEnemy(child)
                HiddenEvent.checked = 0
                return "Destroy the Magma Drill"
            end
        end
    end

    FindAwakenedBoss = function(arg, arg2)
        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if child:GetAttribute("BossIndicatorAwakened") and IsHiddenTarget(child) then
                local flag = true

                if arg2 then
                    flag = false

                    for _, v6 in ipairs(arg2) do
                        if string.find(child.Name, v6, 1, true) then
                            flag = true
                        end
                    end
                end

                if flag and (not arg or (child:GetPivot().Position - arg).Magnitude < 3000) then
                    return child
                end
            end
        end
    end

    HitHiddenTriggers = function(arg, arg2)
        local v6 = nil
        local v7 = nil

        for _, v8 in ipairs(arg) do
            local descendants = HiddenGetDescendantsCached(v8, true)
            table.insert(descendants, v8)

            for _, descendant in ipairs(descendants) do
                if descendant:IsA("BasePart") and descendant:HasTag("M1HitRegistry") and (arg2 or descendant.Transparency < 1) then
                    local v9 = localPlayer:DistanceFromCharacter(descendant.Position)

                    if not v6 or v9 < v6 then
                        v6 = v9
                        v7 = descendant
                    end
                end
            end
        end

        if v7 then
            HitHiddenPart(v7)
            return true
        end
    end

    GetHiddenBossHour = function()
        local v6 = os.date("!%Y%m%d%H")

        if not HiddenEvent.bossHour or HiddenEvent.bossHour.key ~= v6 then
            HiddenEvent.bossHour = { key = v6, checked = {}, active = nil }
            local expectedBoss = HiddenEvent.expectedBoss

            if expectedBoss and expectedBoss.key == v6 then
                for _, v7 in ipairs(HiddenQuests) do
                    if v7.BossNames and not IsHiddenBossHinted(expectedBoss.hint, v7.HintIsland, v7.BossNames) then
                        HiddenEvent.bossHour.checked[v7.Name] = true
                    end
                end
            end
        end

        return HiddenEvent.bossHour
    end

    IsHiddenBossHinted = function(arg, arg2, arg3)
        if not arg.Island then
            return false
        end

        if table.find(arg3, arg.Boss) then
            return true
        end

        for _, v6 in ipairs(HiddenQuests) do
            if v6.BossNames and table.find(v6.BossNames, arg.Boss) then
                return false
            end
        end

        return arg.Island == arg2
    end

    IsHiddenHourUseful = function(arg)
        local v6 = GetHiddenRaidHint()
        if not v6 or not v6.Island or not v6.Boss then
            return true
        end

        for _, v7 in ipairs(HiddenQuests) do
            if arg["Sea1/" .. v7.Island .. "/" .. v7.Name] ~= true then
                if v7.BossNames then
                    if IsHiddenBossHinted(v6, v7.HintIsland or v7.Island, v7.BossNames) then
                        return true
                    end
                    continue
                end

                if v6.Island == (v7.HintIsland or v7.Island) then
                    return true
                end
            end
        end

        return false
    end

    GetActiveAwakenedBossInfo = function(progress)
        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if child:GetAttribute("BossIndicatorAwakened") and IsHiddenTarget(child) then
                local neededQuest = nil

                for _, quest in ipairs(HiddenQuests) do
                    local key = "Sea1/" .. quest.Island .. "/" .. quest.Name
                    if progress[key] ~= true and quest.BossNames then
                        for _, bossName in ipairs(quest.BossNames) do
                            if string.find(child.Name, bossName, 1, true) then
                                neededQuest = quest.Name
                                break
                            end
                        end
                    end
                    if neededQuest then
                        break
                    end
                end

                return {
                    Name = child.Name,
                    Needed = neededQuest ~= nil,
                    Quest = neededQuest,
                }
            end
        end

        return nil
    end

    DescribeAwakenedSituation = function(progress, hint)
        local parts = {}
        local active = GetActiveAwakenedBossInfo(progress)

        if active then
            table.insert(parts,
                "ACTIVE=" .. tostring(active.Name)
                .. " Needed=" .. (active.Needed and "YES" or "NO")
                .. (active.Quest and (" -> " .. active.Quest) or "")
            )
        else
            table.insert(parts, "ACTIVE=none")
        end

        if type(hint) == "table" and (hint.Boss or hint.Island) then
            local neededQuest = nil
            for _, quest in ipairs(HiddenQuests) do
                local key = "Sea1/" .. quest.Island .. "/" .. quest.Name
                if progress[key] ~= true and quest.BossNames
                    and IsHiddenBossHinted(hint, quest.HintIsland or quest.Island, quest.BossNames)
                then
                    neededQuest = quest.Name
                    break
                end
            end

            table.insert(parts,
                "HINT=" .. tostring(hint.Boss or "?")
                .. "@" .. tostring(hint.Island or "?")
                .. " State=" .. tostring(hint.State or "?")
                .. " T=" .. tostring(math.floor(tonumber(hint.Seconds) or 0))
                .. "s Needed=" .. (neededQuest and "YES" or "NO")
                .. (neededQuest and (" -> " .. neededQuest) or "")
            )
        else
            table.insert(parts, "HINT=none")
        end

        return table.concat(parts, " | ")
    end

    LogAwakenedSituation = function(progress, hint, force)
        local desc = DescribeAwakenedSituation(progress, hint)
        if force or Runtime.LastAwakenedSituation ~= desc then
            Runtime.LastAwakenedSituation = desc
            print("[SecretQuest][Awakened] " .. desc)
        end
        return desc
    end

    ListHiddenServers = function()
        local tbl9 = {}

        local ok, result = pcall(function()
            return ReplicatedStorage.__ServerBrowser:InvokeServer(1)
        end)

        if ok and type(result) == "table" then
            for k in pairs(result) do
                if type(k) == "string" then
                    tbl9[k] = true
                end
            end
        end

        return tbl9
    end

    QueueHiddenReload = function()
        return autoExecSetFile and autoExecSetFile(true) or false
    end

    HopHiddenServer = function()
        HiddenEvent.hopped = HiddenEvent.hopped or {}
        QueueHiddenReload()
        local v6 = ListHiddenServers()

        for i_ = 1, 2 do
            for k in pairs(v6) do
                if k ~= game.JobId and not HiddenEvent.hopped[k] then
                    HiddenEvent.hopped[k] = true
                    HiddenNotify("Dead boss hour, switching server", "hop" .. k, "travel")

                    local function fn()
                        ReplicatedStorage.__ServerBrowser:InvokeServer("teleport", k)
                    end

                    pcall(fn)
                    return true
                end
            end

            HiddenEvent.hopped = {}
        end

        return false
    end

    RunChefsKiss = function(arg)
        local chefMissing = HiddenEvent.chefMissing
        local flag

        if chefMissing then
            local time_ = HiddenEvent.chefMissing.time
            flag = tick() - time_ < 300
        else
            flag = chefMissing
        end

        if flag then
            local v6 = GatherChefIngredients(arg)
            if v6 then
                return v6
            end
            HiddenEvent.chefMissing = nil
            HiddenEvent.cooked = 0
        end

        local cauldronMoment = workspace.Map.Pirate:FindFirstChild("Cauldron_Moment")

        if cauldronMoment then
            cauldronMoment = cauldronMoment:FindFirstChild("Cauldron") or cauldronMoment:FindFirstChildWhichIsA("BasePart", true)
        end

        local flag2 = not cauldronMoment

        if not flag2 then
            flag2 = tick() - (HiddenEvent.cooked or 0) <= 15
        end

        if flag2 then
            return
        end

        if not HiddenSettle(cauldronMoment:GetPivot().Position + Vector3.new(0, 3, 6), 10) then
            return "Go to the tavern cauldron"
        end
        HiddenEvent.cooked = tick()
        local response = arg:InvokeServer("OpenCauldron")
        if type(response) ~= "table" then
            return "Waiting for the cauldron to open"
        end
        local tbl9 = {}
        local v6 = ipairs
        local slots = response.Slots or {}

        for _, slot in v6(slots) do
            if not response.Placed[slot] then
                local v7 = pairs
                local owned = response.Owned and response.Owned[slot] or {}
                local flag3 = nil

                for k, v8 in v7(owned) do
                    if not (v8 > 0) then
                        flag3 = nil
                    else
                        local response2 = arg:InvokeServer("Insert", k)

                        if type(response2) == "table" then
                            flag3 = true
                            response = response2
                            break
                        else
                            flag3 = nil
                        end
                    end
                end

                if not flag3 then
                    table.insert(tbl9, tostring(response.Examples and response.Examples[slot] and response.Examples[slot][1] or slot))
                end
            end
        end

        if #tbl9 > 0 then
            arg:FireServer("CloseCauldron")
            HiddenNotify("Chef's Kiss needs: " .. table.concat(tbl9, ", "), "chefmissing", "warning")
            HiddenEvent.chefMissing = {time = tick(),
                text = "Chef's Kiss needs " .. table.concat(tbl9, ", "),
                needs = response.Slots
            }
            return HiddenEvent.chefMissing.text, true
        end

        local response2 = arg:InvokeServer("Cook")
        arg:FireServer("CloseCauldron")
        HiddenEvent.awakened = HiddenEvent.awakened or {}

        if response2 == "Cooked" then
            HiddenEvent.awakened["Chef's Kiss"] = tick()
            HiddenNotify("Chef's Kiss: recipe cooked, the Chef is awakening", "chefcooked", "success")
        end

        return "Cook the Chef's recipe"
    end

    CreateBossQuest = function(arg, active, arg2, arg3, arg4, arg5)
        return {
            Island = arg,
            Name = active,
            HintIsland = arg2,
            BossNames = arg3,
            RetryDelay = 300,
            Precheck = function(arg6)
                local v6 = GetHiddenBossHour()
                local flag = IsHiddenBossHinted(arg6, arg2, arg3) or v6.active == active
                local flag2

                if flag then
                    flag2 = flag
                else
                    flag2 = tick() - ((HiddenEvent.announced or {})[active] or 0) < 400
                end

                if flag2 then
                    return true
                end

                if v6.active then
                    return false, "awakened boss is on " .. tostring(v6.active) .. " this hour"
                end
                return false, "waiting for the XX:50 boss hint"
            end,
            Run = function(arg6)
                local v6 = GetHiddenIsland(arg)
                local position = v6 and v6.World.Position or localPlayer.Character:GetPivot().Position
                FindHiddenBoss(arg3, position)
                HiddenEvent.awakened = HiddenEvent.awakened or {}
                local v7 = FindAwakenedBoss(position, arg3)

                if v7 then
                    GetHiddenBossHour().active = active
                    HiddenEvent.bossFight = { quest = active, time = tick() }
                    KillHiddenEnemy(v7)
                    HiddenEvent.checked = 0
                    return "Defeat the awakened " .. v7.Name
                end

                local v8 = GetHiddenBossHour()
                local v9 = GetHiddenRaidHint()
                local v10 = IsHiddenBossHinted(v9, arg2, arg3)

                if arg6.Active and not v10 and os.date("!*t").min >= 12 then
                    v8.checked[active] = true
                    v8.active = nil
                    return arg3[1] .. " window passed this hour, wait for XX:50 hint", true
                end
if arg6.Active then
                    v8.active = active

                    if arg4 then
                        local v11, v12 = arg4(arg6)
                        if v11 then
                            return v11, v12
                        end
                    end

                    return "Waiting for " .. arg3[1] .. " to awaken"
                end

                if v8.active == active then
                    v8.active = nil
                end

                if v10 then
                    local num = tonumber(v9.Seconds)
                    local flag = arg5

                    if arg5 then
                        flag = v9.State == "Triggered"

                        if not flag then
                            flag = (num or math.huge) <= 0
                        end
                    end

                    if flag then
                        local v11, v12 = arg5(arg6)
                        if v11 then
                            return v11, v12
                        end
                    end

                    return arg3[1] .. " stirs on " .. arg .. (num and " in ~" .. FormatMagnetTime(num) or " soon"), (num or 0) > 180
                end

                v8.checked[active] = true
                return "No awakened " .. arg3[1] .. " this hour", true
            end,
        }
    end

    do
        local tbl9 = {}

        local Jungle = CreateBossQuest("Jungle", "Banana Tree", "Jungle", { "Gorilla King" }, function()
            local v6 = GetHiddenState("Banana Tree", function(arg, arg2, arg3)
                if arg2 == "Availability" then
                    arg.tree = typeof(arg3) == "Instance" and arg3 or nil
                elseif arg2 == "Reset" or arg2 == "Finale" then
                    arg.tree = nil
                end
            end)

            if HitHiddenTriggers({ v6.tree and v6.tree.Parent and v6.tree or workspace.Map.Jungle:FindFirstChild("BananaTrees") }) then
                return "Shake the banana tree"
            end
        end)

        local v6 = CreateBossQuest("Frozen Village", "Frozen Defense", "Frozen Village", { "Yeti" }, function()
            local bonusMomentLocations = workspace.Map.Ice:FindFirstChild("BonusMoment_Locations")
            local v6 = ipairs
            local descendants = HiddenGetDescendantsCached(bonusMomentLocations)
            local v7 = nil
            local v8 = nil

            for _, descendant in v6(descendants) do
                local attribute = descendant:GetAttribute("FrozenDefenseRockPresent")
                local isBasePart = descendant:IsA("BasePart") and descendant or descendant:IsA("Model") and (descendant.PrimaryPart or descendant:FindFirstChildWhichIsA("BasePart", true))

                if attribute ~= nil and attribute ~= false and isBasePart then
                    local v9 = localPlayer:DistanceFromCharacter(isBasePart.Position)

                    if not v7 or v9 < v7 then
                        v7 = v9
                        v8 = isBasePart
                    end
                end
            end

            if v8 then
                AttackHiddenSpot(v8)
                return "Break the cursed ice rocks"
            end

            if HitHiddenTriggers({ bonusMomentLocations }) then
                return "Break the cursed ice rocks"
            end
            local bossFight = HiddenEvent.bossFight
            local flag = bossFight and bossFight.quest == "Frozen Defense"

            if flag then
                local time_ = bossFight.time
                flag = tick() - time_ < 240
            end

            if flag then
                local position = GetHiddenIsland("Frozen Village")
                position = position and position.World.Position

                for _, child in ipairs(workspace.NPCs:GetChildren()) do
                    if string.find(string.lower(child.Name), "villager", 1, true) and position and (child:GetPivot().Position - position).Magnitude < 900 then
                        if not HiddenSettle(child:GetPivot().Position + Vector3.new(0, 2, 4), 8) then
                            return "Go to " .. child.Name
                        end
                        TalkHiddenQuestNpc(child.Name, { "Yeti", "thank", "reward", "done" })
                        HiddenEvent.bossFight = nil
                        return "Report the Yeti to " .. child.Name
                    end
                end
            end
        end)

        local v7 = CreateBossQuest("Magma Village", "One Last Eruption", "Magma Village", { "Magma Admiral", "Magma General" }, function(arg)
            local v7 = GetHiddenState("One Last Eruption", function(arg2, arg3, spots)
                if arg3 == "Setup" and type(spots) == "table" then
                    arg2.spots = spots
                    arg2.destroyed = {}
                elseif arg3 == "Destroyed" and arg2.destroyed then
                    arg2.destroyed[spots] = true
                end
            end)

            if not v7.spots then
                if tick() - (v7.asked or 0) > 5 then
                    v7.asked = tick()
                    arg:FireServer("Init")
                end

                return "Waiting for the lava fissures"
            end

            local bonusMomentLocations = workspace.Map.Magma:FindFirstChild("BonusMoment_Locations")
            local v8 = nil
            local v9 = nil

            for k, spot in pairs(v7.spots) do
                if not v7.destroyed[k] then
                    local v10 = localPlayer:DistanceFromCharacter(spot.Position)

                    if not v8 or v10 < v8 then
                        v8 = v10
                        v9 = spot
                    end
                end
            end

            if not v9 then
                return
            end

            if v8 > 10 then
                HiddenMove(v9 * CFrame.new(0, 4, 3))
                return "Go to the next lava fissure"
            end
            local v10 = ipairs
            bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:GetChildren() or {}
            local v11 = nil
            local v12 = nil

            for _, bonusMomentLocation in v10(bonusMomentLocations) do
                if bonusMomentLocation.Name == "Volcano Fissure" and bonusMomentLocation:IsA("BasePart") then
                    local magnitude = (bonusMomentLocation.Position - v9.Position).Magnitude

                    if not v11 or magnitude < v11 then
                        v11 = magnitude
                        v12 = bonusMomentLocation
                    end
                end
            end

            HiddenHold(v9 * CFrame.new(0, 4, 3))
            EquipHiddenWeapon("Melee")
            HiddenModules.RegisterAttack:FireServer(0.3)
            local v13 = nil
            local v14 = nil

            for _, child in ipairs(workspace:GetChildren()) do
                if child.Name == "MagmaFissure" and child:IsA("Model") then
                    local ok, result = pcall(child.GetPivot, child)
                    ok = ok and (result.Position - v9.Position).Magnitude

                    if ok and (not v13 or ok < v13) then
                        v13 = ok
                        v14 = child
                    end
                end
            end

            if v14 and v13 < 25 then
                local flag = false

                for _, descendant in ipairs(HiddenGetDescendantsCached(v14)) do
                    if descendant:IsA("BasePart") then
                        HiddenModules.RegisterHit:FireServer(descendant)
                        flag = true
                    end
                end

                if not flag then
                    HiddenModules.RegisterHit:FireServer(v14)
                end
            elseif v12 then
                HiddenModules.RegisterHit:FireServer(v12)
            end

            pcall(getgenv().ClickM1)
            task.wait(0.35)
            return "Break the lava fissures"
        end)

        local Fountain = CreateBossQuest("Fountain", "Fountain Wire Repair", "Fountain City", { "Cyborg" }, function()
            if HitHiddenTriggers({ workspace._WorldOrigin:FindFirstChild("FountainWireNodes") }, true) then
                return "Repair the sparking wires"
            end
        end)

        local v8 = CreateBossQuest("Marine Fortress", "Fortress Under Fire", "Marine Fortress", { "Vice Admiral" }, function()
            local bonusMomentLocations = workspace.Map.MarineBase:FindFirstChild("BonusMoment_Locations")
            bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild("MainBase")
            if not bonusMomentLocations then
                return
            end
            local y = nil
            local v8 = nil

            for _, descendant in ipairs(HiddenGetDescendantsCached(bonusMomentLocations)) do
                if descendant:IsA("BasePart") and descendant.Transparency < 1 and (descendant:HasTag("M1HitRegistry") or descendant.Name:find("Target")) then
                    if not y or descendant.Position.Y > y then
                        y = descendant.Position.Y
                        v8 = descendant
                    end
                end
            end

            local boundingBox, v9 = bonusMomentLocations:GetBoundingBox()
            if FireHiddenCannon(v8 and v8.Position or boundingBox.Position + Vector3.new(0, v9.Y / 4, 0)) then
                return "Shell the fortress building with the cannon"
            end
        end)

        local SkyArea2 = CreateBossQuest("SkyArea2", "The Tyrant Awakens", "Upper Skylands", {"Wysper",
            "Sky Warlord",
            "Tyrant"
        }, function()
            local skyArea2 = workspace.Map:FindFirstChild("SkyArea2")
            local v9 = HitHiddenTriggers
            local tbl10 = {}
            local tyrantClouds = skyArea2 and skyArea2:FindFirstChild("TyrantClouds")
            skyArea2 = skyArea2 and skyArea2:FindFirstChild("BonusMoment_Locations")
            tbl10[1] = tyrantClouds
            tbl10[2] = skyArea2
            if v9(tbl10) then
                return "Break the dark clouds"
            end
        end)

        local SkyArea22 = CreateBossQuest("SkyArea2", "Echoes Through the Clouds", "Upper Skylands", { "Thunder God", "Lightning God" }, function()
            local v9 = GetHiddenState("Echoes Through the Clouds", function(arg, arg2, arg3, arg4, arg5, arg6, arg7)
                if arg2 == "Listen" and type(arg3) == "table" and type(arg4) == "number" and type(arg5) == "number" then
                    arg.round = { notes = arg3, start = arg4, beat = arg5, good = tonumber(arg7) or 0.7 }
                    arg.listen = tick()
                elseif arg2 == "Finale" or arg2 == "Witness" or arg2 == "SetActive" then
                    arg.round = nil
                end
            end)

            local goldenBell = workspace.Map:FindFirstChild("SkyArea2") and workspace.Map.SkyArea2:FindFirstChild("Golden Bell")

            if goldenBell then
                goldenBell = goldenBell:FindFirstChild("Bell", true) or goldenBell:FindFirstChildWhichIsA("BasePart", true)
            end

            if not goldenBell then
                return
            end

            if not HiddenSettle(goldenBell.Position + Vector3.new(0, 2, 7), 10) then
                return "Go to the Golden Bell"
            end
            local round = v9.round
            local flag

            if round then
                local n = round.start + #round.notes * round.beat
                flag = workspace:GetServerTimeNow() < n
            else
                flag = round
            end

            if flag then
                v9.round = nil
                PlayHiddenBellTune(round, goldenBell)
                return "Play the bell tune (" .. #round.notes .. " notes)"
            end

            local flag2 = tick() < (HiddenEvent.bellQuiet or 0)

            if not flag2 then
                flag2 = tick() - (v9.listen or 0) < 12
            end

            if flag2 then
                return "Listen to the bell"
            end
            EquipHiddenWeapon("Melee")
            HiddenModules.RegisterAttack:FireServer(0.3)
            HiddenModules.RegisterHit:FireServer(goldenBell)
            task.wait(1)
            return "Ring the Golden Bell"
        end)

        local v9 = CreateBossQuest("Underwater City", "Pearl of the Deep", "Underwater City", { "Fishman Lord" }, function(arg)
            if not HiddenEvent.clamListener then
                HiddenEvent.clamListener = ListenHiddenMoment("Pearl of the Deep", function(arg2, arg3)
                    if arg2 == "ClamRespawned" and HiddenEvent.openedClams then
                        HiddenEvent.openedClams[arg3] = nil
                    elseif arg2 == "SetActive" or arg2 == "Loaded" then
                        HiddenEvent.openedClams = {}
                    end
                end)
            end

            HiddenEvent.openedClams = HiddenEvent.openedClams or {}
            if os.date("!*t").min >= 45 then
                return "Saving the clams for the XX:00 Fishman Lord window", true
            end
            local position = localPlayer.Character:GetPivot().Position

            for _, child in ipairs(workspace.Enemies:GetChildren()) do
                if IsHiddenTarget(child) and string.find(child.Name, "Mimic") and (child:GetPivot().Position - position).Magnitude < 300 then
                    KillHiddenEnemy(child)
                    return "Defeat the mimic clam"
                end
            end

            local v9 = nil
            local v10 = nil

            for _, v11 in ipairs(game:GetService("CollectionService"):GetTagged("PearlClam")) do
                local isBasePart = v11:IsA("BasePart") and v11 or v11:FindFirstChildWhichIsA("BasePart", true)

                if isBasePart and v11:IsDescendantOf(workspace) and not HiddenEvent.openedClams[v11] then
                    local v12 = localPlayer:DistanceFromCharacter(isBasePart.Position)

                    if not v9 or v12 < v9 then
                        v9 = v12
                        v10 = v11
                    end
                end
            end

            if not v10 then
                local v11 = FindHiddenBoss({ "Fishman Lord" }, position)
                if v11 then
                    KillHiddenEnemy(v11)
                    return "Defeat Fishman Lord while the clams refill"
                end
                return "Waiting for the clams to reappear", true
            end

            if HiddenSettle((v10:IsA("BasePart") and v10 or v10:FindFirstChildWhichIsA("BasePart", true)).CFrame * Vector3.new(0, 0, -3.5) + Vector3.new(0, 2, 0), 9) then
                local response = arg:InvokeServer("OpenClam", v10)
                HiddenEvent.openedClams[v10] = tick()
                HiddenEvent.arrived = nil

                if response == "Black" then
                    task.wait(1.5)

                    for i_ = 1, 5 do
                        if arg:InvokeServer("ClaimPearl") == true then
                            HiddenEvent.awakened["Pearl of the Deep"] = tick()
                            HiddenNotify("Found the black pearl, the Fishman Lord awakens", nil, "found")
                            break
                        else
                            task.wait(1)
                        end
                    end
                end
            end

            return "Search the clams for the black pearl"
        end)

        local v10 = CreateBossQuest("Pirate Village", "Chef's Kiss", "Pirate Village", { "Chef" }, RunChefsKiss, RunChefsKiss)

        local Prison = CreateBossQuest("Prison", "Lever Jailbreak", "Prison", { "Warden" }, function(arg)
            local bonusMomentLocations = workspace.Map.Prison:FindFirstChild("BonusMoment_Locations", true)
            bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild("Levers")
            if not bonusMomentLocations then
                return
            end
            local tbl10 = {}

            for _, child in ipairs(bonusMomentLocations:GetChildren()) do
                local lever = child:FindFirstChild("Lever")

                if lever then
                    table.insert(tbl10, lever)
                end
            end

            table.sort(tbl10, function(arg2, arg3)
                if math.abs(arg2.Position.X - arg3.Position.X) <= 0.001 then
                    return arg2.Position.Z < arg3.Position.Z
                end
                return arg2.Position.X < arg3.Position.X
            end)

            local leverPuzzle = HiddenEvent.leverPuzzle or { known = {}, pulled = 0, wrong = {} }
            HiddenEvent.leverPuzzle = leverPuzzle
            local v11

            if leverPuzzle.pulled < #leverPuzzle.known then
                v11 = leverPuzzle.known[leverPuzzle.pulled + 1]
            else
                local tbl11 = { 2, 3, 4, 1 }

                for i_ = 1, #tbl10 do
                    if not table.find(tbl11, i_) then
                        table.insert(tbl11, i_)
                    end
                end

                v11 = tbl11[#leverPuzzle.known + 1]
                local flag = v11 and v11 <= #tbl10 and not table.find(leverPuzzle.known, v11) and not leverPuzzle.wrong[#leverPuzzle.known + 1 .. ":" .. v11]
                local v12 = nil

                if not flag then
                    v11 = v12
                end

                for _, v13 in ipairs(tbl11) do
                    if not v11 then
                        if v13 <= #tbl10 and not table.find(leverPuzzle.known, v13) and not leverPuzzle.wrong[#leverPuzzle.known + 1 .. ":" .. v13] then
                            v11 = v13
                        end

                        continue
                    end

                    break
                end
            end

            if not v11 then
                HiddenEvent.leverPuzzle = nil
                return
            end
            local vector = Vector3.zero

            for _, v12 in ipairs(tbl10) do
                vector += v12.Position / #tbl10
            end

            HiddenEvent.stallGrace = tick() + 5

            if HiddenSettle(vector + Vector3.new(0, 3, 8), 12) then
                local response = arg:InvokeServer("Pull", v11)
                local result = type(response) == "table" and response.Result or response

                if result == "Accepted" then
                    if leverPuzzle.pulled == #leverPuzzle.known then
                        table.insert(leverPuzzle.known, v11)
                    end

                    leverPuzzle.pulled = leverPuzzle.pulled + 1
                elseif result == "Solved" then
                    HiddenEvent.leverPuzzle = nil
                elseif result == "Reset" then
                    if leverPuzzle.pulled == #leverPuzzle.known then
                        leverPuzzle.wrong[#leverPuzzle.known + 1 .. ":" .. v11] = true
                    end

                    leverPuzzle.pulled = 0
                end

                task.wait(0.4)
            end

            return "Solve the lever puzzle (" .. #leverPuzzle.known .. "/" .. #tbl10 .. ")"
        end)

        tbl9[1] = Jungle
        tbl9[2] = v6
        tbl9[3] = v7
        tbl9[4] = Fountain
        tbl9[5] = v8
        tbl9[6] = SkyArea2
        tbl9[7] = SkyArea22
        tbl9[8] = v9
        tbl9[9] = v10
        tbl9[10] = Prison

        tbl9[11] = {
            Island = "Prison",
            Name = "Escape from Alcatraz",
            Run = function(arg)
                local prisoners = arg.MiscData and arg.MiscData.Prisoners
                prisoners = type(prisoners) == "table" and prisoners or {}
                local prisonerKey = HiddenEvent.prisonerKey
                local v11 = prisonerKey and prisoners[prisonerKey]

                if not v11 or typeof(v11.Model) ~= "Instance" or not v11.Model.Parent then
                    local v12 = nil
                    prisonerKey = nil
                    v11 = nil

                    for k, prisoner in pairs(prisoners) do
                        local model = prisoner.Model

                        if typeof(model) == "Instance" and model.Parent then
                            local v13 = localPlayer:DistanceFromCharacter(model:GetPivot().Position)

                            if not v12 or v13 < v12 then
                                v12 = v13
                                prisonerKey = k
                                v11 = prisoner
                            end
                        end
                    end

                    HiddenEvent.prisonerKey = prisonerKey
                end

                if not v11 then
                    return "Waiting for prisoners to escape", true
                end
                local model = v11.Model
                local flag = HiddenEvent.provoked == model

                if flag then
                    flag = tick() - (HiddenEvent.provokedAt or 0) > 25
                end

                if flag then
                    HiddenEvent.provoked = nil
                end

                if HiddenEvent.provoked ~= model then
                    local n = model:GetPivot() * CFrame.new(0, 1.5, 6)

                    if localPlayer:DistanceFromCharacter(model:GetPivot().Position) > 12 then
                        HiddenMove(n)
                    else
                        HiddenHold(n)
                        HiddenEvent.provokeTry = HiddenEvent.provokeTry or {}

                        if tick() - (HiddenEvent.provokeTry[prisonerKey] or 0) > 1.5 then
                            HiddenEvent.provokeTry[prisonerKey] = tick()
                            arg:InvokeServer("Provoke", prisonerKey)
                            local v12 = HiddenEvent
                            local v13 = HiddenEvent
                            local now = tick()
                            v12.provoked = model
                            v13.provokedAt = now
                        end
                    end

                    return "Confront the escaping prisoner (" .. tostring(prisonerKey) .. ")"
                end

                HiddenEvent.stallGrace = tick() + 5
                local humanoidRootPart = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart

                if humanoidRootPart then
                    HitHiddenPart(humanoidRootPart)

                    if model:FindFirstChildOfClass("Humanoid") then
                        SizePart(model)
                        pcall(BringMob, model)
                        UsedualFlock()
                        local cFrame = humanoidRootPart.CFrame
                        getgenv().AimPos = cFrame
                        HiddenMove(GetHiddenFarmCFrame(model))
                        getgenv().ClickM1(model, true)
                    end
                end

                return "Catch the prisoner (" .. tostring(prisonerKey) .. ")"
            end,
        }

        tbl9[12] = {
            Island = "Prison",
            Name = "Don Megalo",
            Run = function(arg)
                local v11 = GetHiddenState("Don Megalo", function(arg2, arg3, stage)
                    if arg3 == "Stage" then
                        arg2.stage = stage
                    elseif arg3 == "GateUnlocked" then
                        arg2.gateOpen = true
                    end
                end)

                if tick() - (v11.initialized or 0) > 30 then
                    v11.initialized = tick()
                    arg:FireServer("Init")
                    task.wait(1)
                end

                local v12 = FindHiddenEnemyMatch({ "Megalo Guard", "Bouncer" }, Vector3.new(5277, 5, 743), 900)
                if v12 then
                    KillHiddenEnemy(v12)
                    return "Defeat " .. v12.Name
                end
                local SharkCape = GetPrisonLocation("SharkCape")

                if SharkCape and v11.gateOpen then
                    if HiddenSettle(SharkCape + Vector3.new(0, 1.5, 3), 8) then
                        arg:FireServer("BouncerReady")
                        local v13 = FindHiddenPromptNear({ workspace.Map.Prison, workspace._WorldOrigin }, SharkCape, 25)

                        if v13 then
                            HoldHiddenPrompt(v13)
                        end

                        if arg:InvokeServer("TakeCape") == true then
                            arg:InvokeServer("ClaimCape")
                            HiddenEvent.checked = 0
                        end

                        task.wait(1)
                    end

                    return "Hold to steal Don Megalo's coat"
                end

                local MegaloGate = GetPrisonLocation("MegaloGate")

                if MegaloGate and not v11.gateOpen then
                    local Key = GetPrisonLocation("Key")

                    if Key and not v11.hasKey then
                        if HiddenSettle(Key + Vector3.new(0, 3, 3), 8) then
                            v11.hasKey = arg:InvokeServer("TakeKey") == true
                            task.wait(1)
                        end

                        return "Find the cell key"
                    end

                    if HiddenSettle(MegaloGate + Vector3.new(0, 3, 4), 8) then
                        v11.gateOpen = arg:InvokeServer("Unlock") == true
                        task.wait(1)
                    end

                    return "Unlock the tower gate"
                end

                return "Waiting for Don Megalo's tower", true
            end,
        }

        tbl9[13] = {
            Island = "Magma Village",
            Name = "Magma Ore Extraction",
            RetryDelay = 600,
            NoMoment = function()
                return RunMagmaOreCave()
            end,
            Run = function(arg)
                local v11 = RunMagmaOreCave()
                if v11 then
                    return v11
                end
                local magmaOreExtraction = HiddenEvent.announced and HiddenEvent.announced["Magma Ore Extraction"]
                local flag = not arg.Active

                if flag then
                    flag = not (magmaOreExtraction and tick() - magmaOreExtraction < 900)
                end

                if flag then
                    return "Waiting for the drilling at Magma Village", true
                end
                local backArea = workspace.Map.Magma:FindFirstChild("BackArea")
                backArea = backArea and backArea:FindFirstChild("Elevator")
                backArea = backArea and backArea:FindFirstChild("Part")
                if not backArea then
                    return "Waiting for the drilling at Magma Village", true
                end
                local humanoidRootPart = localPlayer.Character.HumanoidRootPart

                if HiddenGoTo(backArea.Position + Vector3.new(0, 4, 0), 6) then
                    HiddenHold(CFrame.new(backArea.Position + Vector3.new(0, 4, 0)))
                    pcall(firetouchinterest, humanoidRootPart, backArea, 0)
                    task.wait(0.2)
                    pcall(firetouchinterest, humanoidRootPart, backArea, 1)
                    task.wait(3)
                end

                return "Take the mine elevator"
            end,
        }

        tbl9[14] = {
            Island = "Frozen Village",
            Name = "Snowman",
            Run = function(arg)
                return BuildHiddenSnowman(arg)
            end,
        }

        tbl9[15] = {
            Island = "Marine Fortress",
            Name = "Battle Plans",
            RetryDelay = 300,
            Run = function(arg)
                ListenHiddenRaidChat()

                local v11 = GetHiddenState("Battle Plans", function(arg2, arg3)
                    if arg3 == "RaidStart" then
                        arg2.raid = tick()
                        arg2.failed = nil
                    elseif arg3 == "Failed" then
                        arg2.raid = nil
                        arg2.failed = tick()
                    end
                end)

                local position = workspace.Map.MarineBase:GetPivot().Position
                local bonusMomentLocations = workspace.Map.MarineBase:FindFirstChild("BonusMoment_Locations")
                bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild("PirateShip_Spawn")
                bonusMomentLocations = bonusMomentLocations and bonusMomentLocations.Position or position
                local v12 = ListHiddenRaidShips(bonusMomentLocations)
                local battlePlans = (HiddenEvent.announced or {})["Battle Plans"]
                local raidWarn = HiddenEvent.raidWarn

                if raidWarn then
                    local raidWarn2 = HiddenEvent.raidWarn
                    raidWarn = tick() - raidWarn2 < 900
                end

                raidWarn = raidWarn or battlePlans and tick() - battlePlans < 900
                local raid = v11.raid

                if raid then
                    local raid2 = v11.raid
                    raid = tick() - raid2 < 900
                end

                if not arg.Active and not raid and not raidWarn and #v12 == 0 then
                    LeaveHiddenCannon()
                    return "Waiting for pirates to raid the Marine Fortress", true
                end
                HiddenEvent.stallGrace = tick() + 60
                local v13 = v12[1]

                if v13 and v13.model.Parent then
                    local model = v13.model
                    if not AimHiddenCannon(v13.pos) then
                        return "Boarding the fortress cannon"
                    end

                    if ShootHiddenCannon(v13.pos) then
                        return "Shelling " .. model.Name .. " (" .. #v12 .. " ships left)"
                    end
                    return "Aiming the cannon at " .. model.Name
                end

                if AimHiddenCannon(bonusMomentLocations + Vector3.new(0, 20, 0)) then
                    return "Manning the cannon, waiting for the pirate fleet"
                end
                return "Go to the fortress cannon"
            end,
        }

        tbl9[16] = {
            Island = "Colosseum",
            Name = "Crowd Favorite",
            RetryDelay = 600,
            Run = function()
                local v11 = GetHiddenState("Crowd Favorite", function(arg, arg2, target, fill)
                    if arg2 == "ShowTarget" then
                        arg.target = target
                    elseif arg2 == "Hit" then
                        arg.fill = fill
                    elseif arg2 == "SetActive" then
                        arg.active = target == true
                    end
                end)

                local target = v11.target or workspace:FindFirstChild("Ring")
                local v12 = ipairs
                local descendants = target and target.Parent and HiddenGetDescendantsCached(target) or {}
                local v13 = nil

                for _, descendant in v12(descendants) do
                    if descendant:IsA("BasePart") and descendant:HasTag("M1HitRegistry") then
                        v13 = descendant
                        break
                    else
                        v13 = nil
                    end
                end

                if not v13 then
                    return "Waiting for a Colosseum target", true
                end
                HitHiddenPart(v13)
                if v11.active then
                    return "Crowd show: " .. math.floor((tonumber(v11.fill) or 0) * 100) .. "%"
                end
                return "Hit the ring to start the show"
            end,
        }

        tbl9[17] = {
            Island = "SkyArea2",
            Name = "Temple Intel",
            Run = function(arg)
                return RunHiddenTempleIntel(arg)
            end,
        }

        tbl9[18] = {
            Island = "Pirate Village",
            Name = "Tavern Brawl",
            RetryDelay = 600,
            Run = function(arg)
                local v11 = GetHiddenState("Tavern Brawl", function(arg2, arg3, arg4)
                    if arg3 == "SetAvailable" then
                        arg2.available = arg4 == true
                    elseif arg3 == "BreachStart" then
                        arg2.stage = "breach"
                    elseif arg3 == "DoorsBurst" then
                        arg2.stage = "inside"
                    elseif arg3 == "FightStart" then
                        arg2.stage = "fight"
                    elseif arg3 == "GangUpStart" then
                        arg2.stage = "gang"
                    elseif arg3 == "BrawlersDefeated" then
                        arg2.stage = "defeated"
                    elseif arg3 == "ResetProgress" then
                        arg2.stage = nil
                        arg2.sent = {}
                    end
                end)

                local tavernNEW = workspace.Map.Pirate:FindFirstChild("TavernNEW", true)
                tavernNEW = tavernNEW and tavernNEW:FindFirstChild("TavernDoor", true)
                local position = tavernNEW and tavernNEW:GetPivot().Position or Vector3.new(-1121, 14, 4121)

                if v11.stage == "defeated" then
                    local tavernOwner = workspace.Terrain:FindFirstChild("Tavern Owner")

                    if HiddenSettle(tavernOwner and (tavernOwner:GetPivot() * CFrame.new(0, 0, -4)).Position or position, 6) then
                        arg:FireServer("ClaimReward")
                        arg:FireServer("ExitTavern")
                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Take the brew from the Bartender"
                end

                v11.sent = v11.sent or {}

                if v11.stage and not v11.sent[v11.stage] then
                    v11.sent[v11.stage] = true

                    if v11.stage == "gang" then
                        arg:FireServer("BeginGangUp")
                    elseif v11.stage == "fight" or v11.stage == "inside" then
                        arg:FireServer("BeginFight")
                    elseif v11.stage == "breach" then
                        arg:FireServer("TakeBreachSpot")
                        task.wait(0.6)
                        arg:FireServer("DoorsKicked")
                    end

                    task.wait(1)
                    return "Start the tavern brawl (" .. v11.stage .. ")"
                end

                for _, child in ipairs(workspace.Enemies:GetChildren()) do
                    if IsHiddenTarget(child) and (child:GetPivot().Position - position).Magnitude < 120 and string.find(child.Name, "Tavern") then
                        KillHiddenEnemy(child)
                        return "Beat up the tavern punks"
                    end
                end

                if v11.stage == "gang" or v11.stage == "fight" or v11.stage == "inside" or v11.stage == "breach" then
                    if tick() - (v11.resent or 0) > 15 then
                        v11.resent = tick()
                        v11.sent[v11.stage] = nil
                    end

                    return "Waiting for the brawlers"
                end

                if not v11.available and not arg.Active then
                    return "Waiting for the tavern brawl (strange winds)", true
                end

                if HiddenSettle(position + Vector3.new(0, 3, 6), 10) then
                    arg:FireServer("Breach")
                    task.wait(2)
                end

                return "Breach the shaking tavern door"
            end,
        }

        tbl9[19] = {
            Island = "Fountain",
            Name = "Sewer Gangs",
            RetryDelay = 600,
            Precheck = function()
                local clockTime = game:GetService("Lighting").ClockTime
                if clockTime >= 18 or clockTime < 6 then
                    return true
                end
                return false, "waiting for night time"
            end,
            Run = function(arg)
                local v11 = GetHiddenState("Sewer Gangs", function(arg2, arg3, arg4)
                    if arg3 == "TreasureReady" and typeof(arg4) == "CFrame" then
                        arg2.chest = arg4.Position
                    end
                end)

                if v11.chest then
                    if HiddenSettle(v11.chest + Vector3.new(0, 3, 0), 5) then
                        if arg:InvokeServer("ClaimTreasure") == true then
                            v11.chest = nil
                            HiddenEvent.checked = 0
                        end

                        task.wait(1)
                    end

                    return "Claim the gang's treasure"
                end

                local sewerSystem = workspace.Map:FindFirstChild("SewerSystem")

                if sewerSystem and (localPlayer:GetAttribute("CurrentLocation") == "Sewers" or localPlayer.Character:GetPivot().Position.Y < -300) then
                    local position = localPlayer.Character:GetPivot().Position

                    for _, child in ipairs(workspace.Enemies:GetChildren()) do
                        if IsHiddenTarget(child) and (child:GetPivot().Position - position).Magnitude < 700 then
                            KillHiddenEnemy(child)
                            return "Fight Megalo's sewer gang"
                        end
                    end

                    if HitHiddenTriggers({ sewerSystem:FindFirstChild("BreakableWalls", true) }) then
                        return "Break through the sewer walls"
                    end
                    local sewerEnemyRooms = sewerSystem:FindFirstChild("SewerEnemyRooms", true)
                    HiddenEvent.sewerRoom = (HiddenEvent.sewerRoom or 0) % math.max(#(sewerEnemyRooms and sewerEnemyRooms:GetChildren() or {}), 1) + 1
                    local v12

                    if sewerEnemyRooms then
                        local sewerRoom = HiddenEvent.sewerRoom
                        v12 = sewerEnemyRooms:GetChildren()[sewerRoom]
                    else
                        v12 = sewerEnemyRooms
                    end

                    if v12 then
                        HiddenGoTo(v12:GetPivot().Position + Vector3.new(0, 5, 0), 20)
                        task.wait(2)
                    end

                    return "Search the sewers"
                end

                local cranes = workspace.Map.Fountain:FindFirstChild("Cranes")
                local sewerEntrancePrompt = cranes and cranes:FindFirstChild("SewerEntrancePrompt", true)
                cranes = cranes and cranes:FindFirstChild("CraneBonus")
                local sewerEntrance = workspace.Map.Fountain:FindFirstChild("SewerEntrance")

                if cranes and sewerEntrance and cranes:GetAttribute("SewerEntranceLifted") then
                    HiddenMove(CFrame.new(sewerEntrance.Position + Vector3.new(0, 1, 0)))
                    local humanoidRootPart = localPlayer.Character.HumanoidRootPart

                    pcall(function()
                        firetouchinterest(humanoidRootPart, sewerEntrance, 0)
                        firetouchinterest(humanoidRootPart, sewerEntrance, 1)
                    end)

                    task.wait(8)
                    return "Drop into the sewer entrance"
                end

                if sewerEntrancePrompt and sewerEntrancePrompt.Enabled then
                    if HiddenSettle(sewerEntrancePrompt.Parent.WorldPosition + Vector3.new(0, 3, 0), 6) then
                        HoldHiddenPrompt(sewerEntrancePrompt)
                        local now = tick()

                        while true do
                            task.wait(0.3)
                            if not (cranes and cranes:GetAttribute("SewerEntranceLifted") or tick() - now > 5) then
                                continue
                            end
                            break
                        end
task.wait(2.6)
                    end

                    return "Lift the crane over the sewer"
                end

                return "The sewers only open at night", true
            end,
        }

        tbl9[20] = {
            Island = "Jungle",
            Name = "The Thieving Monkey",
            RetryDelay = 600,
            Run = function(arg)
                local v11 = GetHiddenState("The Thieving Monkey", function(arg2, arg3, footprints, arg4)
                    if arg3 == "Footprints" then
                        footprints = type(footprints) == "table" and footprints or nil
                        arg2.footprints = footprints
                    elseif arg3 == "HatState" then
                        arg2.ownsHat = footprints == true

                        if arg2.ownsHat then
                            arg2.pickup = nil
                        end
                    elseif arg3 == "HatDropped" then
                        local position = typeof(footprints) == "CFrame" and footprints.Position
                        local flag

                        if position then
                            flag = position
                        else
                            flag = typeof(footprints) == "Vector3" and footprints
                        end

                        arg2.pickup = flag or typeof(arg4) == "CFrame" and arg4.Position or typeof(arg4) == "Vector3" and arg4 or nil
                        arg2.dropped = tick()
                    elseif arg3 == "ClearHatPickup" then
                        arg2.pickup = nil
                    elseif arg3 == "MonkeyFalling" then
                        arg2.monkey = typeof(footprints) == "Instance" and footprints or arg2.monkey
                        arg2.landed = tick()
                    elseif arg3 == "MonkeyLanded" then
                        arg2.landed = tick()
                    elseif arg3 == "MonkeyRetreat" or arg3 == "MonkeyDefeated" then
                        arg2.landed = nil
                    end
                end)

                local flag = not v11.landed and not v11.pickup

                if flag then
                    flag = tick() - (v11.initialized or 0) > 30
                end

                if flag then
                    v11.initialized = tick()
                    arg:FireServer("Initialize")
                    task.wait(1)
                end

                if v11.ownsHat or localPlayer.Backpack:FindFirstChild("Adventurer's Hat") or localPlayer.Character:FindFirstChild("Adventurer's Hat") then
                    v11.pickup = nil

                    if HiddenSettle((GetNpcPosition("Adventurer") or Vector3.new(-1680, 48, 175)) + Vector3.new(0, 1.5, 4), 8) then
                        arg:FireServer("ReturnHat")
                        task.wait(1)

                        if not arg.Completed then
                            pcall(TalkHiddenNpc, "Adventurer", { "Return the hat", "You're welcome." })
                        end

                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Return the hat to the Adventurer"
                end

                local adventurerSHat = workspace._WorldOrigin:FindFirstChild("Adventurer's Hat")
                local handle = adventurerSHat and adventurerSHat:FindFirstChild("Handle")

                if handle then
                    v11.pickup = v11.pickup or handle.Position
                end

                if v11.pickup then
                    local position = handle and handle.Position or v11.pickup

                    if HiddenGoTo(position + Vector3.new(0, 2, 0), 8) then
                        HiddenHold(CFrame.new(position + Vector3.new(0, 2, 0)))
                        handle = handle and handle:FindFirstChildOfClass("ProximityPrompt")

                        if handle and handle.Enabled then
                            pcall(HoldHiddenPrompt, handle)
                        else
                            arg:FireServer("ClaimHat")
                        end

                        task.wait(1)
                    end

                    local flag2 = not adventurerSHat

                    if flag2 then
                        flag2 = tick() - (v11.dropped or 0) > 20
                    end

                    if flag2 then
                        v11.pickup = nil
                    end

                    return "Pick up the Adventurer's Hat"
                end

                local v12 = nil

                for _, child in ipairs(workspace.Enemies:GetChildren()) do
                    local flag2 = child.Name == "Monkey"

                    if flag2 then
                        local name_ = localPlayer.Name
                        flag2 = child:GetAttribute("LocalEnemy") == name_
                    end

                    if flag2 then
                        v12 = child
                        break
                    else
                        v12 = nil
                    end
                end

                local humanoidRootPart = v12 and v12:FindFirstChild("HumanoidRootPart")

                if humanoidRootPart and v11.landed then
                    HiddenEvent.stallGrace = tick() + 5

                    if HiddenGoTo(humanoidRootPart.Position + Vector3.new(0, 2, 4), 12) then
                        HiddenHold(humanoidRootPart.CFrame * CFrame.new(0, 2, 4))
                        EquipHiddenWeapon("Melee")

                        if os.clock() - (HiddenEvent.lastHit or 0) >= 0.4 then
                            HiddenEvent.lastHit = os.clock()
                            HiddenModules.RegisterAttack:FireServer(0.3)
                            HiddenModules.RegisterHit:FireServer(humanoidRootPart, { { v12, humanoidRootPart } })
                        end
                    end

                    return "Catch the thieving monkey"
                end

                if not v11.footprints then
                    return "Waiting for the monkey to steal the hat", true
                end
                local vector = Vector3.zero
                local n = 0

                for _, footprint in pairs(v11.footprints) do
                    if typeof(footprint) == "CFrame" then
                        vector += footprint.Position
                        n += 1
                    end
                end

                local position = n > 0 and vector / n or localPlayer.Character:GetPivot().Position
                local v13 = nil
                local v14 = nil

                for _, v15 in ipairs(game:GetService("CollectionService"):GetTagged("ValidMonkeyTree")) do
                    local magnitude = (v15:GetPivot().Position - position).Magnitude

                    if not v13 or magnitude < v13 then
                        v13 = magnitude
                        v14 = v15
                    end
                end

                local v15 = ipairs
                local descendants = v14 and HiddenGetDescendantsCached(v14) or {}
                local v16 = nil

                for _, descendant in v15(descendants) do
                    if descendant.Name == "Leaves" and descendant:IsA("BasePart") and descendant:HasTag("M1HitRegistry") then
                        if not v16 or (descendant.Position - position).Magnitude < (v16.Position - position).Magnitude then
                            v16 = descendant
                        end
                    end
                end

                if v16 then
                    if HiddenGoTo(v16.Position + Vector3.new(0, 0, 6), 10) then
                        HiddenHold(CFrame.new(v16.Position + Vector3.new(0, 0, 6)))
                        HitHiddenPart(v16)
                    end

                    return "Follow the footprints and shake the tree"
                end

                if v14 and HitHiddenTriggers({ v14 }) then
                    return "Follow the footprints and shake the tree"
                end
                return "Follow the monkey footprints", true
            end,
        }

        tbl9[21] = {
            Island = "Underwater City",
            Name = "Fishman Karate",
            Run = function(arg)
                if arg:InvokeServer("Initialize") == true then
                    arg:InvokeServer("Complete")
                    HiddenEvent.checked = 0
                    task.wait(2)
                    return "Bend the light for the Water Kung Fu Teacher"
                end

                return "Waiting for the sealed door", true
            end,
        }

        tbl9[22] = {
            Island = "Underwater City",
            Name = "Beyond the Bubble",
            Run = function(arg)
                local v11 = FindHiddenEnemy({ "Evil Wraith" }, Vector3.new(61696, 532, -1420), 400)
                if v11 then
                    KillHiddenEnemy(v11)
                    return "Clear the evil from the cavern"
                end
                local v12 = game:GetService("CollectionService"):GetTagged("CursedChest")[1]

                if v12 then
                    local isBasePart = v12:IsA("BasePart") and v12 or v12:FindFirstChildWhichIsA("BasePart", true)

                    if isBasePart and HiddenSettle(isBasePart.Position + Vector3.new(0, 3, 0), 9) then
                        arg:InvokeServer("OpenChest")
                        HiddenEvent.checked = 0
                        task.wait(2)
                    end

                    return "Open the cursed chest"
                end

                HiddenGoTo(Vector3.new(61696, 532, -1420), 30)
                return "Ride the bubble to the cavern", localPlayer:DistanceFromCharacter(Vector3.new(61696, 532, -1420)) < 40
            end,
        }

        tbl9[23] = {
            Island = "Magma Village",
            Name = "Evil Slimes",
            Run = function()
                local bonusMomentLocations = workspace.Map.Magma:FindFirstChild("BonusMoment_Locations")
                bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild("SlimeGeyser")
                if not bonusMomentLocations then
                    return "Waiting for the slime geyser", true
                end
                local position = bonusMomentLocations:GetPivot().Position
                local v11 = nil

                for _, child in ipairs(workspace.Enemies:GetChildren()) do
                    if string.find(child.Name, "Slime") and IsHiddenTarget(child) and (child:GetPivot().Position - position).Magnitude < 400 then
                        v11 = child
                        break
                    else
                        v11 = nil
                    end
                end

                if v11 then
                    KillHiddenEnemy(v11)
                    return "Defeat the Evil Slimes"
                end
                local tbl10 = {}

                for _, descendant in ipairs(HiddenGetDescendantsCached(bonusMomentLocations)) do
                    if descendant:IsA("BasePart") and descendant:HasTag("M1HitRegistry") then
                        table.insert(tbl10, descendant)
                    end
                end

                if #tbl10 == 0 then
                    return "Waiting for the slime geyser", true
                end

                table.sort(tbl10, function(arg, arg2)
                    return localPlayer:DistanceFromCharacter(arg.Position) < localPlayer:DistanceFromCharacter(arg2.Position)
                end)

                HitHiddenPart(tbl10[1])
                return "Smash the strange geyser"
            end,
        }

        -- [UPGRADED] Skyland Castle (Unexpected Guest) — Lower Skylands Star 3
        local function ExtractDynamicVaultCode(rawResp, skyCastle, skyInterior)
            local function find4Digits(val)
                if type(val) == "number" then
                    local s = string.format("%04d", math.floor(val))
                    if #s == 4 then return s end
                elseif type(val) == "string" then
                    local code = val:match("(%d%d%d%d)")
                    if code then return code end
                elseif type(val) == "table" then
                    for _, v in pairs(val) do
                        local found = find4Digits(v)
                        if found then return found end
                    end
                end
                return nil
            end

            -- 1. Check server response from ReadLetter
            local fromResp = find4Digits(rawResp)
            if fromResp then
                return fromResp
            end

            -- 2. Scan Letter / table objects / SurfaceGui / BillboardGui / Attributes inside SkyInterior & SkyCastle
            local searchRoots = {}
            if skyInterior then table.insert(searchRoots, skyInterior) end
            if skyCastle then table.insert(searchRoots, skyCastle) end
            for _, root in ipairs(searchRoots) do
                for _, d in ipairs(HiddenGetDescendantsCached(root)) do
                    if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                        local c = find4Digits(d.Text)
                        if c then return c end
                    elseif d:IsA("StringValue") or d:IsA("IntValue") or d:IsA("NumberValue") then
                        local lname = d.Name:lower()
                        if lname:find("code", 1, true) or lname:find("pin", 1, true) or lname:find("pass", 1, true) or lname:find("vault", 1, true) then
                            local c = find4Digits(d.Value)
                            if c then return c end
                        end
                    end
                    local okAttr, attrs = pcall(d.GetAttributes, d)
                    if okAttr and type(attrs) == "table" then
                        for k, v in pairs(attrs) do
                            local lk = tostring(k):lower()
                            if lk:find("code", 1, true) or lk:find("pin", 1, true) or lk:find("pass", 1, true) or lk:find("vault", 1, true) then
                                local c = find4Digits(v)
                                if c then return c end
                            end
                        end
                    end
                end
            end

            -- 3. Scan visible PlayerGui dialogue / note popups for 4-digit code
            local pg = localPlayer and localPlayer:FindFirstChild("PlayerGui")
            if pg then
                for _, d in ipairs(pg:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and type(d.Text) == "string" and #d.Text > 0 then
                        local txt = d.Text:lower()
                        if txt:find("code", 1, true) or txt:find("vault", 1, true) or txt:find("safe", 1, true) or txt:find("combination", 1, true) or txt:find("pin", 1, true) or d.Text:match("^%s*%d%d%d%d%s*$") then
                            local c = find4Digits(d.Text)
                            if c then return c end
                        end
                    end
                end
            end

            return nil
        end

        local function TryEnterVaultKeypadUI(codeStr)
            if type(codeStr) ~= "string" or #codeStr ~= 4 then
                return false
            end
            local pg = localPlayer and localPlayer:FindFirstChild("PlayerGui")
            if not pg then return false end
            for _, gui in ipairs(pg:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Enabled then
                    local lname = gui.Name:lower()
                    if lname:find("vault", 1, true) or lname:find("keypad", 1, true) or lname:find("safe", 1, true) or lname:find("code", 1, true) then
                        local box = gui:FindFirstChildWhichIsA("TextBox", true)
                        if box and box.Visible then
                            box.Text = codeStr
                            for _, btn in ipairs(gui:GetDescendants()) do
                                if btn:IsA("GuiButton") and btn.Visible then
                                    local bt = (btn:IsA("TextButton") and btn.Text or ""):lower()
                                    if bt:find("enter", 1, true) or bt:find("submit", 1, true) or bt:find("confirm", 1, true) or bt:find("open", 1, true) or bt:find("ok", 1, true) then
                                        if type(getconnections) == "function" then
                                            for _, conn in ipairs(getconnections(btn.MouseButton1Click)) do
                                                if conn.Function then pcall(conn.Function) end
                                            end
                                        end
                                        return true
                                    end
                                end
                            end
                        end
                    end
                end
            end
            return false
        end

        tbl9[24] = {
            Island = "Sky",
            Name = "Unexpected Guest",
            RetryDelay = 600,
            Run = function(arg)
                local v11 = GetHiddenState("Unexpected Guest", function(arg2, arg3)
                    if arg3 == "Cleared" then
                        arg2.cleared = true
                    elseif arg3 == "VaultGuards" or arg3 == "ArchOpen" then
                        arg2.guards = true
                    elseif arg3 == "AmbushCleared" then
                        arg2.ambushCleared = true
                    elseif arg3 == "VaultOpened" then
                        arg2.vaultOpened = true
                    elseif arg3 == "DoorSealed" or arg3 == "Occupants" then
                        arg2.cleared = nil
                        arg2.guards = nil
                        arg2.ambushCleared = nil
                        arg2.vaultOpened = nil
                        arg2.code = nil
                        arg2.noEnemySince = nil
                    end
                end)

                local skyMap = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Sky")
                local skyCastle = skyMap and skyMap:FindFirstChild("SkyCastle")
                if not skyCastle then
                    return "Waiting for Skyland Castle to load", true
                end

                local castlePos = skyCastle:GetPivot().Position
                local skyInterior = skyCastle:FindFirstChild("SkyInterior")
                local secretDoor = skyCastle:FindFirstChild("SecretDoor")
                local vault = skyInterior and skyInterior:FindFirstChild("Vault")
                local chestObj = workspace:FindFirstChild("AngelicVaultChest")
                    or (skyInterior and skyInterior:FindFirstChild("AngelicVaultChest", true))
                    or (skyCastle:FindFirstChild("AngelicVaultChest", true))

                -- 1. ACTIVATION CHECK: Must have red chat alert, active moment, interior/door unlocked, or enemies inside
                local announcedRecent = tick() - ((HiddenEvent.announced or {})["Unexpected Guest"] or 0) < 600
                local doorPrompt = secretDoor and secretDoor:FindFirstChildWhichIsA("ProximityPrompt", true)
                local hasDoorUnlockable = (doorPrompt and doorPrompt.Enabled) or (secretDoor and v11.cleared)
                local nearbyEnemy = nil
                for _, child in ipairs(workspace.Enemies:GetChildren()) do
                    if IsHiddenTarget(child) and (child:GetPivot().Position - castlePos).Magnitude < 350 then
                        nearbyEnemy = child
                        break
                    end
                end

                local eventActive = arg.Active or announcedRecent or skyInterior ~= nil or chestObj ~= nil or hasDoorUnlockable or nearbyEnemy ~= nil
                if not eventActive then
                    return "Waiting for Skyland Castle invasion", true
                end

                -- 4. COLLECT VAULT CHEST (once vault is open or chest exists)
                if v11.vaultOpened or chestObj then
                    local chestPos = (chestObj and chestObj:GetPivot().Position) or (vault and vault:GetPivot().Position)
                    if chestPos and HiddenSettle(chestPos + Vector3.new(0, 3, 5), 10) then
                        pcall(function() arg:InvokeServer("TakeChest") end)
                        local cPrompt = chestObj and chestObj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if cPrompt and cPrompt.Enabled then
                            pcall(HoldHiddenPrompt, cPrompt)
                        end
                        local cClick = chestObj and chestObj:FindFirstChildWhichIsA("ClickDetector", true)
                        if cClick and type(fireclickdetector) == "function" then
                            pcall(fireclickdetector, cClick)
                        end
                        HiddenEvent.checked = 0
                        task.wait(1.2)
                    end
                    return "Take the vault treasure"
                end

                -- 2. CLEAR ALL ENEMIES & GUARD WAVES (with 3.5s wave-spawn confirmation delay)
                if nearbyEnemy then
                    v11.noEnemySince = nil
                    KillHiddenEnemy(nearbyEnemy)
                    return "Clear out the castle intruders"
                end

                -- Confirm no new wave spawns for 3.5s before advancing past combat
                if v11.guards and not v11.ambushCleared then
                    v11.noEnemySince = v11.noEnemySince or tick()
                    if tick() - v11.noEnemySince < 3.5 then
                        return "Checking for remaining castle guard waves"
                    end
                    v11.ambushCleared = true
                elseif not v11.cleared and (announcedRecent or arg.Active) and not skyInterior then
                    v11.noEnemySince = v11.noEnemySince or tick()
                    if tick() - v11.noEnemySince >= 3.5 then
                        v11.cleared = true
                    else
                        return "Checking for castle intruders"
                    end
                end

                -- 3A. BREAK/OPEN ROOF SECRET DOOR TO ENTER INTERIOR
                if secretDoor and not skyInterior and (v11.cleared or (doorPrompt and doorPrompt.Enabled)) then
                    local bestPart, bestVol = nil, 0
                    for _, descendant in ipairs(HiddenGetDescendantsCached(secretDoor)) do
                        if descendant:IsA("BasePart") then
                            local vol = descendant.Size.X * descendant.Size.Y * descendant.Size.Z
                            if vol > bestVol then
                                bestVol = vol
                                bestPart = descendant
                            end
                        end
                    end
                    local targetPos = (doorPrompt and doorPrompt.Parent and doorPrompt.Parent:IsA("BasePart") and doorPrompt.Parent.Position)
                        or (bestPart and bestPart.Position)
                        or secretDoor:GetPivot().Position
                    if targetPos and HiddenSettle(targetPos + Vector3.new(0, 2, 4), 10) then
                        if doorPrompt and doorPrompt.Enabled then
                            pcall(HoldHiddenPrompt, doorPrompt)
                        end
                        pcall(function() arg:FireServer("BreakDoor") end)
                        task.wait(1.5)
                    end
                    return "Break the secret door"
                end

                -- 3B. READ DYNAMIC 4-DIGIT CODE FROM TABLE / LETTER INSIDE CASTLE
                local letterObj = skyInterior and (skyInterior:FindFirstChild("Letter") or skyInterior:FindFirstChild("Note", true))
                if skyInterior and not v11.code then
                    -- First check if code is already readable on table SurfaceGui/Attributes
                    local passiveCode = ExtractDynamicVaultCode(nil, skyCastle, skyInterior)
                    if passiveCode then
                        v11.code = passiveCode
                    elseif letterObj then
                        local letterPos = letterObj:GetPivot().Position
                        if HiddenSettle(letterPos + Vector3.new(0, 3, 3), 8) then
                            local lPrompt = letterObj:FindFirstChildWhichIsA("ProximityPrompt", true)
                            if lPrompt and lPrompt.Enabled then
                                pcall(HoldHiddenPrompt, lPrompt)
                            end
                            local okRead, response = pcall(function() return arg:InvokeServer("ReadLetter") end)
                            v11.code = ExtractDynamicVaultCode(okRead and response or nil, skyCastle, skyInterior)
                            task.wait(1)
                        end
                        return "Read the crumpled letter"
                    end
                end

                -- Trigger vault guard ambush once code is obtained
                if v11.code and not v11.guards and not v11.ambushCleared then
                    pcall(function() arg:FireServer("CutsceneDone") end)
                    pcall(function() arg:FireServer("GuardsOut") end)
                    v11.guards = true
                    v11.noEnemySince = tick()
                    task.wait(1.5)
                    return "Wait for the vault guards"
                end

                -- 3C. ENTER DYNAMIC 4-DIGIT CODE INTO SAFE (VAULT)
                if v11.code and v11.ambushCleared and vault then
                    if HiddenSettle(vault:GetPivot().Position + Vector3.new(0, 3, 6), 12) then
                        local vPrompt = vault:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if vPrompt and vPrompt.Enabled then
                            pcall(HoldHiddenPrompt, vPrompt)
                        end
                        pcall(function() arg:InvokeServer("VaultCodes") end)
                        local okTry, tryRes = pcall(function() return arg:InvokeServer("TryCode", tostring(v11.code)) end)
                        pcall(TryEnterVaultKeypadUI, tostring(v11.code))
                        if okTry and (tryRes == true or tryRes == "Success" or tryRes == "Opened") then
                            v11.vaultOpened = true
                        end
                        task.wait(1.2)
                    end
                    return "Open the Angelic Vault (" .. tostring(v11.code) .. ")"
                end

                -- Event not ready yet: skip immediately instead of idling on the castle roof
                return "Waiting for Skyland Castle event", true
            end,
        }

        tbl9[25] = {
            Island = "Sky",
            Name = "The Clown's Jewels",
            RetryDelay = 600,
            Run = function(arg)
                local v11 = GetHiddenState("The Clown's Jewels", function(arg2, arg3, arg4, arg5)
                    if arg3 == "CloudStruck" then
                        arg2.chest = typeof(arg5) == "CFrame" and arg5.Position or nil
                        arg2.provoked = nil
                        arg2.ready = nil
                    elseif arg3 == "Restore" then
                        arg2.chest = typeof(arg4) == "CFrame" and arg4.Position or arg2.chest
                    elseif arg3 == "ChestReady" then
                        arg2.ready = typeof(arg4) == "CFrame" and arg4.Position or nil
                    elseif arg3 == "Reset" or arg3 == "Setup" then
                        arg2.chest = nil
                        arg2.ready = nil
                        arg2.provoked = nil
                    end
                end)

                if v11.ready then
                    if HiddenGoTo(v11.ready + Vector3.new(0, 3, 0), 4) then
                        arg:FireServer("Collect")
                        v11.ready = nil
                        HiddenEvent.checked = 0
                        task.wait(1)
                    end

                    return "Collect the Skylands treasure"
                end

                for _, v12 in ipairs(game:GetService("CollectionService"):GetTagged("ClownJewelsGuard")) do
                    local name_ = localPlayer.Name
                    if v12:GetAttribute("LocalEnemy") == name_ and IsHiddenTarget(v12) then
                        KillHiddenEnemy(v12)
                        return "Defeat the Sky Bandits"
                    end
                end

                if v11.chest and localPlayer:DistanceFromCharacter(v11.chest) <= 25 then
                    if workspace:FindFirstChild("ClownJewelsLockedChest") or workspace:FindFirstChild("ClownJewelsChest") then
                        v11.missing = nil
                    else
                        v11.missing = v11.missing or tick()
                        local missing = v11.missing

                        if tick() - missing > 8 then
                            v11.chest = nil
                            v11.missing = nil
                            v11.provoked = nil
                        end
                    end
                end

                if v11.chest then
                    local flag = HiddenSettle(v11.chest + Vector3.new(0, 3, 6), 12)

                    if flag then
                        flag = tick() - (v11.provoked or 0) > 15
                    end

                    if flag then
                        v11.provoked = tick()
                        arg:FireServer("Provoke")
                        task.wait(1)
                        arg:FireServer("BeginFight")
                    end

                    return "Claim the chained chest"
                end

                if not arg.Active then
                    return "The treasure clouds are quiet", true
                end
                local persistentParts = workspace._WorldOrigin:FindFirstChild("PersistentParts")
                local v12 = FindTaggedPartIn(persistentParts and persistentParts:FindFirstChild("ClownJewelsClouds"))
                if v12 then
                    HitHiddenPart(v12)
                    return "Break the treasure cloud"
                end
                return "Waiting for the treasure cloud", true
            end,
        }

        tbl9[26] = {
            Island = "Sky",
            Name = "Electric Fighting Teacher",
            Run = function()
                local v11 = GetChargedClouds()
                local electro = HiddenEvent.electro
                local flag = not electro
                local flag2

                if flag then
                    flag2 = flag
                else
                    local time_ = electro.time
                    flag2 = tick() - time_ > 5
                end

                if flag2 then
                    electro = { time = tick(), state = CommF:InvokeServer("ElectroQuestState") }
                    HiddenEvent.electro = electro
                end

                local vector = GetNpcPosition("Mad Scientist") or Vector3.new(-4628.9, 12, -355.7)

                if electro.state == 4 then
                    if HiddenSettle(vector + Vector3.new(0, 1.5, 4), 8) then
                        if CommF:InvokeServer("DeliverLightningBolt") ~= 1 then
                            CommF:InvokeServer("BuyElectro")
                        end

                        HiddenEvent.electro = nil
                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Bring the Lightning Bolt to the Mad Scientist"
                end

                if electro.state ~= 1 and electro.state ~= 2 then
                    if HiddenSettle(vector + Vector3.new(0, 1.5, 4), 8) then
                        CommF:InvokeServer("AcceptElectroQuest")
                        HiddenEvent.electro = nil
                        task.wait(1)
                    end

                    return "Ask the Mad Scientist about Electric"
                end

                for k, v12 in pairs(v11) do
                    local M1HitRegistry = nil

                    for _, v13 in ipairs(v12) do
                        if v13.Parent and v13:HasTag("M1HitRegistry") then
                            M1HitRegistry = v13
                            break
                        else
                            M1HitRegistry = nil
                        end
                    end

                    M1HitRegistry = M1HitRegistry or k.Parent and k:HasTag("M1HitRegistry") and k

                    if M1HitRegistry then
                        HitHiddenPart(M1HitRegistry)
                        HiddenEvent.electro.time = tick() - 4
                        return "Strike the charged storm cloud"
                    end

                    v11[k] = nil
                end

                HiddenGoTo(Vector3.new(-5025, 820, -640), 200)
                return "Look for a charged storm cloud", true
            end,
        }

        tbl9[27] = {
            Island = "Fountain",
            Name = "Fountain Pipe Repair",
            Run = function(arg)
                local fountainPipeRepairState = arg.MiscData._fountainPipeRepairState
                local fountainPipeNodes = workspace._WorldOrigin:FindFirstChild("FountainPipeNodes")
                if not fountainPipeRepairState or not fountainPipeNodes or not fountainPipeRepairState.pipes then
                    return "Waiting for the fountain pipes", true
                end

                if not fountainPipeRepairState.fullyRepaired then
                    for _, child in ipairs(fountainPipeNodes:GetChildren()) do
                        local attribute = child:GetAttribute("FountainPipeRepairId")
                        local v11 = attribute and fountainPipeRepairState.pipes[attribute]
                        if v11 and v11.currentSteps ~= 0 then
                            HitHiddenPart(child)
                            return "Rotate " .. attribute .. " (" .. fountainPipeRepairState.repairedCount .. "/" .. fountainPipeRepairState.totalPipes .. ")"
                        end
                    end

                    return "Waiting for the water to flow", true
                end

                local boat = fountainPipeRepairState.boat
                boat = boat and boat:FindFirstChild("FakeVehicleSeat")

                if boat and HiddenSettle(boat.Position + Vector3.new(0, 3, 0), 5) then
                    arg:InvokeServer("TurnIn")
                    HiddenEvent.checked = 0
                    task.wait(3)
                end

                return "Launch the stuck ship"
            end,
        }

        tbl9[28] = {
            Island = "Colosseum",
            Name = "King's Apprentice",
            Run = function(arg)
                local vector = GetNpcPosition("Colosseum Emperor") or Vector3.new(-1846.5, 90, -3333.6)
                local kingSApprentice = workspace:FindFirstChild("King's Apprentice")

                if arg.Progress == 1 then
                    if HiddenSettle(vector + Vector3.new(0, 1.5, 4), 8) then
                        arg:FireServer("Report")
                        task.wait(1.5)
                        HiddenEvent.checked = 0
                    end

                    return "Report to the Emperor"
                end

                local v11 = kingSApprentice and FindHiddenEnemy({"Gladiator",
                    "Upgraded Gladiator",
                    "Supreme Gladiator"
                }, kingSApprentice.StartMatchHitbox.Position, 250)
                if v11 then
                    KillHiddenEnemy(v11)
                    return "Defeat the gladiator waves"
                end

                if not arg.Active then
                    if HiddenSettle(vector + Vector3.new(0, 1.5, 4), 8) then
                        arg:FireServer("Interact")
                        task.wait(1.5)
                    end

                    return "Accept the Emperor's challenge"
                end

                if kingSApprentice and HiddenSettle(kingSApprentice.StartMatchHitbox.Position + Vector3.new(0, 3, 0), 6) then
                    if tick() - (HiddenEvent.matchStarted or 0) > 20 then
                        HiddenEvent.matchStarted = tick()
                        arg:FireServer("StartMatch")
                    end
                end

                return "Step into the arena"
            end,
        }

        tbl9[29] = {
            Island = "Colosseum",
            Name = "Legendary Creator Statues",
            RetryDelay = 1800,
            Precheck = function()
                if not GetHiddenFruitM1() then
                    local v11, v12 = EnsureHiddenFruit("Legendary Creator Statues")
                    if not v11 then
                        NotifyHiddenFruitM1("Legendary Creator Statues")
                        return false, v12 or "needs an eaten Blox Fruit with M1 for the Fruit statue"
                    end
                end

                return true
            end,
            Run = function()
                local podiumModels = workspace.Map.Colosseum:FindFirstChild("PodiumModels")
                if not podiumModels then
                    return "Waiting for the statues", true
                end

                local v11 = GetHiddenState("Legendary Creator Statues", function(arg, arg2, arg3)
                    if typeof(arg3) == "Instance" then
                        arg3 = arg3.Name
                    end

                    if arg2 == "PodiumLit" then
                        arg[arg3] = true
                    elseif arg2 == "PodiumHit" then
                        arg.seen = arg.seen or {}
                        arg.seen[arg3] = (arg.seen[arg3] or 0) + 1
                    elseif arg2 == "PodiumWrong" or arg2 == "Loaded" or arg2 == "Completed" then
                        for _, v11 in ipairs({ "Melee", "Sword", "Fruit", "Gun" }) do
                            arg[v11] = nil
                        end

                        arg.seen = nil
                        arg.tries = nil
                    end
                end)

                for _, v12 in ipairs({ "Sword", "Fruit", "Melee", "Gun" }) do
                    local podiumTouchBox = podiumModels:FindFirstChild(v12)
                    podiumTouchBox = podiumTouchBox and podiumTouchBox:FindFirstChild("PodiumTouchBox")

                    if podiumTouchBox and not v11[v12] then
                        if localPlayer:DistanceFromCharacter(podiumTouchBox.Position) > 12 then
                            HiddenMove(podiumTouchBox.CFrame * CFrame.new(0, 3, 9))
                        else
                            if not HiddenSettle((podiumTouchBox.CFrame * CFrame.new(0, 3, 6)).Position, 10) then
                                return "Go to the " .. v12 .. " statue"
                            end

                            if v12 == "Fruit" then
                                if not GetHiddenFruitM1() then
                                    EnsureHiddenFruit("the Fruit statue")
                                end

                                if not GetHiddenFruitM1() or not EquipHiddenWeapon("Blox Fruit") then
                                    NotifyHiddenFruitM1("the Fruit statue")
                                    HiddenEvent.skipped["Legendary Creator Statues"] = tick() + 1800
                                    return "Need a Blox Fruit with M1 for the Fruit statue", true
                                end

                                UseHiddenSkillAt(podiumTouchBox)
                            elseif v12 == "Gun" then
                                if not ShootHiddenGunAt(podiumTouchBox) then
                                    return "Getting a gun for the Gun statue"
                                end
                            else
                                if not EquipHiddenWeapon(v12) then
                                    return "Need a " .. v12 .. " weapon", true
                                end

                                if os.clock() - (HiddenEvent.lastHit or 0) >= 0.6 then
                                    HiddenEvent.lastHit = os.clock()
                                    HiddenModules.RegisterAttack:FireServer(0.3)
                                    HiddenModules.RegisterHit:FireServer(podiumTouchBox)
                                    v11.tries = v11.tries or {}
                                    v11.tries[v12] = (v11.tries[v12] or 0) + 1
                                    local flag = v11.tries[v12] >= 10

                                    if flag then
                                        flag = not (v11.seen and v11.seen[v12])
                                    end

                                    if flag then
                                        v11[v12] = true
                                    end
                                end
                            end
                        end

                        return "Power the " .. v12 .. " statue"
                    end
                end

                HiddenEvent.checked = 0
                return "Waiting for the statues to answer", true
            end,
        }

        tbl9[30] = {
            Island = "Marine Fortress",
            Name = "Fortress Flagpole",
            Run = function(arg)
                local v11 = GetHiddenState("Fortress Flagpole", function(arg2, arg3, arg4, arg5, arg6, arg7)
                    if arg3 == "Setup" then
                        arg2.flag = typeof(arg4) == "CFrame" and arg4.Position or arg2.flag
                        arg2.rope = typeof(arg5) == "CFrame" and arg5.Position or arg2.rope
                        arg2.hasRope = arg7 == true
                        arg2.time = tick()
                    elseif arg3 == "Started" then
                        arg2.rope = typeof(arg4) == "CFrame" and arg4.Position or arg2.rope
                    elseif arg3 == "RopeTaken" then
                        arg2.hasRope = true
                    end
                end)

                local flag = not v11.time

                if not flag then
                    local time_ = v11.time
                    flag = tick() - time_ > 20
                end

                if flag then
                    v11.time = tick()
                    arg:FireServer("Init")
                    task.wait(1.5)
                    return "Check the flagpole"
                end

                if v11.hasRope and v11.flag then
                    if HiddenSettle(v11.flag + Vector3.new(0, 3, 0), 3) then
                        SetHiddenStep("Raise the flag and dodge the cannons")
                        HoistHiddenFlag(arg, v11.flag + Vector3.new(0, 3, 0))
                        v11.time = nil
                    end

                    return "Raise the flag and dodge the cannons"
                end

                if not arg.Active or not v11.rope then
                    local Parlus = GetNpcPosition("Parlus")

                    if Parlus and HiddenSettle(Parlus + Vector3.new(0, 1.5, 3), 8) then
                        arg:FireServer("Start")
                        task.wait(1.5)
                    end

                    return "Talk to Parlus"
                end

                if HiddenSettle(v11.rope + Vector3.new(0, 3, 0), 6) then
                    arg:FireServer("TakeRope")
                    task.wait(1.5)
                    v11.time = nil
                end

                return "Take the hidden rope"
            end,
        }

        tbl9[31] = {
            Island = "Frozen Village",
            Name = "Breaking the Ice",
            Run = function()
                local iceberg = workspace:FindFirstChild("Iceberg")
                iceberg = iceberg and iceberg:FindFirstChild("IceRock")
                if not iceberg then
                    return "Waiting for the frozen teacher", true
                end
                HitHiddenPart(iceberg)
                return "Break the ice around the Ability Teacher"
            end,
        }

        tbl9[32] = {
            Island = "Middle Town",
            Name = "Early Access",
            RetryDelay = 600,
            Run = function(arg)
                local earlyAccess = HiddenEvent.earlyAccess
                local flag = not earlyAccess

                if not flag then
                    local time_ = earlyAccess.time
                    flag = tick() - time_ > 8
                end

                if flag then
                    earlyAccess = {
                        time = tick(),
                        available = arg:InvokeServer("IsAvailable") == true,
                        stage = arg:InvokeServer("GetState"),
                    }

                    HiddenEvent.earlyAccess = earlyAccess
                end

                local n = tonumber(earlyAccess.stage) or 0

                local function fn(arg2, ...)
                    if not HiddenSettle(arg2, 8) then
                        return
                    end

                    for _, v11 in ipairs({ ... }) do
                        local response, v12 = arg:InvokeServer(v11)

                        if type(v12) == "number" then
                            earlyAccess.stage = v12
                        end

                        task.wait(0.5)
                    end

                    earlyAccess.time = 0
                end

                local robotmegaSuperfan = workspace.NPCs:FindFirstChild("robotmega superfan")
                robotmegaSuperfan = robotmegaSuperfan and robotmegaSuperfan:GetPivot().Position + Vector3.new(0, 1.5, 3) or Vector3.new(-1044.5, 26, 1683)

                if n == 0 then
                    if not earlyAccess.available then
                        return "DevBros are not visiting Middle Town now", true
                    end
                    fn(robotmegaSuperfan, "InteractQuestGiver", "AcceptQuest")
                    return "Talk to robotmega superfan"
                end

                if n == 1 then
                    local earlyAccessBonusMomentAssets = workspace._WorldOrigin:FindFirstChild("EarlyAccessBonusMomentAssets")
                    earlyAccessBonusMomentAssets = earlyAccessBonusMomentAssets and earlyAccessBonusMomentAssets:FindFirstChild("KeySpot")
                    fn(earlyAccessBonusMomentAssets and earlyAccessBonusMomentAssets.Position + Vector3.new(0, 3, 0) or Vector3.new(-1052, 13, 1781), "CollectKey")
                    return "Find the Rear Door Key"
                end

                if n == 2 then
                    fn(Vector3.new(-1091.8, 14, 1806), "InteractMansionDoor")
                    return "Open the rear door"
                end

                if n == 3 then
                    HiddenEvent.infiltration = HiddenEvent.infiltration or tick()
                    local infiltration = HiddenEvent.infiltration

                    if tick() - infiltration > 9 then
                        HiddenEvent.infiltration = nil
                        fn(localPlayer.Character:GetPivot().Position, "FinishInfiltration")
                    end

                    return "Sneak into the dev room"
                end

                if n == 4 then
                    fn(robotmegaSuperfan, "InteractQuestGiver", "ClaimReward")
                    return "Report to robotmega superfan"
                end
                return "Waiting for Early Access", true
            end,
        }

        -- [UPGRADED] Format seconds as HH:MM:SS for long cooldowns (e.g. 04:06:00)
        local function FormatCooldownHMS(seconds)
            seconds = math.max(0, math.floor(tonumber(seconds) or 0))
            local h = math.floor(seconds / 3600)
            local m = math.floor((seconds % 3600) / 60)
            local s = seconds % 60
            return string.format("%02d:%02d:%02d", h, m, s)
        end

        -- [UPGRADED] Parse cooldown text from NPC dialogue (e.g. "4h 6m", "30m", "45s")
        local function ParseLookoutDialogueCooldown()
            local total = 0
            pcall(function()
                local pg = localPlayer and localPlayer:FindFirstChild("PlayerGui")
                if not pg then return end
                for _, d in ipairs(pg:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and type(d.Text) == "string" and #d.Text > 0 then
                        local txt = d.Text:lower()
                        if txt:find("lookout duty again in", 1, true) or txt:find("time to think", 1, true) then
                            local h = tonumber(txt:match("(%d+)%s*h")) or 0
                            local m = tonumber(txt:match("(%d+)%s*m")) or 0
                            local s = tonumber(txt:match("(%d+)%s*s")) or 0
                            local parsed = h * 3600 + m * 60 + s
                            if parsed > total then
                                total = parsed
                            elseif txt:find("time to think", 1, true) and total == 0 then
                                total = 300 -- Safe 5-minute fallback if NPC is busy without explicit timer
                            end
                        end
                    end
                end
            end)
            return total
        end

        tbl9[33] = {
            Island = "Middle Town",
            Name = "Lookout",
            RetryDelay = 1200,
            Run = function(arg)
                -- Immediate guard if Lookout is already on cooldown
                if (HiddenEvent.lookoutCooldownUntil or 0) > os.time() then
                    local rem = math.max(0, HiddenEvent.lookoutCooldownUntil - os.time())
                    HiddenEvent.skipped.Lookout = tick() + math.max(60, rem - 30)
                    UnlockHiddenTask("Lookout", "cooldown active")
                    HiddenEvent.current = nil
                    return "Captain needs time (" .. FormatCooldownHMS(rem) .. ")", true
                end

                local lookout = HiddenEvent.lookout
                local flag = not lookout

                if not flag then
                    local time_ = lookout.time
                    flag = tick() - time_ > 10
                end

                if flag then
                    local response = arg:InvokeServer("GetProgress")
                    lookout = { time = tick(), progress = type(response) == "table" and response or nil }
                    HiddenEvent.lookout = lookout
                end

                local progress = lookout.progress
                if not progress then
                    return "Waiting for Experienced Captain", true
                end

                if progress.Unlocked then
                    HiddenEvent.lookoutCooldownUntil = nil
                    local experiencedCaptain = workspace.NPCs:FindFirstChild("Experienced Captain")
                    if experiencedCaptain and HiddenSettle(experiencedCaptain:GetPivot().Position + Vector3.new(0, 1.5, 4), 10) then
                        HiddenEvent.lookout = nil
                        return RunHiddenLookout(arg)
                    end
                    return "Go to the Experienced Captain for lookout duty"
                end

                -- [FIXED] Parentheses around (tick() - time_) + dialogue parser fallback
                local serverRem = tonumber(progress.SecondsRemaining) or 0
                local elapsed = tick() - (lookout.time or tick())
                local remaining = (serverRem > 0) and math.max(0, math.floor(serverRem - elapsed)) or ParseLookoutDialogueCooldown()

                if remaining > 0 then
                    HiddenEvent.lookoutCooldownUntil = os.time() + remaining
                    HiddenEvent.retryOverride = HiddenEvent.retryOverride or {}
                    local skipFor = math.max(60, remaining - 30)
                    HiddenEvent.retryOverride.Lookout = skipFor
                    HiddenEvent.skipped.Lookout = tick() + skipFor
                    UnlockHiddenTask("Lookout", "captain cooldown " .. FormatCooldownHMS(remaining))
                    HiddenEvent.current = nil
                    HiddenEvent.arrived = nil
                    HiddenEvent.islandArrived = nil
                    HiddenEvent.waitingSince = nil
                    pcall(HiddenRelease)
                    pcall(cancelTween)
                    print("[SecretQuest][Lookout] Cooldown active: " .. FormatCooldownHMS(remaining) .. " -> Skipping to next quest")
                    return "Captain needs time (" .. FormatCooldownHMS(remaining) .. ")", true
                end

                local experiencedCaptain = workspace.NPCs:FindFirstChild("Experienced Captain")

                if experiencedCaptain and HiddenSettle(experiencedCaptain:GetPivot().Position + Vector3.new(0, 1.5, 4), 10) then
                    arg:InvokeServer("AdvanceIntroduction")
                    HiddenEvent.lookout = nil
                    task.wait(1)
                    -- Check if AdvanceIntroduction triggered dialogue cooldown
                    local dlgRem = ParseLookoutDialogueCooldown()
                    if dlgRem > 0 then
                        HiddenEvent.lookoutCooldownUntil = os.time() + dlgRem
                        HiddenEvent.skipped.Lookout = tick() + math.max(60, dlgRem - 30)
                        UnlockHiddenTask("Lookout", "dialogue cooldown")
                        HiddenEvent.current = nil
                        return "Captain needs time (" .. FormatCooldownHMS(dlgRem) .. ")", true
                    end
                end

                return "Talk to Experienced Captain (" .. (progress.IntroVisits or 0) .. "/3)"
            end,
        }

        tbl9[34] = {
            Island = "Middle Town",
            Name = "X Marks The Spot",
            Run = function(arg)
                local v11 = GetHiddenState("X Marks The Spot", function(arg2, arg3, stage, arg4, arg5, arg6, arg7)
                    if arg3 == "State" then
                        arg2.stage = stage
                        arg2.target = typeof(arg4) == "CFrame" and arg4.Position or nil
                        arg2.piece = typeof(arg7) == "CFrame" and arg7.Position or nil
                    elseif arg3 == "Setup" or arg3 == "MapDropped" then
                        stage = arg3 == "Setup" and stage or arg4
                        arg2.pickup = typeof(stage) == "CFrame" and stage.Position or arg2.pickup
                    end
                end)

                local flag = not v11.stage

                if not flag then
                    flag = tick() - (v11.initialized or 0) > 60
                end

                if flag then
                    v11.initialized = tick()
                    arg:FireServer("Initialize")
                    task.wait(1.5)
                    return "Read treasure map state"
                end

                if v11.stage == "Tree" then
                    local v12 = FindTaggedPartIn(workspace.Map:FindFirstChild("Town"))

                    if v12 then
                        HitHiddenPart(v12)
                    end

                    return "Shake the tree for the map"
                end
if v11.stage == "Pickup" and v11.pickup then
                    if HiddenSettle(v11.pickup + Vector3.new(0, 2, 0), 6) then
                        arg:FireServer("PickupMap")
                        task.wait(1.5)
                    end

                    return "Pick up Treasure Map"
                end

                if v11.stage == "Map" and v11.piece then
                    if HiddenSettle(v11.piece + Vector3.new(0, 2, 0), 6) then
                        arg:FireServer("CollectCheckpoint")
                        task.wait(1.5)
                    end

                    return "Collect broken map piece"
                end

                if v11.stage == "Dig" and v11.target then
                    local v12 = FindTaggedPartNear(v11.target, 4)

                    if v12 then
                        HitHiddenPart(v12)
                    else
                        HiddenGoTo(v11.target + Vector3.new(0, 3, 5), 6)
                    end

                    return "Dig at the X"
                end

                if v11.stage == "Chest" then
                    local persistentParts = workspace._WorldOrigin:FindFirstChild("PersistentParts")
                    persistentParts = persistentParts and persistentParts:FindFirstChild("Buried Treasure")
                    local openPrompt = persistentParts and persistentParts:FindFirstChild("OpenPrompt", true)

                    if openPrompt and HiddenSettle(openPrompt.Parent.Position + Vector3.new(0, 2, 3), 6) then
                        HoldHiddenPrompt(openPrompt)
                        task.wait(1.5)
                    end

                    return "Open Buried Treasure"
                end

                if v11.stage == "Enemies" then
                    local v12 = FindHiddenEnemy({ "Desert Skeleton" }, v11.target or localPlayer.Character:GetPivot().Position, 300)

                    if v12 then
                        KillHiddenEnemy(v12)
                    end

                    return "Defeat treasure guards"
                end

                return "Waiting for treasure", true
            end,
        }

        tbl9[35] = {
            Island = "Pirate Village",
            Name = "Windmill Maintenance",
            Run = function()
                local windmillRig = workspace.Map.Pirate:FindFirstChild("WindmillRig")
                windmillRig = windmillRig and windmillRig:FindFirstChild("Windmill_rig")
                if not windmillRig then
                    return "Waiting for windmill", true
                end

                if not EquipHiddenWeapon("Sword") then
                    return "Need a sword to cut the ropes", true
                end

                if not HiddenEvent.windmill then
                    HiddenEvent.windmill = { cut = {} }

                    HiddenEvent.windmill.connection = ListenHiddenMoment("Windmill Maintenance", function(arg, arg2)
                        if arg == "RopeCut" then
                            HiddenEvent.windmill.cut[arg2] = true
                        end
                    end)
                end

                for i_ = 1, 5 do
                    local v11 = windmillRig:FindFirstChild("Rope" .. i_ .. "A")

                    if v11 and not HiddenEvent.windmill.cut["Rope" .. i_] and v11.Transparency < 1 then
                        if localPlayer:DistanceFromCharacter(v11.Position) > 12 then
                            HiddenMove(v11.CFrame * CFrame.new(0, 0, 5))
                        elseif os.clock() - (HiddenEvent.lastHit or 0) >= 0.6 then
                            HiddenEvent.lastHit = os.clock()
                            HiddenModules.RegisterAttack:FireServer(0.3)
                            HiddenModules.RegisterHit:FireServer(v11)
                        end

                        return "Cut windmill rope " .. i_ .. "/5"
                    end
                end

                return "Waiting for windmill to spin", true
            end,
        }

        tbl9[36] = {
            Island = "Jungle",
            Name = "Zipline Repair",
            Run = function(arg)
                local zipline = HiddenEvent.zipline
                local flag = not zipline

                if not flag then
                    local time_ = zipline.time
                    flag = tick() - time_ > 30
                end

                if flag then
                    local v11 = nil

                    v11 = ListenHiddenMoment("Zipline Repair", function(arg2, arg3, arg4, arg5, arg6, arg7, arg8)
                        if arg2 == "Setup" and typeof(arg3) == "CFrame" then
                            HiddenEvent.zipline = { time = tick(), pickup = arg3.Position, target = arg7, source = arg8 }
                            v11:Disconnect()
                        end
                    end)

                    arg:FireServer("Initialize")
                    task.wait(2)

                    if v11.Connected then
                        v11:Disconnect()
                    end

                    return "Locate grappling hook"
                end

                local character = localPlayer.Character
                local grapplingHook = character:FindFirstChild("Grappling Hook") or localPlayer.Backpack:FindFirstChild("Grappling Hook")

                if not grapplingHook then
                    if HiddenSettle(zipline.pickup + Vector3.new(0, 2, 0), 6) then
                        arg:FireServer("PickupTool")
                        task.wait(1.5)
                    end

                    return "Pick up grappling hook"
                end

                if HiddenSettle(zipline.source + Vector3.new(0, 4, 0), 6) then
                    if grapplingHook.Parent ~= character then
                        character.Humanoid:EquipTool(grapplingHook)
                        task.wait(0.5)
                    end

                    local position = character.HumanoidRootPart.Position
                    local target = zipline.target
                    local v11 = require(ReplicatedStorage.Util.Trajectory).getArcAim(position, target)
                    arg:InvokeServer("Throw", "Grappling Hook", v11)
                    HiddenEvent.checked = 0
                    task.wait(2)
                end

                return "Throw hook to the zipline"
            end,
        }

        tbl9[37] = {
            Island = "Desert",
            Name = "Archaeologist's Tablet",
            Run = function()
                local archaeologistSTablet = workspace:FindFirstChild("Archaeologist's Tablet")
                if not archaeologistSTablet then
                    return "Waiting for tablet", true
                end

                for _, child in ipairs(archaeologistSTablet.Pillars:GetChildren()) do
                    local attribute = child:GetAttribute("NumHits") or 0
                    if attribute < 3 then
                        HitHiddenPart(child:FindFirstChild("SandLayer" .. attribute + 1) or child.SandLayer3)
                        return "Clear sand " .. child.Name .. " (" .. attribute .. "/3)"
                    end
                end

                return "Waiting for completion", true
            end,
        }

        tbl9[38] = {
            Island = "Desert",
            Name = "Rescue Hasan",
            RetryDelay = 600,
            Run = function(arg)
                local hasan = workspace.NPCs:FindFirstChild("Hasan")
                local position = hasan and hasan:GetPivot().Position or Vector3.new(1308, 23, 4492)

                if (arg.Progress or 0) >= 1 then
                    hasan = hasan and HiddenSettle(position + Vector3.new(0, 1.5, 4), 10)

                    if hasan then
                        arg:FireServer("Interact")
                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Talk to Hasan"
                end

                local v11 = FindHiddenEnemy({ "Desert Skeleton" }, Vector3.new(1300, 15, 4460), 250)

                if v11 then
                    HiddenEvent.farmHeight = 25
                    KillHiddenEnemy(v11)
                    HiddenEvent.farmHeight = nil
                    HiddenEvent.hasanTries = 0
                    HiddenEvent.waveStarted = tick()
                    return "Kill Desert Skeleton"
                end

                local rescueHasan = workspace:FindFirstChild("Rescue Hasan")
                rescueHasan = rescueHasan and rescueHasan:FindFirstChild("CutsceneTrigger")
                if not rescueHasan then
                    return "Waiting for the pyramid scene", true
                end

                if tick() - (HiddenEvent.hasanHelped or 0) < 90 then
                    HiddenEvent.stallGrace = tick() + 20
                    return "Waiting for Hasan's skeletons to come out of the coffins"
                end
                local flag = (HiddenEvent.hasanTries or 0) >= 2
                local flag2

                if flag then
                    flag2 = (HiddenEvent.hasanTries or 0) < 4
                else
                    flag2 = flag
                end

                if flag2 and hasan then
                    if HiddenSettle(position + Vector3.new(0, 1.5, 4), 10) then
                        arg:FireServer("Interact")
                        HiddenEvent.checked = 0
                        HiddenEvent.hasanTries = (HiddenEvent.hasanTries or 0) + 1
                        task.wait(1.5)
                    end

                    return "Talk to Hasan to claim the reward"
                end

                if (HiddenEvent.hasanTries or 0) >= 4 then
                    HiddenEvent.hasanTries = 0
                    HiddenEvent.skipped["Rescue Hasan"] = tick() + 600
                    HiddenEvent.waiting["Rescue Hasan"] = "Hasan's intro did not start"
                    HiddenEvent.current = nil
                    return "Hasan's intro did not start, trying again later", true
                end

                if not HiddenEvent.hasanEntering then
                    if not HiddenSettle(rescueHasan.Position + Vector3.new(0, 5, 38), 8) then
                        return "Go to the pyramid entrance"
                    end
                    HiddenRelease()
                    StopTweenNow()
                    task.wait(1.5)
                    HiddenEvent.hasanEntering = tick()
                    localPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(rescueHasan.Position + Vector3.new(0, 4, 0))
                end

                HiddenEvent.stallGrace = tick() + 30
                local v12 = RunHiddenDialogue({ "Help Hasan" }, 14)
                HiddenEvent.hasanEntering = nil

                if v12 then
                    HiddenEvent.hasanHelped = tick()
                    HiddenEvent.hasanTries = 0
                    return "Help Hasan"
                end

                HiddenEvent.hasanTries = (HiddenEvent.hasanTries or 0) + 1
                return "Walk into the pyramid again"
            end,
        }

        tbl9[39] = {
            Island = "Desert",
            Name = "Prickly Harvest",
            Requires = "Sea1/Desert/Rescue Hasan",
            RetryDelay = 900,
            Run = function(arg)
                local desertMerchant = workspace.NPCs:FindFirstChild("Desert Merchant")
                local flag = arg:InvokeServer("TurnInReady") == true

                if flag or not HiddenEvent.cactusStarted then
                    if desertMerchant and HiddenSettle(desertMerchant:GetPivot().Position + Vector3.new(0, 1.5, 4), 10) then
                        local response = arg:InvokeServer("Interact")
                        HiddenEvent.cactusStarted = response == "StartQuest" or response == "InProgress"
                        if response == "Unavailable" then
                            return "Cacti not blooming yet", true
                        end
                    end

                    return flag and "Turn in Cactus Petals" or "Talk to Desert Merchant"
                end

                local huge = math.huge
                local v11 = nil

                for _, child in ipairs(workspace.Map.Desert.Cacti:GetChildren()) do
                    local trunk = child:FindFirstChild("Trunk")

                    if trunk and trunk:HasTag("M1HitRegistry") then
                        local v12 = localPlayer:DistanceFromCharacter(trunk.Position)

                        if v12 < huge then
                            huge = v12
                            v11 = trunk
                        end
                    end
                end

                if v11 then
                    HitHiddenPart(v11)
                    return "Harvest cactus"
                end
                return "Waiting for cacti", true
            end,
        }

        HiddenQuests = tbl9
    end

    HiddenAnnouncements = {
        { "pirate sails", "Battle Plans" },
        { "drilling", "Magma Ore Extraction" },
        { "bananas", "Banana Tree" },
        { "curious smell", "Chef's Kiss" },
        { "rumbling echoes", "One Last Eruption" },
        { "dark energy", "Frozen Defense" },
        { "alarm has sounded", "Fortress Under Fire" },
        { "bell shimmers", "Echoes Through the Clouds" },
        { "enemies have invaded the skyland castle", "Unexpected Guest" },
        { "skyland castle", "Unexpected Guest" },
        { "sewer", "Sewer Gangs" },
        { "clouds", "The Clown's Jewels" },
        { "cell", "Lever Jailbreak" },
        { "tavern", "Tavern Brawl" },
        { "snow heavily", "Snowman" },
        { "stands are filling", "Crowd Favorite" },
        { "crowd wants a show", "Crowd Favorite" },
        { "storm brews", "The Tyrant Awakens" },
        { "invaded skylands", "Unexpected Guest" },
        { "water is stirring", "Pearl of the Deep" },
        { "fishman lord has risen", "Pearl of the Deep" },
        { "junkyard", "Fountain Wire Repair" },
        { "magnetized", "Fountain Wire Repair" },
        { "military weaponry", "Fortress Under Fire" },
        { "loud drilling", "Magma Ore Extraction" },
        { "overflowing with bananas", "Banana Tree" },
        { "pirate sails", "Battle Plans" },
        { "fleet will be", "Battle Plans" },
        { "lookouts have spotted", "Battle Plans" },
        { "roar of excitement", "Crowd Favorite" },
        { "light of a full moon", "Sewer Gangs" },
        { "secret cloud", "The Clown's Jewels" },
        { "skylands castle", "Unexpected Guest" },
    }

    HiddenAnnounceDriven = {}

    for _, v6 in ipairs(HiddenAnnouncements) do
        HiddenAnnounceDriven[v6[2]] = true
    end

    HiddenRemoteChecks = {
        ["Crowd Favorite"] = function()
            return workspace:FindFirstChild("Ring") ~= nil
        end,
        ["Archaeologist's Tablet"] = function()
            return workspace:FindFirstChild("Archaeologist's Tablet") ~= nil
        end,
        ["Breaking the Ice"] = function()
            local iceberg = workspace:FindFirstChild("Iceberg")
            return iceberg ~= nil and iceberg:FindFirstChild("IceRock") ~= nil
        end,
        ["Rescue Hasan"] = function()
            local rescueHasan = workspace:FindFirstChild("Rescue Hasan")
            return rescueHasan ~= nil and rescueHasan:FindFirstChild("CutsceneTrigger") ~= nil
        end,
        ["Battle Plans"] = function()
            local v6 = GetHiddenIsland("Marine Fortress")
            return v6 ~= nil and #ListHiddenRaidShips(v6.World.Position) > 0
        end,
    }

    for _, v6 in ipairs(HiddenQuests) do
        if v6.BossNames and not HiddenRemoteChecks[v6.Name] then
            local bossNames = v6.BossNames

            HiddenRemoteChecks[v6.Name] = function()
                return FindAwakenedBoss(nil, bossNames) ~= nil
            end
        end
    end

    SweepHiddenRemote = function(arg)
        if tick() - (HiddenEvent.remoteSweep or 0) < 5 then
            return
        end
        HiddenEvent.remoteSweep = tick()
        HiddenEvent.remoteSeen = HiddenEvent.remoteSeen or {}

        for _, v6 in ipairs(HiddenQuests) do
            local v7 = HiddenRemoteChecks[v6.Name]

            if v7 and arg["Sea1/" .. v6.Island .. "/" .. v6.Name] ~= true then
                local ok, result = pcall(v7)

                if ok and result then
                    if not HiddenEvent.remoteSeen[v6.Name] then
                        HiddenEvent.remoteSeen[v6.Name] = true
                        HiddenEvent.skipped[v6.Name] = nil
                        HiddenEvent.announced = HiddenEvent.announced or {}
                        HiddenEvent.announced[v6.Name] = tick()
                        HiddenNotify(v6.Name .. " is up (seen from afar), heading there", v6.Name .. "remote", "found")
                    end
                else
                    HiddenEvent.remoteSeen[v6.Name] = nil
                end
            end
        end
    end

    HiddenPresenceQuests = {
        ["Battle Plans"] = "Marine Fortress",
        ["Magma Ore Extraction"] = "Magma Village",
        ["Crowd Favorite"] = "Colosseum",
        ["Unexpected Guest"] = "Sky",
        ["The Clown's Jewels"] = "Sky",
        Snowman = "Frozen Village",
        ["Prickly Harvest"] = "Desert",
        ["The Thieving Monkey"] = "Jungle",
        ["Tavern Brawl"] = "Pirate Village",
        ["Sewer Gangs"] = "Fountain",
    }

    NearestHiddenSpawn = function(arg)
        local playerSpawns = workspace._WorldOrigin:FindFirstChild("PlayerSpawns")
        local v6, v7, v8 = ipairs(HiddenGetDescendantsCached(playerSpawns))
        local v9 = nil
        local v10 = nil

        for _, v11 in v6, v7, v8 do
            if v11:IsA("BasePart") then
                local magnitude = (v11.Position - arg).Magnitude

                if not v9 or magnitude < v9 then
                    v9 = magnitude
                    v10 = v11
                end
            end
        end

        return v10 and v10.Position + Vector3.new(0, 4, 0), v9
    end

    PickHiddenParkSpot = function(arg)
        local tbl9 = {}

        for _, v6 in ipairs(HiddenQuests) do
            local island = HiddenPresenceQuests[v6.Name] and v6.Island

            if island and arg["Sea1/" .. v6.Island .. "/" .. v6.Name] ~= true and (not v6.Requires or arg[v6.Requires] == true) and not table.find(tbl9, island) then
                table.insert(tbl9, island)
            end
        end

        local park = HiddenEvent.park
        local flag

        if park then
            flag = not table.find(tbl9, park.island)

            if not flag then
                local since = park.since
                flag = tick() - since > 900
            end
        else
            flag = park
        end

        if flag then
            local n = (table.find(tbl9, park.island) or 0) % math.max(#tbl9, 1) + 1
            park = tbl9[n] and { island = tbl9[n], since = tick() } or nil
        elseif not park and #tbl9 > 0 then
            park = { island = tbl9[1], since = tick() }
        end

        HiddenEvent.park = park

        if park then
            local v6 = GetHiddenIsland(park.island)

            if v6 then
                local v7, v8 = NearestHiddenSpawn(v6.World.Position)
                if v7 and v8 < 2500 then
                    return v7
                end
                return v6.TeleportPoints[1].Position + Vector3.new(0, 4, 0)
            end
        end

        return NearestHiddenSpawn(localPlayer.Character:GetPivot().Position) or Vector3.new(-826, 30, 1613)
    end

    HiddenSkipFile = SETTINGS_DIR .. "/hidden_skip_" .. tostring(localPlayer.UserId) .. ".json"

    SaveHiddenSkip = function()
        if type(writefile) ~= "function" then
            return
        end
        local tbl9 = { user = localPlayer.UserId, skips = {} }

        for k, v6 in pairs(HiddenEvent.skipped) do
            if type(k) == "string" and not k:find("^Reward:") and v6 > tick() then
                local floor = math.floor
                tbl9.skips[k] = os.time() + floor(v6 - tick())
            end
        end

        pcall(function()
            if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder(SETTINGS_DIR) then
                makefolder(SETTINGS_DIR)
            end
            writefile(HiddenSkipFile, game:GetService("HttpService"):JSONEncode(tbl9))
        end)
    end

    LoadHiddenSkip = function()
        if HiddenEvent.skipLoaded then
            return
        end
        HiddenEvent.skipLoaded = true

        pcall(function()
            if type(isfile) == "function" and isfile(HiddenSkipFile) then
                local data = game:GetService("HttpService"):JSONDecode(readfile(HiddenSkipFile))

                if data.user == localPlayer.UserId then
                    local v6 = pairs
                    local skips = data.skips or {}

                    for k, skip in v6(skips) do
                        local n = skip - os.time()

                        if n > 0 and not HiddenEvent.skipped[k] then
                            HiddenEvent.skipped[k] = tick() + n
                        end
                    end
                end
            end
        end)
    end

    HiddenRetryDelay = function(arg)
        local retryOverride = HiddenEvent.retryOverride and HiddenEvent.retryOverride[arg.Name]
        if retryOverride then
            HiddenEvent.retryOverride[arg.Name] = nil
            return math.max(retryOverride, 120)
        end
        local retryDelay = arg.RetryDelay or 420
        if HiddenAnnounceDriven[arg.Name] then
            return math.max(retryDelay, 3600)
        end
        return retryDelay
    end

    OnHiddenAnnouncement = function(arg)
        local v6 = string.lower(tostring(arg))

        for _, v7 in ipairs(HiddenAnnouncements) do
            if string.find(v6, v7[1], 1, true) then
                HiddenEvent.announced = HiddenEvent.announced or {}
                HiddenEvent.announced[v7[2]] = tick()
                HiddenEvent.skipped[v7[2]] = nil
            end
        end
    end

    WatchHiddenAnnouncements = function()
        if HiddenEvent.watching then
            return
        end
        HiddenEvent.watching = true
        HiddenEvent.momentEvent = {}

        ReplicatedStorage.Remotes.BonusMomentsRemoteEvent.OnClientEvent:Connect(function(arg)
            HiddenEvent.momentEvent[tostring(arg)] = tick()
        end)

        local notifications = localPlayer.PlayerGui:WaitForChild("Notifications", 10)

        if notifications then
            notifications.DescendantAdded:Connect(function(descendant)
                if descendant:IsA("TextLabel") then
                    task.wait(0.1)
                    OnHiddenAnnouncement(descendant.Text)
                end
            end)
        end

        pcall(function()
            game:GetService("TextChatService").MessageReceived:Connect(function(arg)
                if not arg.TextSource then
                    OnHiddenAnnouncement(arg.Text)
                end
            end)
        end)
    end

    CheckHiddenStall = function()
        local current = HiddenEvent.current
        local humanoidRootPart = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not current or not humanoidRootPart then
            HiddenEvent.stall = nil
            return
        end
        local stall = HiddenEvent.stall
        local position = humanoidRootPart.Position
        local parent = not stall or stall.quest ~= current or stall.step ~= HiddenEvent.step or (position - stall.position).Magnitude > 25 or HiddenEvent.fighting and HiddenEvent.fighting.Parent

        if not parent then
            parent = tick() < (HiddenEvent.stallGrace or 0)
        end

        local flag

        if parent then
            flag = parent
        else
            flag = tick() - (HiddenEvent.momentEvent and HiddenEvent.momentEvent[current] or 0) < 20
        end

        local flag2

        if flag then
            flag2 = flag
        else
            flag2 = tick() - (HiddenEvent.announced and HiddenEvent.announced[current] or 0) < 420
        end

        if flag2 then
            HiddenEvent.stall = { quest = current, step = HiddenEvent.step, position = position, time = tick() }
            return
        end

        if os.date("!*t").min < 8 and string.find(tostring(HiddenEvent.step), "awaken", 1, true) then
            return
        end
        local time_ = stall.time
        if tick() - time_ < 60 then
            return
        end
        HiddenEvent.stall = nil
        HiddenEvent.skipped[current] = tick() + 120
        HiddenEvent.current = nil
        HiddenEvent.arrived = nil
        HiddenEvent.islandArrived = nil
        HiddenEvent.waitingSince = nil
        LeaveHiddenCannon()
        pcall(require(ReplicatedStorage.DialogueController).close)
        HiddenNotify(current .. " got stuck on \"" .. tostring(stall.step) .. "\", trying another quest", current .. "stall", "warning")
    end

    AutoHiddenEvent = function()
        WatchHiddenAnnouncements()
        LoadHiddenSkip()
        local v6 = GetHiddenProgress()
        IsHiddenTaskLockValid(v6)
        SweepHiddenRemote(v6)
        if ClaimHiddenReward() then
            HiddenEvent.deadHourIdleSince = nil
            return
        end
        local v7 = GetHiddenRaidHint()
        local awakenedDesc = LogAwakenedSituation(v6, v7, false)
        local flag = v7.State == "Arming" or v7.State == "Armed" or v7.State == "Triggered"

        if not flag then
            flag = (tonumber(v7.Seconds) or math.huge) < 300
        end

        local flag2 = v7.State ~= "Triggered"

        if flag2 then
            flag2 = (tonumber(v7.Seconds) or 0) > 180
        end

        local tbl9 = {}
        local tbl10 = {}
        local tbl11 = {}

        for k, v8 in pairs(v6) do
            local flag3 = v8 == true and string.match(k, "^Sea1/([^/]+)/")

            if flag3 then
                tbl11[flag3] = (tbl11[flag3] or 0) + 1
            end
        end

        for _, v8 in ipairs(HiddenQuests) do
            -- [UPGRADED] Skip islands that already completed 3/3 stars
            if (tbl11[v8.Island] or 0) >= 3 then
                continue
            end
            -- [UPGRADED] Skip Lookout while Captain cooldown is active
            if v8.Name == "Lookout" and (HiddenEvent.lookoutCooldownUntil or 0) > os.time() then
                continue
            end
            if not HiddenEvent.manualAllowedTasks or HiddenEvent.manualAllowedTasks[v8.Name] then
            local active = GetHiddenMoment(v8.Name)

            local lockedPriority = HiddenEvent.taskLock == v8.Name
            local flag3 = v8.Name == "Rescue Hasan" and active and (tick() - (HiddenEvent.hasanHelped or 0) < 150)

            -- [UPGRADED] Preemptive check: Boss Awakening / Chat Event can interrupt locked normal quests
            local hintIsland = v8.HintIsland
            if hintIsland then
                local activeMoment = active and active.Active
                if activeMoment then
                    local name_ = v8.Name
                    hintIsland = not GetHiddenBossHour().checked[name_]
                else
                    hintIsland = activeMoment
                end
                hintIsland = hintIsland or flag and not flag2 and IsHiddenBossHinted(v7, v8.HintIsland, v8.BossNames)
            end
            local isAnnouncedNow = tick() - ((HiddenEvent.announced or {})[v8.Name] or 0) < 480
            local isAlwaysAvailable = not v8.HintIsland and not HiddenPresenceQuests[v8.Name]

            if hintIsland then
                -- Tier 0: Boss Awakening imminent or active (preempts normal taskLock)
                tbl10[v8] = -30
                HiddenEvent.skipped[v8.Name] = nil
            elseif isAnnouncedNow then
                -- Tier 1: Red Chat Event active in this server (preempts normal taskLock)
                tbl10[v8] = -20
                HiddenEvent.skipped[v8.Name] = nil
            elseif lockedPriority then
                tbl10[v8] = -10
                HiddenEvent.skipped[v8.Name] = nil
            elseif flag3 then
                tbl10[v8] = -8
                HiddenEvent.skipped[v8.Name] = nil
            elseif v8.Name == HiddenEvent.pausedTask then
                -- Resume previously paused Always-Available quest right after rare event finishes
                tbl10[v8] = -5
            elseif v8.Name == HiddenEvent.current then
                tbl10[v8] = -2
            else
                local n = GetHiddenIsland(v8.Island)
                n = n and localPlayer:DistanceFromCharacter(n.World.Position) or 1000000

                if v8.Island == HiddenEvent.currentIsland then
                    n *= 0.0001
                end

                -- [UPGRADED] Always-Available quests run continuously before any waiting/spawn quests
                local tierBias = isAlwaysAvailable and 0 or 50000
                tbl10[v8] = 1 + tierBias + math.max(n - (tbl11[v8.Island] or 0) * 4000, 0)
            end

            table.insert(tbl9, v8)
            end
        end

        table.sort(tbl9, function(arg, arg2)
            return tbl10[arg] < tbl10[arg2]
        end)

        if HiddenEvent.manualAllowedTasks then
            local filtered = {}
            for _, quest in ipairs(tbl9) do
                if HiddenEvent.manualAllowedTasks[quest.Name] then
                    filtered[#filtered + 1] = quest
                end
            end
            tbl9 = filtered
            table.sort(tbl9, function(a, b)
                local ar = HiddenEvent.manualOrderRanks and HiddenEvent.manualOrderRanks[a.Name]
                local br = HiddenEvent.manualOrderRanks and HiddenEvent.manualOrderRanks[b.Name]
                if ar ~= nil and br ~= nil and ar ~= br then
                    return ar < br
                end
                if ar ~= nil then
                    return true
                end
                if br ~= nil then
                    return false
                end
                return tostring(a.Name) < tostring(b.Name)
            end)
        end

        HiddenEvent.waiting = HiddenEvent.waiting or {}
        local n = 0

        for _, v8 in ipairs(tbl9) do
            local str2 = "Sea1/" .. v8.Island .. "/" .. v8.Name

            if v6[str2] ~= true then
                n += 1
            end

            local flag3 = v6[str2] ~= true and (not v8.Requires or v6[v8.Requires] == true)

            if flag3 then
                flag3 = tick() >= (HiddenEvent.skipped[v8.Name] or 0)
            end

            if flag3 then
                flag3 = not (tick() < (HiddenEvent.prepUntil or 0) and tbl10[v8] >= 1)
            end

            if flag3 then
                local v9 = GetHiddenMoment(v8.Name)
                local v10 = HiddenRemoteChecks[v8.Name]
                local flag4 = v10 and HiddenPresenceQuests[v8.Name] and not v8.HintIsland and not v9

                if flag4 then
                    flag4 = tick() - ((HiddenEvent.announced or {})[v8.Name] or 0) > 900
                end

                if flag4 then
                    local flag5 = v8.Name == "Rescue Hasan"

                    if flag5 then
                        flag5 = tick() - (HiddenEvent.hasanHelped or 0) < 150
                    end

                    flag4 = not flag5
                end

                local flag5 = true
                local awakenedBossQuests = nil

                if flag4 then
                    local ok, result = pcall(v10)
                    ok = ok and not result
                    awakenedBossQuests = nil

                    if ok then
                        flag5 = false
                        awakenedBossQuests = "not up yet (checked from afar)"
                    end
                end

                if flag5 and v8.Precheck and (not v9 or v8.HintIsland and not v9.Active) then
                    flag5, awakenedBossQuests = v8.Precheck(v7)
                end

                if not flag5 then
                    if HiddenEvent.waiting[v8.Name] ~= awakenedBossQuests then
                        if v8.HintIsland then
                            HiddenNotify("Awakened boss quests: " .. awakenedBossQuests, "bosshint", "found")
                        else
                            HiddenNotify(v8.Name .. ": " .. awakenedBossQuests, v8.Name .. awakenedBossQuests)
                        end
                    end

                    HiddenEvent.waiting[v8.Name] = awakenedBossQuests
                    HiddenEvent.skipped[v8.Name] = tick() + 30
                    continue
                end

                if v9 and v9.Active ~= false then
                    LockHiddenTask(v8.Name)
                end

                if HiddenEvent.current ~= v8.Name then
                    HiddenEvent.current = v8.Name
                    HiddenEvent.currentIsland = v8.Island
                    HiddenEvent.waitingSince = nil
                    HiddenEvent.arrived = nil
                    HiddenEvent.islandArrived = nil
                    HiddenNotify("Start " .. v8.Name .. " (" .. v8.Island .. ")", v8.Name, "start")
                end

                HiddenEvent.idleSince = nil
                HiddenEvent.deadHourIdleSince = nil
                local flag6 = not v9

                if flag6 and v8.BossNames then
                    for _, child in ipairs(workspace.Enemies:GetChildren()) do
                        if child:GetAttribute("BossIndicatorAwakened") and IsHiddenTarget(child) then
                            for _, bossName in ipairs(v8.BossNames) do
                                if string.find(child.Name, bossName, 1, true) and localPlayer:DistanceFromCharacter(child:GetPivot().Position) < 2500 then
                                    print("[SecretQuest][Awakened] MATCH -> stay and fight " .. child.Name .. " for " .. v8.Name)
                                    SetHiddenStep("Defeat the awakened " .. child.Name)
                                    KillHiddenEnemy(child)
                                    HiddenEvent.checked = 0
                                    return
                                end
                            end
                        end
                    end
                end

                if flag6 and v8.NoMoment then
                    local v11 = v8.NoMoment()
                    if v11 then
                        SetHiddenStep(v11)
                        return
                    end
                end

                if flag6 then
                    if HiddenGoToIsland(v8.Island) then
                        HiddenEvent.islandArrived = HiddenEvent.islandArrived or tick()
                        local islandArrived = HiddenEvent.islandArrived

                        if tick() - islandArrived > 8 then
                            HiddenEvent.islandArrived = nil

                            if v8.HintIsland then
                                local name_ = v8.Name
                                GetHiddenBossHour().checked[name_] = true
                            end

                            HiddenEvent.skipped[v8.Name] = math.max(HiddenEvent.skipped[v8.Name] or 0, tick() + HiddenRetryDelay(v8))
                            SaveHiddenSkip()
                            HiddenEvent.waiting[v8.Name] = v8.Name .. " is not happening on " .. v8.Island
                            UnlockHiddenTask(v8.Name, "moment not loaded")
                            HiddenEvent.current = nil
                            HiddenNotify(HiddenEvent.waiting[v8.Name] .. " yet, checking again later", v8.Name .. "notloaded", "warning")
                        end
                    else
                        HiddenEvent.islandArrived = nil
                    end

                    return
                end

                HiddenEvent.islandArrived = nil
                local v11, v12 = v8.Run(v9)
                SetHiddenStep(v11 or "Working")

                if v9 and v9.Active ~= false and not v12 then
                    LockHiddenTask(v8.Name)
                end

                if v12 then
                    HiddenEvent.waitingSince = HiddenEvent.waitingSince or tick()
                    local announced = HiddenEvent.announced and HiddenEvent.announced[v8.Name]
                    local waitingSince = HiddenEvent.waitingSince
                    local n3 = tick() - waitingSince
                    announced = announced and tick() - announced < 420

                    if announced then
                        announced = v9 and v9.Active and 420 or 60
                    end

                    if (announced or 6) < n3 then
                        HiddenEvent.waiting[v8.Name] = v11
                        HiddenEvent.skipped[v8.Name] = math.max(HiddenEvent.skipped[v8.Name] or 0, tick() + HiddenRetryDelay(v8))
                        SaveHiddenSkip()
                        UnlockHiddenTask(v8.Name, "scheduler switched task")
                        HiddenEvent.current = nil
                        local name_ = v8.Name
                        HiddenNotify(v8.Name .. ": " .. tostring(v11) .. ", switching to another quest", name_ .. tostring(v11), "warning")
                    end
                else
                    HiddenEvent.waiting[v8.Name] = nil
                    HiddenEvent.waitingSince = nil
                end

                return
            end
        end

        HiddenEvent.current = nil

        if n == 0 then
            SetHiddenStep("All 39 secrets are complete")
            SaveSettings("Auto Secret Quest", false)

            if getgenv().ToggleSecretQuest and getgenv().ToggleSecretQuest.SetStage then
                getgenv().ToggleSecretQuest:SetStage(false)
            end

            HiddenNotify("All 39 secret quests are done, turning off", "secretalldone", "success")
            return
        end

        HiddenEvent.idleSince = HiddenEvent.idleSince or tick()

        if tick() - (HiddenEvent.idleNotified or 0) > 300 then
            HiddenEvent.idleNotified = tick()
            HiddenNotify("No secret quest is available right now (" .. n .. " left), checking again soon", "idle", "warning")
        end

        local tbl12 = {}

        for k in pairs(HiddenEvent.waiting) do
            local str2 = nil

            for _, v8 in ipairs(HiddenQuests) do
                if v8.Name == k then
                    str2 = "Sea1/" .. v8.Island .. "/" .. v8.Name
                end
            end

            if str2 and v6[str2] ~= true then
                table.insert(tbl12, k)
            end
        end

        local v8 = nil

        for _, v9 in pairs(HiddenEvent.skipped) do
            if v9 > tick() and (not v8 or v9 < v8) then
                v8 = v9
            end
        end
if PrepareHiddenChef(v6) then
            return
        end
        local min = os.date("!*t").min
        local deadHour = Settings["Hidden Hop Dead Hour"] ~= false and min >= 50 and min <= 58

        local neededHintQuest = FindNeededAwakenedQuest(v6, v7)
        if neededHintQuest then
            HiddenEvent.deadHourIdleSince = nil
            HiddenEvent.hopAt = nil
        end

        if deadHour and not neededHintQuest and not IsHiddenTaskLockValid(v6) then
            HiddenEvent.deadHourIdleSince = HiddenEvent.deadHourIdleSince or tick()
            local deadIdle = tick() - HiddenEvent.deadHourIdleSince

            if deadIdle >= 10 and tick() - (HiddenEvent.hopAt or 0) >= 10 then
                HiddenEvent.hopAt = tick()
                HiddenEvent.deadHourIdleSince = nil

                print("[SecretQuest][Dead Hour] " .. awakenedDesc .. " | no actionable hidden task -> HOP")
                if HopHiddenServer("Dead-hour scan clear; searching another public server") then
                    SetHiddenStep("No hidden task here; hopping for awakened boss / secrets")
                    return
                end
            end
        else
            HiddenEvent.deadHourIdleSince = nil
        end

        local park = HiddenEvent.park
        local flag4 = Settings["Hidden Hop Dead Hour"] ~= false and park
        local flag5

        if flag4 then
            flag5 = tick() - (HiddenEvent.idleSince or tick()) > 1200
        else
            flag5 = flag4
        end

        flag5 = flag5 and min >= 5 and min < 45

        if flag5 then
            flag5 = tick() - (HiddenEvent.hopAt or 0) > 1200
        end

        if flag5 then
            HiddenEvent.hopAt = tick()
            if HopHiddenServer() then
                SetHiddenStep("Nothing triggered on " .. park.island .. " for 20 min, switching server")
                return
            end
        end

        if localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") then
            local v9 = PickHiddenParkSpot(v6)
            HiddenEvent.idlePark = v9

            if HiddenGoTo(v9, 60) then
                HiddenHold(CFrame.new(v9))
            end
        end

        if neededHintQuest then
            SetHiddenStep("Dead-hour | " .. awakenedDesc .. " | NEEDED=YES -> STAY / NO HOP | " .. n .. " left")
        elseif deadHour and HiddenEvent.deadHourIdleSince then
            local hopIn = math.max(0, math.ceil(10 - (tick() - HiddenEvent.deadHourIdleSince)))
            SetHiddenStep("Dead-hour | " .. awakenedDesc .. " | hop " .. hopIn .. "s | " .. n .. " left")
        else
            SetHiddenStep("Waiting " .. n .. " quests" .. (v8 and " (next check in " .. math.ceil(v8 - tick()) .. "s)" or "") .. ": " .. table.concat(tbl12, ", "))
        end
    end

-- Quest progress tracking
local function IsSecretProgressComplete(value)
    if value == true then
        return true
    end
    if type(value) == "table" and value.Completed == true then
        return true
    end
    return false
end

local function NormalizeSecretProgressName(value)
    return tostring(value or ""):lower():gsub("[^%w]", "")
end

local function SecretQuestAutoSCProgressSea()
    local id = game.PlaceId
    if id == 2753915549 or id == 85211729168715 then
        return 1
    end
    if id == 4442272183 or id == 79091703265657 then
        return 2
    end
    if id == 7449423635 or id == 7449925015 or id == 100117331123089 then
        return 3
    end
    return 0
end

GetHiddenProgress = function(force)

    local now = os.clock()
    local sea = SecretQuestAutoSCProgressSea()
    HiddenEvent.progressScanBySea = HiddenEvent.progressScanBySea or {}
    local scanned = HiddenEvent.progressScanBySea[sea] == true
    local minRetry = (HiddenEvent.progressLastAttempt and now - HiddenEvent.progressLastAttempt < 2.5) or false
    local refresh = false
    if not scanned then
        refresh = not minRetry and (not HiddenEvent.progressLastAttempt or now - HiddenEvent.progressLastAttempt >= 12)
    elseif sea == 1 and (force == true or (tonumber(HiddenEvent.checked) or 0) <= 0 or (now - (tonumber(HiddenEvent.checked) or 0) >= 15)) then
        refresh = not minRetry
    elseif (HiddenEvent.progressLastError or "") ~= "" and now - (HiddenEvent.progressLastAttempt or 0) >= 15 then
        refresh = true
    end
    if refresh then
        HiddenEvent.checked = now
        HiddenEvent.progressLastAttempt = now
        local ok, result = pcall(function()
            return ReplicatedStorage.Modules.Net["RF/RequestBonusMomentReplication"]:InvokeServer({Type="GetMomentProgress"})
        end)
        if ok and type(result) == "table" and type(result.Data) == "table" then
            local previous = type(HiddenEvent.progress) == "table" and HiddenEvent.progress or {}
            local normalized = {}
            local newlyCompleted = false
            for k, value in pairs(result.Data) do
                local done = IsSecretProgressComplete(value) or IsSecretProgressComplete(previous[k])
                normalized[k] = done
                if done and not IsSecretProgressComplete(previous[k]) and tostring(k):sub(1, 5) == "Sea1/" then
                    newlyCompleted = true
                end
            end

            for k, value in pairs(previous) do
                if IsSecretProgressComplete(value) then
                    normalized[k] = true
                end
            end
            HiddenEvent.progress = normalized
            HiddenEvent.progressVersion = (HiddenEvent.progressVersion or 0) + 1
            HiddenEvent.progressScanBySea[sea] = true
            HiddenEvent.progressScannedSea = sea
            HiddenEvent.progressLastError = nil
            HiddenEvent.progressLastSuccess = now
            if newlyCompleted then
                local env = type(getgenv) == "function" and getgenv() or _G
                local callback = env and env.SecretQuestOnSecretProgressChanged
                if type(callback) == "function" then
                    task.defer(callback)
                end
            end
        else
            HiddenEvent.progressLastError = ok and "The server returned no progress data" or tostring(result)
        end
    elseif HiddenEvent.progressLastError and not scanned and now - (HiddenEvent.progressLastAttempt or 0) >= 15 then
        HiddenEvent.checked = 0
    end
    return HiddenEvent.progress or {}
end

local cachedSecretProgressTable = nil
local cachedSecretProgressVersion = -1
local cachedSecretProgressDone = 0

local function CountSecretDone(progress)

    progress = type(progress) == "table" and progress or {}
    local version = tonumber(HiddenEvent.progressVersion) or 0
    if progress == cachedSecretProgressTable and version == cachedSecretProgressVersion then
        return cachedSecretProgressDone
    end

    local completedNames = {}
    for progressKey, value in pairs(progress) do
        if IsSecretProgressComplete(value) then
            local keyText = tostring(progressKey)
            if keyText:sub(1, 5) == "Sea1/" then
                local leaf = keyText:match("([^/]+)$") or keyText
                completedNames[NormalizeSecretProgressName(leaf)] = true
            end
        end
    end

    local n, seen = 0, {}
    for _, quest in ipairs(HiddenQuests or {}) do
        if type(quest) == "table" and type(quest.Name) == "string" and quest.Name ~= "" then
            local normalizedName = NormalizeSecretProgressName(quest.Name)
            if not seen[normalizedName] then
                seen[normalizedName] = true
                local key = "Sea1/" .. tostring(quest.Island or "") .. "/" .. quest.Name
                if IsSecretProgressComplete(progress[key]) or completedNames[normalizedName] then
                    n += 1
                end
            end
        end
    end

    cachedSecretProgressTable = progress
    cachedSecretProgressVersion = version
    cachedSecretProgressDone = math.min(n, 39)
    return cachedSecretProgressDone
end

QueueHiddenReload = function()
    return autoExecSetFile and autoExecSetFile(true) or false
end

HopHiddenServer = function(reason)
    if Settings["Allow Auto Server Hop"] ~= true then
        Runtime.HopInProgress = false
        Runtime.Status = "No-Hop mode: staying in server (" .. tostring(reason or "hop skipped") .. ")"
        return false
    end

    if Runtime.HopInProgress then
        return true
    end

    Runtime.HopInProgress = true
    Runtime.Status = reason or "Server hopping"

    cancelTween()
    pcall(HiddenRelease)
    HiddenEvent.fighting = nil
    HiddenEvent.arrived = nil
    HiddenEvent.islandArrived = nil
    HiddenEvent.waitingSince = nil
    Runtime.TweenGoal = nil

    QueueHiddenReload()

    HiddenEvent.hopped = HiddenEvent.hopped or {}
    _G.JumpHistory = _G.JumpHistory or {}

    local startJobId = game.JobId

    local function SeenServer(id)
        return HiddenEvent.hopped[id] or table.find(_G.JumpHistory, id) ~= nil
    end

    local function RememberServer(id)
        HiddenEvent.hopped[id] = true
        table.insert(_G.JumpHistory, id)
        if #_G.JumpHistory > 100 then
            table.remove(_G.JumpHistory, 1)
        end
    end

    local function GetPublicServers(cursor)
        local url =
            "https://games.roblox.com/v1/games/"
            .. tostring(game.PlaceId)
            .. "/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"

        if cursor and cursor ~= "" then
            url = url .. "&cursor=" .. HttpService:UrlEncode(cursor)
        end

        local ok, result = pcall(function()
            return HttpService:JSONDecode(game:HttpGet(url))
        end)

        if ok and type(result) == "table" and type(result.data) == "table" then
            return result
        end
        return nil
    end

    local function FindPublicServer(data)
        if type(data) ~= "table" then
            return nil
        end

        for _, server in ipairs(data) do
            if type(server) == "table" and server.id then
                local id = tostring(server.id)
                local playing = tonumber(server.playing) or 0
                local maxPlayers = tonumber(server.maxPlayers) or 12

                if id ~= tostring(startJobId)
                    and not SeenServer(id)
                    and playing < maxPlayers
                then
                    return id
                end
            end
        end

        return nil
    end

    local function PickNextPublicServer()
        local page = GetPublicServers()
        if not page then
            return nil
        end

        local id = FindPublicServer(page.data)
        if id then
            return id
        end

        local cursor = page.nextPageCursor
        for _ = 1, 3 do
            if not cursor then
                break
            end
            page = GetPublicServers(cursor)
            if not page then
                break
            end

            id = FindPublicServer(page.data)
            if id then
                return id
            end
            cursor = page.nextPageCursor
        end

        return nil
    end

    task.spawn(function()
        local attempts = 0

        while Runtime.HopInProgress and game.JobId == startJobId and attempts < 8 do
            attempts += 1

            local targetId = PickNextPublicServer()

            if not targetId then

                HiddenEvent.hopped = {}
                _G.JumpHistory = {}
                targetId = PickNextPublicServer()
            end

            if not targetId then
                Runtime.Status = "Hop: no public server found; retrying"
                task.wait(1.5)
                continue
            end

            RememberServer(targetId)
            Runtime.Status = ("Hop public server %d/8"):format(attempts)
            print("[SecretQuest] public hop ->", targetId, reason or "")

            local sent = pcall(function()
                local serverBrowser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
                if serverBrowser then

                    serverBrowser:InvokeServer("teleport", targetId)
                else
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, targetId, localPlayer)
                end
            end)

            if not sent then
                Runtime.Status = "Hop request failed; trying another public server"
            end

            local deadline = os.clock() + 4
            while Runtime.HopInProgress
                and game.JobId == startJobId
                and os.clock() < deadline
            do
                task.wait(0.1)
            end

            if game.JobId ~= startJobId then
                Runtime.HopInProgress = false
                return
            end

            Runtime.Status = "Hop did not leave server; trying next public server"
            task.wait(0.75)
        end

        if game.JobId == startJobId then
            Runtime.HopInProgress = false
            Runtime.Status = "Server hop failed after public-server retries"
        end
    end)

    return true
end

local function FindQuest(name)
    for _,q in ipairs(HiddenQuests or {}) do if q.Name==name then return q end end
end
local XMarkQuest = FindQuest("X Marks The Spot")
local EarlyAccessQuest = FindQuest("Early Access")

local function hasTreasureMapTool()
    local c=localPlayer.Character
    return localPlayer.Backpack:FindFirstChild("Treasure Map") ~= nil or (c and c:FindFirstChild("Treasure Map") ~= nil)
end

local function findTreeM1()
    local map=workspace:FindFirstChild("Map")
    local town=map and map:FindFirstChild("Town")
    local tree=town and town:FindFirstChild("Tree")
    if not tree then
        return nil
    end
    local best,dist
    local _,hrp=getCharacter()
    for _,p in ipairs(CollectionService:GetTagged("M1HitRegistry")) do
        if p:IsA("BasePart") and p:IsDescendantOf(tree) then
            local d=(p.Position-hrp.Position).Magnitude
            if not dist or d<dist then
                best,dist=p,d
            end
        end
    end
    return best, tree
end

if XMarkQuest then
    XMarkQuest.Run = function(moment)
        Runtime.Mode="SECRET"
        Runtime.Step="XMark"
        if not moment then
            Runtime.XMark.treeSince=nil
            return "Waiting for X Marks The Spot moment", true
        end
        local state = moment.MiscData and moment.MiscData._xMarksTheSpotState
        if not state then
            if tick()-(Runtime.XMark.initAt or 0)>2 then
                Runtime.XMark.initAt=tick(); pcall(function() moment:FireServer("Initialize") end)
            end
            return "Initialize treasure map state"
        end
        local stage=tostring(state.stage or "Tree")
        Runtime.Step=stage

        if stage=="Tree" then
            local part,tree=findTreeM1()
            if not tree then Runtime.XMark.treeSince=nil; return "Waiting for Middle Town tree to stream", true end
            if not part then
                Runtime.XMark.treeSince=Runtime.XMark.treeSince or tick()
                local elapsed=tick()-Runtime.XMark.treeSince
                Runtime.Status=("XMark Tree scan %.1f/8s"):format(math.min(elapsed,8))
                if elapsed>=4 and not Runtime.XMark.retriedInit then
                    Runtime.XMark.retriedInit=true
                    pcall(function() moment:FireServer("Initialize") end)
                end
                if elapsed>=8 then
                    Runtime.XMark.treeSince=nil
                    Runtime.XMark.retriedInit=nil
                    HiddenEvent.skipped["X Marks The Spot"] = tick() + 120
                    UnlockHiddenTask("X Marks The Spot", "tree unavailable in this server")
                    HiddenEvent.current = nil
                    HiddenEvent.arrived = nil
                    HiddenEvent.islandArrived = nil
                    pcall(cancelTween)
                    pcall(HiddenRelease)
                    Runtime.Status="XMark tree not ready; rotating to next quest"
                    return "XMark tree unavailable (skipped 2m)", true
                end
                return "Scanning XMark tree target", false
            end
            Runtime.XMark.treeSince=nil
            Runtime.XMark.retriedInit=nil
            if localPlayer:DistanceFromCharacter(part.Position)>11 then
                HiddenMove(part.CFrame*CFrame.new(0,0,6));
                return "Go to XMark tree"
            end
            HiddenHold(localPlayer.Character.HumanoidRootPart.CFrame)
            EquipHiddenWeapon("Melee")
            if os.clock()-Runtime.XMark.lastHit>=0.35 then
                Runtime.XMark.lastHit=os.clock();
                Runtime.XMark.hits+=1
                pcall(function() HiddenModules.RegisterAttack:FireServer(0.3) end)
                pcall(function() HiddenModules.RegisterHit:FireServer(part) end)
                local melee=NameWeapon("Melee",true); if melee then pcall(function() melee:Activate() end) end
                if Runtime.XMark.hits>=10 then
                    Runtime.XMark.hits=0
                    pcall(function() moment:FireServer("Initialize") end)
                end
            end
            if hasTreasureMapTool() then return "Treasure Map obtained; waiting for state" end
            return "Shake XMark tree until Treasure Map drops"
        end

        Runtime.XMark.hits=0
        if stage=="Pickup" then
            if state.pickupCFrame then
                if HiddenSettle(state.pickupCFrame.Position+Vector3.new(0,2,0),6) then
                    pcall(function() moment:FireServer("PickupMap") end); task.wait(0.4)
                end
                return "Pick up Treasure Map"
            end
            return "Waiting for Treasure Map drop"
        elseif stage=="Map" then
            if state.mapPieceCFrame then
                if HiddenSettle(state.mapPieceCFrame.Position+Vector3.new(0,2,0),6) then
                    pcall(function() moment:FireServer("CollectCheckpoint") end); task.wait(0.35)
                end
                return "Collect broken map piece #"..tostring((state.checkpointIndex or 0)+1)
            end
            return "Waiting for next map piece"
        elseif stage=="Dig" then
            if state.targetCFrame then
                local target = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("PersistentParts") and workspace._WorldOrigin.PersistentParts:FindFirstChild("X Marks The Spot")
                target = (target and target:IsA("BasePart") and target) or FindTaggedPartNear(state.targetCFrame.Position,10)
                if target then HitHiddenPart(target) else HiddenGoTo(state.targetCFrame.Position+Vector3.new(0,3,5),6) end
                return "Dig at the X "..tostring(state.hits or 0).."/3"
            end
            return "Waiting for dig location"
        elseif stage=="Chest" then
            local persistent=workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("PersistentParts")
            local chest=persistent and persistent:FindFirstChild("Buried Treasure")
            local prompt=chest and chest:FindFirstChildWhichIsA("ProximityPrompt",true)
            if prompt and HiddenSettle(prompt.Parent.Position+Vector3.new(0,2,3),6) then
                pcall(function() HoldHiddenPrompt(prompt) end); task.wait(0.5)
            end
            return "Open Buried Treasure"
        elseif stage=="Enemies" then
            local enemy=FindHiddenEnemy({"Desert Skeleton"}, state.targetCFrame and state.targetCFrame.Position or localPlayer.Character:GetPivot().Position,300)
            if enemy then
                KillHiddenEnemy(enemy)
            end
            return "Defeat treasure guards with "..Settings["Select Weapon"]
        elseif stage=="Completing" then
            return "Completing X Marks The Spot"
        end
        return "XMark stage: "..stage
    end
end

local BonusMomentRF = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("BonusMomentsRemoteFunction")
local EarlyAccessProxy = {}

function EarlyAccessProxy:InvokeServer(...)
    if not BonusMomentRF or not BonusMomentRF.Parent then
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        BonusMomentRF = remotes and remotes:FindFirstChild("BonusMomentsRemoteFunction")
    end
    if not BonusMomentRF then
        return nil
    end
    return BonusMomentRF:InvokeServer("Early Access", ...)
end

local function TryEarlyAccessP0(progress)
    if not EarlyAccessQuest then
        return false
    end
    if progress["Sea1/Middle Town/Early Access"]==true then
        return false
    end
    HiddenEvent.earlyAccess = HiddenEvent.earlyAccess or {time=0}
    local cache=HiddenEvent.earlyAccess
    if tick()-(cache.time or 0)>3 then
        cache.time=tick()
        local ok1,available=pcall(function() return EarlyAccessProxy:InvokeServer("IsAvailable") end)
        local ok2,stage=pcall(function() return EarlyAccessProxy:InvokeServer("GetState") end)
        if ok1 then
            cache.available=available==true
        end
        if ok2 and tonumber(stage) then
            cache.stage=tonumber(stage)
        end
    end
    local stage=tonumber(cache.stage) or 0
    if not cache.available and stage<=0 then
        return false
    end
    HiddenEvent.current="Early Access"
    HiddenEvent.currentIsland="Middle Town"
    Runtime.Mode="P0 EARLY ACCESS"
    Runtime.Step="Stage "..stage
    local text,waiting=EarlyAccessQuest.Run(EarlyAccessProxy)
    SetHiddenStep(text or "Early Access")
    Runtime.Status=text or "Early Access"
    return true
end

local WorldTeleporterRF
pcall(function() WorldTeleporterRF=require(ReplicatedStorage.Modules.Net):RemoteFunction("WorldTeleporter") end)

local function RunFinale()
    Runtime.Mode="FINALE"
    Runtime.Step="Gateway"
    HiddenEvent.current="The Finale"
    SetHiddenStep("Complete the World Teleporter map")
    local data=localPlayer:FindFirstChild("Data")
    local level=data and data:FindFirstChild("Level")
    if localPlayer:GetAttribute("CompletedMap")==true or (level and level.Value>=3000) then
        Runtime.Mode="COMPLETE";
        Runtime.Step="40/40";
        Runtime.Status="Level 3000 reached"
        SaveSettings("Auto Secret Quest",false);
        Runtime.Enabled=false;
        cancelTween()
        return true
    end
    local tp=CollectionService:GetTagged("WORLD_TELEPORTER")[1]
    if not tp then Runtime.Status="Waiting for Middle Town World Teleporter"; HiddenGoToIsland("Middle Town"); return true end
    local anchor=tp:FindFirstChild("Smokes") or tp:FindFirstChildWhichIsA("BasePart",true)
    if anchor and localPlayer:DistanceFromCharacter(anchor.Position)>20 then
        HiddenMove(CFrame.new(anchor.Position+Vector3.new(0,3,0)));
        Runtime.Status="Going to The Finale gateway";
        return true
    end
    if localPlayer:GetAttribute("UnlockedGateways")~=true then
        Runtime.Status="Gateway prerequisite not replicated yet (UnlockedGateways=false)";
        return true
    end
    if WorldTeleporterRF and tick()-Runtime.FinaleLastRequest>3 then
        Runtime.FinaleLastRequest=tick()
        Runtime.Status="Sending CompleteMap"
        pcall(function() WorldTeleporterRF:InvokeServer({Type="GetLocations"}) end)
        local ok,res=pcall(function() return WorldTeleporterRF:InvokeServer({Type="CompleteMap"}) end)
        if ok and type(res)=="table" and res.ErrMessage then
            Runtime.Status="Finale: "..tostring(res.ErrMessage)
        end
        HiddenEvent.checked=0
    end
    return true
end

FindNeededAwakenedQuest = function(progress, hint)
    if type(hint) ~= "table" or not hint.Boss or not hint.Island then
        return nil
    end

    for _, quest in ipairs(HiddenQuests or {}) do
        local key = "Sea1/" .. quest.Island .. "/" .. quest.Name
        if progress[key] ~= true and quest.BossNames
            and IsHiddenBossHinted(hint, quest.HintIsland or quest.Island, quest.BossNames)
        then
            return quest
        end
    end

    return nil
end

local function HasMatchingActiveAwakenedBoss(quest)
    if not quest or not quest.BossNames then
        return false
    end

    for _, enemy in ipairs(workspace.Enemies:GetChildren()) do
        if enemy:GetAttribute("BossIndicatorAwakened") and IsHiddenTarget(enemy) then
            for _, bossName in ipairs(quest.BossNames) do
                if string.find(enemy.Name, bossName, 1, true) then
                    return true
                end
            end
        end
    end

    return false
end

-- [UPGRADED] Check whether any Always-Available (non-waiting) quest still remains
local function HasRemainingAlwaysAvailable(progress)
    local islandStars = {}
    for k, v in pairs(progress or {}) do
        local isl = v == true and string.match(k, "^Sea1/([^/]+)/")
        if isl then
            islandStars[isl] = (islandStars[isl] or 0) + 1
        end
    end
    for _, q in ipairs(HiddenQuests or {}) do
        if q.Name == "Lookout" and (HiddenEvent.lookoutCooldownUntil or 0) > os.time() then
            continue
        end
        if (islandStars[q.Island] or 0) < 3 and not q.HintIsland and not HiddenPresenceQuests[q.Name] then
            local key = "Sea1/" .. tostring(q.Island) .. "/" .. tostring(q.Name)
            if progress[key] ~= true
                and (not q.Requires or progress[q.Requires] == true)
                and tick() >= (HiddenEvent.skipped[q.Name] or 0) then
                return true
            end
        end
    end
    return false
end

-- [UPGRADED] Preemptive Boss Awakening Hold: never AFK-hold while Always-Available quests remain
local function TryNeededAwakenedHold(progress)
    local minute = os.date("!*t").min
    if minute < 50 or minute > 59 then
        HiddenEvent.neededBossHold = nil
        return false
    end

    local hint = GetHiddenRaidHint()
    local quest = FindNeededAwakenedQuest(progress, hint)

    if not quest then
        HiddenEvent.neededBossHold = nil
        return false
    end

    if HasMatchingActiveAwakenedBoss(quest) then
        HiddenEvent.neededBossHold = nil
        HiddenEvent.deadHourIdleSince = nil
        return false
    end

    local boss = tostring(hint.Boss or "?")
    local state = tostring(hint.State or "?")
    local seconds = math.max(0, math.floor(tonumber(hint.Seconds) or 0))

    -- Keep server (disable dead-hour hop) while continuing Always-Available quests until <= 75s before spawn
    HiddenEvent.deadHourIdleSince = nil
    HiddenEvent.hopAt = nil

    local isImminent = (seconds <= 75) or (state == "Armed") or (state == "Triggered")
    if not isImminent and HasRemainingAlwaysAvailable(progress) then
        HiddenEvent.neededBossHold = nil
        return false
    end

    -- Preempt current normal quest and save it to resume after the Boss event finishes
    if HiddenEvent.current and HiddenEvent.current ~= quest.Name then
        local curQuest = FindQuest(HiddenEvent.current)
        if curQuest and not curQuest.HintIsland and not HiddenPresenceQuests[curQuest.Name] then
            HiddenEvent.pausedTask = curQuest.Name
            print("[SecretQuest][Preempt] Paused '" .. curQuest.Name .. "' for Boss Awakening '" .. quest.Name .. "'")
        end
        UnlockHiddenTask(HiddenEvent.current, "preempted by awakened boss")
        pcall(cancelTween)
        pcall(HiddenRelease)
    end

    HiddenEvent.neededBossHold = quest.Name
    HiddenEvent.current = quest.Name
    HiddenEvent.currentIsland = quest.Island

    Runtime.Mode = "BOSS HOLD"
    Runtime.Step = quest.Name
    Runtime.Status =
        "Preempt Boss " .. boss
        .. " | " .. state
        .. " | " .. seconds .. "s"
        .. " | no hop"

    SetHiddenStep(
        "Preempt " .. boss
        .. " -> " .. quest.Name
        .. " | T-" .. seconds .. "s"
    )

    if HiddenGoToIsland(quest.Island) then
        local island = GetHiddenIsland(quest.Island)
        local world = island and island.World
        local baseCF = nil
        if typeof(world) == "CFrame" then
            baseCF = world
        elseif typeof(world) == "Vector3" then
            baseCF = CFrame.new(world)
        elseif typeof(world) == "Instance" then
            if world:IsA("BasePart") then
                baseCF = world.CFrame
            elseif world:IsA("Model") then
                baseCF = world:GetPivot()
            end
        elseif type(world) == "table" and typeof(world.CFrame) == "CFrame" then
            baseCF = world.CFrame
        elseif type(world) == "table" and typeof(world.Position) == "Vector3" then
            baseCF = CFrame.new(world.Position)
        end
        if baseCF then
            HiddenHold(baseCF * CFrame.new(0, 30, 0))
        end
    end

    return true
end

local function BuildManualSelection(progress)
    local queue = HiddenEvent.manualSelectionOrder
    if type(queue) ~= "table" or #queue == 0 then
        return nil, nil
    end
    local byName = {}
    for _, quest in ipairs(HiddenQuests or {}) do
        if type(quest) == "table" and type(quest.Name) == "string" then
            byName[quest.Name] = quest
        end
    end
    local allowed, ranks = {}, {}

    local function addTaskAndPrerequisites(name, rank, visiting)
        local quest = byName[name]
        if not quest then
            return
        end
        local key = "Sea1/" .. tostring(quest.Island) .. "/" .. tostring(quest.Name)
        if progress and progress[key] == true then
            return
        end
        if visiting[name] then
            return
        end
        visiting[name] = true
        if quest.Requires and (not progress or progress[quest.Requires] ~= true) then
            local requiredName = tostring(quest.Requires):match("([^/]+)$")
            if requiredName then
                addTaskAndPrerequisites(requiredName, rank - 0.01, visiting)
            end
        end
        visiting[name] = nil
        allowed[name] = true
        if ranks[name] == nil or rank < ranks[name] then
            ranks[name] = rank
        end
    end
    for index, name in ipairs(queue) do
        if name ~= "The Finale" then
            addTaskAndPrerequisites(name, index, {})
        end
    end
    return allowed, ranks
end

-- [UPGRADED] Preemptive Interrupt check for active Chat / Rare Events while running normal quests
local function CheckPreemptiveInterrupt(progress)
    local curName = HiddenEvent.current
    if not curName then
        return
    end
    local curQuest = FindQuest(curName)
    if not curQuest or curQuest.HintIsland or HiddenPresenceQuests[curName] then
        return -- Already doing a rare/timed event
    end
    for _, q in ipairs(HiddenQuests or {}) do
        local key = "Sea1/" .. tostring(q.Island) .. "/" .. tostring(q.Name)
        if progress[key] ~= true and (not q.Requires or progress[q.Requires] == true) then
            local announcedRecent = tick() - ((HiddenEvent.announced or {})[q.Name] or 0) < 480
            local activeBoss = q.BossNames and HasMatchingActiveAwakenedBoss(q)
            if (announcedRecent or activeBoss) and q.Name ~= curName then
                HiddenEvent.pausedTask = curName
                UnlockHiddenTask(curName, "preempted by rare event: " .. q.Name)
                HiddenEvent.current = nil
                HiddenEvent.arrived = nil
                HiddenEvent.islandArrived = nil
                pcall(cancelTween)
                pcall(HiddenRelease)
                print("[SecretQuest][Preempt] Pausing '" .. curName .. "' -> Switching to rare event '" .. q.Name .. "'")
                Runtime.Status = "Preempted for rare event: " .. q.Name
                return
            end
        end
    end
end

local BaseAutoHiddenEvent=AutoHiddenEvent
AutoHiddenEvent=function()
    local progress=GetHiddenProgress()
    local done=CountSecretDone(progress)
    local manualQueue = HiddenEvent.manualSelectionOrder or {}
    local manualMode = (HiddenEvent.manualModeEnabled == true)
    local manualChosen = HiddenEvent.manualSelectedSet or {}

    if done>=39 then
        if manualMode and not manualChosen["The Finale"] then
            HiddenEvent.current = nil
            Runtime.Mode="SECRET"
            Runtime.Status="39/39 secrets complete; select The Finale to finish"
            SetHiddenStep("The Finale is not selected")
            return
        end
        return RunFinale()
    end

    if manualMode then
        if #manualQueue == 0 then
            HiddenEvent.current = nil
            HiddenEvent.manualAllowedTasks = {}
            HiddenEvent.manualOrderRanks = {}
            Runtime.Mode="SECRET"
            Runtime.Status="Chưa chọn nhiệm vụ thủ công nào"
            SetHiddenStep("Hãy tích chọn nhiệm vụ ở mục Chọn Thủ Công")
            return
        end
        local allowed, ranks = BuildManualSelection(progress)
        HiddenEvent.manualAllowedTasks = allowed or {}
        HiddenEvent.manualOrderRanks = ranks or {}
        if not next(HiddenEvent.manualAllowedTasks) then
            HiddenEvent.current = nil
            Runtime.Mode="SECRET"
            Runtime.Status="Selected secret quests are complete (or only The Finale is selected)"
            SetHiddenStep("Đã xong các nhiệm vụ thủ công đã chọn")
            return
        end
    else
        HiddenEvent.manualAllowedTasks = nil
        HiddenEvent.manualOrderRanks = nil
    end

    -- Clear pausedTask once it has been completed
    if HiddenEvent.pausedTask then
        local pq = FindQuest(HiddenEvent.pausedTask)
        if not pq or progress["Sea1/" .. tostring(pq.Island) .. "/" .. tostring(pq.Name)] == true then
            HiddenEvent.pausedTask = nil
        end
    end

    if (not manualMode or HiddenEvent.manualAllowedTasks["Early Access"]) and TryEarlyAccessP0(progress) then
        return
    end
    if not manualMode and TryNeededAwakenedHold(progress) then
        return
    end
    if not manualMode then
        pcall(CheckPreemptiveInterrupt, progress)
    end

    Runtime.Mode="SECRET"
    Runtime.Step="Task"
    return BaseAutoHiddenEvent()
end

local function waitingStep(step)
    step=string.lower(tostring(step or ""))
    return step:find("waiting",1,true) or step:find("stirs on",1,true) or step:find("needs time",1,true) or step:find("xx:",1,true) or step:find("saving the",1,true) or step:find("not up",1,true) or step:find("preempt",1,true)
end

-- [UPGRADED] 2-Tier Watchdog: 45s Soft Recovery -> 60s Auto-Skip stuck quest -> 10m Hard Hop
CheckHiddenStall=function()
    local progress=GetHiddenProgress()
    local done=CountSecretDone(progress)
    local current = HiddenEvent.current
    local sig=table.concat({tostring(done),tostring(current),tostring(HiddenEvent.step),tostring(Runtime.Step)},"|")
    if sig~=Runtime.LastSignature then
        Runtime.LastSignature=sig
        Runtime.LastMeaningfulProgress=tick()
        Runtime.LastSoftRecovery=tick()
        return
    end
    if waitingStep(HiddenEvent.step) or (HiddenEvent.fighting and HiddenEvent.fighting.Parent) then
        Runtime.LastMeaningfulProgress=tick()
        Runtime.LastSoftRecovery=tick()
        return
    end

    local idle=tick()-Runtime.LastMeaningfulProgress
    if idle>=45 and idle<60 and tick()-Runtime.LastSoftRecovery>=45 then
        Runtime.LastSoftRecovery=tick()
        Runtime.Status="Watchdog (45s): Soft recovery retry"
        HiddenEvent.arrived=nil
        HiddenEvent.islandArrived=nil
        HiddenEvent.waitingSince=nil
        pcall(HiddenRelease)
        cancelTween()
        print("[SecretQuest][Watchdog] 45s soft recovery on '" .. tostring(current) .. "' step='" .. tostring(HiddenEvent.step) .. "'")
    elseif idle>=60 and current then
        Runtime.LastMeaningfulProgress=tick()
        Runtime.LastSoftRecovery=tick()
        HiddenEvent.skipped[current] = tick() + 120
        UnlockHiddenTask(current, "watchdog 60s timeout")
        HiddenEvent.current = nil
        HiddenEvent.arrived = nil
        HiddenEvent.islandArrived = nil
        HiddenEvent.waitingSince = nil
        pcall(LeaveHiddenCannon)
        pcall(HiddenRelease)
        pcall(cancelTween)
        pcall(function() require(ReplicatedStorage.DialogueController).close() end)
        Runtime.Status = "Watchdog (60s): Skipped stuck quest " .. tostring(current)
        print("[SecretQuest][Watchdog] 60s timeout -> skipped '" .. tostring(current) .. "', moving to next quest")
    elseif idle>=600 then
        Runtime.LastMeaningfulProgress=tick()
        Runtime.Status="Hard stuck 10m: hopping server"
        HopHiddenServer("10 minute hard-stuck recovery")
    end
end

-- Checklist data and manual selection
local function normalizeQuestName(value)
    return tostring(value or ""):lower():gsub("[^%w]", "")
end

local islandOrder = {
    ["Middle Town"] = 1,
    ["Jungle"] = 2,
    ["Pirate Village"] = 3,
    ["Desert"] = 4,
    ["Frozen Village"] = 5,
    ["Marine Fortress"] = 6,
    ["Lower Skylands"] = 7,
    ["Prison"] = 8,
    ["Colosseum"] = 9,
    ["Magma Village"] = 10,
    ["Underwater City"] = 11,
    ["Upper Skylands"] = 12,
    ["Fountain City"] = 13,
}

local islandAliases = {
    Fountain = "Fountain City",
    SkyArea2 = "Upper Skylands",
    SkyArea22 = "Upper Skylands",
    SkyArea1 = "Lower Skylands",
    Sky = "Upper Skylands",
    Snow = "Frozen Village",
    Underwater = "Underwater City",
    Volcano = "Magma Village",
}

local function getQuestRows()
    local rows, seen = {}, {}

    for _, quest in ipairs(HiddenQuests or {}) do
        if type(quest) == "table" and type(quest.Name) == "string" and quest.Name ~= "" then
            local key = normalizeQuestName(quest.Name)
            if not seen[key] then
                seen[key] = true
                local island = tostring(quest.Island or quest.HintIsland or "Other")
                island = islandAliases[island] or island
                rows[#rows + 1] = {
                    name = quest.Name,
                    island = island,
                    definition = quest,
                }
            end
        end
    end

    table.sort(rows, function(a, b)
        local aOrder = islandOrder[a.island] or 99
        local bOrder = islandOrder[b.island] or 99
        if aOrder ~= bOrder then
            return aOrder < bOrder
        end
        if a.island ~= b.island then
            return a.island < b.island
        end
        return a.name < b.name
    end)

    rows[#rows + 1] = {name = "The Finale", island = "Finale", finale = true}
    return rows
end

local QuestRows = getQuestRows()

local function isQuestComplete(row, progress)
    if row.finale then
        local data = localPlayer:FindFirstChild("Data")
        local level = data and data:FindFirstChild("Level")
        return localPlayer:GetAttribute("CompletedMap") == true
            or (level and tonumber(level.Value) and level.Value >= 3000) or false
    end

    local definition = row.definition
    local exactKey = "Sea1/" .. tostring(definition.Island or "") .. "/" .. tostring(definition.Name or row.name)
    local exactValue = progress[exactKey]
    if exactValue == true or (type(exactValue) == "table" and exactValue.Completed == true) then
        return true
    end

    local target = normalizeQuestName(row.name)
    for key, value in pairs(progress or {}) do
        if tostring(key):sub(1, 5) == "Sea1/" then
            local leaf = tostring(key):match("([^/]+)$") or tostring(key)
            if normalizeQuestName(leaf) == target then
                if value == true or (type(value) == "table" and value.Completed == true) then
                    return true
                end
            end
        end
    end
    return false
end

local function applyManualSelection(orderList)
    local selectedOrder, selectedSet, seen = {}, {}, {}
    local available = {}

    for _, row in ipairs(QuestRows) do
        available[row.name] = true
    end

    for _, name in ipairs(orderList or {}) do
        if type(name) == "string" and available[name] and not seen[name] then
            seen[name] = true
            selectedOrder[#selectedOrder + 1] = name
            selectedSet[name] = true
        end
    end

    HiddenEvent.manualSelectionOrder = selectedOrder
    HiddenEvent.manualSelectedSet = selectedSet

    local manualMode = (HiddenEvent.manualModeEnabled == true)
    local allowed, ranks = BuildManualSelection(GetHiddenProgress())
    HiddenEvent.manualAllowedTasks = manualMode and (allowed or {}) or nil
    HiddenEvent.manualOrderRanks = manualMode and (ranks or {}) or nil

    if HiddenEvent.current and manualMode
        and not (HiddenEvent.manualAllowedTasks and HiddenEvent.manualAllowedTasks[HiddenEvent.current]) then
        HiddenEvent.current = nil
        HiddenEvent.fighting = nil
        HiddenEvent.arrived = nil
        HiddenEvent.islandArrived = nil
        HiddenEvent.waitingSince = nil
        pcall(cancelTween)
        pcall(HiddenRelease)
        pcall(UnlockHiddenTask, HiddenEvent.taskLock, "selection changed")
    end

    return #selectedOrder
end

local function toggleQuestSelection(name)
    local orderList = table.clone(HiddenEvent.manualSelectionOrder or {})
    local index = table.find(orderList, name)
    if index then
        table.remove(orderList, index)
    else
        orderList[#orderList + 1] = name
    end
    applyManualSelection(orderList)
end

local function setAutomationEnabled(enabled)
    enabled = enabled == true
    if enabled and SecretQuestAutoSCProgressSea() ~= 1 then
        Settings["Auto Secret Quest"] = false
        Runtime.Enabled = false
        Runtime.Status = "Auto Secret Quest is available in the First Sea only"
        QuestNotify("Secret Quest", Runtime.Status, "warning")
        return false
    end

    SaveSettings("Auto Secret Quest", enabled)
    Runtime.Enabled = enabled

    if enabled then
        Runtime.LastMeaningfulProgress = tick()
        Runtime.Status = "Starting quest automation"
    else
        pcall(cancelTween)
        pcall(HiddenRelease)
        pcall(clearCharacterNoclip)
        HiddenEvent.current = nil
        SetHiddenStep("Idle")
        Runtime.Mode = "IDLE"
        Runtime.Status = "Stopped"
        local env = type(getgenv) == "function" and getgenv()
        if env then
            env.SecretQuestBusy = false
        end
    end

    return true
end


-- Supporting abilities used by quest tasks
task.spawn(function()
    while task.wait(1) do
        if Settings["Auto Secret Quest"] then
            if Settings["Auto Turn On Buso"] and not HasBusoOn() then pcall(function() CommF:InvokeServer("Buso") end) end
            if Settings["Auto Turn On Observation"] and not ObservationOn() then pcall(function() PressGameAction("BoundActionKen","Observation","KenDisabled") end) end
            if Settings["Auto Turn On V3"] then
                pcall(TurnOnV3)
            end
            if Settings["Auto Turn On V4"] then
                pcall(TurnOnV4)
            end
        end
    end
end)

-- Quest scheduler
task.spawn(HiddenDialogueLoop)
task.spawn(function()
    while task.wait(0.50) do
        if Settings["Auto Secret Quest"] and SecretQuestAutoSCProgressSea() ~= 1 then
            Settings["Auto Secret Quest"] = false
            Runtime.Enabled = false
            Runtime.Mode = "IDLE"
            Runtime.Status = "Auto Secret Quest is available in the First Sea only"
            pcall(cancelTween)
            pcall(HiddenRelease)
            pcall(clearCharacterNoclip)
        end
        Runtime.Enabled=Settings["Auto Secret Quest"]
        if Runtime.Enabled then
            local ok,err=pcall(AutoHiddenEvent)
            if not ok then Runtime.Status="ERROR: "..tostring(err):sub(1,130); warn("[SecretQuest]",err) end
            pcall(CheckHiddenStall)
            local manualMode = (HiddenEvent.manualModeEnabled == true)
            local statusText = tostring(Runtime.Status or "")
            local waitingForManualChoice = manualMode and not HiddenEvent.current and (
                statusText:find("Selected secret quests are complete", 1, true)
                or statusText:find("Chưa chọn nhiệm vụ thủ công", 1, true)
                or statusText:find("39/39 secrets complete; select The Finale", 1, true))
            local env = type(getgenv) == "function" and getgenv()
            if env then
                env.SecretQuestBusy = Runtime.Enabled == true and not waitingForManualChoice
            end
            local anchored=HiddenEvent.anchored
            if anchored and tick()-(HiddenEvent.holdTime or 0)>0.7 then
                pcall(HiddenRelease)
            end
        elseif NoclipCharacter then
            local env = type(getgenv) == "function" and getgenv()
            if env then
                env.SecretQuestBusy = false
            end
            pcall(clearCharacterNoclip)
        else
            local env = type(getgenv) == "function" and getgenv()
            if env then
                env.SecretQuestBusy = false
            end
        end
    end
end)



local OldSetHiddenStep=SetHiddenStep
local lastNotifiedStep = ""
local lastNotifiedStepAt = 0
SetHiddenStep=function(step)
    OldSetHiddenStep(step)
    local stepStr = tostring(step or "Working")
    Runtime.Status = stepStr
    if Runtime.Mode=="SECRET" and (not Runtime.Step or Runtime.Step=="Idle" or Runtime.Step=="XMark") then
        Runtime.Step="Task"
    end
    if Settings["Auto Secret Quest"] and Settings["Step Notifications"] == true then
        if stepStr ~= lastNotifiedStep and stepStr ~= "Idle" and stepStr ~= "Working" and (tick() - lastNotifiedStepAt) >= 2.5 then
            lastNotifiedStep = stepStr
            lastNotifiedStepAt = tick()
            local qTitle = HiddenEvent.current and ("Auto Secret: " .. tostring(HiddenEvent.current)) or "Auto Secret Step"
            QuestNotify(qTitle, stepStr, "info", { Duration = 3 })
        end
    end
end

print("[SecretQuest] loaded",Runtime.Version,"team=",Settings["Select Team"],"weapon=",Settings["Select Weapon"],"tween=",Settings["Tween Speed"],"portalC=",Settings["Use Portal Fruit Teleport"],"auto=",Settings["Auto Secret Quest"])
QuestNotify("Secret Quest", "Ready. Progress target: 40/40.", "success")


-- Dualfate Hub Integration API
local SecretAPI = {}

function SecretAPI.GetTotalProgress()
    local done = CountSecretDone(GetHiddenProgress())
    local data = localPlayer:FindFirstChild("Data")
    local level = data and data:FindFirstChild("Level")
    if localPlayer:GetAttribute("CompletedMap") == true or (level and tonumber(level.Value) and level.Value >= 3000) then
        return 40
    end
    return math.min(done, 39)
end

function SecretAPI.GetStatus()
    local progress = SecretAPI.GetTotalProgress()
    local pct = math.floor(math.clamp(progress / 40, 0, 1) * 100 + 0.5)
    local running = Settings["Auto Secret Quest"] == true
    local inSea1 = SecretQuestAutoSCProgressSea() == 1
    local order = HiddenEvent.manualSelectionOrder or {}
    return {
        progress = progress,
        total = 40,
        percent = pct,
        running = running,
        inSea1 = inSea1,
        current = tostring(HiddenEvent.current or (progress >= 39 and "The Finale" or (running and "Scanning First Sea..." or "Standby — Ready"))),
        step = tostring(HiddenEvent.step or Runtime.Step or "Idle"),
        status = tostring(Runtime.Status or "Ready"),
        mode = tostring(Runtime.Mode or "IDLE"),
        queueCount = #order,
        manualMode = (HiddenEvent.manualModeEnabled == true),
    }
end

local function fmtHMS(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if h > 0 then
        return string.format("%02d:%02d:%02d", h, m, s)
    end
    return string.format("%02d:%02d", m, s)
end

function SecretAPI.GetEventTracker()
    local progress = GetHiddenProgress() or {}
    local hint = GetHiddenRaidHint() or {}
    local utc = os.date("!*t")
    local secToTopHour = (59 - utc.min) * 60 + (60 - utc.sec)
    local announced = HiddenEvent.announced or {}

    -- 1. Live Boss :00 Hint & Countdown
    local bossName = hint.Boss and tostring(hint.Boss) or nil
    local hintState = hint.State and tostring(hint.State) or "Idle"
    local hintSec = math.max(0, math.floor(tonumber(hint.Seconds) or 0))
    local hasActiveEvent = false
    local pillText = "Next Boss :00 in " .. fmtHMS(secToTopHour)
    local pillVariant = "info"

    local bossSummary
    if bossName and bossName ~= "" and bossName ~= "nil" then
        bossSummary = string.format(
            "Boss :00: %s @ %s | %s (%s)",
            bossName,
            tostring(hint.Island or "?"),
            hintState,
            fmtHMS(hintSec)
        )
        if hintState == "Armed" or hintState == "Triggered" or hintSec <= 120 then
            hasActiveEvent = true
            pillText = "BOSS ALERT: " .. bossName .. " (" .. fmtHMS(hintSec) .. ")"
            pillVariant = "success"
        end
    else
        bossSummary = string.format(
            "Boss :00: Next in %s (Check Secret Master at :50)",
            fmtHMS(secToTopHour)
        )
    end

    -- 2. Red Chat Alerts detected in this server
    local redItems = {}
    local now = tick()
    for qName, ts in pairs(announced) do
        local age = now - (tonumber(ts) or 0)
        if age >= 0 and age < 600 then
            table.insert(redItems, { name = qName, age = math.floor(age) })
        end
    end
    table.sort(redItems, function(a, b) return a.age < b.age end)
    local redChatText
    if #redItems > 0 then
        local parts = {}
        for i = 1, math.min(#redItems, 4) do
            parts[#parts + 1] = string.format("%s (%ds ago)", redItems[i].name, redItems[i].age)
        end
        redChatText = "Red Chat: " .. table.concat(parts, " | ")
        if not hasActiveEvent then
            pillText = "RED ALERT: " .. redItems[1].name
            pillVariant = "success"
        end
    else
        redChatText = "Red Chat: None detected in this server yet"
    end

    -- 3. Timed Boss Awakening Quests (:00) Status List
    local bossLines = {}
    local bossItems = {}
    local bossDoneCount, bossTotalCount = 0, 0
    for _, q in ipairs(HiddenQuests or {}) do
        if q.HintIsland then
            bossTotalCount += 1
            local key = "Sea1/" .. tostring(q.Island) .. "/" .. tostring(q.Name)
            local isDone = progress[key] == true
            if isDone then
                bossDoneCount += 1
            else
                local isActiveBoss = q.BossNames and HasMatchingActiveAwakenedBoss(q)
                local isHinted = bossName and IsHiddenBossHinted(hint, q.HintIsland, q.BossNames)
                local tag = isActiveBoss and "[LIVE]" or (isHinted and ("[NEXT " .. fmtHMS(hintSec) .. "]") or "[WAIT :00]")
                local badge = isActiveBoss and "ĐANG NỔ" or (isHinted and ("SẮP RA " .. fmtHMS(hintSec)) or "CHỜ :00")
                local level = isActiveBoss and "live" or (isHinted and "soon" or "wait")
                local islDisp = islandAliases[tostring(q.Island)] or tostring(q.Island)
                bossLines[#bossLines + 1] = string.format("%s %s (%s)", tag, q.Name, islDisp)
                bossItems[#bossItems + 1] = {
                    name = tostring(q.Name),
                    island = islDisp,
                    badge = badge,
                    level = level,
                }
            end
        end
    end
    local bossListText = string.format("Timed Boss (%d/%d Done):\n", bossDoneCount, bossTotalCount)
        .. (#bossLines > 0 and table.concat(bossLines, "\n") or "All Boss Awakening quests completed!")

    -- 4. Random / Spawn / Cooldown Quests Status List
    local randomLines = {}
    local randomItems = {}
    local rndDoneCount, rndTotalCount = 0, 0
    for _, q in ipairs(HiddenQuests or {}) do
        local isRandom = HiddenPresenceQuests[q.Name] ~= nil
            or q.Name == "Lookout"
            or q.Name == "X Marks The Spot"
            or q.Name == "Early Access"
        if isRandom then
            rndTotalCount += 1
            local key = "Sea1/" .. tostring(q.Island) .. "/" .. tostring(q.Name)
            if progress[key] == true then
                rndDoneCount += 1
            else
                local tag = "[WAIT]"
                local badge = "ĐANG CHỜ"
                local level = "wait"
                local annAge = now - (tonumber(announced[q.Name]) or 0)
                local moment = GetHiddenMoment(q.Name)
                if q.Name == "Lookout" and (HiddenEvent.lookoutCooldownUntil or 0) > os.time() then
                    local cd = fmtHMS(HiddenEvent.lookoutCooldownUntil - os.time())
                    tag = "[CD " .. cd .. "]"
                    badge = "HỒI " .. cd
                    level = "cd"
                elseif annAge >= 0 and annAge < 480 then
                    tag = "[RED CHAT]"
                    badge = "CHAT ĐỎ"
                    level = "live"
                elseif moment and moment.Active ~= false then
                    tag = "[SPAWNED]"
                    badge = "ĐANG NỔ"
                    level = "live"
                elseif (HiddenEvent.skipped[q.Name] or 0) > now then
                    local sk = fmtHMS(HiddenEvent.skipped[q.Name] - now)
                    tag = "[SKIP " .. sk .. "]"
                    badge = "BỎ QUA " .. sk
                    level = "cd"
                end
                local islDisp = islandAliases[tostring(q.Island)] or tostring(q.Island)
                randomLines[#randomLines + 1] = string.format("%s %s (%s)", tag, q.Name, islDisp)
                randomItems[#randomItems + 1] = {
                    name = tostring(q.Name),
                    island = islDisp,
                    badge = badge,
                    level = level,
                }
            end
        end
    end
    local randomListText = string.format("Random & Spawn (%d/%d Done):\n", rndDoneCount, rndTotalCount)
        .. (#randomLines > 0 and table.concat(randomLines, "\n") or "All Random/Spawn quests completed!")

    local bossCountdown = (bossName and bossName ~= "" and bossName ~= "nil")
        and (hasActiveEvent and "ĐANG NỔ!" or fmtHMS(hintSec))
        or fmtHMS(secToTopHour)
    local bossSub = (bossName and bossName ~= "" and bossName ~= "nil")
        and (bossName .. " • " .. (islandAliases[tostring(hint.Island or "")] or tostring(hint.Island or "?")))
        or "Gặp Secret Master lúc :50"
    local redTitle = (#redItems > 0) and tostring(redItems[1].name) or "Chưa có sự kiện"
    local redSub = (#redItems > 0)
        and ("Vừa nổ " .. tostring(redItems[1].age) .. " giây trước")
        or "Đang tự động quét Chat Đỏ"

    return {
        pillText = pillText,
        pillVariant = pillVariant,
        bossSummary = bossSummary,
        redChatText = redChatText,
        bossListText = bossListText,
        randomListText = randomListText,
        bossCountdown = bossCountdown,
        bossSub = bossSub,
        hasBossLive = hasActiveEvent,
        redTitle = redTitle,
        redSub = redSub,
        hasRedAlert = (#redItems > 0),
        bossDone = bossDoneCount,
        bossTotal = bossTotalCount,
        bossItems = bossItems,
        rndDone = rndDoneCount,
        rndTotal = rndTotalCount,
        randomItems = randomItems,
    }
end

function SecretAPI.SetEnabled(enabled)
    return setAutomationEnabled(enabled == true)
end

function SecretAPI.SetAutoEnabled(enabled)
    enabled = enabled == true
    HiddenEvent.manualModeEnabled = false
    HiddenEvent.manualAllowedTasks = nil
    HiddenEvent.manualOrderRanks = nil
    return setAutomationEnabled(enabled)
end

function SecretAPI.SetManualEnabled(enabled)
    enabled = enabled == true
    HiddenEvent.manualModeEnabled = enabled
    if enabled then
        local allowed, ranks = BuildManualSelection(GetHiddenProgress())
        HiddenEvent.manualAllowedTasks = allowed or {}
        HiddenEvent.manualOrderRanks = ranks or {}
        if HiddenEvent.current and not HiddenEvent.manualAllowedTasks[HiddenEvent.current] then
            HiddenEvent.current = nil
            HiddenEvent.fighting = nil
            HiddenEvent.arrived = nil
            HiddenEvent.islandArrived = nil
            pcall(cancelTween)
            pcall(HiddenRelease)
        end
    else
        HiddenEvent.manualAllowedTasks = nil
        HiddenEvent.manualOrderRanks = nil
    end
    return setAutomationEnabled(enabled)
end

function SecretAPI.IsManualMode()
    return HiddenEvent.manualModeEnabled == true
end

function SecretAPI.IsEnabled()
    return Settings["Auto Secret Quest"] == true
end

function SecretAPI.GetSetting(key)
    return Settings[key]
end

function SecretAPI.SetSetting(key, value)
    SaveSettings(key, value)
    if key == "Select Weapon" then
        Config.Weapon = value
    elseif key == "Select Team" then
        EnsureSelectedTeam(true)
    end
end

function SecretAPI.GetQuestNames()
    local names = {}
    for _, row in ipairs(QuestRows) do
        names[#names + 1] = row.name
    end
    return names
end

function SecretAPI.GetIslandQuestGroups()
    local progress = GetHiddenProgress()
    local selectedSet = HiddenEvent.manualSelectedSet or {}

    local groups = {}
    local byIsland = {}

    for _, row in ipairs(QuestRows) do
        local isl = tostring(row.island or "Other")
        local grp = byIsland[isl]
        if not grp then
            grp = {
                island = isl,
                totalCount = 0,
                doneCount = 0,
                quests = {},
            }
            byIsland[isl] = grp
            groups[#groups + 1] = grp
        end
        local done = isQuestComplete(row, progress) == true
        grp.totalCount += 1
        if done then
            grp.doneCount += 1
        end
        grp.quests[#grp.quests + 1] = {
            name = row.name,
            starIndex = grp.totalCount,
            completed = done,
            selected = (not done) and (selectedSet[row.name] == true) or false,
        }
    end
    return groups
end

function SecretAPI.ToggleQuest(questName)
    if type(questName) ~= "string" or questName == "" then return false, 0 end
    toggleQuestSelection(questName)
    local order = HiddenEvent.manualSelectionOrder or {}
    local selectedSet = HiddenEvent.manualSelectedSet or {}
    return selectedSet[questName] == true, #order
end

function SecretAPI.SelectIslandQuests(islandName, shouldSelect)
    local progress = GetHiddenProgress()
    local currentOrder = table.clone(HiddenEvent.manualSelectionOrder or {})
    local currentSet = {}
    for _, n in ipairs(currentOrder) do
        currentSet[n] = true
    end

    local islandIncomplete = {}
    for _, row in ipairs(QuestRows) do
        if tostring(row.island or "Other") == tostring(islandName) and not isQuestComplete(row, progress) then
            islandIncomplete[#islandIncomplete + 1] = row.name
        end
    end

    if shouldSelect == nil then
        local allSel = (#islandIncomplete > 0)
        for _, n in ipairs(islandIncomplete) do
            if not currentSet[n] then
                allSel = false
                break
            end
        end
        shouldSelect = not allSel
    end

    local newOrder = {}
    if shouldSelect then
        for _, n in ipairs(currentOrder) do
            newOrder[#newOrder + 1] = n
        end
        for _, n in ipairs(islandIncomplete) do
            if not currentSet[n] then
                newOrder[#newOrder + 1] = n
            end
        end
    else
        local removeSet = {}
        for _, n in ipairs(islandIncomplete) do removeSet[n] = true end
        for _, n in ipairs(currentOrder) do
            if not removeSet[n] then
                newOrder[#newOrder + 1] = n
            end
        end
    end

    applyManualSelection(newOrder)
    return shouldSelect, #newOrder
end

function SecretAPI.ApplyManualSelection(selectedMapOrList)
    local order = {}
    if type(selectedMapOrList) == "table" then
        if #selectedMapOrList > 0 then
            for _, name in ipairs(selectedMapOrList) do
                order[#order + 1] = name
            end
        else
            for _, row in ipairs(QuestRows) do
                if selectedMapOrList[row.name] then
                    order[#order + 1] = row.name
                end
            end
        end
    end
    applyManualSelection(order)
    return #order
end

function SecretAPI.SelectAllQuests()
    local progress = GetHiddenProgress()
    local all = {}
    for _, row in ipairs(QuestRows) do
        if not isQuestComplete(row, progress) then
            all[#all + 1] = row.name
        end
    end
    applyManualSelection(all)
    return #all
end

function SecretAPI.ClearQueue()
    applyManualSelection({})
end

sharedEnv.DualfateSecretAPI = SecretAPI
return SecretAPI
