-- TOKER CLICKGUI // LIQUID GLASS
local CFG = {
    MenuKey    = Enum.KeyCode.RightShift,
    UnloadKey  = Enum.KeyCode.End,
    FlyUp      = Enum.KeyCode.Space,
    FlyDown    = Enum.KeyCode.LeftShift,
    AimHold    = Enum.UserInputType.MouseButton2,
    Categories = {"Combat", "Movement", "Render", "Player", "Misc"},
    PanelWidth = 270,
    PanelGap   = 18,
    StartX     = 30,
    StartY     = 80,
    Stagger    = 0.05,
    BlurSize   = 24,
    Accent     = Color3.fromRGB(120, 160, 255),
    GlassColor = Color3.fromRGB(190, 205, 240),
    GlassTrans = 0.78,
    CellTrans  = 0.9,
    Text       = Color3.fromRGB(245, 247, 255),
}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer

if getgenv().TokerMenu then getgenv().TokerMenu.Unload() end

local conns, modules, panels, panelFrames, homes = {}, {}, {}, {}, {}
local drag, slide, listening, openPopup
local menuOpen = false

local function connect(sig, fn) local c = sig:Connect(fn); table.insert(conns, c); return c end
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function tw(o, t, props, style, dir)
    local tween = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tween:Play()
    return tween
end
local function kp(t, v) return NumberSequenceKeypoint.new(t, v) end

local gui = new("ScreenGui", {Name = "TokerMenu", ResetOnSpawn = false, IgnoreGuiInset = true},
    (gethui and gethui()) or game:GetService("CoreGui"))
local root = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false}, gui)
local blur = new("BlurEffect", {Size = 0, Enabled = false}, Lighting)

-- liquid glass look
local function glassFrame(f, radius)
    f.BackgroundColor3 = CFG.GlassColor
    f.BackgroundTransparency = CFG.GlassTrans
    f.BorderSizePixel = 0
    new("UICorner", {CornerRadius = UDim.new(0, radius)}, f)
    local st = new("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 1.4, Transparency = 0.2,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, f)
    new("UIGradient", {
        Transparency = NumberSequence.new({kp(0, 0), kp(0.3, 0.8), kp(0.7, 0.8), kp(1, 0.15)}),
        Rotation = 45}, st)
end

local function cell(f, radius)
    f.BackgroundColor3 = Color3.new(1, 1, 1)
    f.BackgroundTransparency = CFG.CellTrans
    f.BorderSizePixel = 0
    new("UICorner", {CornerRadius = UDim.new(0, radius or 9)}, f)
end

local function ripple(btn)
    local rel = UIS:GetMouseLocation() - btn.AbsolutePosition
    local size = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 2.6
    local r = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rel.X, rel.Y),
        Size = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.55, BorderSizePixel = 0}, btn)
    new("UICorner", {CornerRadius = UDim.new(1, 0)}, r)
    tw(r, 0.55, {Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1})
    task.delay(0.6, function() r:Destroy() end)
end

local function interactive(btn)
    local sc = new("UIScale", {}, btn)
    btn.ClipsDescendants = true
    btn.MouseEnter:Connect(function()
        if not btn:GetAttribute("on") then tw(btn, 0.15, {BackgroundTransparency = 0.8}) end
    end)
    btn.MouseLeave:Connect(function()
        tw(sc, 0.2, {Scale = 1})
        tw(btn, 0.2, {BackgroundTransparency = btn:GetAttribute("on") and 0.4 or CFG.CellTrans})
    end)
    btn.MouseButton1Down:Connect(function()
        tw(sc, 0.08, {Scale = 0.94})
        ripple(btn)
    end)
    btn.MouseButton1Up:Connect(function()
        tw(sc, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
    end)
end

local function label(props, parent)
    local class = props.Class or "TextLabel"
    props.Class = nil
    props.TextColor3 = CFG.Text
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextStrokeTransparency = 0.85
    return new(class, props, parent)
end

-- toast
local toastCur
local function toast(text)
    if toastCur then toastCur:Destroy() end
    local t = new("CanvasGroup", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30),
        Size = UDim2.fromOffset(200, 40), GroupTransparency = 1}, gui)
    glassFrame(t, 20)
    new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text,
        TextColor3 = CFG.Text, Font = Enum.Font.GothamMedium, TextSize = 14, TextStrokeTransparency = 0.85}, t)
    toastCur = t
    tw(t, 0.4, {GroupTransparency = 0, Position = UDim2.new(0.5, 0, 1, -70)}, Enum.EasingStyle.Back)
    task.delay(1.5, function()
        if toastCur == t then
            tw(t, 0.3, {GroupTransparency = 1, Position = UDim2.new(0.5, 0, 1, -50)})
            task.delay(0.35, function() t:Destroy() end)
        end
    end)
end

-- panels
for i, cat in ipairs(CFG.Categories) do
    local home = UDim2.fromOffset(CFG.StartX + (i - 1) * (CFG.PanelWidth + CFG.PanelGap), CFG.StartY)
    local frame = new("CanvasGroup", {Name = cat, Position = home,
        Size = UDim2.fromOffset(CFG.PanelWidth, 0), AutomaticSize = Enum.AutomaticSize.Y}, root)
    glassFrame(frame, 18)
    new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, frame)
    homes[frame] = home
    table.insert(panelFrames, frame)

    local header = new("Frame", {Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.75, BorderSizePixel = 0, LayoutOrder = 0}, frame)
    new("UICorner", {CornerRadius = UDim.new(0, 18)}, header)
    new("UIGradient", {Transparency = NumberSequence.new({kp(0, 0), kp(1, 1)}), Rotation = 90}, header)
    local hbtn = label({Class = "TextButton", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Text = cat, Font = Enum.Font.GothamBold, TextSize = 15, AutoButtonColor = false}, header)

    local body = new("Frame", {Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
        ClipsDescendants = true, LayoutOrder = 1}, frame)
    new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 4)}, body)
    local grid = new("UIGridLayout", {CellSize = UDim2.new(0.5, -4, 0, 32),
        CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder}, body)
    local collapsed = false
    grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if not collapsed then body.Size = UDim2.new(1, 0, 0, grid.AbsoluteContentSize.Y + 16) end
    end)
    panels[cat] = body

    hbtn.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = {frame = frame, off = frame.AbsolutePosition - UIS:GetMouseLocation()}
        elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
            collapsed = not collapsed
            tw(body, 0.35, {Size = UDim2.new(1, 0, 0, collapsed and 0 or grid.AbsoluteContentSize.Y + 16)})
        end
    end)
end

-- popup control
local function closePopup()
    local p = openPopup
    openPopup = nil
    if p then
        tw(p.frame, 0.15, {GroupTransparency = 1})
        tw(p.scale, 0.15, {Scale = 0.92})
        task.delay(0.16, function() if openPopup ~= p then p.frame.Visible = false end end)
    end
end

-- settings widgets
local function buildSetting(m, st, parent, order)
    if st.type == "slider" then
        local row = new("Frame", {Size = UDim2.new(1, 0, 0, 30), LayoutOrder = order, ClipsDescendants = true}, parent)
        cell(row)
        local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = CFG.Accent,
            BackgroundTransparency = 0.35, BorderSizePixel = 0}, row)
        new("UICorner", {CornerRadius = UDim.new(0, 9)}, fill)
        label({Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextSize = 12}, row)
        local lbl = row:FindFirstChildOfClass("TextLabel")
        local function show(animated)
            local sz = UDim2.fromScale((m.s[st.name] - st.min) / (st.max - st.min), 1)
            if animated then tw(fill, 0.1, {Size = sz}) else fill.Size = sz end
            lbl.Text = st.name .. ": " .. m.s[st.name]
        end
        show(false)
        row.InputBegan:Connect(function(inp)
            if inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            slide = {apply = function(x)
                local a = math.clamp((x - row.AbsolutePosition.X) / row.AbsoluteSize.X, 0, 1)
                local step = st.step or 1
                m.s[st.name] = math.floor((st.min + a * (st.max - st.min)) / step + 0.5) * step
                show(true)
            end}
            slide.apply(UIS:GetMouseLocation().X)
        end)
    elseif st.type == "toggle" then
        local b = label({Class = "TextButton", Size = UDim2.new(1, 0, 0, 30), Text = st.name, TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = order}, parent)
        cell(b)
        interactive(b)
        new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, b)
        local track = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(36, 18), BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.7, BorderSizePixel = 0}, b)
        new("UICorner", {CornerRadius = UDim.new(1, 0)}, track)
        local knob = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0),
            Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, track)
        new("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)
        local function show(animated)
            local on, t = m.s[st.name], animated and 0.25 or 0
            tw(track, t, {BackgroundColor3 = on and CFG.Accent or Color3.new(1, 1, 1),
                BackgroundTransparency = on and 0.1 or 0.7})
            tw(knob, t, {Position = on and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)},
                Enum.EasingStyle.Back)
        end
        show(false)
        b.MouseButton1Click:Connect(function() m.s[st.name] = not m.s[st.name]; show(true) end)
    end
end

-- module registry
local function addModule(def)
    local m = {name = def.name, enabled = false, s = {}, bind = nil, conns = {}}
    for _, st in ipairs(def.settings or {}) do m.s[st.name] = st.default end
    table.insert(modules, m)

    local btn = label({Class = "TextButton", Text = def.name, TextSize = 13, AutoButtonColor = false,
        LayoutOrder = #modules}, panels[def.cat])
    cell(btn)
    interactive(btn)

    -- popup with settings and bind
    local popup = new("CanvasGroup", {Size = UDim2.fromOffset(210, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false, GroupTransparency = 1, ZIndex = 10}, root)
    glassFrame(popup, 16)
    local pscale = new("UIScale", {Scale = 0.9}, popup)
    new("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, popup)
    new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, popup)
    label({Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = def.name,
        Font = Enum.Font.GothamBold, TextSize = 14, LayoutOrder = 0}, popup)
    for i, st in ipairs(def.settings or {}) do buildSetting(m, st, popup, i) end
    local bindBtn = label({Class = "TextButton", Size = UDim2.new(1, 0, 0, 30), Text = "Bind: None",
        TextSize = 12, AutoButtonColor = false, LayoutOrder = 99}, popup)
    cell(bindBtn)
    interactive(bindBtn)
    bindBtn.MouseButton1Click:Connect(function()
        listening = {m = m, btn = bindBtn}
        bindBtn.Text = "Press a key..."
    end)

    function m:Bind(sig, fn) table.insert(self.conns, sig:Connect(fn)) end
    function m:Set(state, silent)
        if state == self.enabled then return end
        self.enabled = state
        if state then
            def.enable(self)
        else
            for _, c in ipairs(self.conns) do c:Disconnect() end
            self.conns = {}
            if def.disable then def.disable(self) end
        end
        btn:SetAttribute("on", state)
        tw(btn, 0.3, {BackgroundColor3 = state and CFG.Accent or Color3.new(1, 1, 1),
            BackgroundTransparency = state and 0.4 or CFG.CellTrans})
        if not silent then toast(def.name .. "  " .. (state and "ON" or "OFF")) end
    end

    btn.MouseButton1Click:Connect(function() m:Set(not m.enabled) end)
    btn.MouseButton2Click:Connect(function()
        if openPopup and openPopup.frame == popup then closePopup() return end
        closePopup()
        local x = btn.AbsolutePosition.X + btn.AbsoluteSize.X + 12
        if x + 215 > workspace.CurrentCamera.ViewportSize.X then x = btn.AbsolutePosition.X - 222 end
        popup.Position = UDim2.fromOffset(x, btn.AbsolutePosition.Y)
        popup.Visible = true
        popup.GroupTransparency = 1
        pscale.Scale = 0.88
        tw(popup, 0.25, {GroupTransparency = 0})
        tw(pscale, 0.4, {Scale = 1}, Enum.EasingStyle.Back)
        openPopup = {frame = popup, scale = pscale}
    end)
    m.bindBtn = bindBtn
    return m
end

-- menu open / close
local function animateIn()
    menuOpen = true
    root.Visible = true
    blur.Enabled = true
    tw(blur, 0.5, {Size = CFG.BlurSize})
    for i, f in ipairs(panelFrames) do
        f.GroupTransparency = 1
        f.Position = homes[f] + UDim2.fromOffset(0, 30)
        task.delay((i - 1) * CFG.Stagger, function()
            if menuOpen then tw(f, 0.55, {GroupTransparency = 0, Position = homes[f]}) end
        end)
    end
end

local function animateOut()
    menuOpen = false
    closePopup()
    tw(blur, 0.3, {Size = 0})
    for _, f in ipairs(panelFrames) do
        tw(f, 0.28, {GroupTransparency = 1, Position = homes[f] + UDim2.fromOffset(0, 20)})
    end
    task.delay(0.32, function()
        if not menuOpen then root.Visible = false; blur.Enabled = false end
    end)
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
    if inp.KeyCode == CFG.MenuKey then
        if menuOpen then animateOut() else animateIn() end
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
    if drag then
        local pos = UDim2.fromOffset(mp.X + drag.off.X, mp.Y + drag.off.Y)
        drag.frame.Position = pos
        homes[drag.frame] = pos
    end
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
        m:Bind(RS.RenderStepped, function(dt)
            local r, h = hrp(), hum()
            if not r then return end
            if h then h.PlatformStand = true end
            local cf = workspace.CurrentCamera.CFrame
            local d = Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) then d += cf.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then d -= cf.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then d += cf.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then d -= cf.RightVector end
            if UIS:IsKeyDown(CFG.FlyUp) then d += Vector3.yAxis end
            if UIS:IsKeyDown(CFG.FlyDown) then d -= Vector3.yAxis end
            local step = d.Magnitude > 0 and d.Unit * m.s.Speed * dt or Vector3.zero
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            r.CFrame = CFrame.new(r.Position + step) * cf.Rotation
        end)
    end,
    disable = function(m)
        local h = hum()
        if h then
            h.PlatformStand = false
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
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
addModule({name = "Infinite Jump", cat = "Player",
    enable = function(m)
        m:Bind(UIS.JumpRequest, function()
            local h = hum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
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
    for _, m in ipairs(modules) do m:Set(false, true) end
    for _, c in ipairs(conns) do c:Disconnect() end
    animateOut()
    task.delay(0.4, function() blur:Destroy(); gui:Destroy() end)
    getgenv().TokerMenu = nil
end}

animateIn()
