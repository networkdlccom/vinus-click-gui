-- NetworkDLC — GUI, TriggerCrit, TriggerBot и Aim Assist: Tool или LMB-клик для кастомных оружий.
-- Прыжок ручной; бонус крита и подтверждение урона определяет код оружия игры.
-- Aim Assist: удержание выбранного персонажа, ползунки Smooth и FOV.
-- F6: крит, F7: триггер, F8: аим. Кнопка Bind на карточке меняет клавишу.
-- Input steering: поворот через относительное движение мыши, W обрабатывает контроллер игры.
-- Физика корневой детали не изменяется. Автоматического торможения у цели в этом режиме нет.
-- Дальность выбора = Reach + 2 studs; счётчик означает импульсы, а не подтверждённые попадания.
-- TriggerBot и TriggerCrit: один импульс только в падении + 35 мс; на земле не атакуют.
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
    title = "NetworkDLC", subtitle = "Input Steer v9", width = 900, height = 620,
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
        name = name, category = "Combat", card = card, height = MODULE_CARD_HEIGHT,
        haystack = (name .. " " .. description .. " " .. hint .. " " .. keywords .. " combat"):lower(),
    }
    return card, toggle, status
end

-- Общие проверки целей.
local TARGET_SCAN_LENGTH = 300
local VISUAL_CACHE_INTERVAL = 0.3
local visualCache, visualCacheAt = {}, nil

local function collectBodyParts(node, out, depth)
    if depth > 3 or node:IsA("Accessory") or node:IsA("Tool") then return end
    for _, child in ipairs(node:GetChildren()) do
        if child:IsA("BasePart") then out[#out + 1] = child end
        collectBodyParts(child, out, depth + 1)
    end
end

local function sameName(a, b)
    return type(a) == "string" and type(b) == "string" and a:lower() == b:lower()
end

-- В Killstreak FFA и похожих играх видимая модель игрока может быть клоном
-- (не совпадать с Player.Character). Сопоставляем её с игроком по имени.
local function playerForModelName(model, includeLocal)
    local modelName = model and model.Name
    if type(modelName) ~= "string" then return nil end
    for _, candidate in ipairs(Players:GetPlayers()) do
        if (includeLocal or candidate ~= player)
            and (sameName(candidate.Name, modelName) or sameName(candidate.DisplayName, modelName)) then
            return candidate
        end
    end
end

local function isCharacterModel(model)
    if not model or not model:IsA("Model") then return false end
    if model:FindFirstChildOfClass("Humanoid") then return true end
    local head = model:FindFirstChild("Head")
    local body = model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
    return head ~= nil and body ~= nil
end

local function isOwnCharacterModel(model)
    if not model then return false end
    local actual = player.Character
    if actual and (model == actual or model:IsDescendantOf(actual)) then return true end
    return sameName(player.Name, model.Name) or sameName(player.DisplayName, model.Name)
end

local function playerFromHit(instance)
    while instance and instance ~= workspace do
        if instance:IsA("Model") then
            local target = Players:GetPlayerFromCharacter(instance)
            if target then return target, instance end
            target = playerForModelName(instance, true)
            if target then return target, instance end
            if isCharacterModel(instance) then return nil, instance end
        end
        instance = instance.Parent
    end
end

local function isTeammate(target, friendlyFire)
    if friendlyFire or player.Neutral or target.Neutral then return false end
    if player.Team == nil or target.Team == nil or player.Team ~= target.Team then return false end
    -- FFA-игры иногда сажают всех в одну Team: считаем однокомандниками только при наличии другой команды.
    for _, other in ipairs(Players:GetPlayers()) do
        if other.Team ~= nil and other.Team ~= player.Team then return true end
    end
    return false
end

local function validTargetModel(model)
    if not model or not model:IsA("Model") or not model:IsDescendantOf(workspace) then return end
    if not isCharacterModel(model) then return end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health <= 0 then return end
    local root = model:FindFirstChild("HumanoidRootPart")
    if root and not root:IsA("BasePart") then root = nil end
    if not root then
        local parts = {}
        collectBodyParts(model, parts, 0)
        if #parts == 0 then return end
        root = parts[1]
    end
    return model, humanoid, root
end

local function hasForceField(model, target)
    if model and model:FindFirstChildOfClass("ForceField") then return true end
    local actual = target and target.Character
    return actual ~= nil and actual ~= model and actual:FindFirstChildOfClass("ForceField") ~= nil
end

-- Кэш видимых моделей игроков (клонов) в workspace: обновляем 3-4 раза в секунду.
local function collectVisualModels()
    local now = os.clock()
    if visualCacheAt and now >= visualCacheAt and now - visualCacheAt < VISUAL_CACHE_INTERVAL then
        return visualCache
    end
    visualCacheAt = now
    local lookup = {}
    for _, candidate in ipairs(Players:GetPlayers()) do
        if candidate ~= player and type(candidate.Name) == "string" then
            lookup[candidate.Name:lower()] = candidate
        end
    end
    local ownCharacter = player.Character
    local found = {}
    local function visit(node, depth)
        if depth > 4 then return end
        for _, child in ipairs(node:GetChildren()) do
            if child:IsA("Model") then
                if child ~= ownCharacter and not isOwnCharacterModel(child) then
                    local owner = lookup[tostring(child.Name):lower()]
                    if owner then
                        found[#found + 1] = { player = owner, model = child }
                    elseif isCharacterModel(child) then
                        found[#found + 1] = { player = nil, model = child }
                    else
                        visit(child, depth + 1)
                    end
                end
            elseif child:IsA("Folder") or child:IsA("Actor") then
                visit(child, depth + 1)
            end
        end
    end
    visit(workspace, 0)
    visualCache = found
    return found
end

-- Все доступные модели-цели: Player.Character, клоны игроков и любые персонажи/боты с Humanoid.
local function targetCandidates()
    local list, seen = {}, {}
    local function add(target, model)
        if not model or seen[model] or target == player or isOwnCharacterModel(model) then return end
        local character, humanoid, root = validTargetModel(model)
        if not character then return end
        seen[model] = true
        local display = target and ((type(target.DisplayName) == "string" and target.DisplayName ~= "" and target.DisplayName)
            or target.Name) or character.Name
        list[#list + 1] = {
            player = target, character = character, humanoid = humanoid, root = root,
            display = display,
        }
    end
    for _, candidate in ipairs(Players:GetPlayers()) do
        add(candidate, candidate.Character)
    end
    for _, visual in ipairs(collectVisualModels()) do
        add(visual.player, visual.model)
    end
    return list
end

local function candidateExclusions(candidate, candidates, localCharacter, camera)
    local list = {localCharacter, camera}
    local seen = {[localCharacter] = true, [camera] = true}
    local function add(instance)
        if instance and not seen[instance] then
            seen[instance] = true
            list[#list + 1] = instance
        end
    end
    add(candidate.character)
    if candidate.player then add(candidate.player.Character) end
    for _, other in ipairs(candidates) do
        if candidate.player and other ~= candidate and other.player == candidate.player then
            add(other.character)
        end
    end
    return list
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

local function isBodyHit(part, character)
    local node = part
    while node and node ~= character do
        if node:IsA("Accessory") or node:IsA("Tool") then return false end
        node = node.Parent
    end
    return node == character
end
local function bodyRayDistance(part, origin, direction)
    local cf = part.CFrame
    local localOrigin = cf and cf:PointToObjectSpace(origin) or origin - part.Position
    local localDirection = cf and cf:VectorToObjectSpace(direction) or direction
    local half = part.Size * 0.5
    local near, far = 0, TARGET_SCAN_LENGTH
    for _, axis in ipairs({"X", "Y", "Z"}) do
        local o, d, h = localOrigin[axis], localDirection[axis], half[axis]
        if math.abs(d) < 0.000001 then
            if o < -h or o > h then return nil end
        else
            local first, last = (-h - o) / d, (h - o) / d
            if first > last then first, last = last, first end
            near, far = math.max(near, first), math.min(far, last)
            if near > far then return nil end
        end
    end
    return near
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
    local target, targetModel = nil, nil
    if result then target, targetModel = playerFromHit(result.Instance) end
    if target == player or (targetModel and isOwnCharacterModel(targetModel)) then
        return nil, "Crosshair is on your own character."
    end
    if targetModel then
        local display = target and ((type(target.DisplayName) == "string" and target.DisplayName ~= "" and target.DisplayName)
            or target.Name) or targetModel.Name
        if target and isTeammate(target, friendlyFire) then
            local team = target.Team and tostring(target.Team.Name or target.Team) or "?"
            return nil, "Teammate under crosshair. Team: " .. team
        end
        local targetCharacter, targetHumanoid, targetRoot = validTargetModel(targetModel)
        if not targetCharacter then return nil, "Target is not available." end
        if not isBodyHit(result.Instance, targetCharacter) then
            return nil, "Crosshair is on equipment/accessory, not the body."
        end
        if hasForceField(targetCharacter, target) then
            return nil, "Target has spawn protection."
        end
        if (result.Position - origin).Magnitude > maxRange then
            return nil, string.format("Out of reach: %.1f / %.1f studs", (result.Position - origin).Magnitude, maxRange)
        end
        local excluded, seen = {localCharacter, camera, targetCharacter}, {}
        for _, item in ipairs(excluded) do seen[item] = true end
        local actual = target and target.Character
        if actual and not seen[actual] then
            seen[actual] = true
            excluded[#excluded + 1] = actual
        end
        local obstruction = workspace:Raycast(attackOrigin, result.Position - attackOrigin, rayParams(excluded))
        if obstruction then
            return nil, "Target is blocked by an obstacle: " .. describeHit(obstruction.Instance) .. "."
        end
        return { result = result, target = target, display = display, character = targetCharacter,
            humanoid = targetHumanoid, root = targetRoot, position = result.Position, mode = "ray" }
    end

    -- Intersect actual body boxes. Do not attack an empty gap beside a character.
    local candidates = targetCandidates()
    local best, bestDepth, blockedDesc = nil, math.huge, nil
    for _, candidate in ipairs(candidates) do
        local teammate = candidate.player and isTeammate(candidate.player, friendlyFire) or false
        if not teammate and not hasForceField(candidate.character, candidate.player) then
            local excluded = candidateExclusions(candidate, candidates, localCharacter, camera)
            local parts = {}
            collectBodyParts(candidate.character, parts, 0)
            for _, part in ipairs(parts) do
                local depth = bodyRayDistance(part, origin, look)
                if depth and depth > 0.05 and depth <= maxRange and depth < bestDepth then
                    local point = origin + look * depth
                    local obstruction = workspace:Raycast(origin, point - origin, rayParams(excluded))
                    if obstruction then
                        blockedDesc = blockedDesc or describeHit(obstruction.Instance)
                    else
                        bestDepth = depth
                        best = {target = candidate.player, display = candidate.display,
                            character = candidate.character, humanoid = candidate.humanoid,
                            root = candidate.root, position = point, mode = "body ray"}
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
    if not input then return nil, "Mouse input is unavailable in this environment." end
    local pressed, pressError = pcall(input.press)
    -- Always release in the same callback, even if the press threw an error.
    local released, releaseError = true, nil
    if input.hold then released, releaseError = pcall(input.release) end
    if not pressed then return nil, "Mouse press failed: " .. tostring(pressError) end
    if not released then return nil, "Mouse release failed: " .. tostring(releaseError) end
    return {name = input.name, hold = false}
end
local function pulseTool(tool)
    local activated, activateError = pcall(function() tool:Activate() end)
    local released, releaseError = pcall(function() tool:Deactivate() end)
    if not activated then return false, tostring(activateError) end
    if not released then return false, tostring(releaseError) end
    return true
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
    "Shared reach setting · Cooldown 0.5 s · Fall + 35 ms · One pulse",
    "triggercrit critical crosshair falling custom weapon lmb click killstreak")

local botCard, botToggle, botStatus = createModuleCard("TriggerBot",
    "One attack pulse on the crosshair target only while falling after a jump.",
    "Fall + 35 ms · Cooldown 0.5 s · Reach is adjustable below",
    "triggerbot trigger bot auto attack aim crit critical jump fall custom weapon hotbar lmb click killstreak")

local aimCard, aimToggle, aimStatus = createModuleCard("Aim Assist",
    "Input steering sends mouse motion so the game uses the same heading for camera and W.",
    "Native WASD · Relative mouse backend required · Acquire range = Reach + 2",
    "aimbot aim assist camera fov smooth target")

local TRIGGER = {Range = 8, Interval = 0.5, ScanInterval = 0.02, FriendlyFire = false}
local TRIGGER_BOT = {
    Range = 8, Interval = 0.18, ScanInterval = 0.02, FriendlyFire = false,
    FallSpeed = 1, FallDelay = 0.035, Pulse = 0.025, Cooldown = 0.5,
}
local AIM_ASSIST = {
    FOV = 65, Range = 300, Smoothness = 40, Part = "UpperTorso",
    ApproachMargin = 2,
    LostSightGrace = 0.2,
    MaxTurnSpeed = 360, ManualPause = 0.2, MouseThreshold = 1.5,
    PauseWhileMoving = false, MovementResumeDelay = 0.15,
    TargetMove = true, StopDistance = 2.5,
    MouseRadiansPerPixel = 0.0025, MaxMousePixels = 80,
    FriendlyFire = false, WallCheck = true,
}
local AIM_RENDER_NAME = "NetworkDLCAimAssist"
local MOVE_RENDER_NAME = "NetworkDLCTargetMove"

local auraEnabled, auraElapsed, auraNextAttack = false, 0, 0
local auraActiveTool, auraHeldClick, auraReleaseAt = nil, nil, 0
local auraActivationCount, auraEquippedName = 0, "none"
local botEnabled, botElapsed, botNextAttack = false, 0, 0
local botActiveTool, botHeldClick, botReleaseAt = nil, nil, 0
local botStrikes, botCritStrikes, botEquippedName = 0, 0, "none"
local aimLockCharacter, aimLockPlayer, aimBlockedSince
local aimLastDirection, aimOutputCharacter
local aimVisibleTarget
local drivenHumanoid, drivenRoot
local releaseTargetMovement
local targetMoveStatus = "Input steering: waiting for a supported mouse input API."
local lastAttackText = "Last pulse: none (pulses are not confirmed hits)."
local aimResumeAt = 0
local aimManualUntil = 0
local aimMoveKeys = {}
local aimRmbHeld = false
local fallAttackSpent = false
local motion = {falling = false, reset = true, source = "waiting", vy = 0}
local motionText = "Motion: waiting for sample"
local fallingSince
local attackReadyAt = 0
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
        lines[#lines + 1] = string.format("TriggerBot | Weapon: %s | Fall attempts: %d / %d", botEquippedName, botCritStrikes, botStrikes)
        lines[#lines + 1] = botStatus.Text
    end
    if aimEnabled then
        active = active + 1
        lines[#lines + 1] = "AimAssist | " .. aimStatus.Text
        if AIM_ASSIST.TargetMove then lines[#lines + 1] = targetMoveStatus end
    end
    if active > 0 then
        lines[#lines + 1] = motionText
        lines[#lines + 1] = lastAttackText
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
    if enabled then
        releaseAuraAttack()
        botNextAttack, botElapsed = 0, 0
    end
    if not enabled then
        releaseBotAttack()
    end
    paintToggle(botToggle, enabled)
    botStatus.Text = enabled and "Close menu, hold a weapon and aim at a target. Tool or custom LMB." or "Disabled"
    refreshStatusHud()
end
-- Custom movement may leave Humanoid.FloorMaterial and assembly velocity unchanged.
-- Prefer physical velocity, then measured root displacement. A camera fallback is
-- armed only by a real jump request, a visible rise, and a stationary proxy root.
local function beginMotionJump()
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local camera = workspace.CurrentCamera
    if not root or not camera then return end
    motion.jumpAt = os.clock()
    motion.jumpRoot = root
    motion.baseRootY = root.Position.Y
    motion.baseCameraY = camera.CFrame.Position.Y
    motion.rootRise, motion.cameraRise, motion.rootTravel = 0, 0, 0
    motion.cameraDescent = 0
end
local function updateVerticalMotion(now, humanoid, root)
    motion.reset, motion.falling = false, false
    if not humanoid or humanoid.Health <= 0 or not root then
        motion.root, motion.time, motion.jumpAt = nil, nil, nil
        motion.reset, motion.source, motion.vy = true, "no character", 0
        return
    end
    local camera = workspace.CurrentCamera
    local rootY = root.Position.Y
    local cameraY = camera and camera.CFrame.Position.Y
    local sampleDt = motion.time and now - motion.time or 0
    local sameRoot = motion.root == root
    local measuredVy, cameraVy = 0, 0
    if sameRoot and sampleDt > 0 and sampleDt <= 0.15 then
        measuredVy = (rootY - motion.rootY) / sampleDt
        if cameraY and motion.cameraY then cameraVy = (cameraY - motion.cameraY) / sampleDt end
    end
    if not sameRoot and motion.root ~= nil then motion.jumpAt = nil end
    motion.root, motion.rootY, motion.cameraY, motion.time = root, rootY, cameraY, now
    local physicsVy = root.AssemblyLinearVelocity.Y
    local airborne = humanoid.FloorMaterial == Enum.Material.Air
    local jumpActive = motion.jumpAt and motion.jumpRoot == root and now - motion.jumpAt <= 2.5
    if jumpActive then
        motion.rootRise = math.max(motion.rootRise, rootY - motion.baseRootY)
        motion.rootTravel = math.max(motion.rootTravel, math.abs(rootY - motion.baseRootY))
        if cameraY then motion.cameraRise = math.max(motion.cameraRise, cameraY - motion.baseCameraY) end
    end
    local minSpeed = TRIGGER_BOT.FallSpeed
    motion.source, motion.vy = "ground/ascending", physicsVy
    if airborne and physicsVy <= -minSpeed then
        motion.falling, motion.source, motion.vy = true, "physics", physicsVy
    elseif measuredVy <= -minSpeed and (airborne or (jumpActive and motion.rootRise >= 0.3)) then
        motion.falling, motion.source, motion.vy = true, "root displacement", measuredVy
    elseif jumpActive and motion.rootTravel < 0.15 and motion.cameraRise >= 0.6 and cameraY
        and cameraY > motion.baseCameraY + 0.1 then
        if cameraVy <= -minSpeed then
            motion.cameraDescent = motion.cameraDescent + sampleDt
        else
            motion.cameraDescent = 0
        end
        -- Two short samples of downward eye motion reject a single camera shake.
        motion.falling = motion.cameraDescent >= 0.015
        motion.source, motion.vy = "jump camera (proxy root)", cameraVy
    end
    if jumpActive then
        local rootLanded = motion.rootRise >= 0.3 and rootY <= motion.baseRootY + 0.1
        local cameraLanded = motion.rootTravel < 0.15 and motion.cameraRise >= 0.6
            and cameraY and cameraY <= motion.baseCameraY + 0.1
        if rootLanded or cameraLanded then
            motion.jumpAt, motion.falling, motion.reset = nil, false, true
            motion.source = "landed"
        end
    elseif not airborne or physicsVy > 0 or measuredVy > minSpeed then
        motion.reset = true
    end
    if not sameRoot then motion.reset = true end
    motionText = string.format("Motion: %s | measured Y: %.1f | physics Y: %.1f | floor: %s",
        motion.source, motion.vy, physicsVy, tostring(humanoid.FloorMaterial))
    if not motion.hudAt or now - motion.hudAt >= 0.1 then
        motion.hudAt = now
        refreshStatusHud()
    end
end
local function isFallingPhase(humanoid, rootPart)
    return motion.root == rootPart and motion.falling
end
local function botStrike(tool, critical, targetName, flatPrefix)
    local now = os.clock()
    botNextAttack = now + TRIGGER_BOT.Interval
    if tool then
        local ok, attackError = pulseTool(tool)
        if not ok then
            botStatus.Text = "Tool pulse failed: " .. attackError
            return
        end
    else
        local click, clickError = pressClickAttack()
        if not click then
            botStatus.Text = clickError
            return
        end
    end
    attackReadyAt = now + TRIGGER_BOT.Cooldown
    botStrikes = botStrikes + 1
    if critical then
        botCritStrikes = botCritStrikes + 1
        botStatus.Text = "Attack during fall on " .. targetName .. "; critical damage depends on game."
    else
        botStatus.Text = (flatPrefix or "Strike on ") .. targetName .. "."
    end
    refreshStatusHud()
end

-- Aim Assist: плавное наведение камеры на ближайшую цель в конусе FOV.
local function setAimEnabled(enabled)
    aimEnabled = enabled
    if not enabled and releaseTargetMovement then releaseTargetMovement() end
    aimManualUntil, aimResumeAt = 0, 0
    aimLockCharacter, aimLockPlayer, aimBlockedSince = nil, nil, nil
    aimLastDirection, aimOutputCharacter = nil, nil
    paintToggle(aimToggle, enabled)
    aimLastStatus = enabled and "Searching for a target..." or "Disabled"
    aimStatus.Text = aimLastStatus
    refreshStatusHud()
end
local function aimTargetPart(character)
    local preferred = character:FindFirstChild(AIM_ASSIST.Part)
    if preferred and preferred:IsA("BasePart") then return preferred end
    for _, partName in ipairs({"UpperTorso", "Torso", "HumanoidRootPart", "Head"}) do
        local part = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") then return part end
    end
end
local function findAimTarget(camera, localCharacter)
    local origin, look = camera.CFrame.Position, camera.CFrame.LookVector
    local cosLimit = math.cos(math.rad(AIM_ASSIST.FOV))
    local candidates = targetCandidates()
    local now = os.clock()
    local function inspect(candidate, requireFov)
        if candidate.player and isTeammate(candidate.player, AIM_ASSIST.FriendlyFire) then return nil end
        if hasForceField(candidate.character, candidate.player) then return nil end
        local part = aimTargetPart(candidate.character)
        if not part then return nil end
        local offset = part.Position - origin
        local distance = offset.Magnitude
        local combatRange = math.min(AIM_ASSIST.Range, TRIGGER_BOT.Range + AIM_ASSIST.ApproachMargin)
        if distance <= 0.05 or distance > combatRange then return nil end
        local dot = look:Dot(offset / distance)
        if requireFov and dot < cosLimit then return nil end
        if AIM_ASSIST.WallCheck then
            local params = rayParams(candidateExclusions(candidate, candidates, localCharacter, camera))
            if workspace:Raycast(origin, offset, params) then return nil, "blocked" end
        end
        return {player = candidate.player, character = candidate.character,
            part = part, distance = distance, display = candidate.display}
    end
    -- Keep the exact model while it exists; a closer passerby cannot steal the lock.
    for _, candidate in ipairs(candidates) do
        if candidate.character == aimLockCharacter then
            local target, reason = inspect(candidate, false)
            if target then aimBlockedSince = nil; return target end
            if reason == "blocked" then
                aimBlockedSince = aimBlockedSince or now
                if now - aimBlockedSince < AIM_ASSIST.LostSightGrace then return nil end
            end
            break
        end
    end
    local best, bestDistance = nil, math.huge
    -- When a visual clone is replaced, prefer the same player's new valid model.
    if aimLockPlayer then
        for _, candidate in ipairs(candidates) do
            if candidate.player == aimLockPlayer then
                local target = inspect(candidate, false)
                if target and target.distance < bestDistance then bestDistance, best = target.distance, target end
            end
        end
    end
    if not best then
        for _, candidate in ipairs(candidates) do
            local target = inspect(candidate, true)
            if target and target.distance < bestDistance then bestDistance, best = target.distance, target end
        end
    end
    local newCharacter = best and best.character or nil
    if newCharacter ~= aimLockCharacter then aimLastDirection, aimOutputCharacter = nil, nil end
    aimLockCharacter, aimLockPlayer = newCharacter, best and best.player or nil
    aimBlockedSince = nil
    return best
end
local function targetKeyDown(code)
    if aimMoveKeys[code] then return true end
    local ok, held = pcall(function() return UIS:IsKeyDown(code) end)
    return ok and held == true
end
local function targetMoveRequested()
    if not AIM_ASSIST.TargetMove then return false end
    if not (targetKeyDown(Enum.KeyCode.W) or targetKeyDown(Enum.KeyCode.A)
        or targetKeyDown(Enum.KeyCode.S) or targetKeyDown(Enum.KeyCode.D)) then return false end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return root ~= nil and not root.Anchored
end
local function aimMovementActive(humanoid)
    if next(aimMoveKeys) ~= nil then return true end
    local moveDirection = humanoid.MoveDirection
    if moveDirection and moveDirection.Magnitude > 0.05 then return true end
    -- Poll current keys as well: movement may have started before the menu closed
    -- or before this script received InputBegan from the game's input handler.
    for _, code in ipairs({Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
        Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right}) do
        local ok, held = pcall(function() return UIS:IsKeyDown(code) end)
        if ok and held then return true end
    end
    return false
end
local mouseSteer = {yawGain = AIM_ASSIST.MouseRadiansPerPixel, pitchGain = AIM_ASSIST.MouseRadiansPerPixel,
    remainderX = 0, remainderY = 0}
local function normalizeAngle(angle)
    return (angle + math.pi) % (2 * math.pi) - math.pi
end
local function viewAngles(direction)
    return math.atan2(direction.X, -direction.Z), math.asin(math.clamp(direction.Y, -1, 1))
end
local function getMouseSteeringInput()
    if mouseSteer.input then return mouseSteer.input end
    local now = os.clock()
    if mouseSteer.checkedAt and now - mouseSteer.checkedAt < 1 then return nil end
    mouseSteer.checkedAt = now
    local ok, virtual = pcall(function() return UIS:CreateVirtualInput() end)
    if ok and virtual then
        local methodOk, method = pcall(function() return virtual.SendMouseDelta end)
        if methodOk and type(method) == "function" then
            mouseSteer.input = {name = "VirtualInput.SendMouseDelta",
                send = function(x, y) virtual:SendMouseDelta(Vector2.new(x, y)) end}
            return mouseSteer.input
        end
    end
    local relativeOk, relative = pcall(function() return mousemoverel end)
    if relativeOk and type(relative) == "function" then
        mouseSteer.input = {name = "relative mouse", send = relative}
        return mouseSteer.input
    end
    return nil
end
local function resetMouseSteering()
    mouseSteer.lastSent, mouseSteer.turnSign = nil, nil
    mouseSteer.remainderX, mouseSteer.remainderY = 0, 0
end
local function steerUsingMouse(camera, target, dt)
    local input = getMouseSteeringInput()
    if not input then return false, "No supported relative mouse input API; steering is inactive." end
    if UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCurrentPosition then
        resetMouseSteering()
        return false, "Input steering: mouse must be locked in first-person view."
    end
    local now = os.clock()
    local yaw, pitch = viewAngles(camera.CFrame.LookVector)
    local last = mouseSteer.lastSent
    if last and now - last.time > 0 and now - last.time < 0.15 then
        local function learn(current, change, pixels)
            if math.abs(pixels) < 2 then return current end
            local ratio = change / pixels
            if ratio > 0.00015 and ratio < 0.02 then return current * 0.85 + ratio * 0.15 end
            return current
        end
        mouseSteer.yawGain = learn(mouseSteer.yawGain, normalizeAngle(yaw - last.yaw), last.x)
        mouseSteer.pitchGain = learn(mouseSteer.pitchGain, last.pitch - pitch, last.y)
    end
    local direction = (target.part.Position - camera.CFrame.Position).Unit
    local desiredYaw, desiredPitch = viewAngles(direction)
    local yawError, pitchError = normalizeAngle(desiredYaw - yaw), pitch - desiredPitch
    -- Keep one turning direction near 180 degrees rather than flip each frame.
    if math.abs(yawError) > math.rad(150) then
        mouseSteer.turnSign = mouseSteer.turnSign or (yawError >= 0 and 1 or -1)
        yawError = math.abs(yawError) * mouseSteer.turnSign
    else
        mouseSteer.turnSign = nil
    end
    local alpha = AIM_ASSIST.Smoothness <= 0 and 1
        or 1 - math.exp(-(60 / (1 + AIM_ASSIST.Smoothness / 10)) * math.min(dt, 0.05))
    local limit = math.rad(AIM_ASSIST.MaxTurnSpeed) * math.min(dt, 0.05)
    local dx = math.clamp(yawError * alpha, -limit, limit) / mouseSteer.yawGain
    local dy = math.clamp(pitchError * alpha, -limit, limit) / mouseSteer.pitchGain
    if math.abs(yawError) < 0.0015 then dx = 0; mouseSteer.remainderX = 0 end
    if math.abs(pitchError) < 0.0015 then dy = 0; mouseSteer.remainderY = 0 end
    dx = math.clamp(dx + mouseSteer.remainderX, -AIM_ASSIST.MaxMousePixels, AIM_ASSIST.MaxMousePixels)
    dy = math.clamp(dy + mouseSteer.remainderY, -AIM_ASSIST.MaxMousePixels, AIM_ASSIST.MaxMousePixels)
    local x, y = math.floor(dx + 0.5), math.floor(dy + 0.5)
    mouseSteer.remainderX, mouseSteer.remainderY = dx - x, dy - y
    if x == 0 and y == 0 then mouseSteer.lastSent = nil; return true, input.name end
    local sent, inputError = pcall(input.send, x, y)
    if not sent then
        resetMouseSteering()
        return false, "Mouse steering failed: " .. tostring(inputError)
    end
    mouseSteer.lastSent = {time = now, yaw = yaw, pitch = pitch, x = x, y = y}
    return true, input.name
end
local function onAimRender(dt)
    aimVisibleTarget = nil
    if not aimEnabled then return end
    local status
    if not canRunModule() then
        status = "Paused."
        aimLastDirection, aimOutputCharacter = nil, nil
        resetMouseSteering()
    else
        status = string.format("No nearby enemy: acquire range %.1f studs", TRIGGER_BOT.Range + AIM_ASSIST.ApproachMargin)
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local camera = workspace.CurrentCamera
        if not humanoid or humanoid.Health <= 0 then
            status = "Waiting for your character..."
        elseif camera then
            local target = findAimTarget(camera, character)
            if target then
                aimVisibleTarget = target
                if AIM_ASSIST.TargetMove then
                    local ok, detail = steerUsingMouse(camera, target, dt)
                    if ok then
                        status = string.format("Input lock: %s | %.1f studs | Smooth %d", target.display, target.distance, AIM_ASSIST.Smoothness)
                        targetMoveStatus = "Input steering: " .. detail .. "; W remains native to the game."
                    else
                        status, targetMoveStatus = detail, detail
                    end
                    if status ~= aimLastStatus then aimLastStatus = status; aimStatus.Text = status end
                    return
                end
                local position = camera.CFrame.Position
                local base = camera.CFrame
                if aimLastDirection and aimOutputCharacter == target.character then
                    base = CFrame.lookAt(position, position + aimLastDirection)
                end
                local desired = CFrame.lookAt(position, target.part.Position)
                local angle = math.acos(math.clamp(base.LookVector:Dot(desired.LookVector), -1, 1))
                local alpha = 1
                if AIM_ASSIST.Smoothness > 0 then
                    local rate = 60 / (1 + AIM_ASSIST.Smoothness / 10)
                    alpha = 1 - math.exp(-rate * math.min(dt, 0.05))
                    if angle > 0.0001 then
                        alpha = math.min(alpha, math.rad(AIM_ASSIST.MaxTurnSpeed) * math.min(dt, 0.05) / angle)
                    end
                end
                local output = base:Lerp(desired, math.clamp(alpha, 0, 1))
                camera.CFrame = output
                aimLastDirection, aimOutputCharacter = output.LookVector, target.character
                status = string.format("Lock: %s | %.1f studs | Smooth %d", target.display, target.distance, AIM_ASSIST.Smoothness)
            end
        end
    end
    if status ~= aimLastStatus then
        aimLastStatus = status
        aimStatus.Text = status
    end
end

releaseTargetMovement = function()
    drivenHumanoid, drivenRoot = nil, nil
    resetMouseSteering()
end
local function onTargetMoveRender()
    if not aimEnabled or not canRunModule() or not AIM_ASSIST.TargetMove then
        resetMouseSteering()
    end
end

connect(auraStatus:GetPropertyChangedSignal("Text"), refreshStatusHud)
connect(botStatus:GetPropertyChangedSignal("Text"), refreshStatusHud)
connect(aimStatus:GetPropertyChangedSignal("Text"), refreshStatusHud)
connect(stage:GetPropertyChangedSignal("Visible"), refreshStatusHud)
connect(auraToggle.Activated, function() setAuraEnabled(not auraEnabled) end)
connect(botToggle.Activated, function() setBotEnabled(not botEnabled) end)
connect(aimToggle.Activated, function() setAimEnabled(not aimEnabled) end)
connect(UIS.WindowFocusReleased, function()
    windowFocused = false
    aimMoveKeys, aimRmbHeld = {}, false
    releaseTargetMovement()
    releaseAuraAttack()
    releaseBotAttack()
end)
connect(UIS.WindowFocused, function() windowFocused = true end)
local function isMovementKey(key)
    return key == Enum.KeyCode.W or key == Enum.KeyCode.A or key == Enum.KeyCode.S
        or key == Enum.KeyCode.D or key == Enum.KeyCode.Up or key == Enum.KeyCode.Down
        or key == Enum.KeyCode.Left or key == Enum.KeyCode.Right
end
connect(UIS.InputBegan, function(input, processed)
    if input.KeyCode == Enum.KeyCode.Space and windowFocused and not stage.Visible and not UIS:GetFocusedTextBox() then
        beginMotionJump()
    end
    if not processed and not stage.Visible and not UIS:GetFocusedTextBox() then
        if isMovementKey(input.KeyCode) then aimMoveKeys[input.KeyCode] = true end
        if input.UserInputType == Enum.UserInputType.MouseButton2 then aimRmbHeld = true end
    end
end)
connect(UIS.InputEnded, function(input)
    if input.KeyCode then aimMoveKeys[input.KeyCode] = nil end

    if input.UserInputType == Enum.UserInputType.MouseButton2 then aimRmbHeld = false end
end)
connect(UIS.InputChanged, function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement and not stage.Visible then
        local delta = input.Delta
        if delta and (math.abs(delta.X) + math.abs(delta.Y)) >= AIM_ASSIST.MouseThreshold then
            aimManualUntil = os.clock() + AIM_ASSIST.ManualPause
        end
    end
end)

local function attackMatchesLock(hit)
    if not aimEnabled or not aimLockCharacter then return true end
    return hit.character == aimLockCharacter or (aimLockPlayer ~= nil and hit.target == aimLockPlayer)
end
local function recordAttackDistance(hit)
    local camera = workspace.CurrentCamera
    if camera then
        lastAttackText = string.format("Last pulse: %.1f studs | damage NOT confirmed", (hit.position - camera.CFrame.Position).Magnitude)
        refreshStatusHud()
    end
end
connect(RunService.Heartbeat, function(dt)
    local now = os.clock()
    if (auraActiveTool or auraHeldClick) and now >= auraReleaseAt then
        releaseAuraAttack()
    end
    if auraActiveTool and auraActiveTool.Parent ~= player.Character then
        releaseAuraAttack()
    end
    local fallingCharacter = player.Character
    local fallingHumanoid = fallingCharacter and fallingCharacter:FindFirstChildOfClass("Humanoid")
    local fallingRoot = fallingCharacter and fallingCharacter:FindFirstChild("HumanoidRootPart")
    updateVerticalMotion(now, fallingHumanoid, fallingRoot)
    if motion.reset then fallAttackSpent = false end
    local fallingNow = fallingHumanoid and fallingHumanoid.Health > 0 and fallingRoot
        and isFallingPhase(fallingHumanoid, fallingRoot)
    if fallingNow then
        fallingSince = fallingSince or now
    else
        fallingSince = nil
        if auraEnabled then releaseAuraAttack() end
        if botEnabled then releaseBotAttack() end
    end
    if not auraEnabled then return end
    if botEnabled then
        releaseAuraAttack()
        auraStatus.Text = "Falling-only mode active in TriggerBot. Jump manually; one attempt per fall."
        return
    end
    auraElapsed = auraElapsed + dt
    if auraElapsed < TRIGGER.ScanInterval then return end
    auraElapsed = 0
    if not canRunModule() then
        releaseAuraAttack()
        auraStatus.Text = "Paused."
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
    if not isFallingPhase(humanoid, rootPart) then
        auraStatus.Text = "Waiting for falling phase; critical rules depend on the game."; return
    end
    local hit, reason = crosshairTarget(character, TRIGGER.Range, TRIGGER.FriendlyFire)
    if not hit then auraStatus.Text = reason; return end
    if not attackMatchesLock(hit) then auraStatus.Text = "Crosshair is not on the locked target."; return end
    local target = hit.target
    local targetName = hit.display or (target and (target.DisplayName or target.Name)) or hit.character.Name
    auraStatus.Text = "Crosshair: " .. targetName .. " · falling"
    if not fallingSince or now - fallingSince < TRIGGER_BOT.FallDelay then
        auraStatus.Text = "Falling: waiting 35 ms before attack."
        return
    end
    if fallAttackSpent or now < attackReadyAt or now < auraNextAttack or auraActiveTool or auraHeldClick then return end
    local ok, attackError
    if tool then
        ok, attackError = pulseTool(tool)
    else
        local click
        click, attackError = pressClickAttack()
        ok = click ~= nil
    end
    if not ok then
        auraStatus.Text = "Attack failed: " .. tostring(attackError)
        return
    end
    auraNextAttack = now + TRIGGER.Interval
    fallAttackSpent = true
    attackReadyAt = now + TRIGGER_BOT.Cooldown
    auraActivationCount = auraActivationCount + 1
    recordAttackDistance(hit)
    auraStatus.Text = "Single falling pulse on " .. targetName .. "; damage depends on game."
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
        botStatus.Text = "Paused."
        return
    end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not rootPart or not rootPart:IsA("BasePart") then
        releaseBotAttack()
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
        releaseBotAttack()
        botStatus.Text = "No Tool and no mouse input API. Use an executor with mouse1click or VirtualInput."; return
    end
    local hit, reason = crosshairTarget(character, TRIGGER_BOT.Range, TRIGGER_BOT.FriendlyFire)
    if not hit then
        botStatus.Text = reason
        return
    end
    if not attackMatchesLock(hit) then botStatus.Text = "Crosshair is not on the locked target."; return end
    local target = hit.target
    local targetName = hit.display or (target and (target.DisplayName or target.Name)) or hit.character.Name
    local busy = botActiveTool ~= nil or botHeldClick ~= nil
    if now < attackReadyAt or now < botNextAttack or busy then return end
    local falling = isFallingPhase(humanoid, rootPart)
    do
        if not falling then
            botStatus.Text = "Waiting for downward movement after jump (no ground attacks)."
            return
        end
        if not fallingSince or now - fallingSince < TRIGGER_BOT.FallDelay then
            botStatus.Text = "Falling: waiting 35 ms before attack."
            return
        end
        if fallAttackSpent then
            botStatus.Text = "Crit attempted this fall; waiting for next jump."
            return
        end
    end
    local before = botStrikes
    botStrike(tool, falling, targetName)
    if botStrikes > before then
        if falling then fallAttackSpent = true end
        recordAttackDistance(hit)
    end
end)

pcall(function() RunService:UnbindFromRenderStep(AIM_RENDER_NAME) end)
RunService:BindToRenderStep(AIM_RENDER_NAME, Enum.RenderPriority.Last.Value + 1, onAimRender)
pcall(function() RunService:UnbindFromRenderStep(MOVE_RENDER_NAME) end)
RunService:BindToRenderStep(MOVE_RENDER_NAME, Enum.RenderPriority.Last.Value + 2, onTargetMoveRender)

footer.Text = "NETWORKDLC  /  COMBAT MODULES"
setAuraEnabled(false)
setBotEnabled(false)
setAimEnabled(false)

local moduleBindings = {}
local pendingBinding
local function keyName(key)
    return key and tostring(key):match("[^.]+$") or "None"
end
local function paintBinding(binding)
    binding.button.Text = pendingBinding == binding and "Key...?" or keyName(binding.key)
end
local function addBinding(card, defaultKey, toggle, enabled)
    local button = make("TextButton", {
        Name = "Bind", Position = UDim2.new(1, -174, 0, 11),
        Size = UDim2.fromOffset(66, 28), BackgroundColor3 = C.selected,
        BorderSizePixel = 0, TextColor3 = C.dim, TextSize = 11,
        Font = Enum.Font.GothamMedium, AutoButtonColor = false,
    }, card)
    round(button, 7)
    local binding = {key = defaultKey, button = button, toggle = toggle, enabled = enabled}
    moduleBindings[#moduleBindings + 1] = binding
    paintBinding(binding)
    connect(button.Activated, function()
        local previous = pendingBinding
        pendingBinding = binding
        if previous then paintBinding(previous) end
        paintBinding(binding)
    end)
end
addBinding(auraCard, Enum.KeyCode.F6, setAuraEnabled, function() return auraEnabled end)
addBinding(botCard, Enum.KeyCode.F7, setBotEnabled, function() return botEnabled end)
addBinding(aimCard, Enum.KeyCode.F8, setAimEnabled, function() return aimEnabled end)
local function handleModuleKey(input, processed)
    if pendingBinding then
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return true end
        local key = input.KeyCode
        local binding = pendingBinding
        if key == Enum.KeyCode.Escape then
            pendingBinding = nil
        elseif key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Delete then
            binding.key, pendingBinding = nil, nil
        elseif key == CONFIG.toggleKey or key == Enum.KeyCode.Unknown
            or key == Enum.KeyCode.W or key == Enum.KeyCode.A or key == Enum.KeyCode.S
            or key == Enum.KeyCode.D or key == Enum.KeyCode.Space then
            binding.button.Text = "Reserved"
            return true
        else
            for _, other in ipairs(moduleBindings) do
                if other ~= binding and other.key == key then
                    other.key = nil
                    paintBinding(other)
                end
            end
            binding.key, pendingBinding = key, nil
        end
        paintBinding(binding)
        return true
    end
    if processed or UIS:GetFocusedTextBox() or not windowFocused then return false end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return false end
    for _, binding in ipairs(moduleBindings) do
        if binding.key and input.KeyCode == binding.key then
            binding.toggle(not binding.enabled())
            return true
        end
    end
    return false
end

local function resizeModule(card, height)
    card.Size = UDim2.new(1, -8, 0, height)
    for _, module in ipairs(modules) do if module.card == card then module.height = height end end
end
local function addSlider(card, name, label, minimum, maximum, initial, step, y, changed, suffix)
    local labelText = text(card, "", 18, y, 390, 22, 11, C.dim)
    labelText.Name = name .. "Value"
    local track = make("TextButton", {
        Name = name .. "Track", Position = UDim2.new(0, 18, 0, y + 25),
        Size = UDim2.new(1, -36, 0, 16), Text = "", BackgroundColor3 = C.selected,
        BorderSizePixel = 0, AutoButtonColor = false, Active = true,
    }, card)
    round(track, 7)
    local fill = make("Frame", {Name = "Fill", Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = C.accent, BorderSizePixel = 0}, track)
    round(fill, 7)
    local thumb = make("Frame", {Name = "Thumb", AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(18, 18), BackgroundColor3 = C.text, BorderSizePixel = 0}, track)
    round(thumb, 9)
    local value, dragInput
    local function setValue(nextValue)
        value = math.clamp(minimum + math.floor((nextValue - minimum) / step + 0.5) * step, minimum, maximum)
        local fraction = (value - minimum) / (maximum - minimum)
        fill.Size = UDim2.fromScale(fraction, 1)
        thumb.Position = UDim2.fromScale(fraction, 0.5)
        labelText.Text = string.format("%s: %g%s", label, value, suffix or "")
        changed(value)
    end
    local function updateFromPointer(position)
        local width = track.AbsoluteSize.X
        if width > 0 then
            local fraction = math.clamp((position.X - track.AbsolutePosition.X) / width, 0, 1)
            setValue(minimum + fraction * (maximum - minimum))
        end
    end
    for _, definition in ipairs({{name = "Minus", label = "−", sign = -1, x = -72},
        {name = "Plus", label = "+", sign = 1, x = -42}}) do
        local button = make("TextButton", {Name = name .. definition.name,
            Position = UDim2.new(1, definition.x, 0, y), Size = UDim2.fromOffset(24, 22),
            Text = definition.label, BackgroundColor3 = C.selected, TextColor3 = C.text,
            BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 14}, card)
        round(button, 5)
        local direction = definition.sign
        connect(button.Activated, function() setValue(value + direction * step) end)
    end
    connect(track.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
            updateFromPointer(input.Position)
        end
    end)
    connect(UIS.InputChanged, function(input)
        if not dragInput then return end
        if input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then updateFromPointer(input.Position) end
    end)
    connect(UIS.InputEnded, function(input)
        if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then dragInput = nil end
    end)
    connect(UIS.WindowFocusReleased, function() dragInput = nil end)
    setValue(initial)
end
resizeModule(botCard, 190)
resizeModule(aimCard, 270)
addSlider(botCard, "Reach", "Reach (starting estimate)", 3, 24, TRIGGER_BOT.Range, 0.5, 132, function(value)
    TRIGGER.Range, TRIGGER_BOT.Range = value, value
end, " studs")
addSlider(aimCard, "Smooth", "Smooth (higher = slower)", 0, 100, AIM_ASSIST.Smoothness, 1, 132, function(value)
    AIM_ASSIST.Smoothness = value
end)
addSlider(aimCard, "FOV", "Acquire FOV", 15, 100, AIM_ASSIST.FOV, 1, 183, function(value)
    AIM_ASSIST.FOV = value
end, "°")
local resetTarget = make("TextButton", {Name = "ResetTarget", Position = UDim2.fromOffset(18, 235),
    Size = UDim2.fromOffset(170, 24), Text = "Reset target", BackgroundColor3 = C.selected,
    TextColor3 = C.text, BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 11}, aimCard)
round(resetTarget, 6)
connect(resetTarget.Activated, function()
    aimLockCharacter, aimLockPlayer, aimBlockedSince = nil, nil, nil
    aimLastDirection, aimOutputCharacter = nil, nil
    aimStatus.Text = "Lock reset; close menu to select nearest visible enemy."
end)

local targetMoveToggle = make("TextButton", {Name = "TargetMoveToggle", Position = UDim2.fromOffset(204, 235),
    Size = UDim2.fromOffset(190, 24), Text = "Input steering: ON", BackgroundColor3 = C.selected,
    TextColor3 = C.accent, BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 11}, aimCard)
round(targetMoveToggle, 6)
connect(targetMoveToggle.Activated, function()
    AIM_ASSIST.TargetMove = not AIM_ASSIST.TargetMove
    targetMoveToggle.Text = "Input steering: " .. (AIM_ASSIST.TargetMove and "ON" or "OFF")
    targetMoveToggle.TextColor3 = AIM_ASSIST.TargetMove and C.accent or C.dim
    releaseTargetMovement()
    aimLastDirection, aimOutputCharacter = nil, nil
    refreshStatusHud()
end)

local function updateEmptyState()
    local query = search.Text:match("^%s*(.-)%s*$"):lower()
    local shown, nextY = 0, 0
    for _, module in ipairs(modules) do
        local matches = (module.category == selected or selected == "Binds")
            and (query == "" or string.find(module.haystack, query, 1, true) ~= nil)
        module.card.Visible = matches
        if matches then
            module.card.Position = UDim2.fromOffset(0, nextY)
            nextY = nextY + module.height + MODULE_GAP
            shown = shown + 1
        end
    end
    local height = nextY - MODULE_GAP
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
    if handleModuleKey(input, processed) then return end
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
    pcall(function() RunService:UnbindFromRenderStep(MOVE_RENDER_NAME) end)
    releaseTargetMovement()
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
print("[NetworkDLC Input Steer v9] Интерфейс загружен. RightShift — открыть/скрыть. TriggerCrit, TriggerBot и Aim Assist находятся в Combat.")
