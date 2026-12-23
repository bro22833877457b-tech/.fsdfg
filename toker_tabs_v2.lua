-- TOKER CLICKGUI // LIQUID GLASS // TABS (MOBILE + PC)
local CFG = {
    MenuKey    = Enum.KeyCode.RightShift,
    UnloadKey  = Enum.KeyCode.End,
    CamUpKey   = Enum.KeyCode.Space,
    CamDownKey = Enum.KeyCode.LeftShift,
    Categories = {"combat", "movement", "player", "render", "misc"},
    MenuSize   = UDim2.fromScale(0.46, 0.7),
    MenuMin    = Vector2.new(280, 200),
    MenuMax    = Vector2.new(400, 360),
    BlurSize   = 10,
    GlassTrans = 0.6,
    Text       = Color3.fromRGB(248, 250, 255),
    Theme      = 1,
    Volume     = 60,
    SoundIds   = {
        "rbxasset://sounds/electronicpingshort.mp3",
        "rbxasset://sounds/switch.mp3",
        "rbxasset://sounds/button.mp3",
    },
    PitchOn    = 1.3,
    PitchOff   = 0.75,
}

local THEMES = {
    {name = "морской",       accent = Color3.fromRGB(70, 150, 255),  glass = Color3.fromRGB(150, 178, 220)},
    {name = "малиновый",     accent = Color3.fromRGB(225, 70, 130),  glass = Color3.fromRGB(220, 155, 180)},
    {name = "черничный",     accent = Color3.fromRGB(125, 100, 220), glass = Color3.fromRGB(170, 160, 220)},
    {name = "небесный",      accent = Color3.fromRGB(100, 205, 255), glass = Color3.fromRGB(165, 210, 235)},
    {name = "огненный",      accent = Color3.fromRGB(255, 115, 50),  glass = Color3.fromRGB(230, 175, 145)},
    {name = "металлический", accent = Color3.fromRGB(175, 185, 200), glass = Color3.fromRGB(180, 185, 195)},
    {name = "прикольный",    rainbow = true,                         glass = Color3.fromRGB(175, 220, 180)},
    {name = "новогодний",    accent = Color3.fromRGB(225, 60, 70),   glass = Color3.fromRGB(200, 165, 165)},
}
local Theme = {accent = THEMES[1].accent, glass = THEMES[1].glass, rainbow = false}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local lp = Players.LocalPlayer

if getgenv().TokerMenu then getgenv().TokerMenu.Unload() end

local conns, modules, pages, scrolls, allScrolls, tabIndex = {}, {}, {}, {}, {}, {}
local drag, slide
local menuOpen, currentTab = false, nil
local camUp, camDown, upInput, downInput = false, false, nil, nil
local openMenu, closeMenu
local freecamMod, flyMod, soundMod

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
local function ks(t, c) return ColorSequenceKeypoint.new(t, c) end
local function isPointer(inp)
    return inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch
end

local gui = new("ScreenGui", {Name = "TokerMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 100}, (gethui and gethui()) or game:GetService("CoreGui"))
local blur = new("BlurEffect", {Size = 0, Enabled = false}, Lighting)

-- theme binds
local accentBinds, glassBinds = {}, {}
local function bindAccent(obj, prop, cond) table.insert(accentBinds, {obj, prop, cond}) end
local function applyAccent(instant)
    for _, b in ipairs(accentBinds) do
        if b[1].Parent and (not b[3] or b[3]()) then
            if instant then b[1][b[2]] = Theme.accent else tw(b[1], 0.4, {[b[2]] = Theme.accent}) end
        end
    end
end
local function applyGlass(instant)
    for _, f in ipairs(glassBinds) do
        if f.Parent then
            if instant then f.BackgroundColor3 = Theme.glass else tw(f, 0.5, {BackgroundColor3 = Theme.glass}) end
        end
    end
end

-- look
local function glassFrame(f, radius)
    f.BackgroundColor3 = Theme.glass
    f.BackgroundTransparency = CFG.GlassTrans
    f.BorderSizePixel = 0
    new("UICorner", {CornerRadius = UDim.new(0, radius)}, f)
    local st = new("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.15,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, f)
    local dark = Color3.fromRGB(35, 40, 55)
    new("UIGradient", {
        Color = ColorSequence.new({ks(0, Color3.new(1, 1, 1)), ks(0.3, dark), ks(0.7, dark), ks(1, Color3.new(1, 1, 1))}),
        Transparency = NumberSequence.new({kp(0, 0.05), kp(0.3, 0.4), kp(0.7, 0.4), kp(1, 0.05)}),
        Rotation = 45}, st)
    table.insert(glassBinds, f)
end

local function label(props, parent)
    local class = props.Class or "TextLabel"
    props.Class = nil
    props.TextColor3 = CFG.Text
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextStrokeTransparency = 0.5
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

local function interactive(btn, rest)
    rest = rest or 0.85
    local hover = math.max(rest - 0.1, 0)
    local sc = new("UIScale", {}, btn)
    btn.ClipsDescendants = true
    btn.MouseEnter:Connect(function()
        if not btn:GetAttribute("on") then tw(btn, 0.15, {BackgroundTransparency = hover}) end
    end)
    btn.MouseLeave:Connect(function()
        tw(sc, 0.2, {Scale = 1})
        tw(btn, 0.2, {BackgroundTransparency = btn:GetAttribute("on") and 0.45 or rest})
    end)
    btn.MouseButton1Down:Connect(function()
        tw(sc, 0.08, {Scale = 0.96})
        ripple(btn)
    end)
    btn.MouseButton1Up:Connect(function()
        tw(sc, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
    end)
end

-- sound
local pickedSound
task.spawn(function()
    for _, id in ipairs(CFG.SoundIds) do
        local snd = Instance.new("Sound")
        snd.SoundId = id
        snd.Parent = SoundService
        pcall(function() ContentProvider:PreloadAsync({snd}) end)
        local ok = snd.TimeLength > 0
        snd:Destroy()
        if ok then pickedSound = id; break end
    end
end)
local function playSound(on)
    if not soundMod or not soundMod.enabled then return end
    local snd = Instance.new("Sound")
    snd.SoundId = pickedSound or CFG.SoundIds[1]
    snd.Volume = soundMod.s.Volume / 100
    snd.PlaybackSpeed = on and CFG.PitchOn or CFG.PitchOff
    snd.Parent = SoundService
    snd:Play()
    snd.Ended:Connect(function() snd:Destroy() end)
    task.delay(4, function() if snd.Parent then snd:Destroy() end end)
end

-- toast (stacked in the right corner)
local toastHolder = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 64),
    Size = UDim2.fromOffset(200, 200), BackgroundTransparency = 1}, gui)
new("UIListLayout", {Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right,
    SortOrder = Enum.SortOrder.LayoutOrder}, toastHolder)
local toastCount = 0
local function toast(text, on)
    toastCount += 1
    local wrap = new("Frame", {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1,
        LayoutOrder = toastCount}, toastHolder)
    local t = new("CanvasGroup", {Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(60, 0),
        GroupTransparency = 1}, wrap)
    glassFrame(t, 16)
    local dot = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
        Size = UDim2.fromOffset(8, 8), BorderSizePixel = 0,
        BackgroundColor3 = on and Color3.fromRGB(90, 230, 140) or Color3.fromRGB(240, 90, 90)}, t)
    new("UICorner", {CornerRadius = UDim.new(1, 0)}, dot)
    new("TextLabel", {Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = CFG.Text, Font = Enum.Font.GothamMedium, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5}, t)
    local kids = {}
    for _, c in ipairs(toastHolder:GetChildren()) do
        if c:IsA("Frame") then table.insert(kids, c) end
    end
    table.sort(kids, function(x, y) return x.LayoutOrder < y.LayoutOrder end)
    while #kids > 4 do table.remove(kids, 1):Destroy() end
    tw(t, 0.4, {GroupTransparency = 0, Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Back)
    task.delay(2, function()
        if not wrap.Parent then return end
        tw(t, 0.3, {GroupTransparency = 1, Position = UDim2.fromOffset(40, 0)})
        task.delay(0.3, function()
            if wrap.Parent then
                tw(wrap, 0.2, {Size = UDim2.new(1, 0, 0, 0)})
                task.delay(0.22, function() wrap:Destroy() end)
            end
        end)
    end)
end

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

-- freecam on-screen buttons
local function camButton(text, x, y, size)
    local b = label({Class = "TextButton", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, y, 0),
        Size = UDim2.fromOffset(size, size), Text = text, Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false, Visible = false}, gui)
    glassFrame(b, size >= 56 and 18 or 14)
    local s = new("UIScale", {}, b)
    b.MouseButton1Down:Connect(function() tw(s, 0.08, {Scale = 0.9}) end)
    b.MouseButton1Up:Connect(function() tw(s, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end)
    return b, s
end
local upBtn, upScale = camButton("UP", -18, 0.34, 56)
local downBtn, downScale = camButton("DOWN", -18, 0.5, 56)
local spdUpBtn = camButton("SPD+", -84, 0.34, 46)
local spdDownBtn = camButton("SPD-", -84, 0.5, 46)
upBtn.InputBegan:Connect(function(inp)
    if isPointer(inp) then camUp = true; upInput = inp end
end)
downBtn.InputBegan:Connect(function(inp)
    if isPointer(inp) then camDown = true; downInput = inp end
end)
local function showCamButtons(v)
    for _, b in ipairs({upBtn, downBtn, spdUpBtn, spdDownBtn}) do
        local was = b.Visible
        b.Visible = v
        local sc = b:FindFirstChildOfClass("UIScale")
        if v and not was and sc then sc.Scale = 0.4; tw(sc, 0.4, {Scale = 1}, Enum.EasingStyle.Back) end
    end
    if not v then camUp, camDown = false, false end
end
local function adjustCamSpeed(factor)
    local m = (flyMod and flyMod.enabled and flyMod) or (freecamMod and freecamMod.enabled and freecamMod)
    if not m then return end
    local lo = m == flyMod and 5 or 1
    local nv = math.clamp(math.floor(m.s.Speed * factor + 0.5), lo, 300)
    if nv == m.s.Speed then nv = math.clamp(nv + (factor > 1 and 1 or -1), lo, 300) end
    m.s.Speed = nv
    if m.ui and m.ui.Speed then m.ui.Speed(true) end
    toast("Скорость: " .. nv, true)
end
spdUpBtn.MouseButton1Click:Connect(function() adjustCamSpeed(1.25) end)
spdDownBtn.MouseButton1Click:Connect(function() adjustCamSpeed(0.8) end)

-- layout: tabs on top, one panel below
local root = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false}, gui)
local layout = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = CFG.MenuSize, BackgroundTransparency = 1}, root)
new("UISizeConstraint", {MinSize = CFG.MenuMin, MaxSize = CFG.MenuMax}, layout)
local lscale = new("UIScale", {}, layout)

local tabNames = {}
for _, c in ipairs(CFG.Categories) do table.insert(tabNames, c) end
table.insert(tabNames, "themes")
local N = #tabNames

local tabsBar = new("CanvasGroup", {Size = UDim2.new(1, 0, 0, 30)}, layout)
glassFrame(tabsBar, 15)
local indicator = new("Frame", {Size = UDim2.new(1 / N, -6, 1, -6), Position = UDim2.new(0, 3, 0, 3),
    BackgroundColor3 = Theme.accent, BackgroundTransparency = 0.4, BorderSizePixel = 0}, tabsBar)
new("UICorner", {CornerRadius = UDim.new(0, 12)}, indicator)
bindAccent(indicator, "BackgroundColor3")

local panel = new("CanvasGroup", {Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36)}, layout)
glassFrame(panel, 16)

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
    pg.Position = UDim2.fromOffset(16, 0)
    tw(pg, 0.3, {GroupTransparency = 0, Position = UDim2.fromOffset(0, 0)})
    tw(indicator, 0.35, {Position = UDim2.new((tabIndex[name] - 1) / N, 3, 0, 3)}, Enum.EasingStyle.Back)
end

for i, name in ipairs(tabNames) do
    tabIndex[name] = i
    local tbtn = label({Class = "TextButton", Size = UDim2.new(1 / N, 0, 1, 0),
        Position = UDim2.new((i - 1) / N, 0, 0, 0), BackgroundTransparency = 1, Text = name,
        TextScaled = true, AutoButtonColor = false}, tabsBar)
    new("UITextSizeConstraint", {MaxTextSize = 11, MinTextSize = 7}, tbtn)
    new("UIPadding", {PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3)}, tbtn)
    tbtn.MouseButton1Click:Connect(function() selectTab(name) end)

    local page = new("CanvasGroup", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, panel)
    local sc = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.new(1, 1, 1),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
        ScrollingDirection = Enum.ScrollingDirection.Y}, page)
    new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, sc)
    new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)}, sc)
    pages[name] = page
    scrolls[name] = sc
    table.insert(allScrolls, sc)
end

-- settings widgets
local function buildSetting(m, st, parent, order)
    if st.type == "slider" then
        local row = new("Frame", {Size = UDim2.new(1, 0, 0, 28), LayoutOrder = order, ClipsDescendants = true,
            BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, BorderSizePixel = 0}, parent)
        new("UICorner", {CornerRadius = UDim.new(0, 8)}, row)
        local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.accent,
            BackgroundTransparency = 0.3, BorderSizePixel = 0}, row)
        new("UICorner", {CornerRadius = UDim.new(0, 8)}, fill)
        bindAccent(fill, "BackgroundColor3")
        local lbl = label({Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextSize = 11}, row)
        local function show(animated)
            local sz = UDim2.fromScale((m.s[st.name] - st.min) / (st.max - st.min), 1)
            if animated then tw(fill, 0.08, {Size = sz}) else fill.Size = sz end
            lbl.Text = st.name .. ": " .. m.s[st.name]
        end
        show(false)
        m.ui = m.ui or {}
        m.ui[st.name] = show
        row.InputBegan:Connect(function(inp)
            if not isPointer(inp) then return end
            slide = {input = inp, apply = function(x)
                local a = math.clamp((x - row.AbsolutePosition.X) / row.AbsoluteSize.X, 0, 1)
                local step = st.step or 1
                m.s[st.name] = math.floor((st.min + a * (st.max - st.min)) / step + 0.5) * step
                show(true)
            end}
            for _, s in ipairs(allScrolls) do s.ScrollingEnabled = false end
            slide.apply(inp.Position.X)
        end)
    elseif st.type == "toggle" then
        local b = label({Class = "TextButton", Size = UDim2.new(1, 0, 0, 28), Text = st.name, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = order,
            BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, BorderSizePixel = 0}, parent)
        new("UICorner", {CornerRadius = UDim.new(0, 8)}, b)
        interactive(b, 0.88)
        new("UIPadding", {PaddingLeft = UDim.new(0, 8)}, b)
        local track = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(32, 16), BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.7, BorderSizePixel = 0}, b)
        new("UICorner", {CornerRadius = UDim.new(1, 0)}, track)
        bindAccent(track, "BackgroundColor3", function() return m.s[st.name] end)
        local knob = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0),
            Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, track)
        new("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)
        local function show(animated)
            local on, t = m.s[st.name], animated and 0.25 or 0
            tw(track, t, {BackgroundColor3 = on and Theme.accent or Color3.new(1, 1, 1),
                BackgroundTransparency = on and 0.1 or 0.7})
            tw(knob, t, {Position = on and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)},
                Enum.EasingStyle.Back)
        end
        show(false)
        b.MouseButton1Click:Connect(function() m.s[st.name] = not m.s[st.name]; show(true) end)
    end
end

-- rows
local function makeRow(def)
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = #modules + 1}, scrolls[def.cat])
    new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, row)
    local bar = new("Frame", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 0}, row)
    return row, bar
end

local function rowButton(text, parent)
    local b = label({Class = "TextButton", Size = UDim2.fromScale(1, 1), Text = text, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, ZIndex = 1,
        BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, parent)
    new("UICorner", {CornerRadius = UDim.new(0, 9)}, b)
    new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 34)}, b)
    interactive(b, 1)
    return b
end

local function addModule(def)
    local m = {name = def.name, enabled = false, s = {}, conns = {}}
    for _, st in ipairs(def.settings or {}) do m.s[st.name] = st.default end
    table.insert(modules, m)

    local row, bar = makeRow(def)
    local main = rowButton(def.name, bar)
    bindAccent(main, "BackgroundColor3", function() return m.enabled end)

    if def.settings and #def.settings > 0 then
        local sets = new("Frame", {Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
            ClipsDescendants = true, LayoutOrder = 1}, row)
        local inner = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.85, BorderSizePixel = 0}, sets)
        new("UICorner", {CornerRadius = UDim.new(0, 10)}, inner)
        new("UIPadding", {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
            PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6)}, inner)
        new("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, inner)
        for i, st in ipairs(def.settings) do buildSetting(m, st, inner, i) end

        local arrow = label({Class = "TextButton", Size = UDim2.new(0, 32, 1, 0), Position = UDim2.new(1, -32, 0, 0),
            BackgroundTransparency = 1, Text = ">", TextSize = 14, Font = Enum.Font.GothamBold,
            AutoButtonColor = false, ZIndex = 2}, bar)
        local open = false
        arrow.MouseButton1Click:Connect(function()
            open = not open
            tw(sets, 0.35, {Size = UDim2.new(1, 0, 0, open and inner.AbsoluteSize.Y + 4 or 0)})
            tw(arrow, 0.3, {Rotation = open and 90 or 0}, Enum.EasingStyle.Back)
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
        tw(main, 0.3, {BackgroundColor3 = state and Theme.accent or Color3.new(1, 1, 1),
            BackgroundTransparency = state and 0.45 or 1})
        if not silent then
            toast(def.name .. (state and " включён" or " выключен"), state)
            playSound(state)
        end
    end
    main.MouseButton1Click:Connect(function() m:Set(not m.enabled) end)
    return m
end

local function addAction(def)
    local _, bar = makeRow(def)
    local b = rowButton(def.name, bar)
    b.MouseButton1Click:Connect(def.run)
end

-- themes page
local themeRows = {}
local function setTheme(i, instant)
    local t = THEMES[i]
    Theme.accent = t.accent or Theme.accent
    Theme.glass = t.glass
    Theme.rainbow = t.rainbow or false
    for j, b in ipairs(themeRows) do
        b:SetAttribute("on", j == i)
        tw(b, 0.3, {BackgroundTransparency = j == i and 0.45 or 1,
            BackgroundColor3 = j == i and Theme.accent or Color3.new(1, 1, 1)})
    end
    applyAccent(instant)
    applyGlass(instant)
end
for i, t in ipairs(THEMES) do
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = i}, scrolls.themes)
    local b = rowButton(t.name, row)
    bindAccent(b, "BackgroundColor3", function() return b:GetAttribute("on") end)
    b.MouseButton1Click:Connect(function() setTheme(i, false) end)
    themeRows[i] = b
end
connect(RS.Heartbeat, function()
    if Theme.rainbow then
        Theme.accent = Color3.fromHSV((tick() * 0.15) % 1, 0.65, 1)
        applyAccent(true)
    end
end)

-- open / close
openMenu = function()
    menuOpen = true
    root.Visible = true
    blur.Enabled = true
    tw(blur, 0.4, {Size = CFG.BlurSize})
    tabsBar.GroupTransparency = 1
    panel.GroupTransparency = 1
    lscale.Scale = 0.9
    tw(lscale, 0.5, {Scale = 1}, Enum.EasingStyle.Back)
    tw(tabsBar, 0.35, {GroupTransparency = 0})
    task.delay(0.06, function()
        if menuOpen then tw(panel, 0.35, {GroupTransparency = 0}) end
    end)
end
closeMenu = function()
    menuOpen = false
    tw(blur, 0.25, {Size = 0})
    tw(lscale, 0.2, {Scale = 0.94})
    tw(tabsBar, 0.2, {GroupTransparency = 1})
    tw(panel, 0.2, {GroupTransparency = 1})
    task.delay(0.25, function()
        if not menuOpen then root.Visible = false; blur.Enabled = false end
    end)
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
        for _, s in ipairs(allScrolls) do s.ScrollingEnabled = true end
    end
    if camUp and (mouseUp or inp == upInput) then camUp = false; tw(upScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end
    if camDown and (mouseUp or inp == downInput) then camDown = false; tw(downScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end
end)

-- helpers
local function char() return lp.Character end
local function hum() local c = char(); return c and c:FindFirstChildOfClass("Humanoid") end
local function hrp() local c = char(); return c and c:FindFirstChild("HumanoidRootPart") end
-- teammates only exist when both sides really have a team
local function isTeammate(p)
    return lp.Team ~= nil and p.Team == lp.Team
end

-- COMBAT
local function nearest(m, cam)
    local center = cam.ViewportSize / 2
    local best, bd = nil, m.s.FOV
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and not (m.s["Team Check"] and isTeammate(p)) then
            local c = p.Character
            local head = c and (c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart"))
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

addModule({name = "Aimbot", cat = "combat",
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
flyMod = addModule({name = "Fly", cat = "movement",
    settings = {
        {type = "slider", name = "Speed", min = 5, max = 300, default = 60},
        {type = "toggle", name = "Follow Camera Pitch", default = true},
    },
    enable = function(m)
        if freecamMod and freecamMod.enabled then freecamMod:Set(false, true) end
        m.vel = Vector3.zero
        showCamButtons(true)
        local function cleanup()
            if m.lv then m.lv:Destroy(); m.lv = nil end
            if m.att then m.att:Destroy(); m.att = nil end
        end
        m.cleanup = cleanup
        m:Bind(RS.RenderStepped, function(dt)
            local r, hu = hrp(), hum()
            if not r then return end
            if not (m.lv and m.lv.Parent == r) then
                cleanup()
                m.att = new("Attachment", {}, r)
                m.lv = new("LinearVelocity", {Attachment0 = m.att, MaxForce = math.huge,
                    VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
                    RelativeTo = Enum.ActuatorRelativeTo.World, VectorVelocity = Vector3.zero}, r)
            end
            if hu then hu.PlatformStand = true end
            local cf = workspace.CurrentCamera.CFrame
            local md = hu and hu.MoveDirection or Vector3.zero
            local fl = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
            local fr = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
            fl = fl.Magnitude > 0 and fl.Unit or Vector3.zero
            fr = fr.Magnitude > 0 and fr.Unit or Vector3.zero
            local fwd = m.s["Follow Camera Pitch"] and cf.LookVector or fl
            local d = Vector3.zero
            if md.Magnitude > 0.01 then
                d = fwd * md:Dot(fl) + fr * md:Dot(fr)
            else
                if UIS:IsKeyDown(Enum.KeyCode.W) then d += fwd end
                if UIS:IsKeyDown(Enum.KeyCode.S) then d -= fwd end
                if UIS:IsKeyDown(Enum.KeyCode.D) then d += fr end
                if UIS:IsKeyDown(Enum.KeyCode.A) then d -= fr end
            end
            if camUp or UIS:IsKeyDown(CFG.CamUpKey) then d += Vector3.yAxis end
            if camDown or UIS:IsKeyDown(CFG.CamDownKey) then d -= Vector3.yAxis end
            if d.Magnitude > 1 then d = d.Unit end
            m.vel = m.vel:Lerp(d * m.s.Speed, math.clamp(dt * 10, 0, 1))
            m.lv.VectorVelocity = m.vel
            r.AssemblyAngularVelocity = Vector3.zero
            if fl.Magnitude > 0 then r.CFrame = CFrame.lookAt(r.Position, r.Position + fl) end
        end)
    end,
    disable = function(m)
        showCamButtons(false)
        if m.cleanup then m.cleanup() end
        local h = hum()
        if h then
            h.PlatformStand = false
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end,
})

freecamMod = addModule({name = "FreeCam", cat = "movement",
    settings = {
        {type = "slider", name = "Speed", min = 1, max = 300, default = 40},
        {type = "slider", name = "Look", min = 1, max = 10, default = 5},
        {type = "slider", name = "FOV", min = 30, max = 120, default = 70},
        {type = "toggle", name = "Freeze Character", default = true},
    },
    enable = function(m)
        if flyMod and flyMod.enabled then flyMod:Set(false, true) end
        local cam = workspace.CurrentCamera
        m.prev = {type = cam.CameraType, fov = cam.FieldOfView, subject = cam.CameraSubject}
        local rx, ry = cam.CFrame:ToOrientation()
        m.pitch, m.yaw, m.pos = rx, ry, cam.CFrame.Position
        local r = hrp()
        if r and m.s["Freeze Character"] then
            m.frozen = r
            m.wasAnchored = r.Anchored
            r.Anchored = true
        end
        showCamButtons(true)
        local function rotate(delta)
            local k = m.s.Look * 0.0008
            m.yaw = m.yaw - delta.X * k
            m.pitch = math.clamp(m.pitch - delta.Y * k, -1.5, 1.5)
        end
        m:Bind(UIS.InputChanged, function(inp, gp)
            if inp.UserInputType == Enum.UserInputType.Touch and not gp then
                rotate(inp.Delta)
            elseif inp.UserInputType == Enum.UserInputType.MouseMovement
                and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                rotate(inp.Delta)
            end
        end)
        m:Bind(RS.RenderStepped, function(dt)
            local c = workspace.CurrentCamera
            c.CameraType = Enum.CameraType.Scriptable
            local rot = CFrame.fromOrientation(m.pitch, m.yaw, 0)
            local h = hum()
            local md = h and h.MoveDirection or Vector3.zero
            local d = Vector3.zero
            if md.Magnitude > 0.01 then
                local fl = Vector3.new(rot.LookVector.X, 0, rot.LookVector.Z)
                local fr = Vector3.new(rot.RightVector.X, 0, rot.RightVector.Z)
                fl = fl.Magnitude > 0 and fl.Unit or Vector3.zero
                fr = fr.Magnitude > 0 and fr.Unit or Vector3.zero
                d = rot.LookVector * md:Dot(fl) + rot.RightVector * md:Dot(fr)
            else
                if UIS:IsKeyDown(Enum.KeyCode.W) then d += rot.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.S) then d -= rot.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.D) then d += rot.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.A) then d -= rot.RightVector end
            end
            if camUp or UIS:IsKeyDown(CFG.CamUpKey) then d += Vector3.yAxis end
            if camDown or UIS:IsKeyDown(CFG.CamDownKey) then d -= Vector3.yAxis end
            if d.Magnitude > 1 then d = d.Unit end
            m.pos = m.pos + d * m.s.Speed * dt
            c.CFrame = CFrame.new(m.pos) * rot
            c.FieldOfView = m.s.FOV
        end)
    end,
    disable = function(m)
        showCamButtons(false)
        local cam = workspace.CurrentCamera
        if m.prev then
            local t = m.prev.type
            cam.CameraType = t == Enum.CameraType.Scriptable and Enum.CameraType.Custom or t
            cam.FieldOfView = m.prev.fov
            cam.CameraSubject = m.prev.subject or hum()
        end
        if m.frozen and m.frozen.Parent then m.frozen.Anchored = m.wasAnchored or false end
        m.frozen = nil
    end,
})

addModule({name = "Speed", cat = "movement",
    settings = {{type = "slider", name = "Speed", min = 16, max = 200, default = 50}},
    enable = function(m)
        local h = hum(); m.orig = h and h.WalkSpeed or 16
        m:Bind(RS.Heartbeat, function()
            local hu = hum(); if hu then hu.WalkSpeed = m.s.Speed end
        end)
    end,
    disable = function(m) local h = hum(); if h then h.WalkSpeed = m.orig end end,
})

addModule({name = "Noclip", cat = "movement",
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

-- PLAYER
addModule({name = "Infinite Jump", cat = "player",
    enable = function(m)
        m:Bind(UIS.JumpRequest, function()
            local h = hum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
    end,
})

addModule({name = "Anti AFK", cat = "player",
    enable = function(m)
        local vu = game:GetService("VirtualUser")
        m:Bind(lp.Idled, function()
            vu:CaptureController(); vu:ClickButton2(Vector2.zero)
        end)
    end,
})

-- RENDER
addModule({name = "ESP", cat = "render",
    settings = {
        {type = "slider", name = "Fill", min = 0, max = 100, default = 60, step = 5},
        {type = "toggle", name = "Team Check", default = false},
    },
    enable = function(m)
        m.hl = {}
        m:Bind(RS.Heartbeat, function()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= lp then
                    local c, h = p.Character, m.hl[p]
                    local mate = isTeammate(p)
                    if not c or (m.s["Team Check"] and mate) then
                        if h then h:Destroy(); m.hl[p] = nil end
                    else
                        if not h or h.Adornee ~= c then
                            if h then h:Destroy() end
                            h = new("Highlight", {Adornee = c, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, gui)
                            m.hl[p] = h
                        end
                        h.FillTransparency = m.s.Fill / 100
                        h.FillColor = mate and Color3.fromRGB(80, 230, 130) or Color3.fromRGB(255, 70, 70)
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

getgenv().TokerMenu = {Unload = function()
    for _, m in ipairs(modules) do m:Set(false, true) end
    for _, c in ipairs(conns) do c:Disconnect() end
    closeMenu()
    task.delay(0.4, function() blur:Destroy(); gui:Destroy() end)
    getgenv().TokerMenu = nil
end}

-- MISC
soundMod = addModule({name = "Sounds", cat = "misc",
    settings = {{type = "slider", name = "Volume", min = 0, max = 100, default = CFG.Volume, step = 5}},
    enable = function(m) end,
})
soundMod:Set(true, true)
addAction({name = "Unload", cat = "misc", run = function() getgenv().TokerMenu.Unload() end})

selectTab(CFG.Categories[1])
setTheme(CFG.Theme, true)
openMenu()
