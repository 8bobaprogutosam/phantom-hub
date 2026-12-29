-- Phantom Hub | Mega Mansion Tycoon | v1.0.0
-- Executor: Luau executor with firetouchinterest / fireclickdetector / setclipboard
-- Target: Mega Mansion Tycoon (Zednov's Tycoon Kit) | Roblox

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local player = Players.LocalPlayer

-- branding -----------------------------------------------------------------

local PHANTOM_INFO = {
    name = "Phantom Hub",
    version = "v1.0.0",
    developer = "! S3KS1",
    discord_user = "8ock",
    discord_invite = "dsc.gg/phantomhub",
}

-- config -------------------------------------------------------------------

local config = {
    auto_collect = true,
    auto_buy = true,
    auto_presents = true,
    collect_interval = 0.4,
    buy_interval = 2.5,
    presents_interval = 2.0,
    esp_players = false,
    esp_vehicles = false,
    walk_speed = 16,
    walk_speed_enabled = false,
    car_speed = 50,
    car_speed_enabled = false,
    fly_enabled = false,
    fly_speed = 50,
}

getgenv().PhantomHub = config
getgenv().PhantomHubInfo = PHANTOM_INFO

-- helpers -------------------------------------------------------------------

local function get_root()
    local char = player.Character
    if char then
        return char:FindFirstChild("HumanoidRootPart")
    end
    return nil
end

local function get_humanoid()
    local char = player.Character
    if char then
        return char:FindFirstChildOfClass("Humanoid")
    end
    return nil
end

local function get_tycoon()
    local kit = Workspace:FindFirstChild("Zednov's Tycoon Kit")
    if not kit then return nil end
    local tycoons = kit:FindFirstChild("Tycoons")
    if not tycoons then return nil end
    for _, t in ipairs(tycoons:GetChildren()) do
        if t:IsA("Model") then
            local owner = t:FindFirstChild("Owner")
            if owner and owner:IsA("ObjectValue") and owner.Value == player then
                return t
            end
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
    pcall(function()
        fireclickdetector(detector)
    end)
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
    if root then
        root.CFrame = cframe
    end
end

local function copy_text(text)
    pcall(function() setclipboard(text) end)
end

-- ESP ----------------------------------------------------------------------

local esp_objects = {}

local function create_esp(target, is_vehicle)
    if esp_objects[target] then return end
    local part = target:IsA("Model") and target:FindFirstChild("HumanoidRootPart") or target:FindFirstChild("BasePart")
    if not part then return end
    if is_vehicle and target:IsA("Model") then
        part = target:FindFirstChildWhichIsA("BasePart")
    end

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
    name_label.TextColor3 = is_vehicle and Color3.fromRGB(255, 200, 50) or Color3.fromRGB(255, 80, 80)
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

    esp_objects[target] = {gui = gui, dist = dist_label, part = part}
end

local function remove_esp(target)
    local obj = esp_objects[target]
    if obj then
        if obj.gui and obj.gui.Parent then obj.gui:Destroy() end
        esp_objects[target] = nil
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

-- speed --------------------------------------------------------------------

local function apply_walk_speed()
    local hum = get_humanoid()
    if hum and config.walk_speed_enabled then
        hum.WalkSpeed = config.walk_speed
    elseif hum then
        hum.WalkSpeed = 16
    end
end

-- car speed ----------------------------------------------------------------

local function apply_car_speed()
    local char = player.Character
    if not char then return end
    local seat = char:FindFirstChildOfClass("VehicleSeat")
    if seat then
        local vehicle = seat:FindFirstAncestorOfClass("Model")
        if vehicle then
            local body = vehicle:FindFirstChildWhichIsA("BodyVelocity", true)
            if body then
                body.Velocity = seat.CFrame.LookVector * config.car_speed
            else
                local primary = vehicle.PrimaryPart
                if primary then
                    local bv = Instance.new("BodyVelocity")
                    bv.MaxForce = Vector3.new(1e6, 0, 1e6)
                    bv.Velocity = seat.CFrame.LookVector * config.car_speed
                    bv.Parent = primary
                end
            end
        end
    end
end

-- fly ----------------------------------------------------------------------

local fly_body_vel = nil
local fly_body_gyro = nil

local function toggle_fly(state)
    local root = get_root()
    if not root then return end
    if state then
        if not fly_body_vel then
            fly_body_vel = Instance.new("BodyVelocity")
            fly_body_vel.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            fly_body_vel.Velocity = Vector3.new(0, 0, 0)
            fly_body_vel.Parent = root
        end
        if not fly_body_gyro then
            fly_body_gyro = Instance.new("BodyGyro")
            fly_body_gyro.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
            fly_body_gyro.P = 1e4
            fly_body_gyro.Parent = root
        end
    else
        if fly_body_vel then fly_body_vel:Destroy(); fly_body_vel = nil end
        if fly_body_gyro then fly_body_gyro:Destroy(); fly_body_gyro = nil end
    end
end

-- GUI ----------------------------------------------------------------------

local function make_gui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "Phantom Hub"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = player:WaitForChild("PlayerGui")

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 260, 0, 548)
    frame.Position = UDim2.new(0, 20, 0, 20)
    frame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 28)
    title.BackgroundTransparency = 1
    title.Text = PHANTOM_INFO.name
    title.TextColor3 = Color3.fromRGB(240, 240, 240)
    title.TextSize = 14
    title.Font = Enum.Font.GothamBold
    title.Parent = frame

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 18)
    status.Position = UDim2.new(0, 8, 0, 28)
    status.BackgroundTransparency = 1
    status.Text = "tycoon: searching..."
    status.TextColor3 = Color3.fromRGB(160, 160, 170)
    status.TextSize = 11
    status.Font = Enum.Font.Gotham
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = frame

    local function add_toggle(label, key, y)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -16, 0, 30)
        btn.Position = UDim2.new(0, 8, 0, y)
        btn.BackgroundColor3 = config[key]
            and Color3.fromRGB(38, 140, 80)
            or Color3.fromRGB(48, 48, 56)
        btn.BorderSizePixel = 0
        btn.Text = label .. (config[key] and "  ON" or "  OFF")
        btn.TextColor3 = Color3.fromRGB(240, 240, 240)
        btn.TextSize = 12
        btn.Font = Enum.Font.GothamMedium
        btn.Parent = frame

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = btn

        btn.MouseButton1Click:Connect(function()
            config[key] = not config[key]
            btn.BackgroundColor3 = config[key]
                and Color3.fromRGB(38, 140, 80)
                or Color3.fromRGB(48, 48, 56)
            btn.Text = label .. (config[key] and "  ON" or "  OFF")
            if key == "esp_players" then
                if config.esp_players then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= player and p.Character then
                            create_esp(p.Character, false)
                        end
                    end
                else
                    for _, obj in pairs(esp_objects) do
                        if obj.gui and obj.gui.Parent then obj.gui:Destroy() end
                    end
                    esp_objects = {}
                end
            elseif key == "esp_vehicles" then
                if config.esp_vehicles then
                    for _, v in ipairs(Workspace:GetDescendants()) do
                        if v:IsA("Model") and v:FindFirstChildOfClass("VehicleSeat") then
                            create_esp(v, true)
                        end
                    end
                else
                    for target, obj in pairs(esp_objects) do
                        if target:IsA("Model") and target:FindFirstChildOfClass("VehicleSeat") then
                            remove_esp(target)
                        end
                    end
                end
            elseif key == "fly_enabled" then
                toggle_fly(config.fly_enabled)
            end
        end)
    end

    add_toggle("Auto Collect", "auto_collect", 52)
    add_toggle("Auto Buy", "auto_buy", 88)
    add_toggle("Auto Presents", "auto_presents", 124)
    add_toggle("ESP Players", "esp_players", 160)
    add_toggle("ESP Vehicles", "esp_vehicles", 196)
    add_toggle("Walk Speed", "walk_speed_enabled", 232)
    add_toggle("Car Speed", "car_speed_enabled", 268)
    add_toggle("Fly", "fly_enabled", 304)

    local function add_slider(label, key, min, max, y)
        local bg = Instance.new("Frame")
        bg.Size = UDim2.new(1, -16, 0, 30)
        bg.Position = UDim2.new(0, 8, 0, y)
        bg.BackgroundColor3 = Color3.fromRGB(48, 48, 56)
        bg.BorderSizePixel = 0
        bg.Parent = frame
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = bg

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -8, 0, 14)
        lbl.Position = UDim2.new(0, 4, 0, 2)
        lbl.BackgroundTransparency = 1
        lbl.Text = label .. ": " .. tostring(config[key])
        lbl.TextColor3 = Color3.fromRGB(230, 230, 230)
        lbl.TextSize = 11
        lbl.Font = Enum.Font.Gotham
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = bg

        local bar = Instance.new("TextButton")
        bar.Size = UDim2.new(1, -8, 0, 8)
        bar.Position = UDim2.new(0, 4, 0, 18)
        bar.BackgroundColor3 = Color3.fromRGB(80, 80, 90)
        bar.BorderSizePixel = 0
        bar.Text = ""
        bar.Parent = bg

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new((config[key] - min) / (max - min), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(38, 140, 80)
        fill.BorderSizePixel = 0
        fill.Parent = bar

        bar.MouseButton1Down:Connect(function()
            local mouse = player:GetMouse()
            local function update()
                local rel = math.clamp((mouse.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                config[key] = math.floor(min + (max - min) * rel)
                lbl.Text = label .. ": " .. tostring(config[key])
                fill.Size = UDim2.new(rel, 0, 1, 0)
            end
            update()
            local conn
            conn = mouse.Move:Connect(update)
            mouse.Button1Up:Once(function()
                if conn then conn:Disconnect() end
            end)
        end)
    end

    add_slider("Walk Speed", "walk_speed", 16, 200, 340)
    add_slider("Car Speed", "car_speed", 16, 200, 376)

    -- teleport
    local tp_label = Instance.new("TextLabel")
    tp_label.Size = UDim2.new(1, -16, 0, 18)
    tp_label.Position = UDim2.new(0, 8, 0, 412)
    tp_label.BackgroundTransparency = 1
    tp_label.Text = "Teleport"
    tp_label.TextColor3 = Color3.fromRGB(200, 200, 210)
    tp_label.TextSize = 12
    tp_label.Font = Enum.Font.GothamBold
    tp_label.TextXAlignment = Enum.TextXAlignment.Left
    tp_label.Parent = frame

    local tp_tycoon = Instance.new("TextButton")
    tp_tycoon.Size = UDim2.new(0.5, -12, 0, 26)
    tp_tycoon.Position = UDim2.new(0, 8, 0, 432)
    tp_tycoon.BackgroundColor3 = Color3.fromRGB(48, 48, 56)
    tp_tycoon.BorderSizePixel = 0
    tp_tycoon.Text = "To Tycoon"
    tp_tycoon.TextColor3 = Color3.fromRGB(240, 240, 240)
    tp_tycoon.TextSize = 11
    tp_tycoon.Font = Enum.Font.GothamMedium
    tp_tycoon.Parent = frame
    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(0, 6)
    tc.Parent = tp_tycoon

    tp_tycoon.MouseButton1Click:Connect(function()
        local t = get_tycoon()
        if t then
            local primary = t.PrimaryPart or t:FindFirstChildWhichIsA("BasePart", true)
            if primary then
                teleport_to(primary.CFrame + Vector3.new(0, 5, 0))
            end
        end
    end)

    local tp_player = Instance.new("TextButton")
    tp_player.Size = UDim2.new(0.5, -12, 0, 26)
    tp_player.Position = UDim2.new(0.5, 4, 0, 432)
    tp_player.BackgroundColor3 = Color3.fromRGB(48, 48, 56)
    tp_player.BorderSizePixel = 0
    tp_player.Text = "To Nearest Player"
    tp_player.TextColor3 = Color3.fromRGB(240, 240, 240)
    tp_player.TextSize = 11
    tp_player.Font = Enum.Font.GothamMedium
    tp_player.Parent = frame
    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(0, 6)
    pc.Parent = tp_player

    tp_player.MouseButton1Click:Connect(function()
        local root = get_root()
        if not root then return end
        local nearest, best = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = (hrp.Position - root.Position).Magnitude
                    if d < best then best = d; nearest = hrp end
                end
            end
        end
        if nearest then
            teleport_to(nearest.CFrame + Vector3.new(0, 3, 0))
        end
    end)

    -- footer / credits
    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, -16, 0, 1)
    divider.Position = UDim2.new(0, 8, 0, 468)
    divider.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
    divider.BorderSizePixel = 0
    divider.Parent = frame

    local ver_label = Instance.new("TextLabel")
    ver_label.Size = UDim2.new(0.5, -12, 0, 18)
    ver_label.Position = UDim2.new(0, 8, 0, 476)
    ver_label.BackgroundTransparency = 1
    ver_label.Text = PHANTOM_INFO.version
    ver_label.TextColor3 = Color3.fromRGB(120, 200, 255)
    ver_label.TextSize = 11
    ver_label.Font = Enum.Font.GothamBold
    ver_label.TextXAlignment = Enum.TextXAlignment.Left
    ver_label.Parent = frame

    local dev_label = Instance.new("TextLabel")
    dev_label.Size = UDim2.new(0.5, -12, 0, 18)
    dev_label.Position = UDim2.new(0.5, 4, 0, 476)
    dev_label.BackgroundTransparency = 1
    dev_label.Text = "dev: " .. PHANTOM_INFO.developer
    dev_label.TextColor3 = Color3.fromRGB(200, 200, 210)
    dev_label.TextSize = 11
    dev_label.Font = Enum.Font.Gotham
    dev_label.TextXAlignment = Enum.TextXAlignment.Right
    dev_label.Parent = frame

    local discord_label = Instance.new("TextLabel")
    discord_label.Size = UDim2.new(1, -16, 0, 18)
    discord_label.Position = UDim2.new(0, 8, 0, 496)
    discord_label.BackgroundTransparency = 1
    discord_label.Text = "discord: " .. PHANTOM_INFO.discord_user
    discord_label.TextColor3 = Color3.fromRGB(180, 180, 190)
    discord_label.TextSize = 11
    discord_label.Font = Enum.Font.Gotham
    discord_label.TextXAlignment = Enum.TextXAlignment.Left
    discord_label.Parent = frame

    local invite_btn = Instance.new("TextButton")
    invite_btn.Size = UDim2.new(1, -16, 0, 24)
    invite_btn.Position = UDim2.new(0, 8, 0, 518)
    invite_btn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
    invite_btn.BorderSizePixel = 0
    invite_btn.Text = PHANTOM_INFO.discord_invite .. "  (click to copy)"
    invite_btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    invite_btn.TextSize = 11
    invite_btn.Font = Enum.Font.GothamMedium
    invite_btn.Parent = frame
    local ic = Instance.new("UICorner")
    ic.CornerRadius = UDim.new(0, 6)
    ic.Parent = invite_btn

    invite_btn.MouseButton1Click:Connect(function()
        copy_text(PHANTOM_INFO.discord_invite)
        invite_btn.Text = "copied!"
        task.delay(1.5, function()
            invite_btn.Text = PHANTOM_INFO.discord_invite .. "  (click to copy)"
        end)
    end)

    task.spawn(function()
        while true do
            local t = get_tycoon()
            status.Text = t and ("tycoon: " .. t.Name) or "tycoon: searching..."
            task.wait(1)
        end
    end)
end

-- loops --------------------------------------------------------------------

task.spawn(function()
    while true do
        if config.auto_collect then
            local tycoon = get_tycoon()
            if tycoon then
                local giver = get_giver(tycoon)
                if giver then
                    touch_part(giver)
                end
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
                if p ~= player and p.Character then
                    create_esp(p.Character, false)
                end
            end
        end
        if config.esp_vehicles then
            for _, v in ipairs(Workspace:GetDescendants()) do
                if v:IsA("Model") and v:FindFirstChildOfClass("VehicleSeat") then
                    create_esp(v, true)
                end
            end
        end
        update_esp()
        task.wait(0.5)
    end
end)

RunService.Heartbeat:Connect(function()
    if config.walk_speed_enabled then
        apply_walk_speed()
    end
    if config.car_speed_enabled then
        apply_car_speed()
    end
    if config.fly_enabled and fly_body_vel and fly_body_gyro then
        local camera = Workspace.CurrentCamera
        local root = get_root()
        if camera and root then
            fly_body_vel.Velocity = camera.CFrame.LookVector * config.fly_speed
            fly_body_gyro.CFrame = camera.CFrame
        end
    end
end)

player.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

make_gui()