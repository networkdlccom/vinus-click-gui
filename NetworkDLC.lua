-- NetworkDLC — GUI и автоматическая активация стандартного Tool.
-- Урон и попадания определяет существующий код оружия вашей игры.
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

-- Только обычный Tool:Activate(); цели и урон в оружие не передаются.
local AURA = {Range = 12, Interval = 0.5, ScanInterval = 0.1, FriendlyFire = false}
local auraEnabled = false
local nextAttack = 0
local scanElapsed = 0
local activeTool = nil
local releaseAt = 0
local auraCard = make("Frame", {
    Name = "KillAura", Position = UDim2.fromOffset(0, 70),
    Size = UDim2.new(1, 0, 0, 158), BackgroundColor3 = C.surface,
    BorderSizePixel = 0, Visible = false,
}, content)
round(auraCard, 10)
border(auraCard)
text(auraCard, "KillAura", 18, 14, 300, 28, 16, C.text, Enum.Font.GothamMedium)
text(auraCard, "Activates equipped Tool near an enemy.", 18, 47, 440, 24, 12, C.dim)
text(auraCard, "Range: 12 studs · Interval: 0.5 s · Team check", 18, 74, 440, 24, 11, C.dim)
local auraStatus = text(auraCard, "Disabled", 18, 105, 440, 36, 11, C.muted)
auraStatus.TextWrapped = true
local auraToggle = make("TextButton", {
    Name = "Toggle", Position = UDim2.new(1, -100, 0, 16),
    Size = UDim2.fromOffset(82, 30), Text = "OFF",
    BackgroundColor3 = C.selected, TextColor3 = C.dim,
    Font = Enum.Font.GothamMedium, TextSize = 12,
    BorderSizePixel = 0, AutoButtonColor = false,
}, auraCard)
round(auraToggle, 7)
local function releaseTool()
    local tool = activeTool
    activeTool = nil
    if tool and tool.Parent then pcall(function() tool:Deactivate() end) end
end
local function setAuraEnabled(enabled)
    auraEnabled = enabled
    if not enabled then releaseTool() end
    auraToggle.Text = enabled and "ON" or "OFF"
    auraToggle.BackgroundColor3 = enabled and C.accent or C.selected
    auraToggle.TextColor3 = enabled and C.background or C.dim
    auraStatus.Text = enabled and "Equip a weapon to begin." or "Disabled"
    ready.Text = enabled and "Auto-attack enabled" or "Auto-attack ready"
end
connect(auraToggle.Activated, function() setAuraEnabled(not auraEnabled) end)
local function livingCharacter(target)
    local character = target.Character
    if not character or not character:IsDescendantOf(workspace) then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if humanoid and humanoid.Health > 0 and rootPart and rootPart:IsA("BasePart") then
        return character, rootPart
    end
end
connect(RunService.Heartbeat, function(dt)
    local now = os.clock()
    if activeTool and (now >= releaseAt or activeTool.Parent ~= player.Character) then
        releaseTool()
    end
    if not auraEnabled then return end
    scanElapsed += dt
    if scanElapsed < AURA.ScanInterval then return end
    scanElapsed = 0
    local character, rootPart = livingCharacter(player)
    if not character then auraStatus.Text = "Waiting for your character..."; return end
    local tool = character:FindFirstChildOfClass("Tool")
    if not tool then auraStatus.Text = "Equip a standard Roblox Tool."; return end
    if not tool.Enabled then auraStatus.Text = "Weapon is on cooldown."; return end
    if tool.RequiresHandle and not tool:FindFirstChild("Handle") then
        auraStatus.Text = "Weapon requires a Handle."; return
    end
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = {character}
    local nearest, nearestDistance = nil, AURA.Range
    for _, target in ipairs(Players:GetPlayers()) do
        if target == player then continue end
        if not AURA.FriendlyFire and not player.Neutral and not target.Neutral
            and player.Team ~= nil and player.Team == target.Team then continue end
        local targetCharacter, targetRoot = livingCharacter(target)
        if not targetCharacter or targetCharacter:FindFirstChildOfClass("ForceField") then continue end
        local offset = targetRoot.Position - rootPart.Position
        local distance = offset.Magnitude
        if distance > nearestDistance then continue end
        local hit = workspace:Raycast(rootPart.Position, offset, rayParams)
        if hit and not hit.Instance:IsDescendantOf(targetCharacter) then continue end
        nearest, nearestDistance = target, distance
    end
    if not nearest then auraStatus.Text = "No visible enemies in range."; return end
    auraStatus.Text = string.format("Nearby: %s · %.1f studs", nearest.DisplayName, nearestDistance)
    if now < nextAttack or activeTool then return end
    nextAttack = now + AURA.Interval
    local ok = pcall(function() tool:Activate() end)
    if ok then
        activeTool = tool
        releaseAt = now + 0.1
    else
        auraStatus.Text = "Tool activation failed. Check weapon implementation."
    end
end)
footer.Text = "NETWORKDLC  /  TOOL AUTO-ATTACK"
setAuraEnabled(false)

local function updateEmptyState()
    local query = search.Text:match("^%s*(.-)%s*$"):lower()
    local matches = selected == "Combat"
        and (query == "" or string.find("killaura auto attack combat", query, 1, true) ~= nil)
    auraCard.Visible = matches
    empty.Visible = not matches
    countLabel.Text = matches and "1 module" or "0 modules"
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
print("[NetworkDLC] Интерфейс загружен. RightShift — открыть/скрыть. KillAura находится в Combat.")
