-- NetworkDLC — GUI, TriggerCrit, TriggerBot и Aim Assist: Tool или LMB-клик для кастомных оружий.
-- TriggerBot прыгает и бьёт в фазе падения для крита; бонус крита и урон определяет код оружия игры.
-- Aim Assist плавно доводит камеру до цели в FOV. Серверные зависимости не нужны.
-- Запуск: клиентский контекст Roblox / LocalScript в StarterPlayerScripts.
-- RightShift: открыть/скрыть. Escape / крестик / фон: скрыть.
-- Повторный запуск удаляет предыдущую копию этого интерфейса.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
if not player then
    warn("[NetworkDLC] Нужен клиентский контекст с LocalPlayer")
    return
end
local parent = player:WaitForChild("PlayerGui", 10)
if not parent then
    warn("[NetworkDLC] PlayerGui не появился за 10 секунд")
    return
end

local CONFIG = {
    title = "NetworkDLC", subtitle = "Click GUI", width = 900, height = 620,
    toggleKey = Enum.KeyCode.RightShift,
    startOpen = true,
}
local COLORS = {
    background = Color3.fromRGB(16, 16, 20),
    sidebar = Color3.fromRGB(18, 18, 23),
    surface = Color3.fromRGB(21, 21, 27),
    selected = Color3.fromRGB(34, 29, 40),
    hover = Color3.fromRGB(27, 26, 33),
    line = Color3.fromRGB(34, 33, 41),
    text = Color3.fromRGB(232, 229, 237),
    dim = Color3.fromRGB(140, 136, 150),
    muted = Color3.fromRGB(91, 87, 103),
    accent = Color3.fromRGB(233, 151, 225),
}
local C = COLORS
local connections = {}
local alive = true
local drag
local selected = "Combat"
local navigation = {}
local dispose

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    connections[#connections + 1] = connection
    return connection
end
local function make(class, props, target)
    local instance = Instance.new(class)
    for key, value in pairs(props or {}) do instance[key] = value end
    instance.Parent = target
    return instance
end
local function round(instance, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 8)}, instance)
end
local function border(instance, color)
    make("UIStroke", {
        Color = color or C.line, Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, instance)
end
local function text(target, value, x, y, width, height, size, color, font)
    return make("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(width, height), Text = value,
        TextColor3 = color or C.text, TextSize = size or 13,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, target)
end

local previous = parent:FindFirstChild("VinusClickGui")
if previous then
    local event = previous:FindFirstChild("Dispose")
    if event and event:IsA("BindableEvent") then event:Fire() end
    if previous.Parent then previous:Destroy() end
end

local gui = make("ScreenGui", {
    Name = "VinusClickGui", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)
local disposeEvent = make("BindableEvent", {Name = "Dispose"}, gui)
local stage = make("Frame", {
    Name = "Stage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    Visible = CONFIG.startOpen,
}, gui)
local backdrop = make("TextButton", {
    Name = "Backdrop", Size = UDim2.fromScale(1, 1), Text = "",
    BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.65,
    BorderSizePixel = 0, AutoButtonColor = false, Modal = true, ZIndex = 1,
}, stage)

local root = make("Frame", {
    Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(CONFIG.width, CONFIG.height),
    BackgroundColor3 = C.background, BorderSizePixel = 0,
    ClipsDescendants = true, Active = true, ZIndex = 2,
}, stage)
round(root, 15)
border(root, Color3.fromRGB(43, 39, 49))
local scale = make("UIScale", {Scale = 1}, root)

-- Шапка и отдельная область перетаскивания, не перекрывающая крестик.
local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1,
}, root)
text(header, "✦", 17, 0, 22, 48, 21, C.accent)
text(header, CONFIG.title, 44, 0, 145, 48, 14, C.text, Enum.Font.GothamMedium)
text(header, CONFIG.subtitle, 198, 0, 140, 48, 11, C.muted)
local dragArea = make("TextButton", {
    Name = "DragArea", Size = UDim2.new(1, -56, 1, 0),
    BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
}, header)
local close = make("TextButton", {
    Name = "Close", Position = UDim2.new(1, -43, 0, 11),
    Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1,
    Text = "×", TextColor3 = C.muted, Font = Enum.Font.Gotham, TextSize = 19,
    AutoButtonColor = false,
}, header)
make("Frame", {
    Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = C.line, BorderSizePixel = 0, BackgroundTransparency = 0.35,
}, root)

local sidebar = make("Frame", {
    Position = UDim2.fromOffset(0, 49), Size = UDim2.new(0, 222, 1, -49),
    BackgroundColor3 = C.sidebar, BorderSizePixel = 0,
}, root)
make("Frame", {
    Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0),
    BackgroundColor3 = C.line, BorderSizePixel = 0, BackgroundTransparency = 0.45,
}, sidebar)
text(sidebar, "Main", 18, 13, 180, 22, 10, C.muted)

local descriptions = {
    Combat = "Combat settings and modules.",
    Player = "Player settings and modules.",
    Render = "Visual settings and modules.",
    World = "World settings and modules.",
    Interface = "Interface settings and modules.",
    Misc = "Other settings and modules.",
    Favorites = "Your favorite modules.",
    Binds = "Your module keybinds.",
}
local content = make("Frame", {
    Position = UDim2.fromOffset(244, 67), Size = UDim2.new(1, -266, 1, -89),
    BackgroundTransparency = 1,
}, root)
local pageTitle = text(content, selected, 0, 0, 360, 28, 18, C.text, Enum.Font.GothamMedium)
local pageSubtitle = text(content, "", 0, 31, 460, 22, 12, C.dim)
local badge = make("Frame", {
    Position = UDim2.new(1, -88, 0, 3), Size = UDim2.fromOffset(88, 25),
    BackgroundColor3 = C.selected, BorderSizePixel = 0,
}, content)
round(badge, 6)
local countLabel = text(badge, "0 modules", 0, 0, 88, 25, 11, C.accent)
countLabel.TextXAlignment = Enum.TextXAlignment.Center

local empty = make("Frame", {
    Name = "EmptyState", Position = UDim2.fromOffset(0, 70),
    Size = UDim2.new(1, 0, 1, -107), BackgroundColor3 = C.surface,
    BorderSizePixel = 0,
}, content)
round(empty, 10)
border(empty)
local emblem = make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -45),
    Size = UDim2.fromOffset(54, 54), BackgroundColor3 = C.selected, BorderSizePixel = 0,
}, empty)
round(emblem, 14)
local star = text(emblem, "✧", 0, 0, 54, 54, 30, C.accent)
star.TextXAlignment = Enum.TextXAlignment.Center
local emptyTitle = text(empty, "No modules yet", 0, 0, 550, 26, 16, C.text, Enum.Font.GothamMedium)
emptyTitle.AnchorPoint = Vector2.new(0.5, 0.5)
emptyTitle.Position = UDim2.new(0.5, 0, 0.5, 7)
local emptyHint = text(empty, "Modules will appear here when added.", 0, 0, 550, 24, 12, C.dim)
emptyHint.AnchorPoint = Vector2.new(0.5, 0.5)
emptyHint.Position = UDim2.new(0.5, 0, 0.5, 35)
local footer = text(content, "NETWORKDLC  /  INTERFACE PREVIEW", 0, 0, 320, 20, 10, C.muted)
footer.Position = UDim2.new(0, 0, 1, -20)
local ready = text(content, "No modules loaded", 0, 0, 180, 20, 10, C.muted)
ready.Position = UDim2.new(1, -180, 1, -20)
ready.TextXAlignment = Enum.TextXAlignment.Right

local searchHolder = make("Frame", {
    Position = UDim2.new(0, 14, 1, -87), Size = UDim2.fromOffset(194, 34),
    BackgroundColor3 = C.surface, BorderSizePixel = 0,
}, sidebar)
round(searchHolder, 7)
border(searchHolder)
text(searchHolder, "⌕", 10, 0, 20, 34, 19, C.muted)
local search = make("TextBox", {
    Name = "Search", Position = UDim2.fromOffset(33, 0), Size = UDim2.new(1, -41, 1, 0),
    BackgroundTransparency = 1, Text = "", PlaceholderText = "Search…",
    TextColor3 = C.text, PlaceholderColor3 = C.muted, Font = Enum.Font.Gotham,
    TextSize = 11, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
}, searchHolder)
local keyBadge = make("Frame", {
    Position = UDim2.new(0, 14, 1, -43), Size = UDim2.fromOffset(71, 27),
    BackgroundColor3 = C.surface, BorderSizePixel = 0,
}, sidebar)
round(keyBadge, 6)
border(keyBadge)
local keyText = text(keyBadge, "RSHIFT", 0, 0, 71, 27, 10, C.dim, Enum.Font.Code)
keyText.TextXAlignment = Enum.TextXAlignment.Center
text(sidebar, "Toggle menu", 96, CONFIG.height - 49 - 43, 110, 27, 10, C.muted)

-- ===== боевые модули: TriggerCrit, TriggerBot, Aim Assist =====
-- Активация идёт через стандартный Tool:Activate(), а для кастомных оружий
-- (Killstreak FFA и подобных) — через имитацию левого клика мышью.
-- Урон, криты и попадания применяет игра.

local MODULE_CARD_HEIGHT = 138
local MODULE_GAP = 8
local modules = {}
local modulesFrame = make("ScrollingFrame", {
    Name = "Modules", Position = UDim2.fromOffset(0, 70),
    Size = UDim2.new(1, 0, 1, -100), BackgroundTransparency = 1,
    BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 0),
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollBarThickness = 3, ScrollBarImageColor3 = C.line,
}, content)

local function paintToggle(button, enabled)
    button.Text = enabled and "ON" or "OFF"
    button.BackgroundColor3 = enabled and C.accent or C.selected
    button.TextColor3 = enabled and C.background or C.dim
end

local function createModuleCard(name, description, hint, keywords)
    local card = make("Frame", {
        Name = name, Size = UDim2.new(1, -8, 0, MODULE_CARD_HEIGHT),
        BackgroundColor3 = C.surface, BorderSizePixel = 0, Visible = false,
    }, modulesFrame)
    round(card, 10)
    border(card)
    text(card, name, 18, 10, 320, 24, 16, C.text, Enum.Font.GothamMedium)
    local toggle = make("TextButton", {
        Name = "Toggle", Position = UDim2.new(1, -100, 0, 11),
        Size = UDim2.fromOffset(82, 28), Text = "OFF",
        BackgroundColor3 = C.selected, TextColor3 = C.dim,
        Font = Enum.Font.GothamMedium, TextSize = 12,
        BorderSizePixel = 0, AutoButtonColor = false,
    }, card)
    round(toggle, 7)
    text(card, description, 18, 36, 500, 18, 12, C.dim)
    text(card, hint, 18, 56, 560, 18, 11, C.dim)
    local status = text(card, "Disabled", 18, 76, 500, 50, 11, C.muted)
    status.TextWrapped = true
    status.Size = UDim2.new(1, -36, 0, 50)
    status.TextYAlignment = Enum.TextYAlignment.Top
    modules[#modules + 1] = {
        name = name, category = "Combat", card = card,
        haystack = (name .. " " .. description .. " " .. hint .. " " .. keywords .. " combat"):lower(),
    }
    return card, toggle, status
end

-- Общие проверки целей.
local TARGET_TOLERANCE = 2.4
local TARGET_SCAN_LENGTH = 300

local function playerFromHit(instance)
    while instance and instance ~= workspace do
        if instance:IsA("Model") then
            local target = Players:GetPlayerFromCharacter(instance)
            if target then return target end
        end
        instance = instance.Parent
    end
end

local function isTeammate(target, friendlyFire)
    return not friendlyFire and not player.Neutral and not target.Neutral
        and player.Team ~= nil and player.Team == target.Team
end

local function validTargetCharacter(target)
    local character = target.Character
    if not character or not character:IsDescendantOf(workspace) then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
        return character, humanoid, root
    end
end

local function describeHit(instance)
    local partName = tostring(instance.Name)
    local node = instance
    while node and node ~= workspace do
        if node:IsA("Model") then
            if node.Name ~= partName then
                return string.format("%s (%s)", node.Name, partName)
            end
            break
        end
        node = node.Parent
    end
    return partName
end

local function rayParams(excluded)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = excluded
    return params
end

local function collectBodyParts(node, out, depth)
    if depth > 3 then return end
    for _, child in ipairs(node:GetChildren()) do
        if child:IsA("BasePart") then out[#out + 1] = child end
        collectBodyParts(child, out, depth + 1)
    end
end

local function crosshairTarget(localCharacter, maxRange, friendlyFire)
    local camera = workspace.CurrentCamera
    if not camera then return nil, "No camera." end
    local viewport = camera.ViewportSize
    local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
    local origin, look = ray.Origin, ray.Direction
    local localRoot = localCharacter:FindFirstChild("HumanoidRootPart")
    if not localRoot or not localRoot:IsA("BasePart") then
        return nil, "Waiting for your character..."
    end
    local head = localCharacter:FindFirstChild("Head")
    local attackOrigin = head and head:IsA("BasePart") and head.Position or localRoot.Position

    -- Вьюмодель первого лица часто лежит под CurrentCamera: исключаем её из лучей.
    local result = workspace:Raycast(origin, look * TARGET_SCAN_LENGTH, rayParams({localCharacter, camera}))
    local target = result and playerFromHit(result.Instance) or nil
    if target == player then
        return nil, "Crosshair is on your own character."
    end
    if target then
        if isTeammate(target, friendlyFire) then
            local team = target.Team and tostring(target.Team.Name or target.Team) or "?"
            return nil, "Teammate under crosshair. Team: " .. team
        end
        local targetCharacter, targetHumanoid, targetRoot = validTargetCharacter(target)
        if not targetCharacter then return nil, "Target is not available." end
        if targetCharacter:FindFirstChildOfClass("ForceField") then
            return nil, "Target has spawn protection."
        end
        if (result.Position - localRoot.Position).Magnitude > maxRange then
            return nil, "Crosshair target is out of range."
        end
        local obstruction = workspace:Raycast(attackOrigin, result.Position - attackOrigin,
            rayParams({localCharacter, targetCharacter, camera}))
        if obstruction then
            return nil, "Target is blocked by an obstacle: " .. describeHit(obstruction.Instance) .. "."
        end
        return { result = result, target = target, character = targetCharacter,
            humanoid = targetHumanoid, root = targetRoot, position = result.Position, mode = "ray" }
    end

    -- Резервный поиск: луч центра не попал в Player (кастомные хитбоксы, вьюмодель,
    -- NPC/декор перед игроком). Ищем живого врага в узком цилиндре вокруг прицела.
    local best, bestPerp, blockedDesc = nil, math.huge, nil
    for _, candidate in ipairs(Players:GetPlayers()) do
        if candidate ~= player and not isTeammate(candidate, friendlyFire) then
            local character, humanoid, root = validTargetCharacter(candidate)
            if character and not character:FindFirstChildOfClass("ForceField") then
                local parts = {}
                collectBodyParts(character, parts, 0)
                for _, part in ipairs(parts) do
                    local offset = part.Position - origin
                    local along = offset:Dot(look)
                    if along > 0.5 and along <= maxRange then
                        local perp = (offset - look * along).Magnitude
                        if perp <= TARGET_TOLERANCE and perp < bestPerp then
                            local obstruction = workspace:Raycast(origin, offset,
                                rayParams({localCharacter, character, camera}))
                            if obstruction then
                                blockedDesc = blockedDesc or describeHit(obstruction.Instance)
                            else
                                bestPerp = perp
                                best = { target = candidate, character = character,
                                    humanoid = humanoid, root = root, position = part.Position,
                                    mode = "scan" }
                            end
                        end
                    end
                end
            end
        end
    end
    if best then
        best.result = { Position = best.position, Instance = best.root,
            Distance = (best.position - origin).Magnitude }
        return best
    end
    if blockedDesc then
        return nil, "Target is blocked by an obstacle: " .. blockedDesc .. "."
    end
    if result then
        return nil, "No player under the crosshair. Hit: " .. describeHit(result.Instance)
            .. " (not a player character; NPC, decor or barrier)."
    end
    return nil, "No player under the crosshair."
end

local windowFocused = true
local function canRunModule()
    if not windowFocused or stage.Visible or UIS:GetFocusedTextBox() then
        return false
    end
    return true
end

-- Кастомные боевые системы (например, Killstreak FFA) не держат оружие как Roblox Tool.
-- Для них атака выполняется имитацией левого клика мыши: mouse1press/mouse1click
-- от исполнителя, новый UserInputService:CreateVirtualInput() или VirtualInputManager.
local clickInput
local clickInputChecked = false
local function clickPosition()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize
    if viewport and viewport.X and viewport.Y then
        return Vector2.new(viewport.X / 2, viewport.Y / 2)
    end
    return Vector2.new(0, 0)
end
local function getClickInput()
    if clickInputChecked then return clickInput end
    clickInputChecked = true
    local pressOk, mousePress = pcall(function() return mouse1press end)
    local releaseOk, mouseRelease = pcall(function() return mouse1release end)
    local clickOk, mouseClick = pcall(function() return mouse1click end)
    if pressOk and releaseOk and type(mousePress) == "function" and type(mouseRelease) == "function" then
        clickInput = { name = "mouse1press/mouse1release", hold = true,
            press = mousePress, release = mouseRelease }
        return clickInput
    end
    if clickOk and type(mouseClick) == "function" then
        clickInput = { name = "mouse1click", hold = false,
            press = mouseClick, release = function() end }
        return clickInput
    end
    local virtualOk, virtual = pcall(function()
        if type(UIS.CreateVirtualInput) ~= "function" then return nil end
        return UIS:CreateVirtualInput()
    end)
    if virtualOk and virtual then
        clickInput = { name = "UserInputService:CreateVirtualInput()", hold = true,
            press = function()
                local position = clickPosition()
                pcall(function() virtual:SendMousePosition(position) end)
                virtual:SendMouseButton(position, Enum.UserInputType.MouseButton1, true, 0)
            end,
            release = function()
                virtual:SendMouseButton(clickPosition(), Enum.UserInputType.MouseButton1, false, 0)
            end }
        return clickInput
    end
    local vimOk, virtualManager = pcall(function() return game:GetService("VirtualInputManager") end)
    if vimOk and virtualManager then
        local function sendMouseButton(isDown)
            local position = clickPosition()
            local x, y = math.floor(position.X), math.floor(position.Y)
            local ok = pcall(function()
                virtualManager:SendMouseButtonEvent(x, y, 0, isDown, game, 1)
            end)
            if not ok then
                pcall(function()
                    virtualManager:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1, isDown, game, 1)
                end)
            end
        end
        clickInput = { name = "VirtualInputManager", hold = true,
            press = function() sendMouseButton(true) end,
            release = function() sendMouseButton(false) end }
        return clickInput
    end
    return nil
end
local function pressClickAttack()
    local input = getClickInput()
    if not input then
        return nil, "No Tool and no mouse input API. Use an executor with mouse1click or VirtualInput."
    end
    local ok = pcall(input.press)
    if not ok then
        return nil, "Mouse input failed (" .. input.name .. ")."
    end
    return input
end
local function releaseClickAttack(input, reason)
    if input and input.hold then pcall(input.release) end
end
local function findEquippedTool(character)
    local tool = character:FindFirstChildOfClass("Tool")
    if tool then return tool end
    if character.FindFirstChildWhichIsA then
        return character:FindFirstChildWhichIsA("Tool", true)
    end
end
local function customWeaponLabel(input)
    return input and ("Custom (" .. input.name .. ")") or "Custom (no mouse API)"
end

-- Карточки и состояние модулей.
local auraCard, auraToggle, auraStatus = createModuleCard("TriggerCrit",
    "Activates the equipped Tool on a crosshair target only while falling; uses LMB click for custom weapons.",
    "Range 24 · Interval 0.5 s · Team check · Tool or LMB click",
    "triggercrit critical crosshair falling custom weapon lmb click killstreak")

local botCard, botToggle, botStatus = createModuleCard("TriggerBot",
    "Auto-attacks the crosshair target; jumps and strikes during fall for crits. Works with Tools and custom LMB weapons.",
    "Range 24 · Interval 0.45 s · Auto-crit: jump → fall → strike · Tool or LMB click",
    "triggerbot trigger bot auto attack aim crit critical jump fall custom weapon hotbar lmb click killstreak")

local aimCard, aimToggle, aimStatus = createModuleCard("Aim Assist",
    "Smoothly pulls the camera toward the nearest enemy inside the FOV cone.",
    "FOV 18° · Range 300 · Smoothness 12 · Wall check",
    "aimbot aim assist camera fov smooth target")

local TRIGGER = {Range = 24, Interval = 0.5, ScanInterval = 0.05, FriendlyFire = false}
local TRIGGER_BOT = {
    Range = 24, Interval = 0.45, ScanInterval = 0.05, FriendlyFire = false,
    AutoCrit = true, FallSpeed = 1, JumpRetry = 0.25, JumpTimeout = 1.4,
}
local AIM_ASSIST = {
    FOV = 18, Range = 300, Smoothness = 12, Part = "Head",
    FriendlyFire = false, WallCheck = true,
}
local AIM_RENDER_NAME = "NetworkDLCAimAssist"

local auraEnabled, auraElapsed, auraNextAttack = false, 0, 0
local auraActiveTool, auraHeldClick, auraReleaseAt = nil, nil, 0
local auraActivationCount, auraEquippedName = 0, "none"
local botEnabled, botElapsed, botNextAttack = false, 0, 0
local botActiveTool, botHeldClick, botReleaseAt = nil, nil, 0
local botCritState, botCritStarted, botNextJump = "idle", 0, 0
local botStrikes, botCritStrikes, botEquippedName = 0, 0, "none"
local aimEnabled = false
local aimLastStatus = "Disabled"

local statusHud = make("TextLabel", {
    Name = "ModuleStatus", AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(520, 64),
    BackgroundColor3 = C.surface, BackgroundTransparency = 0.12,
    BorderSizePixel = 0, TextColor3 = C.text, TextSize = 12,
    Font = Enum.Font.Gotham, TextWrapped = true, Text = "", Visible = false,
}, gui)
round(statusHud, 8)

local function refreshStatusHud()
    local lines = {}
    local active = 0
    if auraEnabled then
        active = active + 1
        lines[#lines + 1] = string.format("TriggerCrit | Weapon: %s | Attacks: %d", auraEquippedName, auraActivationCount)
        lines[#lines + 1] = auraStatus.Text
    end
    if botEnabled then
        active = active + 1
        lines[#lines + 1] = string.format("TriggerBot | Weapon: %s | Crits: %d / %d", botEquippedName, botCritStrikes, botStrikes)
        lines[#lines + 1] = botStatus.Text
    end
    if aimEnabled then
        active = active + 1
        lines[#lines + 1] = "AimAssist | " .. aimStatus.Text
    end
    statusHud.Visible = alive and not stage.Visible and active > 0
    statusHud.Text = table.concat(lines, "\n")
    statusHud.Size = UDim2.fromOffset(520, 12 + math.max(#lines, 1) * 17)
    ready.Text = active == 0 and "No modules active" or (active == 1 and "1 module active" or active .. " modules active")
end

-- TriggerCrit: активация Tool или LMB-клик только в фазе падения.
local function releaseAuraAttack()
    local tool, click = auraActiveTool, auraHeldClick
    auraActiveTool, auraHeldClick = nil, nil
    if tool and tool.Parent then pcall(function() tool:Deactivate() end) end
    releaseClickAttack(click)
end
local function setAuraEnabled(enabled)
    auraEnabled = enabled
    if not enabled then releaseAuraAttack() end
    paintToggle(auraToggle, enabled)
    auraStatus.Text = enabled and "Close menu, hold a weapon, aim and jump. Tool or custom LMB." or "Disabled"
    refreshStatusHud()
end

-- TriggerBot: автоатака по цели под прицелом, авто-прыжок ради крита.
local function releaseBotAttack()
    local tool, click = botActiveTool, botHeldClick
    botActiveTool, botHeldClick = nil, nil
    if tool and tool.Parent then pcall(function() tool:Deactivate() end) end
    releaseClickAttack(click)
end
local function setBotEnabled(enabled)
    botEnabled = enabled
    if not enabled then
        releaseBotAttack()
        botCritState = "idle"
    end
    paintToggle(botToggle, enabled)
    botStatus.Text = enabled and "Close menu, hold a weapon and aim at a target. Tool or custom LMB." or "Disabled"
    refreshStatusHud()
end
local function isFallingPhase(humanoid, rootPart)
    return humanoid:GetState() == Enum.HumanoidStateType.Freefall
        and humanoid.FloorMaterial == Enum.Material.Air
        and rootPart.AssemblyLinearVelocity.Y <= -TRIGGER_BOT.FallSpeed
end
local function isAirborne(humanoid)
    local state = humanoid:GetState()
    return state == Enum.HumanoidStateType.Jumping
        or state == Enum.HumanoidStateType.Freefall
        or state == Enum.HumanoidStateType.FallingDown
        or humanoid.FloorMaterial == Enum.Material.Air
end
local function botStrike(tool, critical, targetName, flatPrefix)
    local now = os.clock()
    botNextAttack = now + TRIGGER_BOT.Interval
    botCritState = "idle"
    local click
    if tool then
        local ok = pcall(function() tool:Activate() end)
        if ok then
            botActiveTool = tool
            botReleaseAt = now + 0.08
        else
            tool = nil
        end
    end
    if not tool then
        local clickError
        click, clickError = pressClickAttack()
        if not click then
            botStatus.Text = clickError
            refreshStatusHud()
            return
        end
        if click.hold then
            botHeldClick = click
            botReleaseAt = now + 0.08
        end
    end
    botStrikes = botStrikes + 1
    if critical then
        botCritStrikes = botCritStrikes + 1
        botStatus.Text = "Critical strike on " .. targetName .. " during fall."
    else
        botStatus.Text = (flatPrefix or "Strike on ") .. targetName .. "."
    end
    refreshStatusHud()
end

-- Aim Assist: плавное наведение камеры на ближайшую цель в конусе FOV.
local function setAimEnabled(enabled)
    aimEnabled = enabled
    paintToggle(aimToggle, enabled)
    aimLastStatus = enabled and "Searching for a target..." or "Disabled"
    aimStatus.Text = aimLastStatus
    refreshStatusHud()
end
local function aimTargetPart(character)
    local preferred = character:FindFirstChild(AIM_ASSIST.Part)
    if preferred and preferred:IsA("BasePart") then return preferred end
    for _, partName in ipairs({"Head", "UpperTorso", "Torso", "HumanoidRootPart"}) do
        local part = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") then return part end
    end
end
local function findAimTarget(camera, localCharacter)
    local origin = camera.CFrame.Position
    local look = camera.CFrame.LookVector
    local cosLimit = math.cos(math.rad(AIM_ASSIST.FOV))
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local best, bestAngle = nil, math.huge
    for _, target in ipairs(Players:GetPlayers()) do
        if target ~= player and not isTeammate(target, AIM_ASSIST.FriendlyFire) then
            local targetCharacter = validTargetCharacter(target)
            if targetCharacter and not targetCharacter:FindFirstChildOfClass("ForceField") then
                local part = aimTargetPart(targetCharacter)
                if part then
                    local offset = part.Position - origin
                    local distance = offset.Magnitude
                    if distance > 0.05 and distance <= AIM_ASSIST.Range then
                        local dot = look:Dot(offset / distance)
                        if dot >= cosLimit then
                            local visible = true
                            if AIM_ASSIST.WallCheck then
                                params.FilterDescendantsInstances = {localCharacter, targetCharacter, camera}
                                local hit = workspace:Raycast(origin, offset, params)
                                visible = hit == nil
                            end
                            if visible then
                                local angle = math.acos(math.clamp(dot, -1, 1))
                                if angle < bestAngle then
                                    bestAngle = angle
                                    best = { player = target, part = part, angle = angle, distance = distance }
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end
local function onAimRender(dt)
    if not aimEnabled then return end
    local status
    if not canRunModule() then
        status = "Paused."
    else
        status = "No target in FOV."
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local camera = workspace.CurrentCamera
        if not humanoid or humanoid.Health <= 0 then
            status = "Waiting for your character..."
        elseif camera then
            local target = findAimTarget(camera, character)
            if target then
                local cameraCFrame = camera.CFrame
                local desired = CFrame.lookAt(cameraCFrame.Position, target.part.Position)
                local alpha = 1
                if AIM_ASSIST.Smoothness > 0 then
                    alpha = 1 - math.exp(-AIM_ASSIST.Smoothness * math.min(dt, 0.05))
                end
                camera.CFrame = cameraCFrame:Lerp(desired, math.clamp(alpha, 0, 1))
                status = string.format("Target: %s · %.1f°", target.player.DisplayName, math.deg(target.angle))
            end
        end
    end
    if status ~= aimLastStatus then
        aimLastStatus = status
        aimStatus.Text = status
    end
end

connect(auraStatus:GetPropertyChangedSignal("Text"), refreshStatusHud)
connect(botStatus:GetPropertyChangedSignal("Text"), refreshStatusHud)
connect(aimStatus:GetPropertyChangedSignal("Text"), refreshStatusHud)
connect(stage:GetPropertyChangedSignal("Visible"), refreshStatusHud)
connect(auraToggle.Activated, function() setAuraEnabled(not auraEnabled) end)
connect(botToggle.Activated, function() setBotEnabled(not botEnabled) end)
connect(aimToggle.Activated, function() setAimEnabled(not aimEnabled) end)
connect(UIS.WindowFocusReleased, function() windowFocused = false; releaseAuraAttack(); releaseBotAttack() end)
connect(UIS.WindowFocused, function() windowFocused = true end)

connect(RunService.Heartbeat, function(dt)
    local now = os.clock()
    if (auraActiveTool or auraHeldClick) and now >= auraReleaseAt then
        releaseAuraAttack()
    end
    if auraActiveTool and auraActiveTool.Parent ~= player.Character then
        releaseAuraAttack()
    end
    if not auraEnabled then return end
    auraElapsed = auraElapsed + dt
    if auraElapsed < TRIGGER.ScanInterval then return end
    auraElapsed = 0
    if not canRunModule() then
        releaseAuraAttack()
        return
    end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not rootPart or not rootPart:IsA("BasePart") then
        releaseAuraAttack(); auraStatus.Text = "Waiting for your character..."; return
    end
    local tool = findEquippedTool(character)
    local clickInputReady = getClickInput()
    local equippedName = tool and tool.Name or customWeaponLabel(clickInputReady)
    if auraEquippedName ~= equippedName then
        auraEquippedName = equippedName
        refreshStatusHud()
    end
    if tool then
        if not tool.Enabled then auraStatus.Text = "Weapon is on cooldown."; return end
        if tool.RequiresHandle and not tool:FindFirstChild("Handle") then
            auraStatus.Text = "Weapon requires a Handle."; return
        end
    elseif not clickInputReady then
        auraStatus.Text = "No Tool and no mouse input API. Use an executor with mouse1click or VirtualInput."; return
    end
    if humanoid:GetState() ~= Enum.HumanoidStateType.Freefall
        or humanoid.FloorMaterial ~= Enum.Material.Air
        or rootPart.AssemblyLinearVelocity.Y >= -1 then
        auraStatus.Text = "Waiting for falling phase; critical rules depend on the game."; return
    end
    local hit, reason = crosshairTarget(character, TRIGGER.Range, TRIGGER.FriendlyFire)
    if not hit then auraStatus.Text = reason; return end
    local target = hit.target
    auraStatus.Text = "Crosshair: " .. target.DisplayName .. " · falling"
    if now < auraNextAttack or auraActiveTool or auraHeldClick then return end
    auraNextAttack = now + TRIGGER.Interval
    if tool then
        local ok = pcall(function() tool:Activate() end)
        if ok then
            auraActivationCount = auraActivationCount + 1
            auraActiveTool = tool
            auraReleaseAt = now + 0.08
            auraStatus.Text = "Weapon activated on " .. target.DisplayName .. "; damage depends on weapon."
        end
    end
    if not auraActiveTool then
        local click, clickError = pressClickAttack()
        if click then
            auraActivationCount = auraActivationCount + 1
            if click.hold then
                auraHeldClick = click
                auraReleaseAt = now + 0.08
            end
            auraStatus.Text = "LMB attack on " .. target.DisplayName .. " during fall; damage depends on game."
        else
            auraStatus.Text = clickError
        end
    end
end)

connect(RunService.Heartbeat, function(dt)
    local now = os.clock()
    if (botActiveTool or botHeldClick) and now >= botReleaseAt then
        releaseBotAttack()
    end
    if botActiveTool and botActiveTool.Parent ~= player.Character then
        releaseBotAttack()
    end
    if not botEnabled then return end
    botElapsed = botElapsed + dt
    if botElapsed < TRIGGER_BOT.ScanInterval then return end
    botElapsed = 0
    if not canRunModule() then
        releaseBotAttack()
        botCritState = "idle"
        return
    end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not rootPart or not rootPart:IsA("BasePart") then
        releaseBotAttack(); botCritState = "idle"
        botStatus.Text = "Waiting for your character..."; return
    end
    local tool = findEquippedTool(character)
    local clickInputReady = getClickInput()
    local equippedName = tool and tool.Name or customWeaponLabel(clickInputReady)
    if botEquippedName ~= equippedName then
        botEquippedName = equippedName
        refreshStatusHud()
    end
    if tool then
        if not tool.Enabled then botStatus.Text = "Weapon is on cooldown."; return end
        if tool.RequiresHandle and not tool:FindFirstChild("Handle") then
            botStatus.Text = "Weapon requires a Handle."; return
        end
    elseif not clickInputReady then
        releaseBotAttack(); botCritState = "idle"
        botStatus.Text = "No Tool and no mouse input API. Use an executor with mouse1click or VirtualInput."; return
    end
    local hit, reason = crosshairTarget(character, TRIGGER_BOT.Range, TRIGGER_BOT.FriendlyFire)
    if not hit then
        botCritState = "idle"
        botStatus.Text = reason
        return
    end
    local target = hit.target
    local busy = botActiveTool ~= nil or botHeldClick ~= nil
    if not TRIGGER_BOT.AutoCrit then
        if now < botNextAttack or busy then return end
        botStrike(tool, false, target.DisplayName)
        return
    end
    if botCritState == "idle" then
        if now < botNextAttack or busy then return end
        if isFallingPhase(humanoid, rootPart) then
            botStrike(tool, true, target.DisplayName)
            return
        end
        botCritState = "waiting"
        botCritStarted = now
        botNextJump = now + TRIGGER_BOT.JumpRetry
        if not isAirborne(humanoid) then humanoid.Jump = true end
        botStatus.Text = "Jumping for crit on " .. target.DisplayName .. " — waiting for fall."
        return
    end
    if isFallingPhase(humanoid, rootPart) then
        if busy then return end
        botStrike(tool, true, target.DisplayName)
        return
    end
    if now - botCritStarted >= TRIGGER_BOT.JumpTimeout then
        botCritState = "idle"
        botStrike(tool, false, target.DisplayName, "No fall detected — flat strike on ")
        return
    end
    if now >= botNextJump then
        if not isAirborne(humanoid) then humanoid.Jump = true end
        botNextJump = now + TRIGGER_BOT.JumpRetry
    end
end)

pcall(function() RunService:UnbindFromRenderStep(AIM_RENDER_NAME) end)
RunService:BindToRenderStep(AIM_RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, onAimRender)

footer.Text = "NETWORKDLC  /  COMBAT MODULES"
setAuraEnabled(false)
setBotEnabled(false)
setAimEnabled(false)

local function updateEmptyState()
    local query = search.Text:match("^%s*(.-)%s*$"):lower()
    local shown = 0
    for _, module in ipairs(modules) do
        local matches = module.category == selected
            and (query == "" or string.find(module.haystack, query, 1, true) ~= nil)
        module.card.Visible = matches
        if matches then
            module.card.Position = UDim2.fromOffset(0, shown * (MODULE_CARD_HEIGHT + MODULE_GAP))
            shown = shown + 1
        end
    end
    local height = shown * (MODULE_CARD_HEIGHT + MODULE_GAP) - MODULE_GAP
    modulesFrame.CanvasSize = UDim2.fromOffset(0, math.max(height, 0))
    modulesFrame.Visible = shown > 0
    empty.Visible = shown == 0
    countLabel.Text = shown == 1 and "1 module" or (shown .. " modules")
    emptyTitle.Text = query == "" and "No modules yet" or "No results"
    emptyHint.Text = query == "" and "Modules will appear here when added."
        or "No matching modules in this category."
end

local function selectCategory(name)
    selected = name
    pageTitle.Text = name
    pageSubtitle.Text = descriptions[name] or ""
    for category, item in pairs(navigation) do
        local active = category == name
        item.button.BackgroundTransparency = active and 0 or 1
        item.button.BackgroundColor3 = C.selected
        item.icon.TextColor3 = active and C.accent or C.muted
        item.label.TextColor3 = active and C.text or C.dim
        item.arrow.Visible = active
        item.indicator.Visible = active
    end
    updateEmptyState()
end

local function category(name, icon, y)
    local b = make("TextButton", {
        Name = name, Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(194, 36),
        Text = "", BackgroundColor3 = C.selected, BackgroundTransparency = 1,
        BorderSizePixel = 0, AutoButtonColor = false,
    }, sidebar)
    round(b, 7)
    local indicator = make("Frame", {
        Position = UDim2.fromOffset(0, 11), Size = UDim2.fromOffset(2, 14),
        BackgroundColor3 = C.accent, BorderSizePixel = 0, Visible = false,
    }, b)
    round(indicator, 2)
    local iconLabel = text(b, icon, 13, 0, 23, 36, 15, C.muted)
    local nameLabel = text(b, name, 41, 0, 125, 36, 12, C.dim)
    local arrow = text(b, "›", 173, 0, 16, 36, 18, C.dim)
    arrow.Visible = false
    navigation[name] = {button = b, icon = iconLabel, label = nameLabel,
        arrow = arrow, indicator = indicator}
    connect(b.Activated, function() selectCategory(name) end)
    connect(b.MouseEnter, function()
        if selected ~= name then b.BackgroundColor3 = C.hover; b.BackgroundTransparency = 0 end
    end)
    connect(b.MouseLeave, function()
        b.BackgroundColor3 = C.selected
        b.BackgroundTransparency = selected == name and 0 or 1
    end)
end
category("Combat", "⌁", 42)
category("Player", "♙", 82)
category("Render", "✧", 122)
category("World", "◎", 162)
category("Interface", "≡", 202)
category("Misc", "⌘", 242)
text(sidebar, "Other", 18, 294, 180, 22, 10, C.muted)
category("Favorites", "☆", 322)
category("Binds", "⌨", 362)

local function setOpen(open)
    if not alive then return end
    drag = nil
    if not open and UIS:GetFocusedTextBox() == search then search:ReleaseFocus() end
    stage.Visible = open
end
local function fit(recenter)
    if not alive then return end
    local size = stage.AbsoluteSize
    if size.X <= 0 or size.Y <= 0 then return end
    scale.Scale = math.min(1, math.max(0.01, (size.X - 24) / CONFIG.width),
        math.max(0.01, (size.Y - 24) / CONFIG.height))
    if recenter then root.Position = UDim2.fromScale(0.5, 0.5) end
end
local function moveTo(x, y)
    local size = stage.AbsoluteSize
    local halfWidth = CONFIG.width * scale.Scale * 0.5
    local halfHeight = CONFIG.height * scale.Scale * 0.5
    local minX, minY = halfWidth + 8, halfHeight + 8
    local maxX, maxY = math.max(minX, size.X - halfWidth - 8), math.max(minY, size.Y - halfHeight - 8)
    root.Position = UDim2.fromOffset(math.clamp(x, minX, maxX), math.clamp(y, minY, maxY))
end

connect(dragArea.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        local size = stage.AbsoluteSize
        drag = {input = input, start = input.Position,
            x = root.Position.X.Scale * size.X + root.Position.X.Offset,
            y = root.Position.Y.Scale * size.Y + root.Position.Y.Offset}
    end
end)
connect(UIS.InputChanged, function(input)
    if not drag or not stage.Visible then return end
    local mouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
    if (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) or input == drag.input then
        local delta = input.Position - drag.start
        moveTo(drag.x + delta.X, drag.y + delta.Y)
    end
end)
connect(UIS.InputEnded, function(input)
    if drag and input == drag.input then drag = nil end
end)
connect(UIS.WindowFocusReleased, function() drag = nil end)
connect(UIS.InputBegan, function(input, processed)
    if input.KeyCode == CONFIG.toggleKey then
        local focused = UIS:GetFocusedTextBox()
        if not focused or focused == search then setOpen(not stage.Visible) end
    elseif input.KeyCode == Enum.KeyCode.Escape and stage.Visible then
        if UIS:GetFocusedTextBox() == search then
            search:ReleaseFocus()
            search.Text = ""
        elseif not processed then setOpen(false) end
    end
end)
connect(close.Activated, function() setOpen(false) end)
connect(backdrop.Activated, function() setOpen(false) end)
connect(close.MouseEnter, function() close.TextColor3 = C.accent end)
connect(close.MouseLeave, function() close.TextColor3 = C.muted end)
connect(search:GetPropertyChangedSignal("Text"), updateEmptyState)
connect(stage:GetPropertyChangedSignal("AbsoluteSize"), function() drag = nil; fit(true) end)

dispose = function()
    if not alive then return end
    setAuraEnabled(false)
    setBotEnabled(false)
    setAimEnabled(false)
    pcall(function() RunService:UnbindFromRenderStep(AIM_RENDER_NAME) end)
    alive = false
    drag = nil
    for _, connection in ipairs(connections) do connection:Disconnect() end
    connections = {}
    gui:Destroy()
end
connect(disposeEvent.Event, dispose)
connect(gui.Destroying, dispose)
selectCategory(selected)
fit(true)
print("[NetworkDLC] Интерфейс загружен. RightShift — открыть/скрыть. TriggerCrit, TriggerBot и Aim Assist находятся в Combat.")
