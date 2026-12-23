-- TOKER CLICKGUI
local CFG = {
    MenuKey    = Enum.KeyCode.RightShift,
    UnloadKey  = Enum.KeyCode.End,
    FlyUp      = Enum.KeyCode.Space,
    FlyDown    = Enum.KeyCode.LeftShift,
    AimHold    = Enum.UserInputType.MouseButton2,
    Categories = {"Combat", "Movement", "Render", "Player", "Misc"},
    PanelWidth = 170,
    RowHeight  = 26,
    Accent     = Color3.fromRGB(120, 140, 255),
    Panel      = Color3.fromRGB(22, 22, 27),
    Row        = Color3.fromRGB(34, 34, 40),
    Row2       = Color3.fromRGB(28, 28, 33),
    Text       = Color3.fromRGB(230, 230, 235),
}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local lp = Players.LocalPlayer

if getgenv().TokerMenu then getgenv().TokerMenu.Unload() end

local conns, modules, panels = {}, {}, {}
local drag, slide, listening
local function connect(sig, fn) local c = sig:Connect(fn); table.insert(conns, c); return c end
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local gui = new("ScreenGui", {Name = "TokerMenu", ResetOnSpawn = false, IgnoreGuiInset = true},
    (gethui and gethui()) or game:GetService("CoreGui"))
local root = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, gui)

-- panels
for i, cat in ipairs(CFG.Categories) do
    local frame = new("Frame", {
        Name = cat, Position = UDim2.fromOffset(20 + (i - 1) * (CFG.PanelWidth + 14), 60),
        Size = UDim2.fromOffset(CFG.PanelWidth, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = CFG.Panel, BorderSizePixel = 0}, root)
    new("UICorner", {CornerRadius = UDim.new(0, 6)}, frame)
    new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, frame)
    local header = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = cat,
        TextColor3 = CFG.Text, Font = Enum.Font.GothamBold, TextSize = 14,
        AutoButtonColor = false, LayoutOrder = 0}, frame)
    local body = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = 1}, frame)
    new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, body)
    panels[cat] = body
    connect(header.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = {frame = frame, off = frame.AbsolutePosition - UIS:GetMouseLocation()}
        elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
            body.Visible = not body.Visible
        end
    end)
end

-- settings widgets
local function buildSetting(m, st, parent)
    if st.type == "slider" then
        local row = new("Frame", {Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = CFG.Row2, BorderSizePixel = 0}, parent)
        local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = CFG.Accent,
            BackgroundTransparency = 0.6, BorderSizePixel = 0}, row)
        local lbl = new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
            TextColor3 = CFG.Text, Font = Enum.Font.Gotham, TextSize = 12}, row)
        local function show()
            fill.Size = UDim2.fromScale((m.s[st.name] - st.min) / (st.max - st.min), 1)
            lbl.Text = st.name .. ": " .. m.s[st.name]
        end
        show()
        connect(row.InputBegan, function(inp)
            if inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            slide = {apply = function(x)
                local a = math.clamp((x - row.AbsolutePosition.X) / row.AbsoluteSize.X, 0, 1)
                local step = st.step or 1
                m.s[st.name] = math.floor((st.min + a * (st.max - st.min)) / step + 0.5) * step
                show()
            end}
            slide.apply(UIS:GetMouseLocation().X)
        end)
    elseif st.type == "toggle" then
        local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = CFG.Row2,
            BorderSizePixel = 0, TextColor3 = CFG.Text, Font = Enum.Font.Gotham, TextSize = 12,
            AutoButtonColor = false}, parent)
        local function show() b.Text = st.name .. ": " .. (m.s[st.name] and "ON" or "OFF") end
        show()
        connect(b.MouseButton1Click, function() m.s[st.name] = not m.s[st.name]; show() end)
    end
end

-- module registry
local function addModule(def)
    local m = {name = def.name, enabled = false, s = {}, bind = nil, conns = {}}
    for _, st in ipairs(def.settings or {}) do m.s[st.name] = st.default end
    table.insert(modules, m)

    local holder = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = #modules}, panels[def.cat])
    new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, holder)
    local btn = new("TextButton", {Size = UDim2.new(1, 0, 0, CFG.RowHeight), BackgroundColor3 = CFG.Row,
        BorderSizePixel = 0, Text = "  " .. def.name, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CFG.Text, Font = Enum.Font.Gotham, TextSize = 13, AutoButtonColor = false, LayoutOrder = 0}, holder)
    local sets = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, Visible = false, LayoutOrder = 1}, holder)
    new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, sets)

    for _, st in ipairs(def.settings or {}) do buildSetting(m, st, sets) end

    local bindBtn = new("TextButton", {Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = CFG.Row2,
        BorderSizePixel = 0, Text = "Bind: None", TextColor3 = CFG.Text, Font = Enum.Font.Gotham,
        TextSize = 12, AutoButtonColor = false}, sets)
    connect(bindBtn.MouseButton1Click, function()
        listening = {m = m, btn = bindBtn}
        bindBtn.Text = "Bind: ..."
    end)
    m.bindBtn = bindBtn

    function m:Bind(sig, fn) table.insert(self.conns, sig:Connect(fn)) end
    function m:Set(state)
        if state == self.enabled then return end
        self.enabled = state
        if state then
            def.enable(self)
        else
            for _, c in ipairs(self.conns) do c:Disconnect() end
            self.conns = {}
            if def.disable then def.disable(self) end
        end
        TS:Create(btn, TweenInfo.new(0.12), {BackgroundColor3 = state and CFG.Accent or CFG.Row}):Play()
    end

    connect(btn.MouseButton1Click, function() m:Set(not m.enabled) end)
    connect(btn.MouseButton2Click, function() sets.Visible = not sets.Visible end)
    return m
end

-- input
connect(UIS.InputBegan, function(inp, gp)
    if listening and inp.UserInputType == Enum.UserInputType.Keyboard then
        local l = listening; listening = nil
        if inp.KeyCode == Enum.KeyCode.Escape then
            l.m.bind = nil; l.btn.Text = "Bind: None"
        else
            l.m.bind = inp.KeyCode; l.btn.Text = "Bind: " .. inp.KeyCode.Name
        end
        return
    end
    if gp or inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if inp.KeyCode == CFG.MenuKey then root.Visible = not root.Visible
    elseif inp.KeyCode == CFG.UnloadKey then getgenv().TokerMenu.Unload()
    else
        for _, m in ipairs(modules) do
            if m.bind == inp.KeyCode then m:Set(not m.enabled) end
        end
    end
end)
connect(UIS.InputChanged, function(inp)
    if inp.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local mp = UIS:GetMouseLocation()
    if drag then drag.frame.Position = UDim2.fromOffset(mp.X + drag.off.X, mp.Y + drag.off.Y) end
    if slide then slide.apply(mp.X) end
end)
connect(UIS.InputEnded, function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil; slide = nil end
end)

-- helpers
local function char() return lp.Character end
local function hum() local c = char(); return c and c:FindFirstChildOfClass("Humanoid") end
local function hrp() local c = char(); return c and c:FindFirstChild("HumanoidRootPart") end

-- COMBAT
local function nearest(m)
    local cam = workspace.CurrentCamera
    local center = UIS:GetMouseLocation()
    local best, bd = nil, m.s.FOV
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and not (m.s["Team Check"] and p.Team == lp.Team) then
            local c = p.Character
            local head = c and c:FindFirstChild("Head")
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if head and h and h.Health > 0 then
                local pos, on = cam:WorldToViewportPoint(head.Position)
                local d = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                if on and d < bd then
                    local visible = true
                    if m.s["Wall Check"] then
                        local rp = RaycastParams.new()
                        rp.FilterType = Enum.RaycastFilterType.Exclude
                        rp.FilterDescendantsInstances = {char()}
                        local hit = workspace:Raycast(cam.CFrame.Position, head.Position - cam.CFrame.Position, rp)
                        visible = not hit or hit.Instance:IsDescendantOf(c)
                    end
                    if visible then best, bd = head, d end
                end
            end
        end
    end
    return best
end

addModule({name = "Aimbot", cat = "Combat",
    settings = {
        {type = "slider", name = "FOV", min = 50, max = 500, default = 150},
        {type = "slider", name = "Smooth", min = 1, max = 20, default = 5},
        {type = "toggle", name = "Team Check", default = true},
        {type = "toggle", name = "Wall Check", default = true},
    },
    enable = function(m)
        local circle = Drawing.new("Circle")
        circle.Thickness = 1; circle.NumSides = 64; circle.Filled = false
        circle.Color = CFG.Accent; circle.Visible = true
        m.circle = circle
        m:Bind(RS.RenderStepped, function()
            local mp = UIS:GetMouseLocation()
            circle.Position = mp; circle.Radius = m.s.FOV
            if not UIS:IsMouseButtonPressed(CFG.AimHold) then return end
            local t = nearest(m)
            if not t then return end
            local pos = workspace.CurrentCamera:WorldToViewportPoint(t.Position)
            mousemoverel((pos.X - mp.X) / m.s.Smooth, (pos.Y - mp.Y) / m.s.Smooth)
        end)
    end,
    disable = function(m) if m.circle then m.circle:Remove(); m.circle = nil end end,
})

-- MOVEMENT
addModule({name = "Speed", cat = "Movement",
    settings = {{type = "slider", name = "Speed", min = 16, max = 200, default = 50}},
    enable = function(m)
        local h = hum(); m.orig = h and h.WalkSpeed or 16
        m:Bind(RS.Heartbeat, function()
            local hu = hum(); if hu then hu.WalkSpeed = m.s.Speed end
        end)
    end,
    disable = function(m) local h = hum(); if h then h.WalkSpeed = m.orig end end,
})

addModule({name = "Fly", cat = "Movement",
    settings = {{type = "slider", name = "Speed", min = 10, max = 300, default = 60}},
    enable = function(m)
        local r = hrp(); if not r then return end
        local bv = new("BodyVelocity", {MaxForce = Vector3.one * 1e9, Velocity = Vector3.zero}, r)
        local bg = new("BodyGyro", {MaxTorque = Vector3.one * 1e9, P = 1e4}, r)
        m.objs = {bv, bg}
        m:Bind(RS.RenderStepped, function()
            local cf = workspace.CurrentCamera.CFrame
            local d = Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) then d += cf.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then d -= cf.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then d += cf.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then d -= cf.RightVector end
            if UIS:IsKeyDown(CFG.FlyUp) then d += Vector3.yAxis end
            if UIS:IsKeyDown(CFG.FlyDown) then d -= Vector3.yAxis end
            bv.Velocity = d.Magnitude > 0 and d.Unit * m.s.Speed or Vector3.zero
            bg.CFrame = cf
        end)
    end,
    disable = function(m)
        for _, o in ipairs(m.objs or {}) do o:Destroy() end
        m.objs = nil
    end,
})

addModule({name = "Noclip", cat = "Movement",
    enable = function(m)
        m.changed = {}
        m:Bind(RS.Stepped, function()
            local c = char(); if not c then return end
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    m.changed[p] = true; p.CanCollide = false
                end
            end
        end)
    end,
    disable = function(m)
        for p in pairs(m.changed or {}) do if p.Parent then p.CanCollide = true end end
        m.changed = nil
    end,
})

addModule({name = "Infinite Jump", cat = "Movement",
    enable = function(m)
        m:Bind(UIS.JumpRequest, function()
            local h = hum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
    end,
})

-- RENDER
addModule({name = "ESP", cat = "Render",
    settings = {
        {type = "slider", name = "Fill", min = 0, max = 100, default = 70, step = 5},
        {type = "toggle", name = "Team Check", default = false},
    },
    enable = function(m)
        m.hl = {}
        m:Bind(RS.Heartbeat, function()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= lp then
                    local c, h = p.Character, m.hl[p]
                    if not c or (m.s["Team Check"] and p.Team == lp.Team) then
                        if h then h:Destroy(); m.hl[p] = nil end
                    else
                        if not h or h.Adornee ~= c then
                            if h then h:Destroy() end
                            h = new("Highlight", {Adornee = c, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, gui)
                            m.hl[p] = h
                        end
                        h.FillTransparency = m.s.Fill / 100
                        h.FillColor = p.TeamColor.Color
                        h.OutlineColor = Color3.new(1, 1, 1)
                    end
                end
            end
        end)
        m:Bind(Players.PlayerRemoving, function(p)
            if m.hl[p] then m.hl[p]:Destroy(); m.hl[p] = nil end
        end)
    end,
    disable = function(m)
        for _, h in pairs(m.hl or {}) do h:Destroy() end
        m.hl = nil
    end,
})

-- PLAYER
addModule({name = "God Mode", cat = "Player",
    enable = function(m)
        m:Bind(RS.Heartbeat, function()
            local h = hum(); if h then h.Health = h.MaxHealth end
        end)
    end,
})

-- MISC
addModule({name = "Anti AFK", cat = "Misc",
    enable = function(m)
        local vu = game:GetService("VirtualUser")
        m:Bind(lp.Idled, function()
            vu:CaptureController(); vu:ClickButton2(Vector2.zero)
        end)
    end,
})

getgenv().TokerMenu = {Unload = function()
    for _, m in ipairs(modules) do m:Set(false) end
    for _, c in ipairs(conns) do c:Disconnect() end
    gui:Destroy()
    getgenv().TokerMenu = nil
end}
