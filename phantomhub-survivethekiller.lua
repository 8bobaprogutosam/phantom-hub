-- Phantom Hub | Survive the Killer | v1.0.0
-- Starfield UI | full feature set | gamepass bypasses | kill aura | ESP boxes + tracers
-- Everything off by default | minimize to icon | close to deattach | RightShift toggles
-- Executor: Luau executor with firetouchinterest / fireclickdetector / setclipboard / HttpGet / hookmetamethod

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local Stats = game:GetService("Stats")
local UIS = UserInputService
local player = Players.LocalPlayer

local PHANTOM_INFO = {
    name = "Phantom Hub",
    game = "Survive the Killer",
    version = "v1.0.0",
    developer = "8ock",
    discord_user = "8ock",
    discord_invite = "dsc.gg/phantomhub",
}

local config = {
    -- main / automation
    auto_escape = false,
    auto_loot = false,
    auto_revive = false,
    auto_self_revive = false,
    auto_hide = false,
    anti_trap = false,
    killer_safety = false,
    killer_safety_range = 40,
    loot_interval = 0.4,
    revive_interval = 1.0,
    -- player
    walk_speed_enabled = false,
    walk_speed = 16,
    jump_power_enabled = false,
    jump_power = 50,
    infinite_jump = false,
    double_jump = false,
    noclip = false,
    anti_void = false,
    anti_afk = false,
    moderation_safety = false,
    unlock_knives = false,
    -- esp
    esp_players = false,
    esp_exits = false,
    esp_traps = false,
    esp_loot = false,
    esp_lockers = false,
    esp_downed = false,
    esp_boxes = true,
    esp_tracers = true,
    esp_names = true,
    global_xray = false,
    fullbright = false,
    no_fog = false,
    -- combat
    kill_all = false,
    kill_aura = false,
    kill_aura_range = 30,
    attack_cooldown = 0.15,
    -- misc
    notifications = true,
    -- state
    killer_player = nil,
}

getgenv().PhantomHub = config
getgenv().PhantomHubInfo = PHANTOM_INFO

-- lifecycle ----------------------------------------------------------------

local running = true
local conns = {}
local function track(c) table.insert(conns, c); return c end

-- palette -------------------------------------------------------------------

local pal = {
    bg = Color3.fromRGB(10, 10, 16),
    card = Color3.fromRGB(23, 23, 35),
    card_hover = Color3.fromRGB(32, 32, 50),
    sidebar = Color3.fromRGB(13, 13, 21),
    accent = Color3.fromRGB(139, 92, 246),
    accent_light = Color3.fromRGB(184, 148, 255),
    text = Color3.fromRGB(240, 240, 250),
    muted = Color3.fromRGB(142, 142, 168),
    border = Color3.fromRGB(38, 38, 56),
    off = Color3.fromRGB(46, 46, 64),
    on = Color3.fromRGB(139, 92, 246),
    green = Color3.fromRGB(56, 176, 106),
    blue = Color3.fromRGB(74, 122, 220),
    hover_light = Color3.fromRGB(64, 64, 88),
    star = Color3.fromRGB(220, 220, 255),
    red = Color3.fromRGB(220, 80, 90),
    yellow = Color3.fromRGB(240, 200, 80),
    orange = Color3.fromRGB(240, 140, 60),
}

local function tw(obj, t, props, style, dir)
    if not obj then return nil end
    local info = TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out)
    local tween = TweenService:Create(obj, info, props)
    tween:Play()
    return tween
end

-- notifications -------------------------------------------------------------

local notify_frame, notify_label = nil, nil

local function ensure_notify()
    if notify_frame and notify_frame.Parent then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "Phantom_Notify"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = player:WaitForChild("PlayerGui")

    local frame = Instance.new("Frame")
    frame.AnchorPoint = Vector2.new(0.5, 1)
    frame.Position = UDim2.new(0.5, 0, 1, 30)
    frame.Size = UDim2.new(0, 240, 0, 36)
    frame.BackgroundColor3 = Color3.fromRGB(15, 15, 24)
    frame.BorderSizePixel = 0
    frame.Visible = false
    frame.Parent = gui

    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 9); c.Parent = frame
    local s = Instance.new("UIStroke"); s.Color = pal.accent; s.Thickness = 1.5; s.Transparency = 0.2; s.Parent = frame

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -24, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = pal.text
    lbl.TextSize = 12
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextXAlignment = Enum.TextXAlignment.Center
    lbl.Parent = frame

    notify_frame = frame
    notify_label = lbl
end

local function notify(text)
    if not config.notifications then return end
    ensure_notify()
    notify_label.Text = text
    local w = math.clamp(#text * 7 + 70, 160, 420)
    notify_frame.Size = UDim2.new(0, w, 0, 36)
    notify_frame.Position = UDim2.new(0.5, 0, 1, 30)
    notify_frame.Visible = true
    tw(notify_frame, 0.24, {Position = UDim2.new(0.5, 0, 1, -30)}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    task.delay(2.2, function()
        if not notify_frame then return end
        tw(notify_frame, 0.2, {Position = UDim2.new(0.5, 0, 1, 30)}, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        task.delay(0.24, function()
            if notify_frame then notify_frame.Visible = false end
        end)
    end)
end

-- core helpers --------------------------------------------------------------

local function get_root()
    local char = player.Character
    if char then return char:FindFirstChild("HumanoidRootPart") end
    return nil
end

local function get_humanoid()
    local char = player.Character
    if char then return char:FindFirstChildOfClass("Humanoid") end
    return nil
end

local function get_remotes()
    return Workspace:FindFirstChild("Remotes") or game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
end

local function get_killer()
    if config.killer_player and config.killer_player.Parent then
        return config.killer_player
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player then
            local ok, isKiller = pcall(function() return p:GetAttribute("IsKiller") end)
            if ok and isKiller == true then config.killer_player = p; return p end
            local ok2, role = pcall(function() return p:GetAttribute("Role") end)
            if ok2 and type(role) == "string" and role:lower():find("kill") then config.killer_player = p; return p end
            if p.Team and p.Team.Name:lower():find("kill") then config.killer_player = p; return p end
            local char = p.Character
            if char and (char:FindFirstChild("Killer") or char:FindFirstChild("KillerTag")) then
                config.killer_player = p; return p
            end
        end
    end
    return nil
end

local function is_killer()
    local k = get_killer()
    return k == player
end

local function get_survivors()
    local out = {}
    local k = get_killer()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p ~= k and p.Character then table.insert(out, p) end
    end
    return out
end

local function get_downed_survivors()
    local out = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local char = p.Character
            local ok, downed = pcall(function() return p:GetAttribute("Downed") end)
            local ok2, downed2 = pcall(function() return char:GetAttribute("Downed") end)
            local has_tag = char:FindFirstChild("Downed") or char:FindFirstChild("DownedTag")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if (ok and downed == true) or (ok2 and downed2 == true) or has_tag
                or (hum and hum.Health <= 0 and char.Parent) then
                table.insert(out, p)
            end
        end
    end
    return out
end

local function get_exits()
    local out = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = d.Name:lower()
            if n:find("exit") or n:find("gate") or n:find("escape") or n:find("evac")
                or n:find("door") and n:find("open") then
                table.insert(out, d)
            end
        end
    end
    return out
end

local function get_traps()
    local out = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = d.Name:lower()
            if n:find("trap") or n:find("bear") or n:find("snare") then
                table.insert(out, d)
            end
        end
    end
    return out
end

local function get_loot()
    local out = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = d.Name:lower()
            local has_attr = d:GetAttribute("Loot") or d:GetAttribute("Item") or d:GetAttribute("LootValue")
            if has_attr or n:find("loot") or n:find("item") or n:find("coin") or n:find("crate") or n:find("chest") then
                table.insert(out, d)
            end
        end
    end
    return out
end

local function get_lockers()
    local out = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") and d.Name:lower():find("locker") then
            table.insert(out, d)
        end
    end
    return out
end

local function get_lobby()
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = d.Name:lower()
            if n == "lobby" or n:find("lobbyspawn") or n:find("lobby_spawn") or n:find("lobbyspawnlocation") then
                return d
            end
        end
    end
    local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
    return spawn
end

local function get_nearest(parts)
    local root = get_root()
    if not root then return nil end
    local nearest, best = nil, math.huge
    for _, part in ipairs(parts) do
        if part and part.Parent then
            local d = (part.Position - root.Position).Magnitude
            if d < best then best = d; nearest = part end
        end
    end
    return nearest
end

local function get_farthest_from_killer(parts, killer_pos)
    local best, best_d = nil, -1
    for _, part in ipairs(parts) do
        if part and part.Parent then
            local d = (part.Position - killer_pos).Magnitude
            if d > best_d then best_d = d; best = part end
        end
    end
    return best
end

local function touch_part(part)
    local root = get_root()
    if not root or not part or not part:IsA("BasePart") then return end
    pcall(function()
        firetouchinterest(part, root, 0)
        task.wait(0.03)
        firetouchinterest(part, root, 1)
    end)
end

local function fire_prompt(part)
    if not part then return end
    local prompt = part:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        pcall(function() fireproximityprompt(prompt) end)
    end
end

local function teleport_to(cframe)
    local root = get_root()
    if root then root.CFrame = cframe end
end

local function teleport_to_player(p)
    if not p or p == player then return end
    local char = p.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then teleport_to(hrp.CFrame + Vector3.new(0, 3, 0)) end
end

local function teleport_to_part(part, label)
    if not part then notify("nothing found"); return end
    teleport_to(part.CFrame + Vector3.new(0, 3, 0))
    notify("tp: " .. (label or part.Name))
end

local function copy_text(text)
    pcall(function() setclipboard(text) end)
end

-- gamepass hooks ------------------------------------------------------------

local marketplace_orig = MarketplaceService.UserOwnsGamePassAsync

local function install_gamepass_hooks()
    pcall(function()
        MarketplaceService.UserOwnsGamePassAsync = function(self, userId, gamePassId)
            if config.unlock_knives then return true end
            return marketplace_orig(self, userId, gamePassId)
        end
    end)
end
install_gamepass_hooks()

-- moderation safety ---------------------------------------------------------

local moderation_active = false
local old_namecall = nil

local function enable_moderation_safety()
    if moderation_active then return end
    moderation_active = true

    pcall(function()
        local ac = player.PlayerScripts:FindFirstChild("AntiCheat")
        if ac then ac:Destroy() end
    end)

    pcall(function()
        if hookmetamethod then
            old_namecall = hookmetamethod(game, "__namecall", function(self, ...)
                local method = getnamecallmethod()
                if config.moderation_safety and (method == "Kick" or method == "kick") and self == player then
                    return
                end
                return old_namecall(self, ...)
            end)
        end
    end)

    track(game:GetService("ReplicatedStorage").ChildAdded:Connect(function(c)
        if config.moderation_safety and (c.Name:lower():find("ban") or c.Name:lower():find("kick")) then
            pcall(function() c:Destroy() end)
        end
    end))
end

local function disable_moderation_safety()
    moderation_active = false
    pcall(function()
        if old_namecall then
            hookmetamethod(game, "__namecall", old_namecall)
            old_namecall = nil
        end
    end)
end

-- ESP ----------------------------------------------------------------------

local esp_objects = {}
local DrawingAPI = (typeof(Drawing) == "table" and Drawing) or rawget(getfenv(), "Drawing")

local function create_esp(target, kind, color)
    if esp_objects[target] then return end
    local part
    if kind == "part" then
        part = target
    elseif kind == "vehicle" then
        part = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
    else
        part = target:FindFirstChild("HumanoidRootPart") or target:FindFirstChildWhichIsA("BasePart", true)
    end
    if not part then return end

    color = color or Color3.fromRGB(255, 80, 80)

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "Phantom_ESP"
    billboard.Adornee = part
    billboard.Size = UDim2.new(0, 120, 0, 44)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = part

    local name_label = Instance.new("TextLabel")
    name_label.Size = UDim2.new(1, 0, 0, 22)
    name_label.BackgroundTransparency = 1
    name_label.TextColor3 = color
    name_label.TextStrokeTransparency = 0.4
    name_label.TextSize = 14
    name_label.Font = Enum.Font.GothamBold
    name_label.Text = kind == "part" and target.Name or target.Name
    name_label.Parent = billboard

    local dist_label = Instance.new("TextLabel")
    dist_label.Size = UDim2.new(1, 0, 0, 18)
    dist_label.Position = UDim2.new(0, 0, 0, 22)
    dist_label.BackgroundTransparency = 1
    dist_label.TextColor3 = Color3.fromRGB(240, 240, 240)
    dist_label.TextStrokeTransparency = 0.4
    dist_label.TextSize = 12
    dist_label.Font = Enum.Font.Gotham
    dist_label.Parent = billboard

    local highlight
    if kind ~= "part" or config.global_xray then
        highlight = Instance.new("Highlight")
        highlight.Adornee = kind == "part" and target or target
        highlight.FillColor = color
        highlight.FillTransparency = 0.65
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.OutlineTransparency = 0.2
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = kind == "part" and target or target
    end

    local box, tracer, dname
    if DrawingAPI then
        if config.esp_boxes then
            box = DrawingAPI.new("Square")
            box.Thickness = 1.5
            box.Color = color
            box.Filled = false
        end
        if config.esp_tracers then
            tracer = DrawingAPI.new("Line")
            tracer.Thickness = 1.2
            tracer.Color = color
        end
        if config.esp_names then
            dname = DrawingAPI.new("Text")
            dname.Size = 13
            dname.Center = true
            dname.Outline = true
            dname.Color = color
            dname.Text = kind == "part" and target.Name or target.Name
        end
    end

    esp_objects[target] = {
        part = part,
        billboard = billboard,
        name_label = name_label,
        dist_label = dist_label,
        highlight = highlight,
        box = box,
        tracer = tracer,
        dname = dname,
        kind = kind,
    }
end

local function remove_esp(target)
    local obj = esp_objects[target]
    if obj then
        if obj.billboard and obj.billboard.Parent then obj.billboard:Destroy() end
        if obj.highlight and obj.highlight.Parent then obj.highlight:Destroy() end
        if obj.box then pcall(function() obj.box:Remove() end) end
        if obj.tracer then pcall(function() obj.tracer:Remove() end) end
        if obj.dname then pcall(function() obj.dname:Remove() end) end
        esp_objects[target] = nil
    end
end

local function clear_esp(kind)
    for target, obj in pairs(esp_objects) do
        if not kind or obj.kind == kind then remove_esp(target) end
    end
end

local function update_esp()
    local root = get_root()
    local cam = Workspace.CurrentCamera
    if not root or not cam then return end
    local vp = cam.ViewportSize
    for target, obj in pairs(esp_objects) do
        if not obj.part or not obj.part.Parent then
            remove_esp(target)
        else
            local pos, on_screen = cam:WorldToViewportPoint(obj.part.Position)
            local dist = (obj.part.Position - root.Position).Magnitude
            obj.dist_label.Text = string.format("%.0f studs", dist)
            if obj.box then
                if on_screen then
                    local height = math.clamp(1200 / math.max(dist, 1), 18, 220)
                    local width = height * 0.55
                    obj.box.Size = Vector2.new(width, height)
                    obj.box.Position = Vector2.new(pos.X - width / 2, pos.Y - height / 2)
                    obj.box.Visible = true
                else
                    obj.box.Visible = false
                end
            end
            if obj.tracer then
                if on_screen then
                    obj.tracer.From = Vector2.new(vp.X / 2, vp.Y)
                    obj.tracer.To = Vector2.new(pos.X, pos.Y)
                    obj.tracer.Visible = true
                else
                    obj.tracer.Visible = false
                end
            end
            if obj.dname then
                if on_screen then
                    obj.dname.Position = Vector2.new(pos.X, pos.Y - 30)
                    obj.dname.Visible = true
                else
                    obj.dname.Visible = false
                end
            end
        end
    end
end

-- fly / noclip / lighting ---------------------------------------------------

local fly_bv, fly_bg = nil, nil

local function destroy_fly()
    if fly_bv then fly_bv:Destroy(); fly_bv = nil end
    if fly_bg then fly_bg:Destroy(); fly_bg = nil end
    local hum = get_humanoid()
    if hum then
        hum.PlatformStand = false
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    end
end

local noclip_restore = {}

local function restore_noclip()
    if next(noclip_restore) == nil then return end
    for part, orig in pairs(noclip_restore) do
        if part and part.Parent then pcall(function() part.CanCollide = orig end) end
    end
    noclip_restore = {}
end

local lighting_orig = nil

local function set_fullbright(on)
    if on then
        if not lighting_orig then
            lighting_orig = {
                Ambient = Lighting.Ambient,
                OutdoorAmbient = Lighting.OutdoorAmbient,
                Brightness = Lighting.Brightness,
                GlobalShadows = Lighting.GlobalShadows,
            }
        end
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.Brightness = 2
        Lighting.GlobalShadows = false
    elseif lighting_orig then
        Lighting.Ambient = lighting_orig.Ambient
        Lighting.OutdoorAmbient = lighting_orig.OutdoorAmbient
        Lighting.Brightness = lighting_orig.Brightness
        Lighting.GlobalShadows = lighting_orig.GlobalShadows
        lighting_orig = nil
    end
end

local fog_orig = nil

local function set_no_fog(on)
    if on then
        if not fog_orig then
            fog_orig = { FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart, FogColor = Lighting.FogColor }
        end
        Lighting.FogEnd = 100000
        Lighting.FogStart = 0
    elseif fog_orig then
        Lighting.FogEnd = fog_orig.FogEnd
        Lighting.FogStart = fog_orig.FogStart
        Lighting.FogColor = fog_orig.FogColor
        fog_orig = nil
    end
end

-- GUI state -----------------------------------------------------------------

local toggle_refs = {}
local status_label = nil
local killer_label = nil
local server_info_label = nil

local hub = {
    gui = nil,
    window = nil,
    icon = nil,
    window_scale = nil,
    icon_scale = nil,
    icon_stroke = nil,
    window_open = true,
    refresh_fns = {},
    player_conns = {},
    last_safe_cframe = nil,
    destroyed = false,
}

-- destroy / deattach --------------------------------------------------------

local function destroy_hub()
    if hub.destroyed then return end
    hub.destroyed = true
    running = false

    pcall(function() restore_noclip() end)
    if lighting_orig then pcall(function() set_fullbright(false) end) end
    if fog_orig then pcall(function() set_no_fog(false) end) end
    pcall(function() destroy_fly() end)
    pcall(function() clear_esp() end)
    pcall(function() disable_moderation_safety() end)

    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    for p, c in pairs(hub.player_conns) do
        pcall(function() c:Disconnect() end)
        hub.player_conns[p] = nil
    end

    if hub.gui then pcall(function() hub.gui:Destroy() end); hub.gui = nil end
    if notify_frame and notify_frame.Parent then pcall(function() notify_frame.Parent:Destroy() end) end
    notify_frame = nil
    notify_label = nil
    hub.window = nil
    hub.icon = nil
    hub.window_scale = nil
    hub.icon_scale = nil
    hub.icon_stroke = nil

    getgenv().PhantomHub = nil
    getgenv().PhantomHubInfo = nil
end

-- window open/close ---------------------------------------------------------

local function open_window()
    if hub.window_open or not hub.window then return end
    hub.window_open = true
    if hub.icon then
        tw(hub.icon_scale, 0.12, {Scale = 0.4}, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        task.delay(0.12, function()
            if hub.icon then hub.icon.Visible = false end
        end)
    end
    if hub.window then
        hub.window.Visible = true
        hub.window_scale.Scale = 0.86
        tw(hub.window_scale, 0.24, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    end
end

local function close_window()
    if not hub.window_open then return end
    hub.window_open = false
    if hub.window then
        tw(hub.window_scale, 0.16, {Scale = 0.7}, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        task.delay(0.16, function()
            if hub.window then
                hub.window.Visible = false
                hub.window_scale.Scale = 1
            end
        end)
    end
    if hub.icon then
        hub.icon.Visible = true
        hub.icon_scale.Scale = 0.35
        tw(hub.icon_scale, 0.28, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    end
end

local function make_draggable(target, handle, on_click, clamp_offscreen)
    local dragging = false
    local drag_start = nil
    local start_abs = nil
    local moved = false

    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            drag_start = input.Position
            start_abs = target.AbsolutePosition
        end
    end))

    track(UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - drag_start
            if math.abs(delta.X) > 3 or math.abs(delta.Y) > 3 then moved = true end
            if moved then
                local new_x = start_abs.X + delta.X
                local new_y = start_abs.Y + delta.Y
                if clamp_offscreen then
                    local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
                    new_x = math.clamp(new_x, 0, math.max(0, vp.X - target.AbsoluteSize.X))
                    new_y = math.clamp(new_y, 0, math.max(0, vp.Y - target.AbsoluteSize.Y))
                end
                target.Position = UDim2.fromOffset(new_x, new_y)
            end
        end
    end))

    track(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            if dragging and not moved and on_click then on_click() end
            dragging = false
        end
    end))
end

-- widgets -------------------------------------------------------------------

local function refresh_toggle(key, animate)
    local ref = toggle_refs[key]
    if not ref then return end
    local on = config[key]
    local knob_x = on and UDim2.new(1, -18, 0, 2) or UDim2.new(0, 2, 0, 2)
    local bg = on and pal.on or pal.off
    if animate then
        tw(ref.knob, 0.16, {Position = knob_x}, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        tw(ref.pill, 0.16, {BackgroundColor3 = bg})
    else
        ref.knob.Position = knob_x
        ref.pill.BackgroundColor3 = bg
    end
end

local function create_label(parent, text, height, color)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -8, 0, height or 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = color or pal.muted
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.Parent = parent
    return lbl
end

local function create_toggle(parent, label, key, on_change)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 38)
    row.BackgroundColor3 = pal.card
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = row
    local rst = Instance.new("UIStroke")
    rst.Color = pal.border; rst.Thickness = 1; rst.Transparency = 0.6
    rst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; rst.Parent = row

    row.MouseEnter:Connect(function()
        tw(row, 0.12, {BackgroundColor3 = pal.card_hover})
        tw(rst, 0.12, {Transparency = 0.1})
    end)
    row.MouseLeave:Connect(function()
        tw(row, 0.12, {BackgroundColor3 = pal.card})
        tw(rst, 0.12, {Transparency = 0.6})
    end)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -80, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = pal.text
    lbl.TextSize = 12
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 38, 0, 20)
    pill.Position = UDim2.new(1, -50, 0.5, -10)
    pill.BackgroundColor3 = config[key] and pal.on or pal.off
    pill.BorderSizePixel = 0
    pill.Parent = row
    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(0, 10); pc.Parent = pill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = config[key] and UDim2.new(1, -18, 0, 2) or UDim2.new(0, 2, 0, 2)
    knob.BackgroundColor3 = Color3.fromRGB(250, 250, 255)
    knob.BorderSizePixel = 0
    knob.Parent = pill
    local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(0, 8); kc.Parent = knob

    local click = Instance.new("TextButton")
    click.Size = UDim2.new(1, 0, 1, 0)
    click.BackgroundTransparency = 1
    click.Text = ""
    click.Parent = row

    toggle_refs[key] = {pill = pill, knob = knob}
    refresh_toggle(key, false)

    click.MouseButton1Click:Connect(function()
        config[key] = not config[key]
        refresh_toggle(key, true)
        if on_change then on_change(config[key]) end
    end)
    return row
end

local function create_number(parent, label, key, min_value, max_value, on_apply)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 66)
    row.BackgroundColor3 = pal.card
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = row
    local rst = Instance.new("UIStroke")
    rst.Color = pal.border; rst.Thickness = 1; rst.Transparency = 0.6
    rst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; rst.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -16, 0, 16)
    lbl.Position = UDim2.new(0, 12, 0, 6)
    lbl.BackgroundTransparency = 1
    lbl.Text = label .. "  ·  " .. tostring(config[key])
    lbl.TextColor3 = Color3.fromRGB(220, 220, 236)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local textbox = Instance.new("TextBox")
    textbox.Size = UDim2.new(1, -82, 0, 26)
    textbox.Position = UDim2.new(0, 12, 0, 30)
    textbox.BackgroundColor3 = Color3.fromRGB(34, 34, 48)
    textbox.BorderSizePixel = 0
    textbox.Text = tostring(config[key])
    textbox.TextColor3 = pal.text
    textbox.TextSize = 13
    textbox.Font = Enum.Font.Code
    textbox.ClearTextOnFocus = false
    textbox.Parent = row
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0, 6); tc.Parent = textbox

    local set_btn = Instance.new("TextButton")
    set_btn.Size = UDim2.new(0, 56, 0, 26)
    set_btn.Position = UDim2.new(1, -68, 0, 30)
    set_btn.BackgroundColor3 = Color3.fromRGB(48, 48, 66)
    set_btn.BorderSizePixel = 0
    set_btn.Text = "SET"
    set_btn.TextColor3 = pal.text
    set_btn.TextSize = 11
    set_btn.Font = Enum.Font.GothamBold
    set_btn.AutoButtonColor = false
    set_btn.Parent = row
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 6); sc.Parent = set_btn

    set_btn.MouseEnter:Connect(function() tw(set_btn, 0.12, {BackgroundColor3 = pal.accent}) end)
    set_btn.MouseLeave:Connect(function() tw(set_btn, 0.12, {BackgroundColor3 = Color3.fromRGB(48, 48, 66)}) end)

    local function apply()
        local n = tonumber(textbox.Text)
        if not n then textbox.Text = tostring(config[key]); return end
        n = math.clamp(math.floor(n), min_value, max_value)
        config[key] = n
        textbox.Text = tostring(n)
        lbl.Text = label .. "  ·  " .. tostring(n)
        if on_apply then on_apply(n) end
    end

    set_btn.MouseButton1Click:Connect(apply)
    textbox.FocusLost:Connect(apply)
    return row
end

local function create_button(parent, text, on_click)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -8, 0, 34)
    btn.BackgroundColor3 = Color3.fromRGB(42, 42, 60)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = pal.text
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamMedium
    btn.AutoButtonColor = false
    btn.Parent = parent
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = btn
    local st = Instance.new("UIStroke")
    st.Color = pal.border; st.Thickness = 1; st.Transparency = 0.5
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = btn

    btn.MouseEnter:Connect(function()
        tw(btn, 0.12, {BackgroundColor3 = pal.accent})
        tw(st, 0.12, {Transparency = 0.2, Color = pal.accent_light})
    end)
    btn.MouseLeave:Connect(function()
        tw(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(42, 42, 60)})
        tw(st, 0.12, {Transparency = 0.5, Color = pal.border})
    end)
    btn.MouseButton1Click:Connect(on_click)
    return btn
end

local function create_section(parent, text)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -8, 0, 18)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 6, 0, 6)
    dot.Position = UDim2.new(0, 2, 0.5, -3)
    dot.BackgroundColor3 = pal.accent
    dot.BorderSizePixel = 0
    dot.Parent = frame
    local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0, 3); dc.Parent = dot

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -16, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = pal.muted
    lbl.TextSize = 10
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame
    return frame
end

local function make_list(parent)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -8, 0, 0)
    frame.AutomaticSize = Enum.AutomaticSize.Y
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.Parent = parent

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = frame
    return frame
end

local function make_list_row(parent, label, buttons)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30)
    row.BackgroundColor3 = Color3.fromRGB(26, 26, 40)
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 6); rc.Parent = row

    row.MouseEnter:Connect(function() tw(row, 0.12, {BackgroundColor3 = pal.card_hover}) end)
    row.MouseLeave:Connect(function() tw(row, 0.12, {BackgroundColor3 = Color3.fromRGB(26, 26, 40)}) end)

    local total_w = 0
    for _, b in ipairs(buttons) do total_w += (b.width or 36) + 4 end
    total_w += 6

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -(total_w + 12), 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(228, 228, 238)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Parent = row

    local x_from_right = 6
    for i = #buttons, 1, -1 do
        local b = buttons[i]
        local w = b.width or 36
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, w, 0, 22)
        btn.Position = UDim2.new(1, -(x_from_right + w), 0.5, -11)
        btn.BackgroundColor3 = b.color or Color3.fromRGB(52, 52, 70)
        btn.BorderSizePixel = 0
        btn.Text = b.text
        btn.TextColor3 = pal.text
        btn.TextSize = 10
        btn.Font = Enum.Font.GothamBold
        btn.AutoButtonColor = false
        btn.Parent = row
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 5); bc.Parent = btn
        local base = b.color or Color3.fromRGB(52, 52, 70)
        btn.MouseEnter:Connect(function() tw(btn, 0.12, {BackgroundColor3 = pal.hover_light}) end)
        btn.MouseLeave:Connect(function() tw(btn, 0.12, {BackgroundColor3 = base}) end)
        btn.MouseButton1Click:Connect(b.callback)
        x_from_right = x_from_right + w + 4
    end
    return row
end

-- starfield -----------------------------------------------------------------

local function build_starfield(parent, w, h, star_count)
    local field = Instance.new("Frame")
    field.Name = "Starfield"
    field.Size = UDim2.new(1, 0, 1, 0)
    field.BackgroundTransparency = 1
    field.ClipsDescendants = true
    field.ZIndex = 1
    field.Parent = parent

    for i = 1, 2 do
        local blob = Instance.new("Frame")
        local size = math.floor(w * (i == 1 and 0.55 or 0.45))
        blob.Size = UDim2.new(0, size, 0, size)
        blob.Position = i == 1 and UDim2.new(-0.3, 0, -0.35, 0) or UDim2.new(0.75, 0, 0.7, 0)
        blob.BackgroundColor3 = i == 1 and Color3.fromRGB(50, 34, 96) or Color3.fromRGB(32, 46, 96)
        blob.BackgroundTransparency = 0.88
        blob.BorderSizePixel = 0
        blob.ZIndex = 1
        blob.Parent = field
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = blob

        task.spawn(function()
            while running and blob.Parent do
                tw(blob, 6 + i, {BackgroundTransparency = 0.94}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
                task.wait(6 + i)
                if not running or not blob.Parent then break end
                tw(blob, 6 + i, {BackgroundTransparency = 0.86}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
                task.wait(6 + i)
            end
        end)
    end

    math.randomseed(os.time())
    for i = 1, star_count do
        local star = Instance.new("Frame")
        local sz = math.random(2, 4)
        star.Size = UDim2.new(0, sz, 0, sz)
        star.Position = UDim2.new(math.random(), 0, math.random(), 0)
        star.BackgroundColor3 = pal.star
        star.BorderSizePixel = 0
        star.BackgroundTransparency = math.random(30, 90) / 100
        star.ZIndex = 1
        star.Parent = field
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = star

        local twinkle = TweenInfo.new(
            1.5 + math.random() * 3.5,
            Enum.EasingStyle.Sine,
            Enum.EasingDirection.InOut,
            -1,
            true,
            0
        )
        local tween = TweenService:Create(star, twinkle, {
            BackgroundTransparency = math.random(0, 30) / 100,
        })
        tween:Play()
    end

    return field
end

-- GUI -----------------------------------------------------------------------

local function make_gui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "Phantom Hub"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = player:WaitForChild("PlayerGui")
    hub.gui = gui

    local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
    local win_w = math.min(420, vp.X - 60)
    local win_h = math.min(620, vp.Y - 60)
    local icon_size = 52

    local window = Instance.new("Frame")
    window.Name = "Window"
    window.Size = UDim2.new(0, win_w, 0, win_h)
    window.Position = UDim2.fromOffset(vp.X - win_w - 24, math.max(0, (vp.Y - win_h) / 2))
    window.BackgroundColor3 = pal.bg
    window.BorderSizePixel = 0
    window.ClipsDescendants = true
    window.ZIndex = 0
    window.Parent = gui
    hub.window = window

    local wc = Instance.new("UICorner"); wc.CornerRadius = UDim.new(0, 14); wc.Parent = window

    local window_scale = Instance.new("UIScale")
    window_scale.Scale = 0.6
    window_scale.Parent = window
    hub.window_scale = window_scale

    local wstroke = Instance.new("UIStroke")
    wstroke.Color = pal.accent
    wstroke.Thickness = 1.5
    wstroke.Transparency = 0.55
    wstroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    wstroke.Parent = window

    build_starfield(window, win_w, win_h, 70)

    local wgrad = Instance.new("UIGradient")
    wgrad.Rotation = 90
    wgrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 16, 30)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 14)),
    })
    wgrad.Parent = window

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -100, 0, 20)
    title.Position = UDim2.new(0, 14, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = PHANTOM_INFO.name .. " | " .. PHANTOM_INFO.game
    title.TextColor3 = pal.text
    title.TextSize = 14
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 3
    title.Parent = window

    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(1, -100, 0, 14)
    subtitle.Position = UDim2.new(0, 14, 0, 28)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = PHANTOM_INFO.version .. "  ·  RightShift hide  ·  × close"
    subtitle.TextColor3 = pal.muted
    subtitle.TextSize = 10
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.ZIndex = 3
    subtitle.Parent = window

    local drag_bar = Instance.new("Frame")
    drag_bar.Size = UDim2.new(1, -90, 0, 48)
    drag_bar.Position = UDim2.new(0, 0, 0, 0)
    drag_bar.BackgroundTransparency = 1
    drag_bar.BorderSizePixel = 0
    drag_bar.ZIndex = 5
    drag_bar.Parent = window

    local min_btn = Instance.new("TextButton")
    min_btn.Size = UDim2.new(0, 28, 0, 28)
    min_btn.Position = UDim2.new(1, -38, 0, 10)
    min_btn.BackgroundColor3 = Color3.fromRGB(36, 36, 52)
    min_btn.BorderSizePixel = 0
    min_btn.Text = "—"
    min_btn.TextColor3 = pal.text
    min_btn.TextSize = 16
    min_btn.Font = Enum.Font.GothamBold
    min_btn.AutoButtonColor = false
    min_btn.ZIndex = 6
    min_btn.Parent = window
    local mbc = Instance.new("UICorner"); mbc.CornerRadius = UDim.new(0, 7); mbc.Parent = min_btn
    min_btn.MouseEnter:Connect(function() tw(min_btn, 0.12, {BackgroundColor3 = pal.accent}) end)
    min_btn.MouseLeave:Connect(function() tw(min_btn, 0.12, {BackgroundColor3 = Color3.fromRGB(36, 36, 52)}) end)
    min_btn.MouseButton1Click:Connect(close_window)

    local close_btn = Instance.new("TextButton")
    close_btn.Size = UDim2.new(0, 28, 0, 28)
    close_btn.Position = UDim2.new(1, -70, 0, 10)
    close_btn.BackgroundColor3 = Color3.fromRGB(36, 36, 52)
    close_btn.BorderSizePixel = 0
    close_btn.Text = "×"
    close_btn.TextColor3 = pal.text
    close_btn.TextSize = 18
    close_btn.Font = Enum.Font.GothamBold
    close_btn.AutoButtonColor = false
    close_btn.ZIndex = 6
    close_btn.Parent = window
    local cbc = Instance.new("UICorner"); cbc.CornerRadius = UDim.new(0, 7); cbc.Parent = close_btn
    close_btn.MouseEnter:Connect(function() tw(close_btn, 0.12, {BackgroundColor3 = pal.red}) end)
    close_btn.MouseLeave:Connect(function() tw(close_btn, 0.12, {BackgroundColor3 = Color3.fromRGB(36, 36, 52)}) end)
    close_btn.MouseButton1Click:Connect(destroy_hub)

    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.new(0, 104, 1, -92)
    sidebar.Position = UDim2.new(0, 8, 0, 48)
    sidebar.BackgroundColor3 = pal.sidebar
    sidebar.BackgroundTransparency = 0.15
    sidebar.BorderSizePixel = 0
    sidebar.ZIndex = 2
    sidebar.Parent = window
    local sbc = Instance.new("UICorner"); sbc.CornerRadius = UDim.new(0, 10); sbc.Parent = sidebar
    local sbst = Instance.new("UIStroke"); sbst.Color = pal.border; sbst.Thickness = 1; sbst.Transparency = 0.5
    sbst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; sbst.Parent = sidebar

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -128, 1, -92)
    content.Position = UDim2.new(0, 120, 0, 48)
    content.BackgroundTransparency = 1
    content.ZIndex = 2
    content.Parent = window

    local tab_names = {"Main", "Player", "ESP", "Combat", "Teleport", "Gamepass", "Server", "Info"}
    local pages = {}
    local tab_buttons = {}
    local tab_indicators = {}
    local refresh_fns = {}

    local function set_tab(name)
        for tab_name, page in pairs(pages) do
            local active = (tab_name == name)
            if active then
                page.Visible = true
                page.Position = UDim2.new(0, 16, 0, 0)
                tw(page, 0.18, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            else
                page.Visible = false
            end
        end
        for tab_name, btn in pairs(tab_buttons) do
            local active = (tab_name == name)
            tw(btn, 0.16, {BackgroundColor3 = active and Color3.fromRGB(40, 34, 66) or Color3.fromRGB(22, 22, 34)})
            btn.TextColor3 = active and pal.text or Color3.fromRGB(168, 168, 190)
            local ind = tab_indicators[tab_name]
            if ind then
                ind.BackgroundColor3 = active and pal.accent or Color3.fromRGB(56, 56, 78)
            end
        end
        if refresh_fns[name] then refresh_fns[name]() end
    end

    for i, name in ipairs(tab_names) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -16, 0, 40)
        btn.Position = UDim2.new(0, 8, 0, 8 + (i - 1) * 44)
        btn.BackgroundColor3 = Color3.fromRGB(22, 22, 34)
        btn.BorderSizePixel = 0
        btn.Text = name
        btn.TextColor3 = Color3.fromRGB(168, 168, 190)
        btn.TextSize = 12
        btn.Font = Enum.Font.GothamMedium
        btn.AutoButtonColor = false
        btn.ZIndex = 3
        btn.Parent = sidebar
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 7); bc.Parent = btn

        local ind = Instance.new("Frame")
        ind.Size = UDim2.new(0, 3, 0, 22)
        ind.Position = UDim2.new(0, 0, 0.5, -11)
        ind.BackgroundColor3 = Color3.fromRGB(56, 56, 78)
        ind.BorderSizePixel = 0
        ind.ZIndex = 4
        ind.Parent = btn
        local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(0, 2); ic.Parent = ind

        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.BorderSizePixel = 0
        page.ScrollBarThickness = 2
        page.ScrollBarImageColor3 = pal.accent
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.Visible = false
        page.ZIndex = 3
        page.Parent = content

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 6)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = page

        pages[name] = page
        tab_buttons[name] = btn
        tab_indicators[name] = ind

        btn.MouseEnter:Connect(function()
            if pages[name].Visible then return end
            tw(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(32, 32, 48)})
        end)
        btn.MouseLeave:Connect(function()
            if pages[name].Visible then return end
            tw(btn, 0.12, {BackgroundColor3 = Color3.fromRGB(22, 22, 34)})
        end)
        btn.MouseButton1Click:Connect(function() set_tab(name) end)
    end

    -- MAIN
    local main = pages["Main"]
    killer_label = create_label(main, "killer: searching...", 20, Color3.fromRGB(255, 120, 120))
    status_label = create_label(main, "role: ?", 20, pal.muted)

    create_section(main, "SURVIVAL AUTOMATION")
    create_toggle(main, "Auto Escape", "auto_escape")
    create_toggle(main, "Loot Autofarm", "auto_loot")
    create_toggle(main, "Auto Revive (Legit)", "auto_revive")
    create_toggle(main, "Auto Self Revive", "auto_self_revive")
    create_toggle(main, "Auto Hide in Lockers", "auto_hide")
    create_toggle(main, "Anti Trap", "anti_trap")
    create_toggle(main, "Killer Safety", "killer_safety")

    create_section(main, "TUNING")
    create_number(main, "Loot Interval", "loot_interval", 1, 100)
    create_number(main, "Revive Interval", "revive_interval", 1, 100)
    create_number(main, "Killer Safety Range", "killer_safety_range", 10, 200)

    -- PLAYER
    local player_page = pages["Player"]
    create_section(player_page, "MOVEMENT")
    create_toggle(player_page, "Walk Speed", "walk_speed_enabled", function(on)
        if not on then
            local hum = get_humanoid()
            if hum then hum.WalkSpeed = 16 end
        end
    end)
    create_number(player_page, "Walk Speed", "walk_speed", 1, 1000)
    create_toggle(player_page, "Jump Power", "jump_power_enabled", function(on)
        if not on then
            local hum = get_humanoid()
            if hum then hum.UseJumpPower = true; hum.JumpPower = 50 end
        end
    end)
    create_number(player_page, "Jump Power", "jump_power", 1, 1000)
    create_toggle(player_page, "Infinite Jump", "infinite_jump")
    create_toggle(player_page, "Double Jump (bypass)", "double_jump")

    create_section(player_page, "SURVIVAL")
    create_toggle(player_page, "NoClip", "noclip", function(on)
        if not on then restore_noclip() end
    end)
    create_toggle(player_page, "Anti Void", "anti_void")
    create_toggle(player_page, "Anti AFK", "anti_afk")
    create_toggle(player_page, "Moderation Safety", "moderation_safety", function(on)
        if on then enable_moderation_safety() else disable_moderation_safety() end
    end)

    -- ESP
    local esp_page = pages["ESP"]
    create_section(esp_page, "ESP TARGETS")
    create_toggle(esp_page, "ESP Players", "esp_players")
    create_toggle(esp_page, "ESP Exits", "esp_exits")
    create_toggle(esp_page, "ESP Traps", "esp_traps")
    create_toggle(esp_page, "ESP Loot", "esp_loot")
    create_toggle(esp_page, "ESP Lockers", "esp_lockers")
    create_toggle(esp_page, "ESP Downed", "esp_downed")

    create_section(esp_page, "ESP STYLE")
    create_toggle(esp_page, "Boxes", "esp_boxes")
    create_toggle(esp_page, "Tracers", "esp_tracers")
    create_toggle(esp_page, "Names", "esp_names")
    create_toggle(esp_page, "Global X-Ray", "global_xray")

    create_section(esp_page, "ENVIRONMENT")
    create_toggle(esp_page, "Fullbright", "fullbright", function(on) set_fullbright(on) end)
    create_toggle(esp_page, "No Fog", "no_fog", function(on) set_no_fog(on) end)

    -- COMBAT
    local combat_page = pages["Combat"]
    create_section(combat_page, "KILLER MODE")
    create_toggle(combat_page, "Kill All", "kill_all")
    create_toggle(combat_page, "Kill Aura", "kill_aura")
    create_number(combat_page, "Kill Aura Range", "kill_aura_range", 5, 200)
    create_number(combat_page, "Attack Cooldown", "attack_cooldown", 1, 100)
    create_label(combat_page, "Kill features only fire when you are the killer. Remote: Remotes.Attack:FireServer(victim, \"kill\").", 34, pal.muted)

    -- TELEPORT
    local teleport_page = pages["Teleport"]
    create_section(teleport_page, "QUICK TP")
    create_button(teleport_page, "To Exit", function()
        teleport_to_part(get_nearest(get_exits()), "exit")
    end)
    create_button(teleport_page, "To Lobby", function()
        teleport_to_part(get_lobby(), "lobby")
    end)
    create_button(teleport_page, "To Killer", function()
        local k = get_killer()
        if k then teleport_to_player(k) else notify("no killer detected") end
    end)
    create_button(teleport_page, "To Nearest Loot", function()
        teleport_to_part(get_nearest(get_loot()), "loot")
    end)
    create_button(teleport_page, "To Nearest Downed", function()
        local d = get_downed_survivors()[1]
        if d then teleport_to_player(d) else notify("no downed players") end
    end)

    create_section(teleport_page, "PLAYERS")
    local players_list = make_list(teleport_page)

    local function refresh_players()
        for _, c in ipairs(players_list:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local killer = get_killer()
        local count = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then
                count = count + 1
                local tag = (p == killer) and "  🔪" or ""
                local label = p.Name .. tag
                make_list_row(players_list, label, {
                    {text = "TP", callback = function() teleport_to_player(p) end, width = 40, color = pal.blue},
                    {text = "HOME", callback = function()
                        local t = nil
                        for _, d in ipairs(Workspace:GetDescendants()) do
                            if d:IsA("BasePart") and d.Name:lower():find("lobby") then t = d; break end
                        end
                        teleport_to_part(t, "lobby")
                    end, width = 48, color = pal.green},
                })
            end
        end
        if count == 0 then
            make_list_row(players_list, "no other players in server", {})
        end
    end
    refresh_fns.Teleport = refresh_players

    local function hook_player(p)
        if p == player then return end
        if hub.player_conns[p] then return end
        hub.player_conns[p] = p.CharacterAdded:Connect(function()
            if not running then return end
            if pages["Teleport"].Visible then refresh_players() end
        end)
    end
    for _, p in ipairs(Players:GetPlayers()) do hook_player(p) end
    track(Players.PlayerAdded:Connect(function(p)
        hook_player(p)
        if pages["Teleport"].Visible then refresh_players() end
    end))
    track(Players.PlayerRemoving:Connect(function(p)
        if hub.player_conns[p] then
            hub.player_conns[p]:Disconnect()
            hub.player_conns[p] = nil
        end
        if pages["Teleport"].Visible then refresh_players() end
    end))

    -- GAMEPASS
    local gp_page = pages["Gamepass"]
    create_section(gp_page, "BYPASSES")
    create_toggle(gp_page, "Unlock All Knives", "unlock_knives")
    create_toggle(gp_page, "Double Jump (bypass)", "double_jump")
    create_label(gp_page, "Double Jump pass ID: 8127740 (499 R$). Epic Knife Pack ID is checked via MarketplaceService — hook returns true for all checks when Unlock All Knives is on.", 48, pal.muted)

    -- SERVER
    local server_page = pages["Server"]
    server_info_label = create_label(server_page, "players: ?  ·  ping: ?", 44, pal.muted)
    create_button(server_page, "Copy Job ID", function() copy_text(game.JobId); notify("job id copied") end)
    create_button(server_page, "Rejoin This Server", function()
        notify("rejoining...")
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end)
    end)
    create_button(server_page, "Server Hop", function()
        notify("server hop: searching...")
        local ok, body = pcall(function()
            return game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100")
        end)
        if not ok or not body then notify("hop failed: http error"); return end
        local ok2, decoded = pcall(function() return HttpService:JSONDecode(body) end)
        if not ok2 or not decoded or not decoded.data then notify("hop failed: decode error"); return end
        for _, s in ipairs(decoded.data) do
            if s.id and s.id ~= game.JobId and (s.playing or 0) < (s.maxPlayers or 30) then
                notify("hop: joining " .. tostring(s.id):sub(1, 8) .. "...")
                pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, player) end)
                return
            end
        end
        notify("hop: no open server found")
    end)

    -- INFO
    local info_page = pages["Info"]
    create_label(info_page, PHANTOM_INFO.name .. " | " .. PHANTOM_INFO.game, 20, pal.text)
    create_label(info_page, PHANTOM_INFO.version, 18, Color3.fromRGB(180, 180, 200))
    create_label(info_page, "Developer: " .. PHANTOM_INFO.developer, 18, Color3.fromRGB(200, 200, 212))
    create_label(info_page, "Discord: " .. PHANTOM_INFO.discord_user, 18, Color3.fromRGB(200, 200, 212))
    local invite_btn = create_button(info_page, PHANTOM_INFO.discord_invite .. "  (click to copy)", function()
        copy_text(PHANTOM_INFO.discord_invite)
        notify("discord invite copied")
        invite_btn.Text = "copied!"
        task.delay(1.5, function()
            invite_btn.Text = PHANTOM_INFO.discord_invite .. "  (click to copy)"
        end)
    end)

    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, -16, 0, 1)
    divider.Position = UDim2.new(0, 8, 1, -36)
    divider.BackgroundColor3 = Color3.fromRGB(40, 40, 56)
    divider.BorderSizePixel = 0
    divider.ZIndex = 4
    divider.Parent = window

    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, -16, 0, 26)
    footer.Position = UDim2.new(0, 8, 1, -32)
    footer.BackgroundTransparency = 1
    footer.Text = PHANTOM_INFO.version .. "  ·  dev: " .. PHANTOM_INFO.developer .. "  ·  " .. PHANTOM_INFO.discord_invite
    footer.TextColor3 = Color3.fromRGB(110, 110, 132)
    footer.TextSize = 10
    footer.Font = Enum.Font.Gotham
    footer.TextXAlignment = Enum.TextXAlignment.Left
    footer.ZIndex = 4
    footer.Parent = window

    -- ICON
    local icon = Instance.new("TextButton")
    icon.Name = "Icon"
    icon.Size = UDim2.new(0, icon_size, 0, icon_size)
    icon.Position = UDim2.fromOffset(vp.X - icon_size - 24, math.max(0, (vp.Y - icon_size) / 2))
    icon.BackgroundColor3 = pal.accent
    icon.BorderSizePixel = 0
    icon.Text = "PH"
    icon.TextColor3 = Color3.fromRGB(255, 255, 255)
    icon.TextSize = 18
    icon.Font = Enum.Font.GothamBlack
    icon.AutoButtonColor = false
    icon.Visible = false
    icon.Parent = gui
    hub.icon = icon

    local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(0, 14); ic.Parent = icon

    local igrad = Instance.new("UIGradient")
    igrad.Rotation = 45
    igrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(139, 92, 246)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(82, 56, 170)),
    })
    igrad.Parent = icon

    local icon_stroke = Instance.new("UIStroke")
    icon_stroke.Color = pal.accent_light
    icon_stroke.Thickness = 2
    icon_stroke.Transparency = 0.2
    icon_stroke.Parent = icon
    hub.icon_stroke = icon_stroke

    local icon_scale = Instance.new("UIScale")
    icon_scale.Scale = 1
    icon_scale.Parent = icon
    hub.icon_scale = icon_scale

    make_draggable(window, drag_bar, nil, true)
    make_draggable(icon, icon, open_window, true)

    set_tab("Main")

    window_scale.Scale = 0.6
    tw(window_scale, 0.32, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

-- background tasks ----------------------------------------------------------

task.spawn(function()
    while running do
        task.wait(1.2)
        if hub.icon and hub.icon.Visible and hub.icon_stroke then
            tw(hub.icon_stroke, 0.6, {Transparency = 0.85}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.wait(0.6)
            tw(hub.icon_stroke, 0.6, {Transparency = 0.2}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        end
    end
end)

task.spawn(function()
    while running do
        task.wait(2.5)
        if hub.window and hub.window.Visible then
            local tp = hub.window:FindFirstChild("Teleport", true)
            if tp and tp.Visible and hub.refresh_fns.Teleport then hub.refresh_fns.Teleport() end
        end
    end
end)

task.spawn(function()
    while running do
        local k = get_killer()
        if killer_label then
            killer_label.Text = k and ("killer: " .. k.Name) or "killer: not detected"
        end
        if status_label then
            status_label.Text = "role: " .. (is_killer() and "KILLER" or "SURVIVOR")
        end
        if server_info_label then
            local count = #Players:GetPlayers()
            local ping = nil
            pcall(function() ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            server_info_label.Text = string.format(
                "players: %d  ·  ping: %s\njob: %s",
                count,
                ping and string.format("%.0f ms", ping) or "?",
                tostring(game.JobId):sub(1, 12) .. "..."
            )
        end
        task.wait(1)
    end
end)

-- noclip + anti-void --------------------------------------------------------

track(RunService.Stepped:Connect(function()
    if config.noclip then
        local char = player.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    if noclip_restore[part] == nil then
                        noclip_restore[part] = part.CanCollide
                    end
                    part.CanCollide = false
                end
            end
        end
    end

    if config.anti_void then
        local root = get_root()
        if root then
            local y = root.Position.Y
            if y > -10 then
                hub.last_safe_cframe = root.CFrame
            elseif y < -50 then
                if hub.last_safe_cframe then
                    root.CFrame = hub.last_safe_cframe + Vector3.new(0, 5, 0)
                    notify("anti-void: rescued")
                else
                    root.CFrame = CFrame.new(0, 100, 0)
                    notify("anti-void: rescued")
                end
            end
        end
    end
end))

-- infinite jump / double jump ------------------------------------------------

track(UIS.JumpRequest:Connect(function()
    if not running then return end
    local hum = get_humanoid()
    if not hum then return end
    if config.infinite_jump then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end
    if config.double_jump then
        local state = hum:GetState()
        if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then
            local root = get_root()
            if root then
                local bv = Instance.new("BodyVelocity")
                bv.MaxForce = Vector3.new(0, 1e5, 0)
                bv.Velocity = Vector3.new(0, hum.JumpPower > 0 and hum.JumpPower or 50, 0)
                bv.Parent = root
                task.delay(0.15, function() bv:Destroy() end)
            end
        end
    end
end))

-- ESP update loop -----------------------------------------------------------

track(RunService.RenderStepped:Connect(function()
    if not running then return end

    if config.esp_players then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                local kind = (p == get_killer()) and "killer" or "player"
                local color = kind == "killer" and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(100, 200, 255)
                create_esp(p.Character, "player", color)
            end
        end
    else
        clear_esp("player")
    end

    if config.esp_exits then
        for _, part in ipairs(get_exits()) do create_esp(part, "part", Color3.fromRGB(80, 255, 120)) end
    else clear_esp("part") end

    if config.esp_traps then
        for _, part in ipairs(get_traps()) do create_esp(part, "part", Color3.fromRGB(255, 80, 80)) end
    end

    if config.esp_loot then
        for _, part in ipairs(get_loot()) do create_esp(part, "part", Color3.fromRGB(255, 220, 80)) end
    end

    if config.esp_lockers then
        for _, part in ipairs(get_lockers()) do create_esp(part, "part", Color3.fromRGB(200, 140, 255)) end
    end

    if config.esp_downed then
        for _, p in ipairs(get_downed_survivors()) do
            if p.Character then create_esp(p.Character, "player", Color3.fromRGB(255, 180, 60)) end
        end
    end

    update_esp()
end))

-- automation loops ----------------------------------------------------------

-- auto escape
task.spawn(function()
    while running do
        if config.auto_escape then
            local exits = get_exits()
            if #exits > 0 then
                local killer = get_killer()
                local target
                if killer and killer.Character and killer.Character:FindFirstChild("HumanoidRootPart") then
                    target = get_farthest_from_killer(exits, killer.Character.HumanoidRootPart.Position)
                else
                    target = get_nearest(exits)
                end
                if target then
                    teleport_to_part(target, "escape")
                    fire_prompt(target)
                end
            end
        end
        task.wait(config.loot_interval)
    end
end)

-- loot autofarm
task.spawn(function()
    while running do
        if config.auto_loot then
            local loot = get_loot()
            if #loot > 0 then
                local target = get_nearest(loot)
                if target then
                    teleport_to_part(target, "loot")
                    touch_part(target)
                    fire_prompt(target)
                end
            end
        end
        task.wait(config.loot_interval)
    end
end)

-- auto revive
task.spawn(function()
    while running do
        if config.auto_revive then
            local downed = get_downed_survivors()
            if #downed > 0 then
                local p = downed[1]
                teleport_to_player(p)
                local char = p.Character
                if char then
                    local root = char:FindFirstChild("HumanoidRootPart")
                    if root then
                        local prompt = root:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if prompt then pcall(function() fireproximityprompt(prompt) end) end
                    end
                end
            end
        end
        task.wait(config.revive_interval)
    end
end)

-- auto self revive
task.spawn(function()
    while running do
        if config.auto_self_revive then
            local char = player.Character
            if char then
                local ok, downed = pcall(function() return player:GetAttribute("Downed") end)
                local ok2, downed2 = pcall(function() return char:GetAttribute("Downed") end)
                if (ok and downed == true) or (ok2 and downed2 == true) then
                    local prompt = char:FindFirstChildWhichIsA("ProximityPrompt", true)
                        or Workspace:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if prompt then pcall(function() fireproximityprompt(prompt) end) end
                    local remotes = get_remotes()
                    if remotes then
                        local r = remotes:FindFirstChild("Revive") or remotes:FindFirstChild("SelfRevive")
                        if r and r:IsA("RemoteEvent") then pcall(function() r:FireServer() end) end
                    end
                end
            end
        end
        task.wait(1)
    end
end)

-- anti trap
task.spawn(function()
    while running do
        if config.anti_trap then
            local root = get_root()
            if root then
                local traps = get_traps()
                for _, trap in ipairs(traps) do
                    if trap.Parent and (trap.Position - root.Position).Magnitude < 12 then
                        local prompt = trap:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if prompt then pcall(function() fireproximityprompt(prompt) end) end
                        root.CFrame = root.CFrame + Vector3.new(0, 25, 0)
                        notify("anti-trap: escaped")
                        break
                    end
                end
            end
        end
        task.wait(0.3)
    end
end)

-- killer safety
task.spawn(function()
    while running do
        if config.killer_safety then
            local killer = get_killer()
            local root = get_root()
            if killer and killer ~= player and killer.Character and root then
                local hrp = killer.Character:FindFirstChild("HumanoidRootPart")
                if hrp and (hrp.Position - root.Position).Magnitude < config.killer_safety_range then
                    local exits = get_exits()
                    local target = #exits > 0 and get_farthest_from_killer(exits, hrp.Position) or nil
                    if target then
                        teleport_to_part(target, "killer safety")
                    else
                        root.CFrame = root.CFrame + Vector3.new(0, 40, 0)
                    end
                end
            end
        end
        task.wait(0.3)
    end
end)

-- auto hide in lockers
task.spawn(function()
    while running do
        if config.auto_hide then
            local lockers = get_lockers()
            local target = get_nearest(lockers)
            if target then
                teleport_to_part(target, "locker")
                fire_prompt(target)
            end
        end
        task.wait(1.5)
    end
end)

-- kill all / kill aura
task.spawn(function()
    while running do
        if (config.kill_all or config.kill_aura) and is_killer() then
            local remotes = get_remotes()
            local attack = remotes and (remotes:FindFirstChild("Attack") or remotes:FindFirstChild("Kill"))
            if attack and attack:IsA("RemoteEvent") then
                local root = get_root()
                for _, p in ipairs(get_survivors()) do
                    if p.Character then
                        local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                        if hrp then
                            local dist = root and (hrp.Position - root.Position).Magnitude or 0
                            if config.kill_all or (config.kill_aura and dist <= config.kill_aura_range) then
                                pcall(function() attack:FireServer(p, "kill") end)
                            end
                        end
                    end
                end
            end
        end
        task.wait(config.attack_cooldown)
    end
end)

-- heartbeat: speed / jump / anti-afk -----------------------------------------

track(RunService.Heartbeat:Connect(function()
    if config.walk_speed_enabled then
        local hum = get_humanoid()
        if hum then hum.WalkSpeed = config.walk_speed end
    end
    if config.jump_power_enabled then
        local hum = get_humanoid()
        if hum then
            hum.UseJumpPower = true
            hum.JumpPower = config.jump_power
        end
    end
end))

-- anti-afk physical ----------------------------------------------------------

do
    local last_activity = os.clock()
    local function mark_active() last_activity = os.clock() end
    track(UIS.InputBegan:Connect(mark_active))
    track(UIS.InputChanged:Connect(mark_active))
    track(UIS.InputEnded:Connect(mark_active))

    task.spawn(function()
        while running do
            task.wait(30)
            if not running then break end
            if config.anti_afk and (os.clock() - last_activity) > 120 then
                local hum = get_humanoid()
                local root = get_root()
                if hum and root then
                    pcall(function()
                        hum.Jump = true
                        hum:ChangeState(Enum.HumanoidStateType.Jumping)
                    end)
                    pcall(function()
                        VirtualUser:CaptureController()
                        VirtualUser:ClickButton1(Vector2.new())
                        VirtualUser:ClickButton2(Vector2.new())
                    end)
                    last_activity = os.clock()
                end
            end
        end
    end)

    track(player.Idled:Connect(function()
        if config.anti_afk then
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end
    end))
end

-- hotkeys -------------------------------------------------------------------

track(UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or not running then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        if hub.window_open then close_window() else open_window() end
    end
end))

make_gui()