-- TOKER CLICKGUI // LIQUID GLASS // MOBILE + PC
local CFG = {
    MenuKey    = Enum.KeyCode.RightShift,
    UnloadKey  = Enum.KeyCode.End,
    FlyUp      = Enum.KeyCode.Space,
    FlyDown    = Enum.KeyCode.LeftShift,
    Categories = {"Combat", "Movement", "Render", "Player", "Misc"},
    WindowSize = UDim2.fromScale(0.6, 0.8),
    WindowMin  = Vector2.new(340, 230),
    WindowMax  = Vector2.new(520, 400),
    BlurSize   = 18,
    Accent     = Color3.fromRGB(120, 160, 255),
    GlassColor = Color3.fromRGB(150, 165, 205),
    GlassTrans = 0.68,
    CellTrans  = 0.85,
    Text       = Color3.fromRGB(248, 250, 255),
}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer

if getgenv().TokerMenu then getgenv().TokerMenu.Unload() end

local conns, modules, pages, scrolls, tabIndex = {}, {}, {}, {}, {}
local drag, slide
local menuOpen, currentTab = false, nil
local flyUp, flyDown, upInput, downInput = false, false, nil, nil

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
local function isPointer(inp)
    return inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch
end

local gui = new("ScreenGui", {Name = "TokerMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 100}, (gethui and gethui()) or game:GetService("CoreGui"))
local blur = new("BlurEffect", {Size = 0, Enabled = false}, Lighting)

-- look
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
    new("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, f)
end

local function label(props, parent)
    local class = props.Class or "TextLabel"
    props.Class = nil
    props.TextColor3 = CFG.Text
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextStrokeTransparency = 0.6
    return new(class, props, parent)
end

local function ripple(btn)
    local size = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 1.8
    local r = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(0, 0), BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.5, BorderSizePixel = 0}, btn)
    new("UICorner", {CornerRadius = UDim.new(1, 0)}, r)
    tw(r, 0.5, {Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1})
    task.delay(0.55, function() r:Destroy() end)
end

local function interactive(btn)
    local sc = new("UIScale", {}, btn)
    btn.ClipsDescendants = true
    btn.MouseEnter:Connect(function()
        if not btn:GetAttribute("on") then tw(btn, 0.15, {BackgroundTransparency = CFG.CellTrans - 0.08}) end
    end)
    btn.MouseLeave:Connect(function()
        tw(sc, 0.2, {Scale = 1})
        tw(btn, 0.2, {BackgroundTransparency = btn:GetAttribute("on") and 0.4 or CFG.CellTrans})
    end)
    btn.MouseButton1Down:Connect(function()
        tw(sc, 0.08, {Scale = 0.95})
        ripple(btn)
    end)
    btn.MouseButton1Up:Connect(function()
        tw(sc, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
    end)
end

-- toast
local toastCur
local function toast(text)
    if toastCur then toastCur:Destroy() end
    local t = new("CanvasGroup", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40),
        Size = UDim2.fromOffset(190, 38), GroupTransparency = 1}, gui)
    glassFrame(t, 19)
    new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text,
        TextColor3 = CFG.Text, Font = Enum.Font.GothamMedium, TextSize = 14, TextStrokeTransparency = 0.6}, t)
    toastCur = t
    tw(t, 0.4, {GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0, 70)}, Enum.EasingStyle.Back)
    task.delay(1.5, function()
        if toastCur == t then
            tw(t, 0.3, {GroupTransparency = 1, Position = UDim2.new(0.5, 0, 0, 50)})
            task.delay(0.35, function() t:Destroy() end)
        end
    end)
end

-- drag (works for mouse and touch)
local function makeDraggable(handle, target, onTap)
    handle.InputBegan:Connect(function(inp)
        if not isPointer(inp) then return end
        drag = {input = inp, start = inp.Position, pos = target.Position, target = target, moved = 0, onTap = onTap}
    end)
end

-- window
local window = new("CanvasGroup", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56),
    Size = CFG.WindowSize, GroupTransparency = 1, Visible = false}, gui)
glassFrame(window, 20)
new("UISizeConstraint", {MinSize = CFG.WindowMin, MaxSize = CFG.WindowMax}, window)
local wscale = new("UIScale", {Scale = 0.9}, window)

local titlebar = new("Frame", {Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.75, BorderSizePixel = 0}, window)
new("UICorner", {CornerRadius = UDim.new(0, 20)}, titlebar)
new("UIGradient", {Transparency = NumberSequence.new({kp(0, 0), kp(1, 1)}), Rotation = 90}, titlebar)
label({Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(16, 0), BackgroundTransparency = 1,
    Text = "TOKER", Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left}, titlebar)
local closeBtn = label({Class = "TextButton", Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -40, 0, 0),
    BackgroundTransparency = 1, Text = "x", TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = false}, titlebar)
makeDraggable(titlebar, window)

local tabsBar = new("Frame", {Position = UDim2.fromOffset(8, 40), Size = UDim2.new(1, -16, 0, 30),
    BackgroundTransparency = 1}, window)
local N = #CFG.Categories
local indicator = new("Frame", {Size = UDim2.new(1 / N, -4, 1, 0), Position = UDim2.new(0, 2, 0, 0),
    BackgroundColor3 = CFG.Accent, BackgroundTransparency = 0.45, BorderSizePixel = 0}, tabsBar)
new("UICorner", {CornerRadius = UDim.new(0, 10)}, indicator)
new("UIStroke", {Color = Color3.new(1, 1, 1), Transparency = 0.6, Thickness = 1}, indicator)

local holder = new("Frame", {Position = UDim2.fromOffset(8, 74), Size = UDim2.new(1, -16, 1, -82),
    BackgroundTransparency = 1, ClipsDescendants = true}, window)

local function selectTab(name)
    if name == currentTab then return end
    local oldName = currentTab
    local old = oldName and pages[oldName]
    if old then
        tw(old, 0.15, {GroupTransparency = 1})
        task.delay(0.16, function() if currentTab ~= oldName then old.Visible = false end end)
    end
    currentTab = name
    local pg = pages[name]
    pg.Visible = true
    pg.GroupTransparency = 1
    pg.Position = UDim2.fromOffset(18, 0)
    tw(pg, 0.3, {GroupTransparency = 0, Position = UDim2.fromOffset(0, 0)})
    tw(indicator, 0.35, {Position = UDim2.new((tabIndex[name] - 1) / N, 2, 0, 0)}, Enum.EasingStyle.Back)
end

for i, cat in ipairs(CFG.Categories) do
    tabIndex[cat] = i
    local tbtn = label({Class = "TextButton", Size = UDim2.new(1 / N, 0, 1, 0),
        Position = UDim2.new((i - 1) / N, 0, 0, 0), BackgroundTransparency = 1, Text = cat,
        TextScaled = true, AutoButtonColor = false}, tabsBar)
    new("UITextSizeConstraint", {MaxTextSize = 13, MinTextSize = 8}, tbtn)
    new("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4)}, tbtn)
    tbtn.MouseButton1Click:Connect(function() selectTab(cat) end)

    local page = new("CanvasGroup", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, holder)
    local sc = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.new(1, 1, 1),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
        ScrollingDirection = Enum.ScrollingDirection.Y}, page)
    new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, sc)
    new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)}, sc)
    pages[cat] = page
    scrolls[cat] = sc
end

-- open / close
local function openMenu()
    menuOpen = true
    window.Visible = true
    blur.Enabled = true
    tw(blur, 0.4, {Size = CFG.BlurSize})
    window.GroupTransparency = 1
    wscale.Scale = 0.88
    tw(window, 0.35, {GroupTransparency = 0})
    tw(wscale, 0.5, {Scale = 1}, Enum.EasingStyle.Back)
end
local function closeMenu()
    menuOpen = false
    tw(blur, 0.25, {Size = 0})
    tw(window, 0.2, {GroupTransparency = 1})
    tw(wscale, 0.2, {Scale = 0.92})
    task.delay(0.25, function()
        if not menuOpen then window.Visible = false; blur.Enabled = false end
    end)
end
closeBtn.MouseButton1Click:Connect(closeMenu)

-- floating toggle button
local fab = label({Class = "TextButton", Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 14, 0.45, 0),
    Text = "T", Font = Enum.Font.GothamBold, TextSize = 20, AutoButtonColor = false}, gui)
glassFrame(fab, 23)
local fabScale = new("UIScale", {}, fab)
fab.InputBegan:Connect(function(inp)
    if not isPointer(inp) then return end
    tw(fabScale, 0.1, {Scale = 0.9})
    drag = {input = inp, start = inp.Position, pos = fab.Position, target = fab, moved = 0,
        onTap = function() if menuOpen then closeMenu() else openMenu() end end}
end)

-- fly buttons
local function flyButton(text, y)
    local b = label({Class = "TextButton", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, y, 0),
        Size = UDim2.fromOffset(56, 56), Text = text, Font = Enum.Font.GothamBold, TextSize = 13,
        AutoButtonColor = false, Visible = false}, gui)
    glassFrame(b, 18)
    local s = new("UIScale", {}, b)
    return b, s
end
local upBtn, upScale = flyButton("UP", 0.34)
local downBtn, downScale = flyButton("DOWN", 0.5)
upBtn.InputBegan:Connect(function(inp)
    if isPointer(inp) then flyUp = true; upInput = inp; tw(upScale, 0.1, {Scale = 0.9}) end
end)
downBtn.InputBegan:Connect(function(inp)
    if isPointer(inp) then flyDown = true; downInput = inp; tw(downScale, 0.1, {Scale = 0.9}) end
end)
local function showFlyButtons(v)
    for _, pair in ipairs({{upBtn, upScale}, {downBtn, downScale}}) do
        pair[1].Visible = v
        if v then pair[2].Scale = 0.4; tw(pair[2], 0.4, {Scale = 1}, Enum.EasingStyle.Back) end
    end
    if not v then flyUp, flyDown = false, false end
end

-- settings widgets
local function buildSetting(m, st, parent, order)
    if st.type == "slider" then
        local row = new("Frame", {Size = UDim2.new(1, 0, 0, 32), LayoutOrder = order, ClipsDescendants = true}, parent)
        cell(row)
        local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = CFG.Accent,
            BackgroundTransparency = 0.3, BorderSizePixel = 0}, row)
        new("UICorner", {CornerRadius = UDim.new(0, 10)}, fill)
        local lbl = label({Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextSize = 12}, row)
        local function show(animated)
            local sz = UDim2.fromScale((m.s[st.name] - st.min) / (st.max - st.min), 1)
            if animated then tw(fill, 0.08, {Size = sz}) else fill.Size = sz end
            lbl.Text = st.name .. ": " .. m.s[st.name]
        end
        show(false)
        row.InputBegan:Connect(function(inp)
            if not isPointer(inp) then return end
            slide = {input = inp, apply = function(x)
                local a = math.clamp((x - row.AbsolutePosition.X) / row.AbsoluteSize.X, 0, 1)
                local step = st.step or 1
                m.s[st.name] = math.floor((st.min + a * (st.max - st.min)) / step + 0.5) * step
                show(true)
            end}
            for _, s in pairs(scrolls) do s.ScrollingEnabled = false end
            slide.apply(inp.Position.X)
        end)
    elseif st.type == "toggle" then
        local b = label({Class = "TextButton", Size = UDim2.new(1, 0, 0, 32), Text = st.name, TextSize = 12,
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

-- module rows
local function makeRow(def)
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = #modules}, scrolls[def.cat].Parent and scrolls[def.cat])
    new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, row)
    local bar = new("Frame", {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = 0}, row)
    return row, bar
end

local function addModule(def)
    local m = {name = def.name, enabled = false, s = {}, conns = {}}
    for _, st in ipairs(def.settings or {}) do m.s[st.name] = st.default end
    table.insert(modules, m)

    local row, bar = makeRow(def)
    local hasSettings = def.settings and #def.settings > 0
    local main = label({Class = "TextButton", Size = hasSettings and UDim2.new(1, -42, 1, 0) or UDim2.fromScale(1, 1),
        Text = def.name, TextSize = 13, AutoButtonColor = false}, bar)
    cell(main)
    interactive(main)

    if hasSettings then
        local sets = new("Frame", {Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
            ClipsDescendants = true, LayoutOrder = 1}, row)
        local inner = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1}, sets)
        new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 6)}, inner)
        new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, inner)
        for i, st in ipairs(def.settings) do buildSetting(m, st, inner, i) end

        local gear = label({Class = "TextButton", Size = UDim2.new(0, 36, 1, 0), Position = UDim2.new(1, -36, 0, 0),
            Text = ">", TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = false}, bar)
        cell(gear)
        interactive(gear)
        local open = false
        gear.MouseButton1Click:Connect(function()
            open = not open
            tw(sets, 0.35, {Size = UDim2.new(1, 0, 0, open and inner.AbsoluteSize.Y or 0)})
            tw(gear, 0.3, {Rotation = open and 90 or 0}, Enum.EasingStyle.Back)
        end)
    end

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
        main:SetAttribute("on", state)
        tw(main, 0.3, {BackgroundColor3 = state and CFG.Accent or Color3.new(1, 1, 1),
            BackgroundTransparency = state and 0.4 or CFG.CellTrans})
        if not silent then toast(def.name .. "  " .. (state and "ON" or "OFF")) end
    end
    main.MouseButton1Click:Connect(function() m:Set(not m.enabled) end)
    return m
end

local function addAction(def)
    local row, bar = makeRow(def)
    local b = label({Class = "TextButton", Size = UDim2.fromScale(1, 1), Text = def.name, TextSize = 13,
        AutoButtonColor = false}, bar)
    cell(b)
    interactive(b)
    b.MouseButton1Click:Connect(def.run)
end

-- input
connect(UIS.InputBegan, function(inp, gp)
    if gp or inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if inp.KeyCode == CFG.MenuKey then
        if menuOpen then closeMenu() else openMenu() end
    elseif inp.KeyCode == CFG.UnloadKey then
        getgenv().TokerMenu.Unload()
    end
end)
connect(UIS.InputChanged, function(inp)
    local mouse = inp.UserInputType == Enum.UserInputType.MouseMovement
    if drag and (mouse or inp == drag.input) then
        local d = inp.Position - drag.start
        drag.moved = math.max(drag.moved, math.sqrt(d.X * d.X + d.Y * d.Y))
        local p = drag.pos
        drag.target.Position = UDim2.new(p.X.Scale, p.X.Offset + d.X, p.Y.Scale, p.Y.Offset + d.Y)
    end
    if slide and (mouse or inp == slide.input) then slide.apply(inp.Position.X) end
end)
connect(UIS.InputEnded, function(inp)
    local mouseUp = inp.UserInputType == Enum.UserInputType.MouseButton1
    if drag and (mouseUp or inp == drag.input) then
        local d = drag
        drag = nil
        if d.target == fab then tw(fabScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end
        if d.onTap and d.moved < 8 then d.onTap() end
    end
    if slide and (mouseUp or inp == slide.input) then
        slide = nil
        for _, s in pairs(scrolls) do s.ScrollingEnabled = true end
    end
    if flyUp and (mouseUp or inp == upInput) then flyUp = false; tw(upScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end
    if flyDown and (mouseUp or inp == downInput) then flyDown = false; tw(downScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end
end)

-- helpers
local function char() return lp.Character end
local function hum() local c = char(); return c and c:FindFirstChildOfClass("Humanoid") end
local function hrp() local c = char(); return c and c:FindFirstChild("HumanoidRootPart") end

-- COMBAT
local function nearest(m, cam)
    local center = cam.ViewportSize / 2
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
        {type = "slider", name = "FOV", min = 50, max = 400, default = 160},
        {type = "slider", name = "Smooth", min = 1, max = 20, default = 4},
        {type = "toggle", name = "Team Check", default = true},
        {type = "toggle", name = "Wall Check", default = true},
        {type = "toggle", name = "Hold RMB (PC)", default = false},
    },
    enable = function(m)
        local circle = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            BackgroundTransparency = 1, Size = UDim2.fromOffset(m.s.FOV * 2, m.s.FOV * 2)}, gui)
        new("UICorner", {CornerRadius = UDim.new(1, 0)}, circle)
        new("UIStroke", {Color = Color3.new(1, 1, 1), Transparency = 0.4, Thickness = 1.5}, circle)
        m.circle = circle
        RS:BindToRenderStep("TokerAim", Enum.RenderPriority.Camera.Value + 1, function()
            circle.Size = UDim2.fromOffset(m.s.FOV * 2, m.s.FOV * 2)
            if m.s["Hold RMB (PC)"] and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
            local cam = workspace.CurrentCamera
            local t = nearest(m, cam)
            if not t then return end
            local look = CFrame.lookAt(cam.CFrame.Position, t.Position)
            cam.CFrame = cam.CFrame:Lerp(look, 1 / m.s.Smooth)
        end)
    end,
    disable = function(m)
        pcall(function() RS:UnbindFromRenderStep("TokerAim") end)
        if m.circle then m.circle:Destroy(); m.circle = nil end
    end,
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
        showFlyButtons(true)
        m:Bind(RS.RenderStepped, function(dt)
            local r, h = hrp(), hum()
            if not r then return end
            if h then h.PlatformStand = true end
            local cf = workspace.CurrentCamera.CFrame
            local md = h and h.MoveDirection or Vector3.zero
            local d = Vector3.zero
            if md.Magnitude > 0.01 then
                local fl = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
                local fr = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
                fl = fl.Magnitude > 0 and fl.Unit or Vector3.zero
                fr = fr.Magnitude > 0 and fr.Unit or Vector3.zero
                d = cf.LookVector * md:Dot(fl) + cf.RightVector * md:Dot(fr)
            else
                if UIS:IsKeyDown(Enum.KeyCode.W) then d += cf.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.S) then d -= cf.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.D) then d += cf.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.A) then d -= cf.RightVector end
            end
            if flyUp or UIS:IsKeyDown(CFG.FlyUp) then d += Vector3.yAxis end
            if flyDown or UIS:IsKeyDown(CFG.FlyDown) then d -= Vector3.yAxis end
            if d.Magnitude > 1 then d = d.Unit end
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            r.CFrame = CFrame.new(r.Position + d * m.s.Speed * dt) * cf.Rotation
        end)
    end,
    disable = function(m)
        showFlyButtons(false)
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
    closeMenu()
    task.delay(0.4, function() blur:Destroy(); gui:Destroy() end)
    getgenv().TokerMenu = nil
end}

addAction({name = "Unload", cat = "Misc", run = function() getgenv().TokerMenu.Unload() end})

selectTab(CFG.Categories[1])
openMenu()
