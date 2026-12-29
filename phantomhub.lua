-- Phantom Hub | Mega Mansion Tycoon | v3.1.0
-- Starfield UI | tabbed hub | numeric inputs | WASD fly (F gated)
-- Teleport to player OR house | car speed fixed | physical anti-AFK | close to deattach
-- Executor: Luau executor with firetouchinterest / fireclickdetector / setclipboard / HttpGet

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local UIS = UserInputService
local player = Players.LocalPlayer

local PHANTOM_INFO = {
    name = "Phantom Hub",
    version = "v3.1.0",
    developer = "8ock",
    discord_user = "8ock",
    discord_invite = "dsc.gg/phantomhub",
}

local config = {
    auto_collect = false,
    auto_buy = false,
    auto_presents = false,
    auto_claim = false,
    collect_all_tycoons = false,
    collect_interval = 0.4,
    buy_interval = 2.5,
    presents_interval = 2.0,
    walk_speed_enabled = false,
    walk_speed = 16,
    jump_power_enabled = false,
    jump_power = 50,
    anti_void = false,
    noclip = false,
    infinite_jump = false,
    esp_players = false,
    esp_vehicles = false,
    fullbright = false,
    low_graphics = false,
    fly_enabled = false,
    fly_speed = 50,
    fly_keybind = false,
    car_speed_enabled = false,
    car_speed = 150,
    anti_afk = false,
    notifications = true,
    selected_tycoon = nil,
}

getgenv().PhantomHub = config
getgenv().PhantomHubInfo = PHANTOM_INFO

-- lifecycle ----------------------------------------------------------------

local running = true
local conns = {}
local function track(c)
    table.insert(conns, c)
    return c
end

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

local function get_kit_tycoons()
    local kit = Workspace:FindFirstChild("Zednov's Tycoon Kit")
    local tycoons = kit and kit:FindFirstChild("Tycoons")
    if not tycoons then return {} end
    local out = {}
    for _, t in ipairs(tycoons:GetChildren()) do
        if t:IsA("Model") then table.insert(out, t) end
    end
    return out
end

local function tycoon_owner_name(t)
    local o = t:FindFirstChild("Owner")
    if o and o:IsA("ObjectValue") and o.Value then return o.Value.Name end
    return "no owner"
end

local function tycoon_owner_player(t)
    local o = t:FindFirstChild("Owner")
    if o and o:IsA("ObjectValue") and o.Value then return o.Value end
    return nil
end

local function get_tycoon_for_player(p)
    if not p then return nil end
    for _, t in ipairs(get_kit_tycoons()) do
        local o = t:FindFirstChild("Owner")
        if o and o:IsA("ObjectValue") and o.Value == p then
            return t
        end
    end
    return nil
end

local function get_tycoon()
    if config.selected_tycoon and config.selected_tycoon.Parent then
        return config.selected_tycoon
    end
    for _, t in ipairs(get_kit_tycoons()) do
        local owner = t:FindFirstChild("Owner")
        if owner and owner:IsA("ObjectValue") and owner.Value == player then
            return t
        end
    end
    return nil
end

local function get_giver(tycoon)
    if not tycoon then return nil end
    local essentials = tycoon:FindFirstChild("Essentials")
    if essentials then
        local g = essentials:FindFirstChild("Giver")
        if g and g:IsA("BasePart") then return g end
    end
    local purchased = tycoon:FindFirstChild("PurchasedObjects")
    if purchased then
        local lvl2 = purchased:FindFirstChild("Level2")
        if lvl2 then
            local lvl1 = lvl2:FindFirstChild("level1finished")
            if lvl1 then
                local g = lvl1:FindFirstChild("Giver")
                if g and g:IsA("BasePart") then return g end
            end
        end
    end
    return nil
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

local function click_detector(detector)
    pcall(function() fireclickdetector(detector) end)
end

local function parse_number(s)
    if not s then return nil end
    local n = tonumber(s:match("(%d[%d,]*)"))
    if n then return n end
    local num, suffix = s:match("([%d%.]+)%s*([KkMm]?)")
    if num then
        num = tonumber(num)
        if suffix == "K" or suffix == "k" then num = num * 1000
        elseif suffix == "M" or suffix == "m" then num = num * 1000000 end
        return num
    end
    return nil
end

local function get_price(part)
    for _, name in ipairs({"Price", "price", "Cost", "cost"}) do
        local v = part:FindFirstChild(name, true)
        if v and v:IsA("ValueBase") and type(v.Value) == "number" then
            return v.Value
        end
    end
    for _, attr in ipairs({"Price", "price", "Cost"}) do
        local ok, val = pcall(function() return part:GetAttribute(attr) end)
        if ok and type(val) == "number" then return val end
    end
    local bg = part:FindFirstChild("BillboardGui", true)
    if bg then
        local tl = bg:FindFirstChild("TextLabel", true)
        if tl and tl:IsA("TextLabel") then
            return parse_number(tl.Text)
        end
    end
    return nil
end

local function get_cash()
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        for _, n in ipairs({"Cash", "Money", "Coins", "Currency"}) do
            local v = ls:FindFirstChild(n)
            if v and v:IsA("ValueBase") then return v.Value end
        end
    end
    for _, attr in ipairs({"Cash", "Money", "Coins"}) do
        local ok, val = pcall(function() return player:GetAttribute(attr) end)
        if ok and type(val) == "number" then return val end
    end
    return nil
end

local function teleport_to(cframe)
    local root = get_root()
    if root then root.CFrame = cframe end
end

local function teleport_to_player(p)
    if not p then return end
    if p == player then notify("that's you"); return end
    local char = p.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        teleport_to(hrp.CFrame + Vector3.new(0, 3, 0))
        notify("tp: " .. p.Name)
    else
        notify(p.Name .. " has no character")
    end
end

local function teleport_to_tycoon(t, label)
    if not t then notify("no plot found"); return end
    local part = t.PrimaryPart or t:FindFirstChildWhichIsA("BasePart", true)
    if part then
        teleport_to(part.CFrame + Vector3.new(0, 5, 0))
        notify("tp: " .. (label or t.Name))
    else
        notify("plot has no part")
    end
end

local function teleport_to_player_house(p)
    if not p then return end
    local t = get_tycoon_for_player(p)
    if t then
        teleport_to_tycoon(t, p.Name .. "'s plot")
    else
        notify(p.Name .. " has no plot yet")
    end
end

local function copy_text(text)
    pcall(function() setclipboard(text) end)
end

-- ESP ----------------------------------------------------------------------

local esp_objects = {}

local function create_esp(target, kind)
    if esp_objects[target] then return end
    local part
    if kind == "vehicle" then
        part = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
    else
        part = target:FindFirstChild("HumanoidRootPart") or target:FindFirstChildWhichIsA("BasePart", true)
    end
    if not part then return end

    local gui = Instance.new("BillboardGui")
    gui.Name = "Phantom_ESP"
    gui.Adornee = part
    gui.Size = UDim2.new(0, 100, 0, 40)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.AlwaysOnTop = true
    gui.Parent = part

    local name_label = Instance.new("TextLabel")
    name_label.Size = UDim2.new(1, 0, 0, 20)
    name_label.BackgroundTransparency = 1
    name_label.TextColor3 = kind == "vehicle" and Color3.fromRGB(255, 200, 50) or Color3.fromRGB(255, 80, 80)
    name_label.TextStrokeTransparency = 0.5
    name_label.TextSize = 14
    name_label.Font = Enum.Font.GothamBold
    name_label.Text = target.Name
    name_label.Parent = gui

    local dist_label = Instance.new("TextLabel")
    dist_label.Size = UDim2.new(1, 0, 0, 18)
    dist_label.Position = UDim2.new(0, 0, 0, 20)
    dist_label.BackgroundTransparency = 1
    dist_label.TextColor3 = Color3.fromRGB(240, 240, 240)
    dist_label.TextStrokeTransparency = 0.5
    dist_label.TextSize = 12
    dist_label.Font = Enum.Font.Gotham
    dist_label.Parent = gui

    esp_objects[target] = {gui = gui, dist = dist_label, part = part, kind = kind}
end

local function remove_esp(target)
    local obj = esp_objects[target]
    if obj then
        if obj.gui and obj.gui.Parent then obj.gui:Destroy() end
        esp_objects[target] = nil
    end
end

local function clear_esp(kind)
    for target, obj in pairs(esp_objects) do
        if not kind or obj.kind == kind then
            if obj.gui and obj.gui.Parent then obj.gui:Destroy() end
            esp_objects[target] = nil
        end
    end
end

local function update_esp()
    local root = get_root()
    if not root then return end
    for target, obj in pairs(esp_objects) do
        if not target.Parent or not obj.part or not obj.part.Parent then
            remove_esp(target)
        else
            local dist = (obj.part.Position - root.Position).Magnitude
            obj.dist.Text = string.format("%.0f studs", dist)
        end
    end
end

-- fly ----------------------------------------------------------------------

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

-- noclip -------------------------------------------------------------------

local noclip_restore = {}

local function restore_noclip()
    if next(noclip_restore) == nil then return end
    for part, orig in pairs(noclip_restore) do
        if part and part.Parent then pcall(function() part.CanCollide = orig end) end
    end
    noclip_restore = {}
end

-- lighting / graphics --------------------------------------------------------

local lighting_orig = nil

local function set_fullbright(on)
    if on then
        if not lighting_orig then
            lighting_orig = {
                Ambient = Lighting.Ambient,
                OutdoorAmbient = Lighting.OutdoorAmbient,
                Brightness = Lighting.Brightness,
                FogEnd = Lighting.FogEnd,
                FogStart = Lighting.FogStart,
                GlobalShadows = Lighting.GlobalShadows,
            }
        end
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.Brightness = 2
        Lighting.FogEnd = 100000
        Lighting.FogStart = 0
        Lighting.GlobalShadows = false
    elseif lighting_orig then
        Lighting.Ambient = lighting_orig.Ambient
        Lighting.OutdoorAmbient = lighting_orig.OutdoorAmbient
        Lighting.Brightness = lighting_orig.Brightness
        Lighting.FogEnd = lighting_orig.FogEnd
        Lighting.FogStart = lighting_orig.FogStart
        Lighting.GlobalShadows = lighting_orig.GlobalShadows
        lighting_orig = nil
    end
end

local effects_orig = {}

local function set_low_graphics(on)
    if on then
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire")
                or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Sparkles") then
                if effects_orig[d] == nil then effects_orig[d] = d.Enabled end
                d.Enabled = false
            end
        end
    else
        for d, orig in pairs(effects_orig) do
            if d and d.Parent then pcall(function() d.Enabled = orig end) end
        end
        effects_orig = {}
    end
end

-- car speed (fixed) ----------------------------------------------------------

local car_bv = nil
local car_original = { max_speed = nil, torque = nil, turn_speed = nil, seat = nil }

local function restore_car_limits()
    local seat = car_original.seat
    if seat and seat.Parent then
        pcall(function()
            if car_original.max_speed ~= nil then seat.MaxSpeed = car_original.max_speed end
            if car_original.torque ~= nil then seat.Torque = car_original.torque end
            if car_original.turn_speed ~= nil then seat.TurnSpeed = car_original.turn_speed end
        end)
    end
    car_original.seat = nil
    car_original.max_speed = nil
    car_original.torque = nil
    car_original.turn_speed = nil
end

local function apply_car_speed()
    local char = player.Character
    if not char then return end

    local seat = char:FindFirstChildOfClass("VehicleSeat") or char:FindFirstChildOfClass("Seat")
    if not seat or not config.car_speed_enabled then
        if car_bv then car_bv:Destroy(); car_bv = nil end
        restore_car_limits()
        return
    end

    if car_original.seat ~= seat then
        if car_original.seat then restore_car_limits() end
        car_original.seat = seat
        if seat:IsA("VehicleSeat") then
            pcall(function()
                car_original.max_speed = seat.MaxSpeed
                car_original.torque = seat.Torque
                car_original.turn_speed = seat.TurnSpeed
            end)
        end
    end

    if seat:IsA("VehicleSeat") then
        pcall(function()
            seat.MaxSpeed = math.max(config.car_speed, 1000)
            seat.Torque = math.huge
        end)
    end

    local vehicle = seat:FindFirstAncestorOfClass("Model")
    if vehicle then
        local stats = vehicle:FindFirstChild("Stats")
        if stats then
            local ms = stats:FindFirstChild("MaxSpeed")
            if ms and ms:IsA("ValueBase") then pcall(function() ms.Value = math.max(config.car_speed, 1000) end) end
            local at = stats:FindFirstChild("AccelerateTorque")
            if at and at:IsA("ValueBase") then pcall(function() at.Value = math.huge end) end
        end
    end

    local root = seat.AssemblyRootPart or (vehicle and vehicle.PrimaryPart)
    if not root then return end

    local existing = vehicle and vehicle:FindFirstChildWhichIsA("BodyVelocity", true)
    if existing then
        pcall(function()
            existing.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
            existing.P = 1250
            existing.Velocity = seat.CFrame.LookVector * config.car_speed
        end)
        return
    end

    if not car_bv or car_bv.Parent ~= root then
        if car_bv then car_bv:Destroy() end
        car_bv = Instance.new("BodyVelocity")
        car_bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        car_bv.P = 1250
        car_bv.Parent = root
    end
    car_bv.Velocity = seat.CFrame.LookVector * config.car_speed
end

-- server actions -------------------------------------------------------------

local function rejoin_server()
    notify("rejoining server...")
    local ok, err = pcall(function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
    end)
    if not ok then notify("rejoin failed: " .. tostring(err):sub(1, 40)) end
end

local function server_hop()
    notify("server hop: searching...")
    local ok, body = pcall(function()
        return game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100")
    end)
    if not ok or not body then notify("hop failed: http error"); return end

    local ok2, decoded = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok2 or not decoded or not decoded.data then notify("hop failed: decode error"); return end

    local current = game.JobId
    for _, s in ipairs(decoded.data) do
        local id = s.id
        local playing = s.playing or 0
        local maxp = s.maxPlayers or 30
        if id and id ~= current and playing < maxp then
            notify("hop: joining " .. tostring(id):sub(1, 8) .. "...")
            pcall(function()
                TeleportService:TeleportToPlaceInstance(game.PlaceId, id, player)
            end)
            return
        end
    end
    notify("hop: no open server found")
end

local function copy_job_id()
    copy_text(game.JobId)
    notify("job id copied")
end

-- GUI state -----------------------------------------------------------------

local toggle_refs = {}
local status_label = nil
local cash_label = nil
local server_info_label = nil

local hub = {
    gui = nil,
    window = nil,
    icon = nil,
    window_scale = nil,
    icon_scale = nil,
    icon_stroke = nil,
    window_open = true,
    teleport_page = nil,
    refresh_teleport = nil,
    player_conns = {},
    last_safe_cframe = nil,
    destroyed = false,
}

-- destroy / deattach --------------------------------------------------------

local function destroy_hub()
    if hub.destroyed then return end
    hub.destroyed = true
    running = false

    -- restore side effects
    pcall(function() restore_car_limits() end)
    pcall(function() restore_noclip() end)
    if lighting_orig then pcall(function() set_fullbright(false) end) end
    if next(effects_orig) ~= nil then pcall(function() set_low_graphics(false) end) end
    pcall(function() destroy_fly() end)
    pcall(function() clear_esp() end)
    if car_bv then pcall(function() car_bv:Destroy() end); car_bv = nil end

    -- disconnect everything
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    conns = {}
    for p, c in pairs(hub.player_conns) do
        pcall(function() c:Disconnect() end)
        hub.player_conns[p] = nil
    end

    -- destroy GUIs
    if hub.gui then
        pcall(function() hub.gui:Destroy() end)
        hub.gui = nil
    end
    if notify_frame and notify_frame.Parent then
        pcall(function() notify_frame.Parent:Destroy() end)
    end
    notify_frame = nil
    notify_label = nil

    hub.window = nil
    hub.icon = nil
    hub.window_scale = nil
    hub.icon_scale = nil
    hub.icon_stroke = nil
    hub.teleport_page = nil
    hub.refresh_teleport = nil

    -- release globals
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
    rst.Color = pal.border
    rst.Thickness = 1
    rst.Transparency = 0.6
    rst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    rst.Parent = row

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
    rst.Color = pal.border
    rst.Thickness = 1
    rst.Transparency = 0.6
    rst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    rst.Parent = row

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
    st.Color = pal.border
    st.Thickness = 1
    st.Transparency = 0.5
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    st.Parent = btn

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
    local win_w = math.min(400, vp.X - 60)
    local win_h = math.min(600, vp.Y - 60)
    local icon_size = 52

    -- WINDOW -----------------------------------------------------------------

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
    title.Text = PHANTOM_INFO.name
    title.TextColor3 = pal.text
    title.TextSize = 15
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

    local tab_names = {"Main", "Player", "ESP", "Movement", "Teleport", "Server", "Misc", "Info"}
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
    cash_label = create_label(main, "cash: ...", 20, Color3.fromRGB(140, 220, 150))
    status_label = create_label(main, "tycoon: searching...", 20, pal.muted)

    create_section(main, "AUTOMATION")
    create_toggle(main, "Auto Collect", "auto_collect")
    create_toggle(main, "Auto Buy", "auto_buy")
    create_toggle(main, "Auto Presents", "auto_presents")
    create_toggle(main, "Auto Claim Plot", "auto_claim")
    create_toggle(main, "Collect All Tycoons", "collect_all_tycoons")

    create_section(main, "TIMING")
    create_number(main, "Collect Interval", "collect_interval", 1, 100)
    create_number(main, "Buy Interval", "buy_interval", 1, 100)
    create_number(main, "Presents Interval", "presents_interval", 1, 100)

    -- PLAYER
    local player_page = pages["Player"]
    create_section(player_page, "SPEED")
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

    create_section(player_page, "SURVIVAL")
    create_toggle(player_page, "Anti-Void", "anti_void")
    create_toggle(player_page, "NoClip", "noclip", function(on)
        if not on then restore_noclip() end
    end)
    create_toggle(player_page, "Infinite Jump", "infinite_jump")

    -- ESP
    local esp_page = pages["ESP"]
    create_section(esp_page, "ESP")
    create_toggle(esp_page, "ESP Players", "esp_players", function(on)
        if not on then
            clear_esp("player")
        else
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character then create_esp(p.Character, "player") end
            end
        end
    end)
    create_toggle(esp_page, "ESP Vehicles", "esp_vehicles", function(on)
        if not on then
            clear_esp("vehicle")
        else
            for _, v in ipairs(Workspace:GetDescendants()) do
                if v:IsA("Model") and v:FindFirstChildOfClass("VehicleSeat") then
                    create_esp(v, "vehicle")
                end
            end
        end
    end)

    create_section(esp_page, "ENVIRONMENT")
    create_toggle(esp_page, "Fullbright", "fullbright", function(on) set_fullbright(on) end)
    create_toggle(esp_page, "Low Graphics", "low_graphics", function(on) set_low_graphics(on) end)

    -- MOVEMENT
    local movement = pages["Movement"]
    create_section(movement, "FLIGHT")
    create_toggle(movement, "Fly", "fly_enabled", function(on)
        if not on then destroy_fly() end
    end)
    create_toggle(movement, "Fly Keybind (F)", "fly_keybind")
    create_number(movement, "Fly Speed", "fly_speed", 1, 1000)
    create_label(movement, "WASD move  ·  Space up  ·  Ctrl / C down  ·  Shift boost", 24, pal.muted)

    create_section(movement, "VEHICLE")
    create_toggle(movement, "Car Speed", "car_speed_enabled", function(on)
        if not on then
            if car_bv then car_bv:Destroy(); car_bv = nil end
            restore_car_limits()
        else
            apply_car_speed()
        end
    end)
    create_number(movement, "Car Speed", "car_speed", 1, 2000, function()
        if config.car_speed_enabled then apply_car_speed() end
    end)

    -- TELEPORT
    local teleport_page = pages["Teleport"]
    hub.teleport_page = teleport_page

    create_button(teleport_page, "To My Tycoon", function()
        teleport_to_tycoon(get_tycoon(), "my plot")
    end)
    create_button(teleport_page, "To Nearest Player", function()
        local root = get_root()
        if not root then return end
        local nearest, best = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = (hrp.Position - root.Position).Magnitude
                    if d < best then best = d; nearest = p end
                end
            end
        end
        teleport_to_player(nearest)
    end)

    create_section(teleport_page, "PLAYERS  ·  TP = player  ·  HOME = their plot")
    local players_list = make_list(teleport_page)

    create_section(teleport_page, "TYCOONS")
    create_button(teleport_page, "Reset target: auto-detect my plot", function()
        config.selected_tycoon = nil
        notify("target reset")
    end)
    local tycoons_list = make_list(teleport_page)

    local function refresh_players()
        for _, c in ipairs(players_list:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local count = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then
                count = count + 1
                local has_char = p.Character ~= nil
                local has_plot = get_tycoon_for_player(p) ~= nil
                local label = p.Name
                    .. (has_char and "" or "  (no char)")
                    .. (has_plot and "  🏠" or "")
                make_list_row(players_list, label, {
                    {text = "TP", callback = function() teleport_to_player(p) end, width = 34, color = pal.blue},
                    {text = "HOME", callback = function() teleport_to_player_house(p) end, width = 48, color = pal.green},
                })
            end
        end
        if count == 0 then
            make_list_row(players_list, "no other players in server", {})
        end
    end

    local function refresh_tycoons()
        for _, c in ipairs(tycoons_list:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local active = get_tycoon()
        local count = 0
        for _, t in ipairs(get_kit_tycoons()) do
            count = count + 1
            local owner_p = tycoon_owner_player(t)
            local owner = tycoon_owner_name(t)
            local is_mine = owner_p == player
            local is_active = (t == active)
            local label = owner .. "  ·  " .. t.Name
                .. (is_mine and "  [you]" or "")
                .. (is_active and "  ★" or "")
            make_list_row(tycoons_list, label, {
                {text = "TP", callback = function() teleport_to_tycoon(t, owner .. "'s plot") end, width = 34, color = pal.blue},
                {text = "USE", callback = function()
                    config.selected_tycoon = t
                    refresh_tycoons()
                    notify("target: " .. t.Name)
                end, width = 42, color = pal.green},
            })
        end
        if count == 0 then
            make_list_row(tycoons_list, "no tycoons found", {})
        end
    end

    refresh_fns.Teleport = function()
        refresh_players()
        refresh_tycoons()
    end
    hub.refresh_teleport = refresh_fns.Teleport

    local function hook_player(p)
        if p == player then return end
        if hub.player_conns[p] then return end
        hub.player_conns[p] = p.CharacterAdded:Connect(function()
            if not running then return end
            if hub.teleport_page and hub.teleport_page.Visible then
                refresh_players()
            end
        end)
    end
    for _, p in ipairs(Players:GetPlayers()) do hook_player(p) end
    track(Players.PlayerAdded:Connect(function(p)
        hook_player(p)
        if hub.teleport_page and hub.teleport_page.Visible then refresh_players() end
    end))
    track(Players.PlayerRemoving:Connect(function(p)
        if hub.player_conns[p] then
            hub.player_conns[p]:Disconnect()
            hub.player_conns[p] = nil
        end
        if hub.teleport_page and hub.teleport_page.Visible then refresh_players() end
    end))

    -- SERVER
    local server_page = pages["Server"]
    server_info_label = create_label(server_page, "players: ?  ·  ping: ?", 44, pal.muted)
    create_button(server_page, "Copy Job ID", copy_job_id)
    create_button(server_page, "Rejoin This Server", rejoin_server)
    create_button(server_page, "Server Hop", server_hop)
    create_label(server_page, "Server Hop picks another public server with open slots.", 34, pal.muted)

    -- MISC
    local misc_page = pages["Misc"]
    create_section(misc_page, "AFK")
    create_toggle(misc_page, "Anti-AFK", "anti_afk")
    create_label(misc_page, "Auto-jumps after 2 min idle. Any input resets the timer.", 30, pal.muted)

    create_section(misc_page, "UI")
    create_toggle(misc_page, "Notifications", "notifications")
    create_label(misc_page, "Bottom-center toasts for actions (tp, hop, copy).", 30, pal.muted)

    create_section(misc_page, "KEYBINDS")
    create_label(misc_page, "RightShift — hide / show hub\nF — toggle fly (when keybind enabled)\n× — close hub, deattach everything", 66, pal.muted)

    -- INFO
    local info_page = pages["Info"]
    create_label(info_page, PHANTOM_INFO.name .. "  " .. PHANTOM_INFO.version, 20, pal.text)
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
        if hub.teleport_page and hub.teleport_page.Visible and hub.refresh_teleport then
            hub.refresh_teleport()
        end
    end
end)

task.spawn(function()
    while running do
        local t = get_tycoon()
        if status_label then
            status_label.Text = t
                and ("target: " .. tycoon_owner_name(t) .. "  ·  " .. t.Name)
                or "tycoon: searching..."
        end
        if cash_label then
            local c = get_cash()
            cash_label.Text = c ~= nil and ("cash: " .. tostring(c)) or "cash: unknown"
        end
        if server_info_label then
            local count = #Players:GetPlayers()
            local ping = nil
            pcall(function()
                ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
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
                    notify("anti-void: rescued (default spot)")
                end
            end
        end
    end
end))

track(UIS.JumpRequest:Connect(function()
    if config.infinite_jump then
        local hum = get_humanoid()
        if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
    end
end))

-- feature loops -------------------------------------------------------------

task.spawn(function()
    while running do
        if config.auto_collect then
            local tycoon = get_tycoon()
            if tycoon then
                local giver = get_giver(tycoon)
                if giver then touch_part(giver) end
            end
        end
        task.wait(config.collect_interval)
    end
end)

task.spawn(function()
    while running do
        if config.collect_all_tycoons then
            for _, t in ipairs(get_kit_tycoons()) do
                local giver = get_giver(t)
                if giver then touch_part(giver) end
            end
        end
        task.wait(0.5)
    end
end)

task.spawn(function()
    while running do
        if config.auto_claim then
            for _, d in ipairs(Workspace:GetDescendants()) do
                if d:IsA("BasePart") and d:FindFirstChild("TouchInterest") then
                    local n = d.Name:lower()
                    if n:find("claim") or n:find("enterplot") or n:find("entertycoon") then
                        touch_part(d)
                    end
                end
            end
        end
        task.wait(1.5)
    end
end)

task.spawn(function()
    while running do
        if config.auto_buy then
            local tycoon = get_tycoon()
            if tycoon then
                local buyables = {}
                local seen = {}
                for _, d in ipairs(tycoon:GetDescendants()) do
                    if d:IsA("ClickDetector") and d.Parent and d.Parent:IsA("BasePart") then
                        local part = d.Parent
                        if not seen[part] then
                            seen[part] = true
                            table.insert(buyables, {part = part, price = get_price(part), detector = d})
                        end
                    elseif d:IsA("BasePart") and d:FindFirstChild("TouchInterest") then
                        local name = d.Name:lower()
                        local parentName = d.Parent and d.Parent.Name:lower() or ""
                        if name:find("buy") or name:find("button") or name:find("pad")
                            or parentName:find("button") or parentName:find("purchas") then
                            if not seen[d] then
                                seen[d] = true
                                table.insert(buyables, {part = d, price = get_price(d), touch = true})
                            end
                        end
                    end
                end

                table.sort(buyables, function(a, b)
                    local pa = a.price or math.huge
                    local pb = b.price or math.huge
                    if pa ~= pb then return pa < pb end
                    return a.part.Name < b.part.Name
                end)

                local cash = get_cash()
                for _, b in ipairs(buyables) do
                    if not (b.price and cash and b.price > cash) then
                        if b.touch then touch_part(b.part) else click_detector(b.detector) end
                        task.wait(0.08)
                    end
                end
            end
        end
        task.wait(config.buy_interval)
    end
end)

task.spawn(function()
    while running do
        if config.auto_presents then
            for _, model in ipairs(Workspace:GetChildren()) do
                if model:IsA("Model") and (model.Name:lower():find("present") or model.Name:lower():find("gift")) then
                    for _, part in ipairs(model:GetDescendants()) do
                        if part:IsA("BasePart") and part:FindFirstChild("TouchInterest") then
                            touch_part(part)
                        end
                    end
                end
            end
            local tycoon = get_tycoon()
            if tycoon then
                for _, d in ipairs(tycoon:GetDescendants()) do
                    if d:IsA("BasePart") and d:FindFirstChild("TouchInterest")
                        and (d.Name:lower():find("present") or d.Name:lower():find("gift")) then
                        touch_part(d)
                    end
                end
            end
        end
        task.wait(config.presents_interval)
    end
end)

task.spawn(function()
    while running do
        if config.esp_players then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character then create_esp(p.Character, "player") end
            end
        end
        if config.esp_vehicles then
            for _, v in ipairs(Workspace:GetDescendants()) do
                if v:IsA("Model") and v:FindFirstChildOfClass("VehicleSeat") then
                    create_esp(v, "vehicle")
                end
            end
        end
        update_esp()
        task.wait(0.5)
    end
end)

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
    if config.car_speed_enabled then
        apply_car_speed()
    end
end))

track(RunService.RenderStepped:Connect(function()
    if not config.fly_enabled then return end
    local char = player.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    local cam = Workspace.CurrentCamera
    if not root or not hum or not cam then return end

    if not fly_bv or fly_bv.Parent ~= root then
        if fly_bv then fly_bv:Destroy() end
        if fly_bg then fly_bg:Destroy() end
        fly_bv = Instance.new("BodyVelocity")
        fly_bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        fly_bv.Velocity = Vector3.zero
        fly_bv.Parent = root
        fly_bg = Instance.new("BodyGyro")
        fly_bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        fly_bg.P = 9e4
        fly_bg.CFrame = cam.CFrame
        fly_bg.Parent = root
    end

    hum.PlatformStand = true

    local move = Vector3.zero
    if UIS:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.C) then
        move -= Vector3.new(0, 1, 0)
    end

    local boosted = UIS:IsKeyDown(Enum.KeyCode.LeftShift)
    local speed = config.fly_speed * (boosted and 2 or 1)

    if move.Magnitude > 0.01 then
        fly_bv.Velocity = move.Unit * speed
    else
        fly_bv.Velocity = Vector3.zero
    end
    fly_bg.CFrame = cam.CFrame
end))

-- ANTI-AFK: physical jump on idle, resets on any input ----------------------

do
    local last_activity = os.clock()

    local function mark_active()
        last_activity = os.clock()
    end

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
    elseif input.KeyCode == Enum.KeyCode.F and config.fly_keybind then
        if UIS:GetFocusedTextBox() == nil then
            config.fly_enabled = not config.fly_enabled
            refresh_toggle("fly_enabled", true)
            if not config.fly_enabled then destroy_fly() end
        end
    end
end))

make_gui()
