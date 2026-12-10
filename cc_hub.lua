local AuthorName = (getgenv and getgenv().AuthorName) or "hyperos_2.0"

local LoadStart = tick()
-- ============================================================
-- Thư viện nhúng sẵn (trước đây tải từ GitHub, repo đã bị xoá nên script không chạy)
-- ============================================================
local Embedded = {}

-- >>> menu_raw
Embedded.UILibrary = function()
local Library = {}
Library.Version = "3.0"

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local HttpService      = game:GetService("HttpService")
local TextService      = game:GetService("TextService")
local SoundService     = game:GetService("SoundService")
local ContentProvider  = game:GetService("ContentProvider")
local Debris           = game:GetService("Debris")

local windowSlot      = 0
local usedSlots       = {}
local notifySlot      = 0
local NotifyGui       = nil
local lastNotifySound = 0
local activeNotifs    = {}
local MAX_NOTIFS      = 5

local ACCENT      = Color3.fromRGB(0, 212, 255)
local ACCENT_DARK = Color3.fromRGB(0, 168, 204)
local BG_MAIN     = Color3.fromRGB(20, 22, 27)
local BG_PANEL    = Color3.fromRGB(25, 27, 34)
local BG_CONTROL  = Color3.fromRGB(33, 36, 43)
local BG_TAB      = Color3.fromRGB(28, 31, 38)
local BG_TAB_ON   = Color3.fromRGB(35, 40, 50)
local BG_OFF      = Color3.fromRGB(45, 48, 56)
local STROKE_COL  = Color3.fromRGB(54, 59, 72)
local TEXT_MAIN   = Color3.fromRGB(230, 230, 230)
local TEXT_DIM    = Color3.fromRGB(150, 155, 165)
local WHITE       = Color3.fromRGB(255, 255, 255)

local TEXT_SUB         = Color3.fromRGB(200, 200, 200)
local STROKE_SOFT      = Color3.fromRGB(40, 44, 54)
local HOVER_COL        = Color3.fromRGB(42, 48, 61)
local PRESS_COL        = Color3.fromRGB(24, 27, 34)
local SCROLL_COL       = Color3.fromRGB(80, 85, 100)
local PLACEHOLDER_COL  = Color3.fromRGB(100, 105, 115)
local NOTIF_TEXT       = Color3.fromRGB(165, 170, 182)

local NOTIFY_TYPES = {
    info    = { Icon = "ℹ", TitleKey = "n_info" },
    success = { Color = Color3.fromRGB(80, 220, 120), Icon = "✔", TitleKey = "n_success" },
    warning = { Color = Color3.fromRGB(255, 190, 60), Icon = "⚠", TitleKey = "n_warning" },
    error   = { Color = Color3.fromRGB(255, 85, 85),  Icon = "✖", TitleKey = "n_error" },
}

local DEFAULT_SOUNDS = {
    "rbxassetid://876939830",
    "rbxassetid://6026984224",
    "rbxassetid://4590657391",
    "rbxassetid://9120386436"
}

local Pal = {
    Accent = ACCENT, AccentDark = ACCENT_DARK, BgMain = BG_MAIN, BgPanel = BG_PANEL,
    BgControl = BG_CONTROL, BgTab = BG_TAB, BgTabOn = BG_TAB_ON, BgOff = BG_OFF,
    Stroke = STROKE_COL, TextMain = TEXT_MAIN, TextDim = TEXT_DIM, TextSub = TEXT_SUB,
    StrokeSoft = STROKE_SOFT, Hover = HOVER_COL, Press = PRESS_COL, Scroll = SCROLL_COL,
    Placeholder = PLACEHOLDER_COL, NotifText = NOTIF_TEXT,
}

local function SetPaletteLocals(c)
    ACCENT = c.Accent; ACCENT_DARK = c.AccentDark; BG_MAIN = c.BgMain; BG_PANEL = c.BgPanel
    BG_CONTROL = c.BgControl; BG_TAB = c.BgTab; BG_TAB_ON = c.BgTabOn; BG_OFF = c.BgOff
    STROKE_COL = c.Stroke; TEXT_MAIN = c.TextMain; TEXT_DIM = c.TextDim; TEXT_SUB = c.TextSub
    STROKE_SOFT = c.StrokeSoft; HOVER_COL = c.Hover; PRESS_COL = c.Press; SCROLL_COL = c.Scroll
    PLACEHOLDER_COL = c.Placeholder; NOTIF_TEXT = c.NotifText
    for k, v in pairs(c) do Pal[k] = v end
end

local Janitor = {}
Janitor.__index = Janitor

local function Dispose(item)
    local kind = typeof(item)
    if kind == "RBXScriptConnection" then
        item:Disconnect()
    elseif kind == "Instance" then
        item:Destroy()
    elseif kind == "function" then
        item()
    elseif kind == "thread" then
        if item ~= coroutine.running() then pcall(task.cancel, item) end
    elseif kind == "table" then
        if type(item.Destroy) == "function" then
            item:Destroy()
        elseif type(item.Disconnect) == "function" then
            item:Disconnect()
        elseif type(item.Cancel) == "function" then
            item:Cancel()
        end
    end
end

function Janitor.new()
    return setmetatable({ list = {}, pos = {}, n = 0, live = 0, dead = false }, Janitor)
end

function Janitor:Add(item)
    if item == nil then return item end
    if self.dead then
        pcall(Dispose, item)
        return item
    end
    if self.pos[item] then return item end
    if self.n >= 512 and self.live < self.n / 2 then
        local list, pos, n = {}, {}, 0
        for i = 1, self.n do
            local it = self.list[i]
            if it then
                n = n + 1
                list[n] = it
                pos[it] = n
            end
        end
        self.list, self.pos, self.n = list, pos, n
    end
    self.n = self.n + 1
    self.list[self.n] = item
    self.pos[item] = self.n
    self.live = self.live + 1
    return item
end

function Janitor:Remove(item)
    if item == nil then return end
    local i = self.pos[item]
    if i then
        self.list[i] = false
        self.pos[item] = nil
        self.live = self.live - 1
    end
end

function Janitor:Connect(signal, fn)
    return self:Add(signal:Connect(fn))
end

function Janitor:Delay(seconds, fn, ...)
    local args = table.pack(...)
    local thread
    thread = task.delay(seconds, function()
        self:Remove(thread)
        fn(table.unpack(args, 1, args.n))
    end)
    return self:Add(thread)
end

function Janitor:Spawn(fn, ...)
    local thread
    thread = task.spawn(function(...)
        fn(...)
        self:Remove(thread)
    end, ...)
    if thread and coroutine.status(thread) ~= "dead" then self:Add(thread) end
    return thread
end

function Janitor:Cleanup(keepAlive)
    if self.dead and not keepAlive then return end
    local list, n = self.list, self.n
    self.list, self.pos, self.n, self.live = {}, {}, 0, 0
    self.dead = not keepAlive
    for i = n, 1, -1 do
        local it = list[i]
        if it then pcall(Dispose, it) end
    end
end

local libJan = Janitor.new()

local Guard = { entries = {} }

local function GuardRead(inst, prop)
    local ok, v = pcall(function() return inst[prop] end)
    return ok, v
end

function Guard.Capture(inst, prop)
    local byInst = Guard.entries[inst]
    if not byInst then
        byInst = {}
        Guard.entries[inst] = byInst
    end
    local e = byInst[prop]
    if e then
        if not e.dirty then
            local ok, v = GuardRead(inst, prop)
            if ok then e.orig = v end
        end
        return e
    end
    local ok, v = GuardRead(inst, prop)
    if not ok then
        if next(byInst) == nil then Guard.entries[inst] = nil end
        return nil
    end
    e = { orig = v, dirty = false, vals = {} }
    byInst[prop] = e
    return e
end

function Guard.Note(inst, prop, target)
    local e = Guard.Capture(inst, prop)
    if e then
        e.dirty = true
        if #e.vals < 16 then table.insert(e.vals, target) end
    end
    return e
end

function Guard.Write(inst, prop, value)
    Guard.Note(inst, prop, value)
    return pcall(function() inst[prop] = value end)
end

local function GuardOwned(cur, e)
    local origin = e.orig
    local kind = typeof(origin)
    if kind == "number" and type(cur) == "number" then
        local lo, hi = origin, origin
        for _, v in ipairs(e.vals) do
            if type(v) == "number" then lo = math.min(lo, v); hi = math.max(hi, v) end
        end
        local tol = 1e-3 + (hi - lo) * 0.02
        return cur >= lo - tol and cur <= hi + tol
    elseif kind == "Color3" and typeof(cur) == "Color3" then
        local function inRange(ch)
            local lo, hi = origin[ch], origin[ch]
            for _, v in ipairs(e.vals) do
                if typeof(v) == "Color3" then lo = math.min(lo, v[ch]); hi = math.max(hi, v[ch]) end
            end
            local tol = 0.004 + (hi - lo) * 0.02
            return cur[ch] >= lo - tol and cur[ch] <= hi + tol
        end
        return inRange("R") and inRange("G") and inRange("B")
    end
    if cur == origin then return true end
    for _, v in ipairs(e.vals) do
        if cur == v then return true end
    end
    return false
end

function Guard.Restore(inst, prop, force)
    local byInst = Guard.entries[inst]
    local e = byInst and byInst[prop]
    if not e then return false end
    byInst[prop] = nil
    if next(byInst) == nil then Guard.entries[inst] = nil end
    if not e.dirty then return false end
    local ok, cur = GuardRead(inst, prop)
    if not ok then return false end
    if force or GuardOwned(cur, e) then
        return (pcall(function() inst[prop] = e.orig end))
    end
    return false
end

function Guard.RestoreInstance(inst, force)
    local byInst = Guard.entries[inst]
    if not byInst then return end
    local props = {}
    for prop in pairs(byInst) do table.insert(props, prop) end
    for _, prop in ipairs(props) do Guard.Restore(inst, prop, force) end
end

function Guard.RestoreAll(force)
    local insts = {}
    for inst in pairs(Guard.entries) do table.insert(insts, inst) end
    for _, inst in ipairs(insts) do Guard.RestoreInstance(inst, force) end
end

local Themes = {
    list = {}, byName = {}, current = nil, base = nil,
    epoch = 0, maps = {}, roots = {}, listeners = {},
    fonts = { Regular = Enum.Font.Gotham, Medium = Enum.Font.GothamMedium, Bold = Enum.Font.GothamBold },
    scale = 1,
}
local GOTHAM_ROLE = {
    [Enum.Font.Gotham] = "Regular",
    [Enum.Font.GothamMedium] = "Medium",
    [Enum.Font.GothamBold] = "Bold",
}
local baseFont   = setmetatable({}, { __mode = "k" })
local baseRadius = setmetatable({}, { __mode = "k" })
local noTheme    = setmetatable({}, { __mode = "k" })
local liveTweens = setmetatable({}, { __mode = "k" })

local function ColorKey(c)
    return math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5)
end

local allWindows = {}

local function New(class, props, parent)
    local inst = Instance.new(class)
    props = props or {}
    for k, v in pairs(props) do
        inst[k] = v
    end
    if props.BorderSizePixel == nil and inst:IsA("GuiObject") then
        inst.BorderSizePixel = 0
    end
    local role = props.Font and GOTHAM_ROLE[props.Font]
    if role then
        baseFont[inst] = role
        local themed = Themes.fonts[role]
        if themed ~= props.Font then inst.Font = themed end
    end
    if parent then inst.Parent = parent end
    return inst
end

local function Corner(parent, radius)
    local c = New("UICorner", { CornerRadius = radius }, parent)
    baseRadius[c] = radius
    if Themes.scale == 0 then
        c.CornerRadius = UDim.new(0, 0)
    elseif Themes.scale ~= 1 and radius.Scale == 0 then
        c.CornerRadius = UDim.new(0, math.floor(radius.Offset * Themes.scale + 0.5))
    end
    return c
end

local function Stroke(parent, color, thickness, transparency)
    return New("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    }, parent)
end

local function Tween(inst, info, props)
    local t = TweenService:Create(inst, info, props)
    liveTweens[t] = true
    local epoch0 = Themes.epoch
    local conn
    conn = t.Completed:Connect(function()
        conn:Disconnect()
        liveTweens[t] = nil
        if Themes.epoch ~= epoch0 then
            for prop, val in pairs(props) do
                if typeof(val) == "Color3" then
                    local out = val
                    for e = epoch0 + 1, Themes.epoch do
                        local n = Themes.maps[e] and Themes.maps[e][ColorKey(out)]
                        if n then out = n end
                    end
                    if out ~= val then pcall(function() inst[prop] = out end) end
                end
            end
        end
    end)
    t:Play()
    return t
end

local function CancelTweensIn(root)
    for t in pairs(liveTweens) do
        local ok, target = pcall(function() return t.Instance end)
        if ok and target and (target == root or target:IsDescendantOf(root)) then
            pcall(function() t:Cancel() end)
        end
    end
end

local function SafeCall(cb, ...)
    if type(cb) ~= "function" then return end
    local ok, err = pcall(cb, ...)
    if not ok then warn("[CyberVibe] " .. tostring(err)) end
end

local SETTINGS_FILE = "CyberVibe_Settings.json"
local Settings      = { Language = "en", Intro = true }
local introPlayed   = false

local function SaveSettings()
    if type(writefile) ~= "function" then return end
    pcall(function()
        writefile(SETTINGS_FILE, HttpService:JSONEncode(Settings))
    end)
end

local function LoadSettings()
    if type(readfile) ~= "function" then return end
    pcall(function()
        if type(isfile) == "function" and not isfile(SETTINGS_FILE) then return end
        local data = HttpService:JSONDecode(readfile(SETTINGS_FILE))
        if type(data) ~= "table" then return end
        if data.Language == "en" or data.Language == "vi" then Settings.Language = data.Language end
        if type(data.Intro) == "boolean" then Settings.Intro = data.Intro end
    end)
end
LoadSettings()

local TOKEN_ORDER = {
    "Accent", "AccentDark", "BgMain", "BgPanel", "BgControl", "BgTab", "BgTabOn", "BgOff",
    "Stroke", "TextMain", "TextDim", "TextSub", "StrokeSoft", "Hover", "Press", "Scroll",
    "Placeholder", "NotifText",
}

Themes.base = {}
for _, tok in ipairs(TOKEN_ORDER) do Themes.base[tok] = Pal[tok] end

local classProps = {}
local function ClassColorProps(inst)
    local cls = inst.ClassName
    local cached = classProps[cls]
    if cached ~= nil then return cached end
    local props = false
    if inst:IsA("UIStroke") or inst:IsA("UIGradient") then
        props = { "Color" }
    elseif inst:IsA("GuiObject") then
        props = { "BackgroundColor3" }
        if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
            table.insert(props, "TextColor3")
        end
        if inst:IsA("TextBox") then table.insert(props, "PlaceholderColor3") end
        if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then table.insert(props, "ImageColor3") end
        if inst:IsA("ScrollingFrame") then table.insert(props, "ScrollBarImageColor3") end
    end
    classProps[cls] = props
    return props
end

local function ThemeInstance(inst, map)
    local props = ClassColorProps(inst)
    if props then
        if inst:IsA("UIGradient") then
            local changed, points = false, {}
            for i, kp in ipairs(inst.Color.Keypoints) do
                local n = map[ColorKey(kp.Value)]
                if n then changed = true end
                points[i] = ColorSequenceKeypoint.new(kp.Time, n or kp.Value)
            end
            if changed then inst.Color = ColorSequence.new(points) end
        else
            for _, prop in ipairs(props) do
                local cur = inst[prop]
                local n = map[ColorKey(cur)]
                if n and n ~= cur then inst[prop] = n end
            end
        end
    end
    if inst:IsA("UICorner") then
        local base = baseRadius[inst]
        if base then
            if Themes.scale == 0 then
                inst.CornerRadius = UDim.new(0, 0)
            elseif base.Scale == 0 then
                inst.CornerRadius = UDim.new(0, math.floor(base.Offset * Themes.scale + 0.5))
            else
                inst.CornerRadius = base
            end
        end
    elseif not noTheme[inst] and (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then
        local role = baseFont[inst] or GOTHAM_ROLE[inst.Font]
        if role then
            baseFont[inst] = role
            local f = Themes.fonts[role]
            if inst.Font ~= f then inst.Font = f end
        end
    end
end

local function SweepRoot(root, map)
    pcall(ThemeInstance, root, map)
    for _, d in ipairs(root:GetDescendants()) do
        pcall(ThemeInstance, d, map)
    end
end

local function ResolveTheme(def)
    local colors = {}
    for _, tok in ipairs(TOKEN_ORDER) do
        local c = type(def.Colors) == "table" and def.Colors[tok] or nil
        if typeof(c) ~= "Color3" then c = Themes.base[tok] end
        colors[tok] = c
    end

    local seen = { [ColorKey(WHITE)] = true }
    for _, tok in ipairs(TOKEN_ORDER) do
        local c = colors[tok]
        local tries = 0
        while seen[ColorKey(c)] and tries < 12 do
            local r, g, b = math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
            if b >= 255 then b = b - 1 else b = b + 1 end
            c = Color3.fromRGB(r, g, b)
            tries = tries + 1
        end
        seen[ColorKey(c)] = true
        colors[tok] = c
    end
    local fonts = {}
    local defaults = { Regular = Enum.Font.Gotham, Medium = Enum.Font.GothamMedium, Bold = Enum.Font.GothamBold }
    for role, default in pairs(defaults) do
        local f = type(def.Fonts) == "table" and def.Fonts[role] or nil
        fonts[role] = typeof(f) == "EnumItem" and f or default
    end
    local scale = tonumber(def.CornerScale) or 1
    return colors, fonts, math.clamp(scale, 0, 3)
end

local SkinEntries = {}
local SkinEnv = {}

local function SkinNewCtx()
    local ctx = { undo = {}, conns = {}, overlays = {}, reverts = {} }

    function ctx:Set(inst, prop, value)
        local ok, old = pcall(function() return inst[prop] end)
        if ok then table.insert(self.undo, { inst, prop, old }) end
        pcall(function() inst[prop] = value end)
    end

    function ctx:New(class, props, parent)
        local inst = New(class, props, parent)
        table.insert(self.overlays, inst)
        return inst
    end
    function ctx:Connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(self.conns, c)
        return c
    end

    function ctx:Listen(parts, fn)
        local l = parts.Listen(fn)
        table.insert(self.conns, l)
        return l
    end
    function ctx:OnRevert(fn) table.insert(self.reverts, fn) end
    function ctx:Revert()
        for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
        for _, fn in ipairs(self.reverts) do pcall(fn) end
        for _, o in ipairs(self.overlays) do pcall(function() o:Destroy() end) end
        for i = #self.undo, 1, -1 do
            local u = self.undo[i]
            pcall(function() u[1][u[2]] = u[3] end)
        end
        self.undo, self.conns, self.overlays, self.reverts = {}, {}, {}, {}
    end
    return ctx
end

local function SkinSetupParts(parts)
    local listeners = {}
    parts.Listen = function(fn)
        local l = { fn = fn }
        table.insert(listeners, l)
        return {
            Disconnect = function()
                local i = table.find(listeners, l)
                if i then table.remove(listeners, i) end
            end,
        }
    end
    parts.Fire = function(...)
        for _, l in ipairs(table.clone(listeners)) do pcall(l.fn, ...) end
    end
    return parts
end

local function SkinApply(entry)
    if entry.ctx then return end
    local skin = Themes.current and Themes.current.Skin
    local fn = skin and skin[entry.role]
    if type(fn) ~= "function" then return end
    local ctx = SkinNewCtx()
    local ok, err = pcall(fn, entry.parts, ctx, SkinEnv)
    if ok then
        entry.ctx = ctx
    else
        warn("[CyberVibe] skin '" .. tostring(entry.role) .. "' failed: " .. tostring(err))
        ctx:Revert()
    end
end

local function SkinRevert(entry)
    if entry.ctx then
        entry.ctx:Revert()
        entry.ctx = nil
    end
end

local function Skin(role, parts)
    SkinSetupParts(parts)
    local root = parts.Root
    if root then
        local entry = { role = role, parts = parts }
        SkinEntries[root] = entry
        root.Destroying:Connect(function() SkinEntries[root] = nil end)
   
