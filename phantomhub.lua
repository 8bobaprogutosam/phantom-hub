-- Phantom Hub | Mega Mansion Tycoon | v2.2.0
-- Right-side tabbed hub | everything off by default | numeric inputs | WASD fly
-- Minimize to draggable icon, click icon to reopen | RightShift toggles
-- Executor: Luau executor with firetouchinterest / fireclickdetector / setclipboard

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local UIS = UserInputService
local player = Players.LocalPlayer

local PHANTOM_INFO = {
    name = "Phantom Hub",
    version = "v2.2.0",
    developer = "chef",
    discord_user = "chef#0000",
    discord_invite = "discord.gg/phantomhub",
}

local config = {
    auto_collect = false,
    auto_buy = false,
    auto_presents = false,
    collect_interval = 0.4,
    buy_interval = 2.5,
    presents_interval = 2.0,
    esp_players = false,
    esp_vehicles = false,
    walk_speed_enabled = false,
    walk_speed = 16,
    jump_power_enabled = false,
    jump_power = 50,
    car_speed_enabled = false,
    car_speed = 50,
    fly_enabled = false,
    fly_speed = 50,
    selected_tycoon = nil,
}

getgenv().PhantomHub = config
getgenv().PhantomHubInfo = PHANTOM_INFO

-- helpers -------------------------------------------------------------------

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
    if not p or p == player then return end
    local char = p.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then teleport_to(hrp.CFrame + Vector3.new(0, 3, 0)) end
end

local function teleport_to_tycoon(t)
    if not t then return end
    local part = t.PrimaryPart or t:FindFirstChildWhichIsA("BasePart", true)
    if part then teleport_to(part.CFrame + Vector3.new(0, 5, 0)) end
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

-- car speed ----------------------------------------------------------------

local car_bv = nil

local function apply_car_speed()
    local char = player.Character
    if not char then return end
    local seat = char:FindFirstChildOfClass("VehicleSeat")
    if not seat then
        if car_bv then car_bv:Destroy(); car_bv = nil end
        return
    end
    local vehicle = seat:FindFirstAncestorOfClass("Model")
    if not vehicle then return end
    local primary = vehicle.PrimaryPart or vehicle:FindFirstChildWhichIsA("BasePart")
    if not primary then return end
    if not car_bv or car_bv.Parent ~= primary then
        if car_bv then car_bv:Destroy() end
        car_bv = Instance.new("BodyVelocity")
        car_bv.MaxForce = Vector3.new(1e6, 0, 1e6)
        car_bv.P = 1250
        car_bv.Parent = primary
    end
    car_bv.Velocity = seat.CFrame.LookVector * config.car_speed
end

-- GUI ----------------------------------------------------------------------

local toggle_refs = {}
local status_label = nil

local hub = {
    gui = nil,
    window = nil,
    icon = nil,
    window_open = true,
}

local function set_window_open(open)
    hub.window_open = open
    if hub.window then hub.window.Visible = open end
    if hub.icon then hub.icon.Visible = not open end
end

local function make_draggable(target, handle, on_click, clamp_offscreen)
    local dragging = false
    local drag_start = nil
    local start_abs = nil
    local moved = false

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            drag_start = input.Position
            start_abs = target.AbsolutePosition
        end
    end)

    UIS.InputChanged:Connect(function(input)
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
    end)

    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            if dragging and not moved and on_click then on_click() end
            dragging = false
        end
    end)
end

local function refresh_toggle(key)
    local ref = toggle_refs[key]
    if not ref then return end
    local on = config[key]
    ref.btn.Text = on and "ON" or "OFF"
    ref.btn.BackgroundColor3 = on and Color3.fromRGB(38, 140, 80) or Color3.fromRGB(48, 48, 56)
end

local function create_label(parent, text, height, color)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -8, 0, height or 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = color or Color3.fromRGB(170, 170, 185)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.Parent = parent
    return lbl
end

local function create_toggle(parent, label, key, on_change)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 34)
    row.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 6); rc.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -76, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(235, 235, 240)
    lbl.TextSize = 12
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 56, 0, 24)
    btn.Position = UDim2.new(1, -64, 0.5, -12)
    btn.BorderSizePixel = 0
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.TextColor3 = Color3.fromRGB(240, 240, 240)
    btn.Parent = row
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 5); bc.Parent = btn

    toggle_refs[key] = {btn = btn}
    refresh_toggle(key)

    btn.MouseButton1Click:Connect(function()
        config[key] = not config[key]
        refresh_toggle(key)
        if on_change then on_change(config[key]) end
    end)
    return row
end

local function create_number(parent, label, key, min_value, max_value, on_apply)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 64)
    row.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 6); rc.Parent = row

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -16, 0, 16)
    lbl.Position = UDim2.new(0, 10, 0, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = label .. "  ·  " .. tostring(config[key])
    lbl.TextColor3 = Color3.fromRGB(220, 220, 230)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local textbox = Instance.new("TextBox")
    textbox.Size = UDim2.new(1, -78, 0, 26)
    textbox.Position = UDim2.new(0, 10, 0, 28)
    textbox.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
    textbox.BorderSizePixel = 0
    textbox.Text = tostring(config[key])
    textbox.TextColor3 = Color3.fromRGB(245, 245, 245)
    textbox.TextSize = 12
    textbox.Font = Enum.Font.Gotham
    textbox.ClearTextOnFocus = false
    textbox.Parent = row
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0, 5); tc.Parent = textbox

    local set_btn = Instance.new("TextButton")
    set_btn.Size = UDim2.new(0, 52, 0, 26)
    set_btn.Position = UDim2.new(1, -62, 0, 28)
    set_btn.BackgroundColor3 = Color3.fromRGB(48, 48, 56)
    set_btn.BorderSizePixel = 0
    set_btn.Text = "Set"
    set_btn.TextColor3 = Color3.fromRGB(240, 240, 240)
    set_btn.TextSize = 11
    set_btn.Font = Enum.Font.GothamBold
    set_btn.Parent = row
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 5); sc.Parent = set_btn

    local function apply()
        local n = tonumber(textbox.Text)
        if not n then
            textbox.Text = tostring(config[key])
            return
        end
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
    btn.Size = UDim2.new(1, -8, 0, 32)
    btn.BackgroundColor3 = Color3.fromRGB(48, 48, 56)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(240, 240, 240)
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamMedium
    btn.Parent = parent
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = btn
    btn.MouseButton1Click:Connect(on_click)
    return btn
end

local function create_section(parent, text)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -8, 0, 16)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(130, 130, 145)
    lbl.TextSize = 10
    lbl.Font = Enum.Font.GothamBold
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent
    return lbl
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
    row.Size = UDim2.new(1, 0, 0, 28)
    row.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = row

    local total_w = 0
    for _, b in ipairs(buttons) do total_w += (b.width or 36) + 4 end

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -(total_w + 12), 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(230, 230, 236)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Parent = row

    for i = #buttons, 1, -1 do
        local b = buttons[i]
        local w = b.width or 36
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, w, 0, 20)
        btn.Position = UDim2.new(1, -(w + 6 + (#buttons - i) * (w + 4)), 0.5, -10)
        btn.BackgroundColor3 = b.color or Color3.fromRGB(48, 48, 56)
        btn.BorderSizePixel = 0
        btn.Text = b.text
        btn.TextColor3 = Color3.fromRGB(240, 240, 240)
        btn.TextSize = 10
        btn.Font = Enum.Font.GothamBold
        btn.Parent = row
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 4); bc.Parent = btn
        btn.MouseButton1Click:Connect(b.callback)
    end
    return row
end

local function make_gui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "Phantom Hub"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = player:WaitForChild("PlayerGui")
    hub.gui = gui

    local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
    local win_w, win_h = 380, 560
    local icon_size = 48

    -- WINDOW -----------------------------------------------------------------

    local window = Instance.new("Frame")
    window.Name = "Window"
    window.Size = UDim2.new(0, win_w, 0, win_h)
    window.Position = UDim2.fromOffset(vp.X - win_w - 24, math.max(0, (vp.Y - win_h) / 2))
    window.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    window.BorderSizePixel = 0
    window.Parent = gui
    hub.window = window

    local wc = Instance.new("UICorner"); wc.CornerRadius = UDim.new(0, 10); wc.Parent = window

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -70, 0, 20)
    title.Position = UDim2.new(0, 12, 0, 8)
    title.BackgroundTransparency = 1
    title.Text = PHANTOM_INFO.name
    title.TextColor3 = Color3.fromRGB(240, 240, 240)
    title.TextSize = 14
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = window

    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(1, -70, 0, 14)
    subtitle.Position = UDim2.new(0, 12, 0, 26)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = PHANTOM_INFO.version .. "  ·  RightShift hide  ·  F fly"
    subtitle.TextColor3 = Color3.fromRGB(130, 130, 145)
    subtitle.TextSize = 10
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.Parent = window

    -- drag handle covers the top strip of the window
    local drag_bar = Instance.new("Frame")
    drag_bar.Size = UDim2.new(1, -60, 0, 44)
    drag_bar.Position = UDim2.new(0, 0, 0, 0)
    drag_bar.BackgroundTransparency = 1
    drag_bar.BorderSizePixel = 0
    drag_bar.Parent = window

    -- minimize button
    local min_btn = Instance.new("TextButton")
    min_btn.Size = UDim2.new(0, 24, 0, 24)
    min_btn.Position = UDim2.new(1, -32, 0, 10)
    min_btn.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    min_btn.BorderSizePixel = 0
    min_btn.Text = "—"
    min_btn.TextColor3 = Color3.fromRGB(220, 220, 230)
    min_btn.TextSize = 14
    min_btn.Font = Enum.Font.GothamBold
    min_btn.AutoButtonColor = false
    min_btn.Parent = window
    local mbc = Instance.new("UICorner"); mbc.CornerRadius = UDim.new(0, 5); mbc.Parent = min_btn
    min_btn.MouseButton1Click:Connect(function()
        set_window_open(false)
    end)

    -- sidebar
    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.new(0, 100, 1, -84)
    sidebar.Position = UDim2.new(0, 8, 0, 46)
    sidebar.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
    sidebar.BorderSizePixel = 0
    sidebar.Parent = window
    local sbc = Instance.new("UICorner"); sbc.CornerRadius = UDim.new(0, 8); sbc.Parent = sidebar

    -- content
    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -124, 1, -84)
    content.Position = UDim2.new(0, 116, 0, 46)
    content.BackgroundTransparency = 1
    content.Parent = window

    local tab_names = {"Main", "Player", "ESP", "Movement", "Teleport", "Info"}
    local pages = {}
    local tab_buttons = {}
    local refresh_fns = {}

    local function set_tab(name)
        for tab_name, page in pairs(pages) do
            page.Visible = (tab_name == name)
        end
        for tab_name, btn in pairs(tab_buttons) do
            local active = (tab_name == name)
            btn.BackgroundColor3 = active and Color3.fromRGB(38, 140, 80) or Color3.fromRGB(30, 30, 38)
            btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 180, 195)
        end
        if refresh_fns[name] then refresh_fns[name]() end
    end

    for i, name in ipairs(tab_names) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -16, 0, 32)
        btn.Position = UDim2.new(0, 8, 0, 8 + (i - 1) * 36)
        btn.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
        btn.BorderSizePixel = 0
        btn.Text = name
        btn.TextColor3 = Color3.fromRGB(180, 180, 195)
        btn.TextSize = 12
        btn.Font = Enum.Font.GothamMedium
        btn.Parent = sidebar
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = btn

        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.BorderSizePixel = 0
        page.ScrollBarThickness = 2
        page.ScrollBarImageColor3 = Color3.fromRGB(90, 90, 105)
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.Visible = false
        page.Parent = content

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 6)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = page

        pages[name] = page
        tab_buttons[name] = btn

        btn.MouseButton1Click:Connect(function()
            set_tab(name)
        end)
    end

    -- Main page
    local main = pages["Main"]
    status_label = create_label(main, "tycoon: searching...", 22, Color3.fromRGB(150, 150, 165))
    create_toggle(main, "Auto Collect", "auto_collect")
    create_toggle(main, "Auto Buy", "auto_buy")
    create_toggle(main, "Auto Presents", "auto_presents")

    -- Player page
    local player_page = pages["Player"]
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

    -- ESP page
    local esp_page = pages["ESP"]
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

    -- Movement page
    local movement = pages["Movement"]
    create_toggle(movement, "Fly  (F)", "fly_enabled", function(on)
        if not on then destroy_fly() end
    end)
    create_number(movement, "Fly Speed", "fly_speed", 1, 1000)
    create_label(movement, "WASD move  ·  Space up  ·  Ctrl / C down  ·  Shift boost", 20, Color3.fromRGB(150, 150, 165))
    create_toggle(movement, "Car Speed", "car_speed_enabled", function(on)
        if not on and car_bv then
            car_bv:Destroy()
            car_bv = nil
        end
    end)
    create_number(movement, "Car Speed", "car_speed", 1, 1000)

    -- Teleport page
    local teleport_page = pages["Teleport"]

    create_button(teleport_page, "To My Tycoon", function()
        teleport_to_tycoon(get_tycoon())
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

    create_section(teleport_page, "PLAYERS")
    local players_list = make_list(teleport_page)

    create_section(teleport_page, "TYCOONS")
    create_button(teleport_page, "Reset target: auto-detect my plot", function()
        config.selected_tycoon = nil
    end)
    local tycoons_list = make_list(teleport_page)

    local function refresh_players()
        for _, c in ipairs(players_list:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then
                local has_char = p.Character ~= nil
                make_list_row(players_list, p.Name .. (has_char and "" or "  (no char)"), {
                    {text = "TP", callback = function() teleport_to_player(p) end, width = 38, color = Color3.fromRGB(56, 90, 160)},
                })
            end
        end
    end

    local function refresh_tycoons()
        for _, c in ipairs(tycoons_list:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local active = get_tycoon()
        for _, t in ipairs(get_kit_tycoons()) do
            local owner = tycoon_owner_name(t)
            local is_mine = (t:FindFirstChild("Owner") and t.Owner.Value == player)
            local is_active = (t == active)
            local label = owner .. "  ·  " .. t.Name .. (is_mine and "  [you]" or "") .. (is_active and "  ★" or "")
            make_list_row(tycoons_list, label, {
                {text = "TP", callback = function() teleport_to_tycoon(t) end, width = 34, color = Color3.fromRGB(56, 90, 160)},
                {text = "Use", callback = function()
                    config.selected_tycoon = t
                    refresh_tycoons()
                end, width = 40, color = Color3.fromRGB(38, 110, 70)},
            })
        end
    end

    refresh_fns.teleport = function()
        refresh_players()
        refresh_tycoons()
    end

    Players.PlayerAdded:Connect(function()
        if pages["Teleport"].Visible then refresh_players() end
    end)
    Players.PlayerRemoving:Connect(function()
        if pages["Teleport"].Visible then refresh_players() end
    end)

    -- Info page
    local info_page = pages["Info"]
    create_label(info_page, PHANTOM_INFO.name .. "  " .. PHANTOM_INFO.version, 20, Color3.fromRGB(240, 240, 240))
    create_label(info_page, "Developer: " .. PHANTOM_INFO.developer, 18, Color3.fromRGB(200, 200, 210))
    create_label(info_page, "Discord: " .. PHANTOM_INFO.discord_user, 18, Color3.fromRGB(200, 200, 210))
    local invite_btn = create_button(info_page, PHANTOM_INFO.discord_invite .. "  (click to copy)", function()
        copy_text(PHANTOM_INFO.discord_invite)
        invite_btn.Text = "copied!"
        task.delay(1.5, function()
            invite_btn.Text = PHANTOM_INFO.discord_invite .. "  (click to copy)"
        end)
    end)

    -- footer
    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, -16, 0, 1)
    divider.Position = UDim2.new(0, 8, 1, -34)
    divider.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    divider.BorderSizePixel = 0
    divider.Parent = window

    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, -16, 0, 22)
    footer.Position = UDim2.new(0, 8, 1, -30)
    footer.BackgroundTransparency = 1
    footer.Text = PHANTOM_INFO.version .. "  ·  dev: " .. PHANTOM_INFO.developer .. "  ·  " .. PHANTOM_INFO.discord_invite
    footer.TextColor3 = Color3.fromRGB(120, 120, 135)
    footer.TextSize = 10
    footer.Font = Enum.Font.Gotham
    footer.TextXAlignment = Enum.TextXAlignment.Left
    footer.Parent = window

    -- ICON (minimized) -------------------------------------------------------

    local icon = Instance.new("TextButton")
    icon.Name = "Icon"
    icon.Size = UDim2.new(0, icon_size, 0, icon_size)
    icon.Position = UDim2.fromOffset(vp.X - icon_size - 24, math.max(0, (vp.Y - icon_size) / 2))
    icon.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
    icon.BorderSizePixel = 0
    icon.Text = "PH"
    icon.TextColor3 = Color3.fromRGB(139, 92, 246)
    icon.TextSize = 16
    icon.Font = Enum.Font.GothamBold
    icon.AutoButtonColor = false
    icon.Visible = false
    icon.Parent = gui
    hub.icon = icon

    local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(0, 12); ic.Parent = icon
    local istroke = Instance.new("UIStroke")
    istroke.Color = Color3.fromRGB(139, 92, 246)
    istroke.Thickness = 1.5
    istroke.Parent = icon

    -- drag wiring ------------------------------------------------------------

    make_draggable(window, drag_bar, nil, true)
    make_draggable(icon, icon, function()
        set_window_open(true)
    end, true)

    set_tab("Main")
    set_window_open(true)
end

-- loops --------------------------------------------------------------------

task.spawn(function()
    while true do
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
    while true do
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
    while true do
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
    while true do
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

RunService.Heartbeat:Connect(function()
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
end)

RunService.RenderStepped:Connect(function()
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
end)

UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        set_window_open(not hub.window_open)
    elseif input.KeyCode == Enum.KeyCode.F then
        if UIS:GetFocusedTextBox() == nil then
            config.fly_enabled = not config.fly_enabled
            refresh_toggle("fly_enabled")
            if not config.fly_enabled then destroy_fly() end
        end
    end
end)

player.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

make_gui()

task.spawn(function()
    while true do
        local t = get_tycoon()
        if status_label then
            local label = t and ("target: " .. tycoon_owner_name(t) .. " · " .. t.Name)
                or "tycoon: searching..."
            status_label.Text = label
        end
        task.wait(1)
    end
end)
