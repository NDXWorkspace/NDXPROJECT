--[[
    ╔══════════════════════════════════════════╗
    ║      🔥 NDXHUB | V4.6 🔥                 ║
    ║   Press INSERT to toggle menu            ║
    ║   Press RIGHT SHIFT to panic-close       ║
    ║   IY Invisible + God Mode + ESP + Fly    ║
    ╚══════════════════════════════════════════╝
]]

local HUB_VERSION = "4.6"

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer

-- Global State Scopes
local _enhancedVision  = false
local _enhancedThread  = nil
local _origLighting    = nil
local startFly, stopFly
local notify

-- Compat clamp for Lua 5.1 (clamp is Luau-only)
local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

-- Robust HWID Detection
local HWID = "Unknown"
pcall(function()
    if gethwid then
        HWID = gethwid()
    elseif syn and syn.get_hwid then
        HWID = syn.get_hwid()
    elseif fluxus and fluxus.get_hwid then
        HWID = fluxus.get_hwid()
    elseif sentry and sentry.get_hwid then
        HWID = sentry.get_hwid()
    end
end)

-- Cleanup function to disconnect previous runs
local function cleanupAll()
    pcall(function()
        _enhancedVision = false
        if _enhancedThread then task.cancel(_enhancedThread); _enhancedThread = nil end
        if _origLighting then
            pcall(function()
                Lighting.Brightness    = _origLighting.Brightness
                Lighting.ClockTime     = _origLighting.ClockTime
                Lighting.FogEnd        = _origLighting.FogEnd
                Lighting.FogStart      = _origLighting.FogStart
                Lighting.Ambient       = _origLighting.Ambient
                Lighting.GlobalShadows = _origLighting.GlobalShadows
            end)
            _origLighting = nil
        end
        for _, obj in pairs(_G.NDX and _G.NDX.ESPObjects or {}) do if obj then pcall(function() obj:Destroy() end) end end
        for _, conn in pairs(_G.NDX and _G.NDX.Connections or {}) do if conn and conn.Disconnect then pcall(function() conn:Disconnect() end) end end
    end)
end

if _G.NDX then
    cleanupAll()
end

_G.NDX = {
    Connections = {}, ESPObjects = {}, KillAura = false, KillAuraRange = 25,
    KillAuraSpeed = 0.15, KillAuraMulti = false, ShowAimbotFOV = false,
    AimbotFOV = 120, AimbotEnabled = false, AimbotSmooth = 0.3,
    ESPColor = Color3.fromRGB(0, 150, 255), Tracers = false
}

-- Robust HTTP Fetching
local function fetchURL(url)
    local success, content
    success, content = pcall(function() return game:HttpGet(url) end)
    if success and content then return content end
    success, content = pcall(function() return game:HttpGetAsync(url) end)
    if success and content then return content end
    local r = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
    if r then
        success, content = pcall(function()
            local res = r({Url = url, Method = "GET"})
            if res and res.StatusCode == 200 then
                return res.Body
            end
        end)
        if success and content then return content end
    end
    return nil
end

-- Post Request Helper
local function makePostRequest(url, body)
    local r = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
    if r then
        local success, res = pcall(function()
            return r({
                Url = url,
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = body
            })
        end)
        if success and res and res.Body then
            return res.Body
        end
    end
    return nil
end

-- Clipboard Helper
local function copyToClipboard(text)
    local cb = setclipboard or toclipboard or (syn and syn.write_clipboard)
    if cb then
        local success = pcall(cb, text)
        return success
    end
    return false
end

local function safeLoadURL(url, name)
    task.spawn(function()
        local result = fetchURL(url)
        if result then
            local func, err = loadstring(result)
            if func then
                local execSuccess, execErr = pcall(func)
                if execSuccess then 
                    print("[NDX] Loaded: " .. name)
                    pcall(function() notify("Loaded: " .. name, 2) end)
                else 
                    warn("[NDX] Error executing " .. name .. ": " .. tostring(execErr))
                    pcall(function() notify("Error executing " .. name, 3) end)
                end
            else 
                warn("[NDX] Error loadstring " .. name .. ": " .. tostring(err))
                pcall(function() notify("Syntax error in " .. name, 3) end)
            end
        else 
            warn("[NDX] Failed to fetch " .. name)
            pcall(function() notify("Failed to fetch " .. name, 3) end)
        end
    end)
end

pcall(function() game:GetService("CoreGui"):FindFirstChild("NDXHub"):Destroy() end)
pcall(function() LocalPlayer.PlayerGui:FindFirstChild("NDXHub"):Destroy() end)

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NDXHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = game:GetService("CoreGui") end)
if not ScreenGui.Parent then ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local OpenBtn = Instance.new("TextButton")
OpenBtn.Name = "OpenButton"
OpenBtn.Size = UDim2.new(0, 35, 0, 35)
OpenBtn.Position = UDim2.new(0, 15, 0, 15)
OpenBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
OpenBtn.Text = "NDX"
OpenBtn.TextColor3 = Color3.fromRGB(0, 150, 255)
OpenBtn.Font = Enum.Font.GothamBold
OpenBtn.TextSize = 12
OpenBtn.Parent = ScreenGui
Instance.new("UICorner", OpenBtn).CornerRadius = UDim.new(1, 0)
local OpenStroke = Instance.new("UIStroke", OpenBtn)
OpenStroke.Color = Color3.fromRGB(0, 100, 200)
OpenStroke.Thickness = 2
OpenBtn.MouseButton1Click:Connect(function()
    local mf = ScreenGui:FindFirstChild("MainFrame")
    if mf then mf.Visible = not mf.Visible end
end)
local dragA, dragB, dragC
OpenBtn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragA = true; dragB = i.Position; dragC = OpenBtn.Position end end)
OpenBtn.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragA = false end end)
UserInputService.InputChanged:Connect(function(i) if dragA and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
    local d = i.Position - dragB
    OpenBtn.Position = UDim2.new(dragC.X.Scale, dragC.X.Offset + d.X, dragC.Y.Scale, dragC.Y.Offset + d.Y) end end)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 560, 0, 410)
MainFrame.Position = UDim2.new(0.5, -280, 0.5, -205)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
local MainStroke = Instance.new("UIStroke", MainFrame)
MainStroke.Color = Color3.fromRGB(0, 150, 255)
MainStroke.Thickness = 2

local Sh = Instance.new("ImageLabel")
Sh.AnchorPoint = Vector2.new(0.5, 0.5)
Sh.BackgroundTransparency = 1
Sh.Position = UDim2.new(0.5, 0, 0.5, 0)
Sh.Size = UDim2.new(1, 30, 1, 30)
Sh.ZIndex = -1
Sh.Image = "rbxassetid://6014261993"
Sh.ImageColor3 = Color3.fromRGB(0, 0, 0)
Sh.ImageTransparency = 0.5
Sh.ScaleType = Enum.ScaleType.Slice
Sh.SliceCenter = Rect.new(49, 49, 450, 450)
Sh.Parent = MainFrame

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 38)
TitleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 10)
local TBF = Instance.new("Frame")
TBF.Size = UDim2.new(1, 0, 0, 12)
TBF.Position = UDim2.new(0, 0, 1, -12)
TBF.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
TBF.BorderSizePixel = 0
TBF.Parent = TitleBar
local TT = Instance.new("TextLabel")
TT.Text = "🔥 NDXHUB | V" .. HUB_VERSION
TT.Size = UDim2.new(1, -100, 1, 0)
TT.Position = UDim2.new(0, 14, 0, 0)
TT.BackgroundTransparency = 1
TT.TextColor3 = Color3.fromRGB(100, 200, 255)
TT.Font = Enum.Font.GothamBold
TT.TextSize = 16
TT.TextXAlignment = Enum.TextXAlignment.Left
TT.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Text = "✕"; CloseBtn.Size = UDim2.new(0, 38, 0, 38)
CloseBtn.Position = UDim2.new(1, -38, 0, 0); CloseBtn.BackgroundTransparency = 1
CloseBtn.TextColor3 = Color3.fromRGB(255, 80, 80); CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 18; CloseBtn.Parent = TitleBar

local MinBtn = Instance.new("TextButton")
MinBtn.Text = "—"; MinBtn.Size = UDim2.new(0, 38, 0, 38)
MinBtn.Position = UDim2.new(1, -76, 0, 0); MinBtn.BackgroundTransparency = 1
MinBtn.TextColor3 = Color3.fromRGB(255, 210, 60); MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 18; MinBtn.Parent = TitleBar

local TabPanel = Instance.new("Frame")
TabPanel.Size = UDim2.new(0, 135, 1, -44)
TabPanel.Position = UDim2.new(0, 5, 0, 42)
TabPanel.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
TabPanel.BorderSizePixel = 0; TabPanel.Parent = MainFrame
Instance.new("UICorner", TabPanel).CornerRadius = UDim.new(0, 8)
local TL = Instance.new("UIListLayout", TabPanel)
TL.SortOrder = Enum.SortOrder.LayoutOrder; TL.Padding = UDim.new(0, 3)
local TP2 = Instance.new("UIPadding", TabPanel)
TP2.PaddingTop = UDim.new(0, 6); TP2.PaddingLeft = UDim.new(0, 5); TP2.PaddingRight = UDim.new(0, 5)

local ContentPanel = Instance.new("Frame")
ContentPanel.Size = UDim2.new(1, -152, 1, -48)
ContentPanel.Position = UDim2.new(0, 146, 0, 42)
ContentPanel.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
ContentPanel.BorderSizePixel = 0; ContentPanel.ClipsDescendants = true
ContentPanel.Parent = MainFrame
Instance.new("UICorner", ContentPanel).CornerRadius = UDim.new(0, 8)

local tabs = {}
local pages = {}
local toggleStates = {}
local sliderValues = {}
local currentTab = nil
local flying = false
local flyBV = nil
local flyBG = nil
local invisRunning = false
local IsInvis = false
local OriginalCharacter = nil
local InvisibleCharacter = nil
local invisFix = nil
local invisDied = nil
local isGodMode = false

do
    local dr, ds, sp = false, nil, nil
    TitleBar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dr = true; ds = i.Position; sp = MainFrame.Position end end)
    TitleBar.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dr = false end end)
    UserInputService.InputChanged:Connect(function(i)
        if dr and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - ds
            MainFrame.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y) end end)
end

local function createTab(name, icon, order)
    local btn = Instance.new("TextButton")
    btn.Name = name; btn.LayoutOrder = order or 0
    btn.Size = UDim2.new(1, 0, 0, 33); btn.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    btn.BorderSizePixel = 0; btn.Text = ""; btn.AutoButtonColor = false; btn.Parent = TabPanel
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    local bl = Instance.new("TextLabel", btn); bl.Text = icon .. "  " .. name
    bl.Size = UDim2.new(1, 0, 1, 0); bl.Position = UDim2.new(0, 10, 0, 0)
    bl.BackgroundTransparency = 1; bl.TextColor3 = Color3.fromRGB(175, 175, 200)
    bl.Font = Enum.Font.GothamSemibold; bl.TextSize = 13; bl.TextXAlignment = Enum.TextXAlignment.Left
    local pg = Instance.new("ScrollingFrame"); pg.Name = name .. "_Page"
    pg.Size = UDim2.new(1, -10, 1, -10); pg.Position = UDim2.new(0, 5, 0, 5)
    pg.BackgroundTransparency = 1; pg.BorderSizePixel = 0; pg.ScrollBarThickness = 3
    pg.ScrollBarImageColor3 = Color3.fromRGB(0, 150, 255)
    pg.CanvasSize = UDim2.new(0, 0, 0, 0); pg.AutomaticCanvasSize = Enum.AutomaticSize.Y
    pg.Visible = false; pg.Parent = ContentPanel
    local pl = Instance.new("UIListLayout", pg)
    pl.SortOrder = Enum.SortOrder.LayoutOrder; pl.Padding = UDim.new(0, 4)
    Instance.new("UIPadding", pg).PaddingBottom = UDim.new(0, 6)
    tabs[name] = {btn = btn, label = bl}; pages[name] = pg
    btn.MouseButton1Click:Connect(function()
        for n, t in pairs(tabs) do t.btn.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
            t.label.TextColor3 = Color3.fromRGB(175, 175, 200); pages[n].Visible = false end
        btn.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
        bl.TextColor3 = Color3.fromRGB(255, 255, 255); pg.Visible = true; currentTab = name end)
    return pg
end

local function createSection(p, text)
    local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, -4, 0, 24)
    l.BackgroundColor3 = Color3.fromRGB(0, 80, 180); l.BackgroundTransparency = 0.75
    l.BorderSizePixel = 0; l.Text = "  " .. text; l.TextColor3 = Color3.fromRGB(150, 200, 255)
    l.Font = Enum.Font.GothamBold; l.TextSize = 12; l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = p; Instance.new("UICorner", l).CornerRadius = UDim.new(0, 5) end

local function createToggle(p, text, def, cb)
    local st = def or false; toggleStates[text] = st
    local fr = Instance.new("Frame"); fr.Size = UDim2.new(1, -4, 0, 32)
    fr.BackgroundColor3 = Color3.fromRGB(25, 25, 30); fr.BorderSizePixel = 0; fr.Parent = p
    Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 6)
    local lb = Instance.new("TextLabel", fr); lb.Text = text
    lb.Size = UDim2.new(1, -60, 1, 0); lb.Position = UDim2.new(0, 10, 0, 0)
    lb.BackgroundTransparency = 1; lb.TextColor3 = Color3.fromRGB(210, 210, 225)
    lb.Font = Enum.Font.Gotham; lb.TextSize = 13; lb.TextXAlignment = Enum.TextXAlignment.Left
    local tr = Instance.new("Frame", fr); tr.Size = UDim2.new(0, 42, 0, 22)
    tr.Position = UDim2.new(1, -52, 0.5, -11)
    tr.BackgroundColor3 = st and Color3.fromRGB(0, 100, 200) or Color3.fromRGB(40, 40, 50)
    tr.BorderSizePixel = 0; Instance.new("UICorner", tr).CornerRadius = UDim.new(1, 0)
    local kn = Instance.new("Frame", tr); kn.Size = UDim2.new(0, 16, 0, 16)
    kn.Position = st and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    kn.BackgroundColor3 = Color3.fromRGB(255, 255, 255); kn.BorderSizePixel = 0
    Instance.new("UICorner", kn).CornerRadius = UDim.new(1, 0)
    local bt = Instance.new("TextButton", fr); bt.Size = UDim2.new(1, 0, 1, 0)
    bt.BackgroundTransparency = 1; bt.Text = ""
    bt.MouseButton1Click:Connect(function()
        st = not st; toggleStates[text] = st
        TweenService:Create(tr, TweenInfo.new(0.2), {BackgroundColor3 = st and Color3.fromRGB(0, 100, 200) or Color3.fromRGB(40, 40, 50)}):Play()
        TweenService:Create(kn, TweenInfo.new(0.2, Enum.EasingStyle.Back), {Position = st and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)}):Play()
        if cb then pcall(cb, st) end end) end

local function createSlider(p, text, mn, mx, def, cb)
    sliderValues[text] = def
    local fr = Instance.new("Frame"); fr.Size = UDim2.new(1, -4, 0, 48)
    fr.BackgroundColor3 = Color3.fromRGB(25, 25, 30); fr.BorderSizePixel = 0; fr.Parent = p
    Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 6)
    local lb = Instance.new("TextLabel", fr); lb.Text = text .. ": " .. def
    lb.Size = UDim2.new(1, -10, 0, 20); lb.Position = UDim2.new(0, 10, 0, 2)
    lb.BackgroundTransparency = 1; lb.TextColor3 = Color3.fromRGB(210, 210, 225)
    lb.Font = Enum.Font.Gotham; lb.TextSize = 12; lb.TextXAlignment = Enum.TextXAlignment.Left
    local bg = Instance.new("Frame", fr); bg.Size = UDim2.new(1, -20, 0, 10)
    bg.Position = UDim2.new(0, 10, 0, 28); bg.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    bg.BorderSizePixel = 0; Instance.new("UICorner", bg).CornerRadius = UDim.new(1, 0)
    local fl = Instance.new("Frame", bg)
    fl.Size = UDim2.new(clamp((def - mn) / (mx - mn), 0, 1), 0, 1, 0)
    fl.BackgroundColor3 = Color3.fromRGB(0, 150, 255); fl.BorderSizePixel = 0
    Instance.new("UICorner", fl).CornerRadius = UDim.new(1, 0)
    local ib = Instance.new("TextButton", bg); ib.Size = UDim2.new(1, 0, 1, 10)
    ib.Position = UDim2.new(0, 0, 0, -5); ib.BackgroundTransparency = 1; ib.Text = ""
    local sd = false
    local function upd(i)
        local r = clamp((i.Position.X - bg.AbsolutePosition.X) / bg.AbsoluteSize.X, 0, 1)
        local v = math.floor(mn + (mx - mn) * r); sliderValues[text] = v
        fl.Size = UDim2.new(r, 0, 1, 0); lb.Text = text .. ": " .. v
        if cb then pcall(cb, v) end end
    ib.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sd = true; upd(i) end end)
    ib.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sd = false end end)
    UserInputService.InputChanged:Connect(function(i) if sd and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then upd(i) end end)
end

local function createButton(p, text, cb)
    local bt = Instance.new("TextButton"); bt.Size = UDim2.new(1, -4, 0, 32)
    bt.BackgroundColor3 = Color3.fromRGB(25, 25, 30); bt.BorderSizePixel = 0
    bt.Text = text; bt.TextColor3 = Color3.fromRGB(210, 210, 225)
    bt.Font = Enum.Font.Gotham; bt.TextSize = 13; bt.Parent = p
    Instance.new("UICorner", bt).CornerRadius = UDim.new(0, 6)
    bt.MouseButton1Click:Connect(function()
        TweenService:Create(bt, TweenInfo.new(0.08), {BackgroundColor3 = Color3.fromRGB(0, 100, 200)}):Play()
        task.delay(0.15, function() TweenService:Create(bt, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(25, 25, 30)}):Play() end)
        if cb then pcall(cb) end end)
    return bt
end

local function createInput(p, text, ph, cb)
    local fr = Instance.new("Frame"); fr.Size = UDim2.new(1, -4, 0, 52)
    fr.BackgroundColor3 = Color3.fromRGB(25, 25, 30); fr.BorderSizePixel = 0; fr.Parent = p
    Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 6)
    local lb = Instance.new("TextLabel", fr); lb.Text = text
    lb.Size = UDim2.new(1, -10, 0, 20); lb.Position = UDim2.new(0, 10, 0, 2)
    lb.BackgroundTransparency = 1; lb.TextColor3 = Color3.fromRGB(210, 210, 225)
    lb.Font = Enum.Font.Gotham; lb.TextSize = 12; lb.TextXAlignment = Enum.TextXAlignment.Left
    local tb = Instance.new("TextBox", fr); tb.Size = UDim2.new(1, -20, 0, 24)
    tb.Position = UDim2.new(0, 10, 0, 24); tb.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
    tb.BorderSizePixel = 0; tb.Text = ""; tb.PlaceholderText = ph or ""
    tb.TextColor3 = Color3.fromRGB(255, 255, 255); tb.Font = Enum.Font.Gotham; tb.TextSize = 12
    Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 5)
    tb.FocusLost:Connect(function()
        if cb then pcall(cb, tb.Text) end
    end)
    return tb
end

notify = function(text, duration)
    local n = Instance.new("TextLabel"); n.Size = UDim2.new(0, 320, 0, 42)
    n.Position = UDim2.new(0.5, -160, 1, 10); n.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    n.TextColor3 = Color3.fromRGB(100, 200, 255); n.Font = Enum.Font.GothamBold
    n.TextSize = 14; n.Text = text; n.Parent = ScreenGui
    Instance.new("UICorner", n).CornerRadius = UDim.new(0, 8)
    Instance.new("UIStroke", n).Color = Color3.fromRGB(0, 150, 255)
    TweenService:Create(n, TweenInfo.new(0.5, Enum.EasingStyle.Back), {Position = UDim2.new(0.5, -160, 1, -55)}):Play()
    task.delay(duration or 3, function()
        TweenService:Create(n, TweenInfo.new(0.4), {Position = UDim2.new(0.5, -160, 1, 50)}):Play()
        task.delay(0.5, function() n:Destroy() end) end)
end

-- ══════════════════════════════════════════════════════════
--  👻 IY INVISIBLE
-- ══════════════════════════════════════════════════════════

local function TurnVisible()
    if IsInvis == false then return end
    if invisFix then pcall(function() invisFix:Disconnect() end); invisFix = nil; _G.NDX.Connections.InvisFix = nil end
    if invisDied then pcall(function() invisDied:Disconnect() end); invisDied = nil end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local root = hum and (hum.RootPart or LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))
    local CF_1 = root and root.CFrame
    if OriginalCharacter and CF_1 then
        local origHum = OriginalCharacter:FindFirstChildOfClass("Humanoid")
        local origRoot = origHum and (origHum.RootPart or OriginalCharacter:FindFirstChild("HumanoidRootPart"))
        if origRoot then
            pcall(function() origRoot.CFrame = CF_1 end)
        end
    end
    if InvisibleCharacter then pcall(function() InvisibleCharacter:Destroy() end) end
    LocalPlayer.Character = OriginalCharacter
    if OriginalCharacter then OriginalCharacter.Parent = workspace end
    IsInvis = false
    invisRunning = false
    local anim = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Animate")
    if anim then anim.Disabled = true; task.wait(); anim.Disabled = false end
end

local function Respawn()
    if IsInvis == true then
        pcall(function()
            LocalPlayer.Character = OriginalCharacter
            task.wait()
            OriginalCharacter.Parent = workspace
            OriginalCharacter:FindFirstChildWhichIsA("Humanoid"):Destroy()
            IsInvis = false
            if InvisibleCharacter then InvisibleCharacter.Parent = nil end
            invisRunning = false
        end)
    else
        pcall(function()
            LocalPlayer.Character = OriginalCharacter
            task.wait()
            OriginalCharacter.Parent = workspace
            OriginalCharacter:FindFirstChildWhichIsA("Humanoid"):Destroy()
            TurnVisible()
        end)
    end
end

local function goInvisible()
    if invisRunning then return false end
    invisRunning = true
    local Player = LocalPlayer
    repeat task.wait(0.1) until Player.Character
    local Character = Player.Character
    Character.Archivable = true
    IsInvis = false
    OriginalCharacter = Character
    InvisibleCharacter = Character:Clone()
    InvisibleCharacter.Parent = Lighting
    InvisibleCharacter.Name = ""
    local Void = workspace.FallenPartsDestroyHeight
    invisFix = RunService.Stepped:Connect(function()
        pcall(function()
            if not IsInvis then return end
            local hum = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
            local root = hum and (hum.RootPart or Player.Character:FindFirstChild("HumanoidRootPart"))
            if not root then return end
            local Y = root.Position.Y
            local IsNegative = tostring(Void):find("-") ~= nil
            if IsNegative then
                if Y <= Void then Respawn() end
            else
                if Y >= Void then Respawn() end
            end
        end)
    end)
    _G.NDX.Connections.InvisFix = invisFix
    
    for _, v in pairs(InvisibleCharacter:GetDescendants()) do
        if v:IsA("BasePart") then
            if v.Name == "HumanoidRootPart" then v.Transparency = 1
            else v.Transparency = 0.5 end
        end
    end
    if IsInvis == true then return true end
    IsInvis = true
    
    local origHum = Player.Character:FindFirstChildOfClass("Humanoid")
    local origRoot = origHum and (origHum.RootPart or Player.Character:FindFirstChild("HumanoidRootPart"))
    if not origRoot then
        invisRunning = false
        IsInvis = false
        if invisFix then invisFix:Disconnect() end
        return false
    end
    local CF_1 = origRoot.CFrame
    
    Character:MoveTo(Vector3.new(0, math.pi * 1000000, 0))
    workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
    task.wait(0.2)
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
    Character.Parent = Lighting
    InvisibleCharacter.Parent = workspace
    
    local invisHum = InvisibleCharacter:FindFirstChildOfClass("Humanoid")
    local invisRoot = invisHum and (invisHum.RootPart or InvisibleCharacter:FindFirstChild("HumanoidRootPart"))
    if invisRoot then
        invisRoot.CFrame = CF_1
    end
    
    Player.Character = InvisibleCharacter
    workspace.CurrentCamera.CameraSubject = invisHum
    local anim = Player.Character:FindFirstChild("Animate")
    if anim then anim.Disabled = true; task.wait(); anim.Disabled = false end
    invisDied = invisHum.Died:Connect(function()
        Respawn()
        if invisDied then invisDied:Disconnect() end
    end)
    return true
end

-- ══════════════════════════════════════════════════════════
--  🛡 IY GOD MODE
-- ══════════════════════════════════════════════════════════

local function goGodMode()
    local Cam = workspace.CurrentCamera
    local Char = LocalPlayer.Character
    if not Char then return false end
    local Human = Char:FindFirstChildWhichIsA("Humanoid")
    if not Human then return false end
    local Pos = Cam.CFrame
    local nHuman = Human:Clone()
    nHuman.Parent = Char
    LocalPlayer.Character = nil
    nHuman:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
    nHuman:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    nHuman:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
    nHuman.BreakJointsOnDeath = false
    Human:Destroy()
    LocalPlayer.Character = Char
    Cam.CameraSubject = nHuman
    task.wait()
    Cam.CFrame = Pos
    nHuman.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    local Script = Char:FindFirstChild("Animate")
    if Script then Script.Disabled = true; task.wait(); Script.Disabled = false end
    nHuman.Health = nHuman.MaxHealth
    isGodMode = true
    return true
end

local function disableGodMode()
    if not isGodMode then return end
    isGodMode = false
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
            hum.BreakJointsOnDeath = true
            hum.Health = 0
        end
    end
end

-- ══════════════════════════════════════════════════
--  TABS
-- ══════════════════════════════════════════════════

local scriptsPage = createTab("Scripts", "📜", 1)
createSection(scriptsPage, "🌐 Utility Scripts")
local utilScripts = {
    {"🔍 Infinite Yield", "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"},
    {"📁 Dex Explorer V4", "https://raw.githubusercontent.com/infyiff/backup/main/dex.lua"},
    {"🕵️ SimpleSpy (Remote Spy)", "https://raw.githubusercontent.com/exxtremestuffs/SimpleSpySource/master/SimpleSpy.lua"},
    {"🔨 BTools (F3X)", "https://raw.githubusercontent.com/BuildIntoThings/F3X/main/F3X.lua"},
    {"👁️ Unnamed ESP", "https://raw.githubusercontent.com/ic3w0lf22/Unnamed-ESP/master/UnnamedESP.lua"},
    {"✈️ Fly Gui By NeanDX", "https://raw.githubusercontent.com/NDXWorkspace/NDXPROJECT/refs/heads/main/Fly%20GUI%20By%20NeanDX.lua"},
    {"🧲 Telekinesis", "https://pastebin.com/raw/i04W9KS5"},
    {"🧗 Walk On Walls", "https://pastebin.com/raw/zXk4Rq2r"},
    {"⚔️ Kill Aura (External)", "https://raw.githubusercontent.com/sunsworn1020903/sunsworn1020903/main/KillAura"}
}
for _, sd in ipairs(utilScripts) do createButton(scriptsPage, sd[1], function() safeLoadURL(sd[2], sd[1]) end) end

createSection(scriptsPage, "🎮 Game Specific Scripts")
local gameScripts = {
    {"🔍 Script Searcher", "https://raw.githubusercontent.com/AZYsGithub/chillz-workshop/main/ScriptSearcher"},
    {"🍎 Blox Fruits (Redz Hub)", "https://raw.githubusercontent.com/REDzHUB/BloxFruits/main/redz9999"},
    {"🚪 Doors (MSDOORS)", "https://raw.githubusercontent.com/mstudio45/MSDOORS/main/MSHUB_Loader.lua"},
    {"⚔️ Blade Ball (FFJ Hub)", "https://raw.githubusercontent.com/FFJ1/Roblox-Exploits/main/scripts/BladeBallV4.lua"},
    {"🔫 Da Hood (SwagMode)", "https://raw.githubusercontent.com/lerkermer/lua-projects/master/SwagModeV002"},
    {"🛏️ BedWars (Vape V4)", "https://raw.githubusercontent.com/7GrandDadPGN/VapeV4ForRoblox/main/NewMainScript.lua"},
    {"🚔 Prison Life", "https://raw.githubusercontent.com/H17S32/Tiger_Admin/main/Script"},
    {"🐾 Pet Sim 99 (Redz)", "https://raw.githubusercontent.com/REDzHUB/PetSimulator99/main/redz9999.lua"},
    {"🎣 Fisch", "https://raw.githubusercontent.com/kokojoscripts/Fischltof/refs/heads/main/LT%20FISCH"},
    {"🚓 Jailbreak", "https://raw.githubusercontent.com/RegularVynixu/Vynixius/main/Jailbreak/Script.lua"},
    {"🏹 Arsenal", "https://raw.githubusercontent.com/1201for/V.G-Hub/mac/V.Ghub"},
    {"🐶 Adopt Me", "https://raw.githubusercontent.com/sanderxnt/SanderX-Scripts/main/AdoptMe"},
    {"🔪 Murder Mystery 2", "https://raw.githubusercontent.com/EclipseHub/Eclipse/main/Eclipse.lua"}
}
for _, sd in ipairs(gameScripts) do createButton(scriptsPage, sd[1], function() safeLoadURL(sd[2], sd[1]) end) end

createSection(scriptsPage, "🔥 Script Hubs")
local hubs = {
    {"🌌 Sirius Hub", "https://raw.githubusercontent.com/yofriendfromschool1/Sky-Hub-Backup/main/Sirius.txt"},
    {"🎯 Orca Hub", "https://raw.githubusercontent.com/richie0866/orca/master/public/latest.lua"},
    {"🌀 Domain Hub", "https://raw.githubusercontent.com/shlexsoftware/Domain/main/source"},
    {"⭐ VG Hub", "https://raw.githubusercontent.com/1201for/V.G-Hub/mac/V.Ghub"},
    {"🎅 HOHOHUB", "https://raw.githubusercontent.com/acsu123/HOHO_H/main/Loading_UI"},
    {"📱 MOBILEHUB", "https://pastebin.com/raw/g1CG7iCi"},
    {"💧 HYDROHUB", "https://hydro.dev/scripts/hydro_hub.lua"},
    {"❄️ ICEHUB", "https://raw.githubusercontent.com/IceMael7/IceHubLoadingV2/main/Brookhaven"},
    {"⚡ EZHUB", "https://cdn.wearedevs.net/scripts/Ez%20Hub.txt"},
    {"🦉 OWLHUB", "https://raw.githubusercontent.com/CriShoux/OwlHub/master/OwlHub.txt"},
    {"🔷 LWHUB", "https://raw.githubusercontent.com/frencaliber/LuaWareLoader.lw/main/luawareloader.wtf"},
    {"🌟 Solara Hub", "https://raw.githubusercontent.com/SolaraHub/Solara/main/Loader.lua"},
    {"🌘 Eclipse Hub", "https://raw.githubusercontent.com/EclipseHub/Eclipse/main/Eclipse.lua"}
}
for _, hub in ipairs(hubs) do createButton(scriptsPage, hub[1], function() safeLoadURL(hub[2], hub[1]) end) end

local playerPage = createTab("Player", "🏃", 2)
createSection(playerPage, "Movement")
createSlider(playerPage, "WalkSpeed", 16, 500, 16, function(v)
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then char:FindFirstChildOfClass("Humanoid").WalkSpeed = v end end)
createSlider(playerPage, "JumpPower", 50, 500, 50, function(v)
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then
        char:FindFirstChildOfClass("Humanoid").JumpPower = v
        char:FindFirstChildOfClass("Humanoid").UseJumpPower = true end end)
local infJumpConnection = nil
createToggle(playerPage, "Infinite Jump", false, function(s)
    if s then
        if not infJumpConnection then
            infJumpConnection = UserInputService.JumpRequest:Connect(function()
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end)
            _G.NDX.Connections.InfJump = infJumpConnection
        end
    else
        if infJumpConnection then
            infJumpConnection:Disconnect()
            infJumpConnection = nil
            _G.NDX.Connections.InfJump = nil
        end
    end
end)

local noclipConnection = nil
createToggle(playerPage, "Noclip", false, function(s)
    if s then
        if not noclipConnection then
            noclipConnection = RunService.Stepped:Connect(function()
                local char = LocalPlayer.Character
                if char then
                    for _, p in pairs(char:GetDescendants()) do
                        if p:IsA("BasePart") and p.CanCollide then
                            p.CanCollide = false
                        end
                    end
                end
            end)
            _G.NDX.Connections.Noclip = noclipConnection
        end
    else
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
            _G.NDX.Connections.Noclip = nil
        end
    end
end)

createSection(playerPage, "Flight")
createToggle(playerPage, "Fly", false, function(s)
    if s then
        startFly()
    else
        stopFly()
    end
end)
createSlider(playerPage, "Fly Speed", 50, 500, 100)

createSection(playerPage, "👻 Invisibility")
createButton(playerPage, "👻 Go Invisible", function()
    if invisRunning then notify("⚠ Already invisible!", 2); return end
    notify("👻 Starting invisibility...", 2)
    task.spawn(function()
        local ok = goInvisible()
        if ok then notify("👻 You are now invisible!", 3)
        else notify("❌ Failed!", 2) end
    end)
end)
createButton(playerPage, "👁 Go Visible", function()
    if not invisRunning then notify("⚠ Already visible!", 2); return end
    TurnVisible()
    notify("👁 You are now visible!", 2)
end)

createSection(playerPage, "🛡 God Mode")
createButton(playerPage, "🛡 Enable God Mode", function()
    if isGodMode then notify("⚠ God Mode already active!", 2); return end
    local ok = goGodMode()
    if ok then notify("🛡 God Mode ON — You are immortal!", 3)
    else notify("❌ Failed!", 2) end
end)
createButton(playerPage, "💀 Disable God Mode", function()
    if not isGodMode then notify("⚠ God Mode already off!", 2); return end
    disableGodMode()
    notify("💀 God Mode OFF — Respawning...", 3)
end)

createSection(playerPage, "Character")
createSlider(playerPage, "Gravity", 0, 400, 196, function(v) workspace.Gravity = v end)
createButton(playerPage, "🔄 Reset Character", function()
    if invisRunning then TurnVisible() end
    if isGodMode then disableGodMode(); return end
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then char:FindFirstChildOfClass("Humanoid").Health = 0 end end)
createButton(playerPage, "❄ Freeze / Unfreeze", function()
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char.HumanoidRootPart.Anchored = not char.HumanoidRootPart.Anchored end end)

-- VISUAL
local visualPage = createTab("Visual", "👁", 3)
createSection(visualPage, "ESP System")

-- ESP System Variables & Functions
local espHolder = Instance.new("Folder")
pcall(function() 
    espHolder.Name = "ESP"
    espHolder.Parent = ScreenGui 
    table.insert(_G.NDX.ESPObjects, espHolder)
end)
local espCache = {}

local function makeESP(player)
    if player == LocalPlayer then return end
    pcall(function()
        if espCache[player] then
            if espCache[player].folder then espCache[player].folder:Destroy() end
            espCache[player] = nil
        end
        
        local folder = Instance.new("Folder", espHolder)
        folder.Name = player.Name
        
        local bb = Instance.new("BillboardGui", folder)
        bb.Size = UDim2.new(0, 200, 0, 50)
        bb.StudsOffset = Vector3.new(0, 3.5, 0)
        bb.AlwaysOnTop = true
        
        local nameL = Instance.new("TextLabel", bb)
        nameL.Size = UDim2.new(1, 0, 0.5, 0)
        nameL.BackgroundTransparency = 1
        nameL.TextColor3 = Color3.fromRGB(150, 200, 255)
        nameL.Font = Enum.Font.GothamBold
        nameL.TextSize = 14
        nameL.TextStrokeTransparency = 0.4
        nameL.Text = player.DisplayName
        
        local distL = Instance.new("TextLabel", bb)
        distL.Position = UDim2.new(0, 0, 0.5, 0)
        distL.Size = UDim2.new(1, 0, 0.5, 0)
        distL.BackgroundTransparency = 1
        distL.TextColor3 = Color3.fromRGB(200, 200, 255)
        distL.Font = Enum.Font.Gotham
        distL.TextSize = 12
        distL.TextStrokeTransparency = 0.5
        
        local hl = Instance.new("Highlight", folder)
        hl.FillTransparency = 0.7
        hl.OutlineTransparency = 0.1
        hl.OutlineColor = Color3.fromRGB(0, 150, 255)
        hl.FillColor = Color3.fromRGB(0, 100, 200)
        
        local tracer = Instance.new("Frame")
        tracer.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
        tracer.BorderSizePixel = 0
        tracer.AnchorPoint = Vector2.new(0.5, 0.5)
        tracer.Visible = false
        tracer.Parent = folder
        
        espCache[player] = {folder = folder, bb = bb, nameL = nameL, distL = distL, hl = hl, tracer = tracer}
    end)
end

local function clearAllESP()
    for _, e in pairs(espCache) do
        pcall(function()
            if e.bb then e.bb.Enabled = false end
            if e.hl then e.hl.Enabled = false end
        end)
    end
end

local espConnection = nil
createToggle(visualPage, "Player ESP", false, function(s)
    if s then
        if not espConnection then
            espConnection = RunService.RenderStepped:Connect(function()
                for _, player in pairs(Players:GetPlayers()) do
                    if player ~= LocalPlayer then
                    if not espCache[player] then makeESP(player) end
                    local e = espCache[player]
                    local char = player.Character
                    if char and char:FindFirstChild("HumanoidRootPart") then
                        if e.bb and e.bb.Parent and e.hl and e.hl.Parent then
                            e.bb.Adornee = char:FindFirstChild("Head") or char.HumanoidRootPart
                            e.bb.Enabled = true
                            e.hl.Adornee = char
                            e.hl.Enabled = true
                            e.nameL.Visible = (toggleStates["ESP Names"] ~= false)
                            if toggleStates["ESP Distance"] then
                                local myC = LocalPlayer.Character
                                local myRoot = myC and myC:FindFirstChild("HumanoidRootPart")
                                if myRoot then
                                    e.distL.Text = math.floor((myRoot.Position - char.HumanoidRootPart.Position).Magnitude) .. " studs"
                                    e.distL.Visible = true
                                else
                                    e.distL.Visible = false
                                end
                            else
                                e.distL.Visible = false
                            end
                            if toggleStates["ESP Health Color"] and char:FindFirstChildOfClass("Humanoid") then
                                local hum = char:FindFirstChildOfClass("Humanoid")
                                local pct = clamp(hum.Health / hum.MaxHealth, 0, 1)
                                e.hl.FillColor = Color3.fromRGB(255 * (1 - pct), 255 * pct, 50)
                                e.hl.OutlineColor = Color3.fromRGB(255 * (1 - pct), 255 * pct, 80)
                            else
                                e.hl.FillColor = _G.NDX.ESPColor
                                e.hl.OutlineColor = _G.NDX.ESPColor
                            end
                            -- Tracers: draw line from bottom-center of screen to character root
                            if _G.NDX.Tracers then
                                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                                local cam = workspace.CurrentCamera
                                local targetPart = char:FindFirstChild("HumanoidRootPart")
                                if myRoot and targetPart and cam then
                                    local screenPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
                                    local viewportSize = cam.ViewportSize
                                    if onScreen then
                                        local sx = screenPos.X
                                        local sy = screenPos.Y
                                        local bx = viewportSize.X / 2
                                        local by = viewportSize.Y
                                        local dx = sx - bx
                                        local dy = sy - by
                                        local len = math.sqrt(dx * dx + dy * dy)
                                        local ang = math.atan2(dy, dx)
                                        if e.tracer then
                                            e.tracer.Size = UDim2.new(0, len, 0, 1)
                                            e.tracer.Position = UDim2.new(0, bx, 0, by)
                                            e.tracer.Rotation = math.deg(ang)
                                            e.tracer.Visible = true
                                            e.tracer.ZIndex = 2
                                        end
                                    else
                                        if e.tracer then e.tracer.Visible = false end
                                    end
                                else
                                    if e.tracer then e.tracer.Visible = false end
                                end
                            else
                                if e.tracer then e.tracer.Visible = false end
                            end
                        end
                    else
                        if e.bb then e.bb.Enabled = false end
                        if e.hl then e.hl.Enabled = false end
                    end
                end
            end
        end)
            _G.NDX.Connections.ESPLoop = espConnection
        end
    else
        if espConnection then
            espConnection:Disconnect()
            espConnection = nil
            _G.NDX.Connections.ESPLoop = nil
        end
        clearAllESP()
    end
end)

_G.NDX.Connections.ESPRemove = Players.PlayerRemoving:Connect(function(p) 
    if espCache[p] then 
        pcall(function() espCache[p].folder:Destroy() end)
        espCache[p] = nil 
    end 
end)

createToggle(visualPage, "ESP Names", true)
createToggle(visualPage, "ESP Distance", true)
createToggle(visualPage, "ESP Health Color", true)
createToggle(visualPage, "ESP Tracers", false, function(s) _G.NDX.Tracers = s end)
createButton(visualPage, "🎨 Cycle ESP Color", function()
    local colors = {
        Color3.fromRGB(0, 150, 255),
        Color3.fromRGB(255, 60, 60),
        Color3.fromRGB(80, 255, 80),
        Color3.fromRGB(255, 60, 255),
        Color3.fromRGB(255, 200, 0),
        Color3.fromRGB(0, 255, 200),
        Color3.fromRGB(255, 255, 255),
    }
    local idx = 1
    if _G.NDX._espColorIdx then
        for i, c in ipairs(colors) do
            if c == _G.NDX.ESPColor then idx = i; break end
        end
    end
    idx = (idx % #colors) + 1
    _G.NDX._espColorIdx = idx
    _G.NDX.ESPColor = colors[idx]
    local r, g, b = math.floor(colors[idx].R * 255), math.floor(colors[idx].G * 255), math.floor(colors[idx].B * 255)
    notify("🎨 ESP Color: RGB(" .. r .. ", " .. g .. ", " .. b .. ")", 2)
end)
createSection(visualPage, "World")
createToggle(visualPage, "Fullbright", false, function(s)
    if s then Lighting.Brightness = 3; Lighting.ClockTime = 14; Lighting.FogEnd = 1e6; Lighting.GlobalShadows = false
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("ColorCorrectionEffect") then v.Enabled = false end end
        local atmo = workspace:FindFirstChildOfClass("Atmosphere")
        if atmo then atmo.Enabled = false end
    else Lighting.Brightness = 1; Lighting.GlobalShadows = true
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("ColorCorrectionEffect") then v.Enabled = true end end
        local atmo = workspace:FindFirstChildOfClass("Atmosphere")
        if atmo then atmo.Enabled = true end end end)
createSlider(visualPage, "FOV", 30, 120, 70, function(v) workspace.CurrentCamera.FieldOfView = v end)

createSection(visualPage, "🌟 Enhanced Vision")

createToggle(visualPage, "🌟 Enhanced Vision (No Fog + Day)", false, function(state)
    _enhancedVision = state
    if state then
        -- Save original lighting once (don't overwrite if Fullbright already saved first)
        if not _origLighting then
            _origLighting = {
                Brightness    = Lighting.Brightness,
                ClockTime     = Lighting.ClockTime,
                FogEnd        = Lighting.FogEnd,
                FogStart      = Lighting.FogStart,
                Ambient       = Lighting.Ambient,
                GlobalShadows = Lighting.GlobalShadows,
            }
        end

        -- Apply settings
        pcall(function()
            Lighting.Brightness    = 2
            Lighting.ClockTime     = 12
            Lighting.FogEnd        = 100000
            Lighting.FogStart      = 0
            Lighting.Ambient       = Color3.fromRGB(255, 255, 255)
            Lighting.GlobalShadows = false
        end)

        -- Cancel any previous loop
        if _enhancedThread then task.cancel(_enhancedThread); _enhancedThread = nil end

        -- Enforcement loop: re-apply every 0.5s to fight game lighting scripts
        _enhancedThread = task.spawn(function()
            while _enhancedVision do
                pcall(function()
                    if Lighting.ClockTime ~= 12     then Lighting.ClockTime = 12     end
                    if Lighting.FogEnd   ~= 100000  then Lighting.FogEnd    = 100000 end
                    if Lighting.Brightness ~= 2     then Lighting.Brightness = 2     end
                end)
                task.wait(0.5)
            end
        end)

        notify("🌟 Enhanced Vision ON — No Fog, Full Day", 2)
    else
        -- Stop enforcement loop
        if _enhancedThread then task.cancel(_enhancedThread); _enhancedThread = nil end

        -- Restore original lighting
        if _origLighting then
            pcall(function()
                Lighting.Brightness    = _origLighting.Brightness
                Lighting.ClockTime     = _origLighting.ClockTime
                Lighting.FogEnd        = _origLighting.FogEnd
                Lighting.FogStart      = _origLighting.FogStart
                Lighting.Ambient       = _origLighting.Ambient
                Lighting.GlobalShadows = _origLighting.GlobalShadows
            end)
            _origLighting = nil
        end

        notify("🌙 Vision Restored", 2)
    end
end)

createButton(visualPage, "🌙 Force Night (Dark Atmosphere)", function()
    -- Turn off Enhanced Vision first to avoid conflicts
    _enhancedVision = false
    if _enhancedThread then task.cancel(_enhancedThread); _enhancedThread = nil end
    pcall(function()
        Lighting.ClockTime  = 0
        Lighting.Brightness = 0
        Lighting.Ambient    = Color3.fromRGB(20, 20, 40)
        Lighting.FogEnd     = 300
        local atmo = workspace:FindFirstChildOfClass("Atmosphere")
        if atmo then atmo.FogColor = Color3.fromRGB(10, 10, 30) end
    end)
    notify("🌙 Night mode applied!", 2)
end)

createButton(visualPage, "↺ Reset Lighting to Default", function()
    _enhancedVision = false
    if _enhancedThread then task.cancel(_enhancedThread); _enhancedThread = nil end
    _origLighting = nil
    pcall(function()
        Lighting.Brightness    = 1
        Lighting.ClockTime     = 14
        Lighting.FogEnd        = 100000
        Lighting.FogStart      = 0
        Lighting.Ambient       = Color3.fromRGB(70, 70, 70)
        Lighting.GlobalShadows = true
    end)
    notify("↺ Lighting reset to default.", 2)
end)

-- TELEPORT
local tpPage = createTab("Teleport", "📍", 4)
createSection(tpPage, "Quick Teleport")
createButton(tpPage, "⚡ TP to Nearest Player", function()
    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local best, bestD = nil, math.huge
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local d = (p.Character.HumanoidRootPart.Position - char.HumanoidRootPart.Position).Magnitude
            if d < bestD then best, bestD = p, d end end end
    if best then char.HumanoidRootPart.CFrame = best.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 4)
        notify("Teleported to " .. best.Name .. "!", 2) end
end)
createToggle(tpPage, "Click TP", false)

createSection(tpPage, "Coordinate TP")
createButton(tpPage, "📌 Map Center (0, 150, 0)", function()
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char.HumanoidRootPart.CFrame = CFrame.new(0, 150, 0) end
end)
createButton(tpPage, "📌 Highest Point (0, 1000, 0)", function()
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char.HumanoidRootPart.CFrame = CFrame.new(0, 1000, 0) end
end)
createButton(tpPage, "🏠 Spawn Point", function()
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        local spawn = workspace:FindFirstChild("SpawnLocation") or workspace:FindFirstChildOfClass("SpawnLocation")
        if spawn then
            char.HumanoidRootPart.CFrame = spawn.CFrame + Vector3.new(0, 5, 0)
        else
            char.HumanoidRootPart.CFrame = CFrame.new(0, 50, 0)
        end
        notify("🏠 Teleported to spawn!", 2)
    end
end)

createSection(tpPage, "Player List (Auto-updating)")
local plCount = Instance.new("TextLabel"); plCount.Size = UDim2.new(1, -4, 0, 22)
plCount.BackgroundColor3 = Color3.fromRGB(22, 22, 34); plCount.BackgroundTransparency = 0.5
plCount.BorderSizePixel = 0; plCount.TextColor3 = Color3.fromRGB(140, 140, 170)
plCount.Font = Enum.Font.Gotham; plCount.TextSize = 11; plCount.TextXAlignment = Enum.TextXAlignment.Left
plCount.Parent = tpPage; Instance.new("UICorner", plCount).CornerRadius = UDim.new(0, 5)
local plBox = Instance.new("Frame"); plBox.Size = UDim2.new(1, -4, 0, 0)
plBox.BackgroundTransparency = 1; plBox.AutomaticSize = Enum.AutomaticSize.Y; plBox.Parent = tpPage
local plL = Instance.new("UIListLayout", plBox); plL.SortOrder = Enum.SortOrder.LayoutOrder; plL.Padding = UDim.new(0, 3)
local function refreshPlayers()
    for _, c in pairs(plBox:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
    plCount.Text = "  Players: " .. math.max(#Players:GetPlayers() - 1, 0) .. " / " .. Players.MaxPlayers
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            createButton(plBox, "→ " .. p.DisplayName .. " (@" .. p.Name .. ")", function()
                local char = LocalPlayer.Character
                if char and char:FindFirstChild("HumanoidRootPart") and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    char.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 4)
                    notify("Teleported to " .. p.Name .. "!", 2) end end) end end end
refreshPlayers()
_G.NDX.Connections.PlayerAdded = Players.PlayerAdded:Connect(function(p) task.wait(1); refreshPlayers(); notify("➕ " .. p.DisplayName .. " joined!", 2) end)
_G.NDX.Connections.PlayerRemoving = Players.PlayerRemoving:Connect(function(p) refreshPlayers(); notify("➖ " .. p.DisplayName .. " left!", 2) end)

createButton(tpPage, "📍 Get Click TP Tool", function()
    pcall(function()
        local t = Instance.new("Tool"); t.Name = "Click TP"; t.RequiresHandle = false
        t.Activated:Connect(function()
            local m = LocalPlayer:GetMouse()
            if m.Hit and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(m.Hit.Position + Vector3.new(0,3.5,0))
            end
        end)
        t.Parent = LocalPlayer:WaitForChild("Backpack", 5)
        notify("Click TP tool added!", 2)
    end)
end)
createToggle(tpPage, "⌨️ Enable CTRL + Click TP", false, function(s)
    if _G.NDX.Connections.CtrlTP then 
        _G.NDX.Connections.CtrlTP:Disconnect() 
        _G.NDX.Connections.CtrlTP = nil
    end
    if s then
        _G.NDX.Connections.CtrlTP = LocalPlayer:GetMouse().Button1Down:Connect(function()
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
                local m = LocalPlayer:GetMouse()
                if m.Hit and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                    LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(m.Hit.Position + Vector3.new(0,5,0))
                end
                end
            end
        end
    end)

createSection(tpPage, "🌍 Join Others / Servers")
local targetUsername = ""
createInput(tpPage, "👤 Target Username", "Username to join...", function(v) targetUsername = v end)
createButton(tpPage, "Join Player's Server", function()
    pcall(function()
        local name = (targetUsername or ""):gsub("^%s*(.-)%s*$", "%1")
        if name == "" then notify("Error: Username is empty", 3); return end
        local ok, uid = pcall(function() return Players:GetUserIdFromNameAsync(name) end)
        if not ok or not uid then notify("Error: User not found", 3); return end
        local resBody = makePostRequest("https://presence.roproxy.com/v1/presence/users", HttpService:JSONEncode({userIds={uid}}))
        if resBody then
            local data = HttpService:JSONDecode(resBody)
            if data and data.userPresences and data.userPresences[1] then
                local pData = data.userPresences[1]
                if pData.placeId and pData.gameId then
                    notify("Joining " .. name .. "...", 4)
                    TeleportService:TeleportToPlaceInstance(pData.placeId, pData.gameId, {LocalPlayer})
                    return
                end
            end
        end
        notify("Error: Player offline or hidden/HTTP unsupported", 4)
    end)
end)
local targetJobId = ""
createInput(tpPage, "🔑 Specific Job ID", "Paste Job ID here...", function(v) targetJobId = v end)
createButton(tpPage, "Join Specific Job ID", function()
    pcall(function()
        local jid = (targetJobId or ""):gsub("^%s*(.-)%s*$", "%1")
        if jid == "" then notify("Error: Job ID is empty", 3); return end
        notify("Joining Job ID: " .. jid, 4)
        TeleportService:TeleportToPlaceInstance(game.PlaceId, jid, {LocalPlayer})
    end)
end)

-- COMBAT
local combatPage = createTab("Combat", "⚔", 5)
createSection(combatPage, "Combat Tools")

createToggle(combatPage, "Kill Aura", false, function(s) 
    _G.NDX.KillAura = s 
end)
createSlider(combatPage, "Kill Aura Range", 5, 100, 25, function(v) 
    _G.NDX.KillAuraRange = v 
end)
createSlider(combatPage, "Kill Aura Delay (x0.1s)", 1, 10, 2, function(v) 
    _G.NDX.KillAuraSpeed = v / 10 
end)
createToggle(combatPage, "Kill Aura Multi-Target", false, function(s)
    _G.NDX.KillAuraMulti = s
end)

local autoJumpConnection = nil
createToggle(combatPage, "Auto Jump", false, function(s)
    if s then
        if not autoJumpConnection then
            autoJumpConnection = RunService.Heartbeat:Connect(function()
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.Jump = true
                end
            end)
            _G.NDX.Connections.AutoJump = autoJumpConnection
        end
    else
        if autoJumpConnection then
            autoJumpConnection:Disconnect()
            autoJumpConnection = nil
            _G.NDX.Connections.AutoJump = nil
        end
    end
end)

local spinBotConnection = nil
createToggle(combatPage, "Spin Bot", false, function(s)
    if s then
        if not spinBotConnection then
            spinBotConnection = RunService.RenderStepped:Connect(function()
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root then
                    local speed = sliderValues["Spin Speed"] or 10
                    root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(speed), 0)
                end
            end)
            _G.NDX.Connections.SpinBot = spinBotConnection
        end
    else
        if spinBotConnection then
            spinBotConnection:Disconnect()
            spinBotConnection = nil
            _G.NDX.Connections.SpinBot = nil
        end
    end
end)
createSlider(combatPage, "Spin Speed", 1, 50, 10)

createSection(combatPage, "Hitbox")
local hitboxConnection = nil
local function restoreHitboxes()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            pcall(function()
                p.Character.HumanoidRootPart.Size = Vector3.new(2, 2, 1)
                p.Character.HumanoidRootPart.Transparency = 1
            end)
        end
    end
end

createToggle(combatPage, "Hitbox Expander", false, function(s)
    if s then
        if not hitboxConnection then
            hitboxConnection = RunService.RenderStepped:Connect(function()
                local size = sliderValues["Hitbox Size"] or 10
                for _, p in pairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                        pcall(function()
                            p.Character.HumanoidRootPart.Size = Vector3.new(size, size, size)
                            p.Character.HumanoidRootPart.Transparency = 0.8
                        end)
                    end
                end
            end)
            _G.NDX.Connections.HitboxExp = hitboxConnection
        end
    else
        if hitboxConnection then
            hitboxConnection:Disconnect()
            hitboxConnection = nil
            _G.NDX.Connections.HitboxExp = nil
        end
        restoreHitboxes()
    end
end)
createSlider(combatPage, "Hitbox Size", 5, 50, 10)

createSection(combatPage, "🎯 Aimbot")

local aimbotFOVCircle = Instance.new("Frame")
aimbotFOVCircle.Name = "AimbotFOV"
aimbotFOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
aimbotFOVCircle.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
aimbotFOVCircle.BackgroundTransparency = 1
aimbotFOVCircle.BorderSizePixel = 0
aimbotFOVCircle.Size = UDim2.new(0, 240, 0, 240)
aimbotFOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
aimbotFOVCircle.Visible = false
aimbotFOVCircle.Parent = ScreenGui
local fovStroke = Instance.new("UIStroke", aimbotFOVCircle)
fovStroke.Color = Color3.fromRGB(0, 150, 255)
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.3
Instance.new("UICorner", aimbotFOVCircle).CornerRadius = UDim.new(1, 0)

local function updateAimbotFOV()
    local r = _G.NDX.AimbotFOV or 120
    aimbotFOVCircle.Size = UDim2.new(0, r * 2, 0, r * 2)
end
updateAimbotFOV()

local aimbotConnection = nil
local aimbotTarget = nil

local function getClosestPlayerToMouse()
    local cam = workspace.CurrentCamera
    local mousePos = UserInputService:GetMouseLocation()
    local closest, closestDist = nil, _G.NDX.AimbotFOV or 120
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local head = p.Character:FindFirstChild("Head")
            local root = p.Character:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and head and root then
                local screenPos, onScreen = cam:WorldToViewportPoint(head.Position)
                if onScreen then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                    if dist < closestDist then
                        closest = p
                        closestDist = dist
                    end
                end
            end
        end
    end
    return closest
end

createToggle(combatPage, "🎯 Aimbot", false, function(s)
    _G.NDX.AimbotEnabled = s
    if s then
        if not aimbotConnection then
            aimbotConnection = RunService.RenderStepped:Connect(function()
                pcall(function()
                    if not _G.NDX.AimbotEnabled then return end
                    local target = getClosestPlayerToMouse()
                    aimbotTarget = target
                    local cam = workspace.CurrentCamera
                    if target and target.Character then
                        local head = target.Character:FindFirstChild("Head")
                        local hum = target.Character:FindFirstChildOfClass("Humanoid")
                        if head and hum and hum.Health > 0 then
                            local cc = workspace.CurrentCamera.CFrame
                            local tPos = head.Position
                            local nCFrame = CFrame.new(cc.Position, tPos)
                            local smooth = _G.NDX.AimbotSmooth or 0.3
                            workspace.CurrentCamera.CFrame = cc:Lerp(nCFrame, smooth)
                        end
                    end
                end)
            end)
            _G.NDX.Connections.Aimbot = aimbotConnection
        end
    else
        if aimbotConnection then
            aimbotConnection:Disconnect()
            aimbotConnection = nil
            _G.NDX.Connections.Aimbot = nil
        end
        aimbotTarget = nil
    end
end)

createSlider(combatPage, "Aimbot FOV", 30, 500, 120, function(v)
    _G.NDX.AimbotFOV = v
    updateAimbotFOV()
end)

createSlider(combatPage, "Aimbot Smoothing (x10%)", 1, 10, 3, function(v)
    _G.NDX.AimbotSmooth = v / 10
end)

createToggle(combatPage, "👁 Show Aimbot FOV", false, function(s)
    _G.NDX.ShowAimbotFOV = s
    aimbotFOVCircle.Visible = s
end)

-- MISC
local miscPage = createTab("Misc", "⚙", 6)
createSection(miscPage, "Tools")

local antiAFKConn = nil
createToggle(miscPage, "Anti AFK", false, function(s)
    if s then
        if not antiAFKConn then
            antiAFKConn = LocalPlayer.Idled:Connect(function()
                pcall(function()
                    VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
                    task.wait(1)
                    VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
                end)
            end)
            _G.NDX.Connections.AntiAFK = antiAFKConn
        end
    else
        if antiAFKConn then
            antiAFKConn:Disconnect()
            antiAFKConn = nil
            _G.NDX.Connections.AntiAFK = nil
        end
    end
end)

local fpsLabel = Instance.new("TextLabel")
fpsLabel.Name = "FPSLabel"
fpsLabel.Size = UDim2.new(0, 100, 0, 24)
fpsLabel.Position = UDim2.new(1, -110, 0, 60)
fpsLabel.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
fpsLabel.BackgroundTransparency = 0.3
fpsLabel.BorderSizePixel = 0
fpsLabel.Text = "FPS: 0"
fpsLabel.TextColor3 = Color3.fromRGB(80, 255, 80)
fpsLabel.Font = Enum.Font.GothamBold
fpsLabel.TextSize = 12
fpsLabel.Visible = false
fpsLabel.Parent = ScreenGui
Instance.new("UICorner", fpsLabel).CornerRadius = UDim.new(0, 6)

local fpsConnection = nil
local fpsUpdateThread = nil
createToggle(miscPage, "Show FPS", false, function(s)
    if s then
        fpsLabel.Visible = true
        local fc, el = 0, 0
        if not fpsConnection then
            fpsConnection = RunService.RenderStepped:Connect(function(dt)
                fc = fc + 1
                el = el + dt
            end)
            _G.NDX.Connections.FPS = fpsConnection
        end
        if not fpsUpdateThread then
            fpsUpdateThread = task.spawn(function()
                while toggleStates["Show FPS"] and ScreenGui and ScreenGui.Parent do
                    task.wait(0.5)
                    if el > 0 then
                        local fps = math.floor(fc / el)
                        fpsLabel.Text = "FPS: " .. fps
                        if fps >= 50 then
                            fpsLabel.TextColor3 = Color3.fromRGB(80, 255, 80)
                        elseif fps >= 30 then
                            fpsLabel.TextColor3 = Color3.fromRGB(255, 220, 50)
                        else
                            fpsLabel.TextColor3 = Color3.fromRGB(255, 60, 60)
                        end
                    end
                    fc, el = 0, 0
                end
                fpsUpdateThread = nil
            end)
        end
    else
        fpsLabel.Visible = false
        if fpsConnection then
            fpsConnection:Disconnect()
            fpsConnection = nil
            _G.NDX.Connections.FPS = nil
        end
        fpsUpdateThread = nil
    end
end)

createSection(miscPage, "📊 Performance")
local perfLabel = Instance.new("TextLabel")
perfLabel.Size = UDim2.new(1, -4, 0, 48)
perfLabel.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
perfLabel.BorderSizePixel = 0
perfLabel.TextColor3 = Color3.fromRGB(180, 200, 230)
perfLabel.Font = Enum.Font.Gotham
perfLabel.TextSize = 11
perfLabel.TextXAlignment = Enum.TextXAlignment.Left
perfLabel.TextYAlignment = Enum.TextYAlignment.Top
perfLabel.RichText = true
perfLabel.Text = "  Loading stats..."
perfLabel.Parent = miscPage
Instance.new("UICorner", perfLabel).CornerRadius = UDim.new(0, 6)

local perfConn = nil
local perfFc, perfEl = 0, 0
perfConn = RunService.RenderStepped:Connect(function(dt)
    perfFc = perfFc + 1
    perfEl = perfEl + dt
end)
_G.NDX.Connections.PerfMonitor = perfConn

task.spawn(function()
    while ScreenGui and ScreenGui.Parent do
        task.wait(1)
        if perfEl > 0 then
            local fps = math.floor(perfFc / perfEl)
            local ping = "N/A"
            pcall(function()
                if LocalPlayer:GetNetworkPing then
                    ping = string.format("%.0f", LocalPlayer:GetNetworkPing() * 1000) .. " ms"
                end
            end)
            local players = #Players:GetPlayers()
            perfLabel.Text = string.format(
                "  FPS: <font color='#5fff5f'>%d</font>   |   Ping: <font color='#5fbfff'>%s</font>\n  Players: <font color='#ffcf5f'>%d/%d</font>   |   JobId: <font color='#aaaaaa'>%s...</font>",
                fps, ping, players, Players.MaxPlayers, tostring(game.JobId):sub(1, 10)
            )
        end
        perfFc, perfEl = 0, 0
    end
end)

createSection(miscPage, "Server")
createButton(miscPage, "🔁 Rejoin", function() TeleportService:Teleport(game.PlaceId, {LocalPlayer}) end)
createButton(miscPage, "🔀 Server Hop", function() 
    pcall(function()
        local url = "https://games.roproxy.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
        local content = fetchURL(url)
        if content then
            local data = HttpService:JSONDecode(content)
            if data and data.data then 
                for _, sv in pairs(data.data) do
                    if sv.id ~= game.JobId and sv.playing < sv.maxPlayers then
                        notify("Teleporting to server " .. tostring(sv.id) .. "...", 3)
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, sv.id, {LocalPlayer})
                        return
                    end
                end
            end
        end
        notify("No suitable servers found!", 3)
    end)
end)
createButton(miscPage, "📋 Copy Game ID", function()
    if copyToClipboard(tostring(game.PlaceId)) then
        notify("Game ID: " .. game.PlaceId .. " copied!", 2)
    else
        notify("Clipboard not supported!", 2)
    end
end)
createButton(miscPage, "📋 Copy Server ID", function()
    if copyToClipboard(game.JobId) then
        notify("Server ID copied!", 2)
    else
        notify("Clipboard not supported!", 2)
    end
end)
createButton(miscPage, "🔗 Copy Server Invite Link", function()
    local link = "https://www.roblox.com/games/" .. tostring(game.PlaceId) .. "?roblox_player_id=" .. tostring(LocalPlayer.UserId) .. "&jobId=" .. tostring(game.JobId)
    if copyToClipboard(link) then
        notify("Invite Link copied!", 2)
    else
        notify("Clipboard not supported!", 2)
    end
end)
createButton(miscPage, "💥 Server Crash (Experimental)", function()
    notify("Attempting to exhaust server limits...", 3)
    task.spawn(function() 
        for i=1,10000 do
            if not (ScreenGui and ScreenGui.Parent) then break end
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                local p = Instance.new("Part")
                p.Size = Vector3.new(1,1,1)
                p.AssemblyLinearVelocity = Vector3.new(math.random(-100,100), math.random(-100,100), math.random(-100,100))
                p.Position = LocalPlayer.Character.HumanoidRootPart.Position
                p.CanCollide = true
                p.Parent = workspace
            end
            task.wait() 
        end 
    end)
end)

-- SETTINGS
local settingsPage = createTab("Settings", "🔧", 7)
createSection(settingsPage, "Hub Settings")

local rainbowConnection = nil
createToggle(settingsPage, "Rainbow Border", false, function(s)
    if s then
        if not rainbowConnection then
            rainbowConnection = RunService.RenderStepped:Connect(function()
                if MainStroke and MainStroke.Parent then
                    local hue = (tick() * 0.1) % 1
                    MainStroke.Color = Color3.fromHSV(hue, 1, 1)
                else
                    if rainbowConnection then
                        rainbowConnection:Disconnect()
                        rainbowConnection = nil
                    end
                end
            end)
            _G.NDX.Connections.Rainbow = rainbowConnection
        end
    else
        if rainbowConnection then
            rainbowConnection:Disconnect()
            rainbowConnection = nil
            _G.NDX.Connections.Rainbow = nil
        end
        if MainStroke and MainStroke.Parent then
            MainStroke.Color = Color3.fromRGB(0, 150, 255)
        end
    end
end)

createButton(settingsPage, "📐 Center GUI", function()
    TweenService:Create(MainFrame, TweenInfo.new(0.4, Enum.EasingStyle.Back), {Position = UDim2.new(0.5, -280, 0.5, -205)}):Play() 
end)
createButton(settingsPage, "🗑 Close Hub", function() 
    cleanupAll()
    ScreenGui:Destroy() 
end)

-- ══════════════════════════════════════════════════════════
--  🔐 ACCOUNT TAB — Credential Info from KeySystem
-- ══════════════════════════════════════════════════════════
local accountPage = createTab("Account", "🔐", 0)
createSection(accountPage, "🔐 Session Info")

-- Helper: read keysystem session file
local KS_SESSION_FILE = "NDX_KeySystem/session.json"
local KS_CRED_FILE    = "NDX_KeySystem/saved_credentials.json"

local function readKSFile(path)
    if not isfile or not readfile then return nil end
    local exists = false
    local ok1 = pcall(function() exists = isfile(path) end)
    if not ok1 or not exists then return nil end
    local data
    local ok2 = pcall(function()
        data = HttpService:JSONDecode(readfile(path))
    end)
    if ok2 and type(data) == "table" then return data end
    return nil
end

-- Expiry formatter: Unix timestamp → readable string + countdown
local function formatExpiry(ts)
    ts = tonumber(ts)
    if not ts or ts == 0 then return "Unknown", "" end
    if ts >= 9e14 then return "Lifetime", "" end -- math.huge stored as very large number
    local diff = ts - os.time()
    if diff <= 0 then return "EXPIRED", "" end
    local days  = math.floor(diff / 86400)
    local hours = math.floor((diff % 86400) / 3600)
    local mins  = math.floor((diff % 3600) / 60)
    local countdown
    if days > 0 then countdown = days .. "d " .. hours .. "h remaining"
    elseif hours > 0 then countdown = hours .. "h " .. mins .. "m remaining"
    else countdown = mins .. "m remaining" end
    -- Try to make a readable date from Unix
    return os.date and tostring(os.date("%Y-%m-%d %H:%M", ts)) or tostring(ts), countdown
end

-- UI card builder for info rows
local function makeInfoRow(parent, label, value, order)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -4, 0, 36)
    row.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
    row.BorderSizePixel = 0
    row.LayoutOrder = order or 0
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
    Instance.new("UIStroke", row).Color = Color3.fromRGB(30, 50, 90)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(0.42, -6, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(100, 130, 180)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left

    local val = Instance.new("TextLabel", row)
    val.Size = UDim2.new(0.58, -8, 1, 0)
    val.Position = UDim2.new(0.42, 0, 0, 0)
    val.BackgroundTransparency = 1
    val.Text = value
    val.TextColor3 = Color3.fromRGB(210, 230, 255)
    val.Font = Enum.Font.GothamSemibold
    val.TextSize = 12
    val.TextXAlignment = Enum.TextXAlignment.Left
    val.TextTruncate = Enum.TextTruncate.AtEnd
    val.ClipsDescendants = true

    return val -- return value label for live update
end

-- Status badge
local statusBadge = Instance.new("Frame")
statusBadge.Size = UDim2.new(1, -4, 0, 30)
statusBadge.BackgroundColor3 = Color3.fromRGB(20, 90, 20)
statusBadge.BorderSizePixel = 0
statusBadge.LayoutOrder = 0
statusBadge.Parent = accountPage
Instance.new("UICorner", statusBadge).CornerRadius = UDim.new(0, 6)
local statusBadgeLbl = Instance.new("TextLabel", statusBadge)
statusBadgeLbl.Size = UDim2.new(1, 0, 1, 0)
statusBadgeLbl.BackgroundTransparency = 1
statusBadgeLbl.Text = "◌  Membaca sesi..."
statusBadgeLbl.TextColor3 = Color3.fromRGB(180, 255, 180)
statusBadgeLbl.Font = Enum.Font.GothamBold
statusBadgeLbl.TextSize = 12

-- Info rows (will be populated by refresh)
local R_MODE    = makeInfoRow(accountPage, "🔑  Mode Login",    "—", 1)
local R_USER    = makeInfoRow(accountPage, "👤  Username",      "—", 2)
local R_HWID    = makeInfoRow(accountPage, "🖥  HWID",          "—", 3)
local R_SAVED   = makeInfoRow(accountPage, "📅  Disimpan",      "—", 4)
local R_EXPIRY  = makeInfoRow(accountPage, "⏳  Expired",       "—", 5)
local R_COUNTDOWN = makeInfoRow(accountPage, "⏱  Sisa Waktu",  "—", 6)
local R_KEY     = makeInfoRow(accountPage, "🔐  Key (partial)", "—", 7)

createSection(accountPage, "⚙️  Aksi")

-- Refresh button
createButton(accountPage, "🔄 Refresh Info", function()
    local session = readKSFile(KS_SESSION_FILE)
    local cred    = readKSFile(KS_CRED_FILE)

    if session then
        -- Active verified session
        local expiryStr, countdown = formatExpiry(session.ExpiresAt)
        local savedDate = session.SavedAt and (os.date and os.date("%Y-%m-%d %H:%M", session.SavedAt) or tostring(session.SavedAt)) or "—"
        local keyPartial = (session.Key and #session.Key > 6)
            and (session.Key:sub(1, 4) .. "..." .. session.Key:sub(-3))
            or (session.Key or "—")

        local modeIcon = ({license="🔑", login="👤", register="📝"})[session.Mode or ""] or "🔑"
        R_MODE.Text     = modeIcon .. " " .. (session.Mode or "—"):upper()
        R_USER.Text     = session.User and session.User ~= "" and session.User or (session.Mode == "license" and "N/A (License)" or "—")
        R_HWID.Text     = HWID or "—"
        R_SAVED.Text    = savedDate
        R_EXPIRY.Text   = expiryStr
        R_COUNTDOWN.Text = countdown ~= "" and countdown or (tonumber(session.ExpiresAt) == 0 and "—" or "Lifetime")
        R_KEY.Text      = keyPartial

        -- Update badge
        local isExpired = (tonumber(session.ExpiresAt) or 0) > 0
            and (tonumber(session.ExpiresAt) or 0) ~= math.huge
            and os.time() >= (tonumber(session.ExpiresAt) or 0)

        if isExpired then
            statusBadge.BackgroundColor3 = Color3.fromRGB(100, 20, 20)
            statusBadgeLbl.Text          = "✕  Sesi EXPIRED — Login ulang diperlukan"
            statusBadgeLbl.TextColor3    = Color3.fromRGB(255, 150, 150)
        else
            statusBadge.BackgroundColor3 = Color3.fromRGB(15, 80, 15)
            statusBadgeLbl.Text          = "✓  Sesi Aktif & Terverifikasi"
            statusBadgeLbl.TextColor3    = Color3.fromRGB(150, 255, 150)
        end

        notify("🔄 Info akun diperbarui!", 2)
    elseif cred then
        -- No session but has credential file (last GUI prefill)
        R_MODE.Text      = "⚠ Belum Login"
        R_USER.Text      = cred.User or "—"
        R_HWID.Text      = HWID or "—"
        R_SAVED.Text     = "—"
        R_EXPIRY.Text    = "—"
        R_COUNTDOWN.Text = "—"
        R_KEY.Text       = "—"
        statusBadge.BackgroundColor3 = Color3.fromRGB(100, 70, 10)
        statusBadgeLbl.Text          = "⚠  Tidak ada sesi aktif ditemukan"
        statusBadgeLbl.TextColor3    = Color3.fromRGB(255, 210, 80)
        notify("⚠ Tidak ada sesi aktif. Jalankan KeySystem terlebih dulu.", 3)
    else
        -- Nothing found
        R_MODE.Text = "—"; R_USER.Text = "—"; R_HWID.Text = "—"
        R_SAVED.Text = "—"; R_EXPIRY.Text = "—"; R_COUNTDOWN.Text = "—"; R_KEY.Text = "—"
        statusBadge.BackgroundColor3 = Color3.fromRGB(60, 20, 20)
        statusBadgeLbl.Text          = "✕  Tidak ada data login tersimpan"
        statusBadgeLbl.TextColor3    = Color3.fromRGB(255, 100, 100)
        notify("✕ File sesi tidak ditemukan.", 3)
    end
end)

-- Copy HWID button
createButton(accountPage, "📋 Copy HWID", function()
    if copyToClipboard(HWID) then
        notify("📋 HWID disalin: " .. tostring(HWID):sub(1, 20) .. "...", 3)
    else
        notify("✕ Clipboard not supported!", 3)
    end
end)

-- Logout button — clears session file so keysystem asks for creds again next launch
createButton(accountPage, "🚪 Logout (Hapus Sesi)", function()
    local deleted = false
    pcall(function()
        if isfile and delfile and isfile(KS_SESSION_FILE) then
            delfile(KS_SESSION_FILE)
            deleted = true
        end
    end)
    pcall(function()
        if isfile and delfile and isfile("NDX_KeySystem/pending_register.json") then
            delfile("NDX_KeySystem/pending_register.json")
        end
    end)
    -- Reset display
    R_MODE.Text = "—"; R_USER.Text = "—"; R_HWID.Text = "—"
    R_SAVED.Text = "—"; R_EXPIRY.Text = "—"; R_COUNTDOWN.Text = "—"; R_KEY.Text = "—"
    statusBadge.BackgroundColor3 = Color3.fromRGB(60, 20, 20)
    statusBadgeLbl.Text = deleted and "✕  Logout berhasil — Sesi dihapus" or "⚠  Tidak ada sesi untuk dihapus"
    statusBadgeLbl.TextColor3 = Color3.fromRGB(255, 100, 100)
    notify(deleted and "🚪 Logout berhasil! Sesi dihapus." or "⚠ Tidak ada sesi aktif/delfile unsupported.", 3)
end)

-- Auto-populate on tab load (trigger once after UI is ready)
task.delay(1.5, function()
    local session = readKSFile(KS_SESSION_FILE)
    if session then
        local expiryStr, countdown = formatExpiry(session.ExpiresAt)
        local savedDate = session.SavedAt and (os.date and os.date("%Y-%m-%d %H:%M", session.SavedAt) or tostring(session.SavedAt)) or "—"
        local keyPartial = (session.Key and #session.Key > 6)
            and (session.Key:sub(1, 4) .. "..." .. session.Key:sub(-3))
            or (session.Key or "—")
        R_MODE.Text      = (session.Mode or "—"):upper()
        R_USER.Text      = session.User and session.User ~= "" and session.User or "N/A (License)"
        R_HWID.Text      = HWID or "—"
        R_SAVED.Text     = savedDate
        R_EXPIRY.Text    = expiryStr
        R_COUNTDOWN.Text = countdown ~= "" and countdown or "Lifetime"
        R_KEY.Text       = keyPartial
        statusBadge.BackgroundColor3 = Color3.fromRGB(15, 80, 15)
        statusBadgeLbl.Text      = "✓  Sesi Aktif & Terverifikasi"
        statusBadgeLbl.TextColor3 = Color3.fromRGB(150, 255, 150)
    else
        statusBadge.BackgroundColor3 = Color3.fromRGB(60, 20, 20)
        statusBadgeLbl.Text          = "✕  Tidak ada sesi aktif"
        statusBadgeLbl.TextColor3    = Color3.fromRGB(255, 100, 100)
    end
end)

-- ══════════════════════════════════════════════════════════
--  📢 CHANGELOGS TAB + WHAT'S NEW POPUP
-- ══════════════════════════════════════════════════════════
local changelogsPage = createTab("Changelogs", "📢", 8)
createSection(changelogsPage, "📢 NDX Hub Changelogs")

local CHANGELOG_VERSION_FILE = "NDX_KeySystem/last_seen_version.txt"

local CHANGELOG_BADGES = {
    NEW = { text = "NEW", fg = Color3.fromRGB(80, 240, 140),  bg = Color3.fromRGB(16, 65, 35) },
    FIX = { text = "FIX", fg = Color3.fromRGB(255, 110, 110), bg = Color3.fromRGB(75, 22, 26) },
    IMP = { text = "IMP", fg = Color3.fromRGB(90, 190, 255),  bg = Color3.fromRGB(16, 48, 85) },
}

local CHANGELOGS = {
    {
        version = "4.6",
        tag     = "TERBARU",
        date    = "27 Des 2026",
        changes = {
            { type = "NEW", text = "Popup 'What's New' otomatis tampil sekali setiap kali versi hub diperbarui." },
            { type = "NEW", text = "Badge kategori berwarna [NEW], [FIX], [IMP] dan filter kategori di tab Changelogs." },
            { type = "NEW", text = "Tombol Copy Changelog per versi & Copy versi terbaru ke clipboard." },
            { type = "IMP", text = "Sinkronisasi versi hub ke V4.6 di TitleBar, notifikasi startup, dan log konsol." },
            { type = "FIX", text = "Kompatibilitas Lua 5.1: mengganti 'continue', math.clamp, dan Vector3.yAxis." },
            { type = "FIX", text = "TeleportService kini membungkus {LocalPlayer} sebagai array dengan benar." },
            { type = "FIX", text = "Fullbright & Force Night: perbaikan pencarian Atmosphere di Workspace." },
        },
    },
    {
        version = "4.5",
        date    = "04 Juli 2026",
        changes = {
            { type = "NEW", text = "Fitur Aimbot dengan FOV Circle visual, smoothing, dan FOV slider." },
            { type = "NEW", text = "Opsi Kill Aura Multi-Target untuk menyerang semua pemain dalam radius sekaligus." },
            { type = "NEW", text = "ESP Tracers (garis dari bawah layar ke target) & tombol Cycle ESP Color." },
            { type = "NEW", text = "Panel Performance realtime (FPS, Ping, Player Count, JobId)." },
            { type = "NEW", text = "Panic Key (RIGHT SHIFT) untuk cleanup & menutup hub secara instan." },
            { type = "FIX", text = "Memperbaiki crash Show FPS (fpsLabel belum dibuat) & duplikasi _enhancedVision." },
            { type = "FIX", text = "Memperbaiki scope fungsi notify pada safeLoadURL." },
        },
    },
    {
        version = "4.3",
        date    = "30 Juni 2026",
        changes = {
            { type = "NEW", text = "Kill Aura (Built-in) dengan kustomisasi Range & Attack Delay." },
            { type = "IMP", text = "Optimalisasi engine menjadi Event-Driven untuk mengurangi drop FPS." },
            { type = "FIX", text = "Memperbaiki Server Hop menggunakan proxy games.roproxy.com." },
            { type = "FIX", text = "Menambahkan nil-guards pada Invisibility, Flight, Teleportasi, & baca sesi KeySystem." },
        },
    },
    {
        version = "4.2",
        date    = "15 Juni 2026",
        changes = {
            { type = "NEW", text = "Integrasi session management KeySystem di tab Account." },
            { type = "NEW", text = "Coordinate Teleport (Spawn, Center, Highest Point) & Click TP Tool." },
        },
    },
    {
        version = "4.1",
        date    = "01 Juni 2026",
        changes = {
            { type = "NEW", text = "Visual ESP Highlights, Names, Distance, dan Health Color." },
            { type = "NEW", text = "Fitur Fly dengan Fly Speed slider." },
            { type = "IMP", text = "Pengoptimalan sistem Enhanced Vision (No Fog + Day)." },
        },
    },
}

local function formatChangelogText(entry)
    local lines = {
        "NDXHUB v" .. entry.version .. " (" .. entry.date .. ")",
        "------------------------------",
    }
    for _, item in ipairs(entry.changes) do
        table.insert(lines, "[" .. (item.type or "INFO") .. "] " .. item.text)
    end
    return table.concat(lines, "\n")
end

local function readLastSeenVersion()
    local seen = nil
    pcall(function()
        if isfile and readfile and isfile(CHANGELOG_VERSION_FILE) then
            seen = tostring(readfile(CHANGELOG_VERSION_FILE)):gsub("^%s*(.-)%s*$", "%1")
        end
    end)
    if (not seen or seen == "") and _G.NDX_LastSeenVersion then
        seen = _G.NDX_LastSeenVersion
    end
    return seen
end

local function saveLastSeenVersion(ver)
    _G.NDX_LastSeenVersion = ver
    pcall(function()
        if makefolder and isfolder and not isfolder("NDX_KeySystem") then
            makefolder("NDX_KeySystem")
        end
        if writefile then
            writefile(CHANGELOG_VERSION_FILE, tostring(ver))
        end
    end)
end

local function createChangeRow(parent, item, order)
    local badgeInfo = CHANGELOG_BADGES[item.type] or CHANGELOG_BADGES.IMP

    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundTransparency = 1
    row.LayoutOrder = order or 0
    row.Parent = parent

    local badge = Instance.new("TextLabel", row)
    badge.Size = UDim2.new(0, 36, 0, 16)
    badge.Position = UDim2.new(0, 0, 0, 1)
    badge.BackgroundColor3 = badgeInfo.bg
    badge.BorderSizePixel = 0
    badge.Text = badgeInfo.text
    badge.TextColor3 = badgeInfo.fg
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 9
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 4)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -44, 0, 0)
    lbl.Position = UDim2.new(0, 44, 0, 0)
    lbl.AutomaticSize = Enum.AutomaticSize.Y
    lbl.BackgroundTransparency = 1
    lbl.Text = item.text
    lbl.TextColor3 = Color3.fromRGB(205, 215, 230)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Top
end

-- Version Banner Card
local clBanner = Instance.new("Frame")
clBanner.Size = UDim2.new(1, -4, 0, 48)
clBanner.BackgroundColor3 = Color3.fromRGB(16, 28, 48)
clBanner.BorderSizePixel = 0
clBanner.Parent = changelogsPage
Instance.new("UICorner", clBanner).CornerRadius = UDim.new(0, 6)
local clBannerStroke = Instance.new("UIStroke", clBanner)
clBannerStroke.Color = Color3.fromRGB(0, 120, 220)
clBannerStroke.Thickness = 1

local clBannerTitle = Instance.new("TextLabel", clBanner)
clBannerTitle.Size = UDim2.new(1, -120, 0, 20)
clBannerTitle.Position = UDim2.new(0, 10, 0, 6)
clBannerTitle.BackgroundTransparency = 1
clBannerTitle.Text = "🔥 NDXHUB V" .. HUB_VERSION .. "  •  " .. tostring(#CHANGELOGS) .. " Rilis"
clBannerTitle.TextColor3 = Color3.fromRGB(130, 210, 255)
clBannerTitle.Font = Enum.Font.GothamBold
clBannerTitle.TextSize = 13
clBannerTitle.TextXAlignment = Enum.TextXAlignment.Left

local clBannerSub = Instance.new("TextLabel", clBanner)
clBannerSub.Size = UDim2.new(1, -120, 0, 16)
clBannerSub.Position = UDim2.new(0, 10, 0, 26)
clBannerSub.BackgroundTransparency = 1
clBannerSub.Text = "Update terakhir: " .. CHANGELOGS[1].date
clBannerSub.TextColor3 = Color3.fromRGB(150, 170, 200)
clBannerSub.Font = Enum.Font.Gotham
clBannerSub.TextSize = 11
clBannerSub.TextXAlignment = Enum.TextXAlignment.Left

local showWhatsNewModal -- forward declaration

local clPopupBtn = Instance.new("TextButton", clBanner)
clPopupBtn.Size = UDim2.new(0, 104, 0, 28)
clPopupBtn.Position = UDim2.new(1, -112, 0.5, -14)
clPopupBtn.BackgroundColor3 = Color3.fromRGB(0, 110, 210)
clPopupBtn.BorderSizePixel = 0
clPopupBtn.Text = "✨ What's New"
clPopupBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
clPopupBtn.Font = Enum.Font.GothamBold
clPopupBtn.TextSize = 11
Instance.new("UICorner", clPopupBtn).CornerRadius = UDim.new(0, 6)
clPopupBtn.MouseButton1Click:Connect(function()
    if showWhatsNewModal then showWhatsNewModal(true) end
end)

-- Action & Filter Bar
local clFilterBar = Instance.new("Frame")
clFilterBar.Size = UDim2.new(1, -4, 0, 28)
clFilterBar.BackgroundTransparency = 1
clFilterBar.Parent = changelogsPage
local clFilterLayout = Instance.new("UIListLayout", clFilterBar)
clFilterLayout.FillDirection = Enum.FillDirection.Horizontal
clFilterLayout.SortOrder = Enum.SortOrder.LayoutOrder
clFilterLayout.Padding = UDim.new(0, 4)

local activeLogFilter = "ALL"
local filterButtons = {}
local logsContainer = Instance.new("Frame")
logsContainer.Size = UDim2.new(1, -4, 0, 0)
logsContainer.AutomaticSize = Enum.AutomaticSize.Y
logsContainer.BackgroundTransparency = 1
logsContainer.Parent = changelogsPage
local logsLayout = Instance.new("UIListLayout", logsContainer)
logsLayout.SortOrder = Enum.SortOrder.LayoutOrder
logsLayout.Padding = UDim.new(0, 6)

local function renderChangelogs(filterType)
    activeLogFilter = filterType or "ALL"
    for _, child in pairs(logsContainer:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
    for key, btn in pairs(filterButtons) do
        local isSel = (key == activeLogFilter)
        btn.BackgroundColor3 = isSel and Color3.fromRGB(0, 110, 210) or Color3.fromRGB(25, 25, 34)
        btn.TextColor3 = isSel and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(175, 185, 205)
    end

    local shownCount = 0
    for idx, entry in ipairs(CHANGELOGS) do
        local filtered = {}
        for _, item in ipairs(entry.changes) do
            if activeLogFilter == "ALL" or item.type == activeLogFilter then
                table.insert(filtered, item)
            end
        end

        if #filtered > 0 then
            shownCount = shownCount + 1
            local fr = Instance.new("Frame")
            fr.Size = UDim2.new(1, 0, 0, 0)
            fr.AutomaticSize = Enum.AutomaticSize.Y
            fr.BackgroundColor3 = Color3.fromRGB(20, 20, 27)
            fr.BorderSizePixel = 0
            fr.LayoutOrder = idx
            fr.Parent = logsContainer
            Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 6)
            local stroke = Instance.new("UIStroke", fr)
            stroke.Color = (idx == 1) and Color3.fromRGB(0, 120, 220) or Color3.fromRGB(40, 50, 70)
            stroke.Thickness = 1

            local list = Instance.new("UIListLayout", fr)
            list.SortOrder = Enum.SortOrder.LayoutOrder
            list.Padding = UDim.new(0, 5)
            local pad = Instance.new("UIPadding", fr)
            pad.PaddingTop = UDim.new(0, 8)
            pad.PaddingBottom = UDim.new(0, 8)
            pad.PaddingLeft = UDim.new(0, 10)
            pad.PaddingRight = UDim.new(0, 10)

            -- Header row
            local hdr = Instance.new("Frame", fr)
            hdr.Size = UDim2.new(1, 0, 0, 22)
            hdr.BackgroundTransparency = 1
            hdr.LayoutOrder = 1

            local verText = "✨ Version " .. entry.version
            if entry.tag then verText = verText .. "  [" .. entry.tag .. "]" end
            verText = verText .. "  •  " .. entry.date

            local title = Instance.new("TextLabel", hdr)
            title.Size = UDim2.new(1, -58, 1, 0)
            title.BackgroundTransparency = 1
            title.Text = verText
            title.TextColor3 = (idx == 1) and Color3.fromRGB(255, 215, 70) or Color3.fromRGB(160, 205, 255)
            title.Font = Enum.Font.GothamBold
            title.TextSize = 12
            title.TextXAlignment = Enum.TextXAlignment.Left
            title.TextTruncate = Enum.TextTruncate.AtEnd

            local copyBtn = Instance.new("TextButton", hdr)
            copyBtn.Size = UDim2.new(0, 52, 0, 20)
            copyBtn.Position = UDim2.new(1, -52, 0.5, -10)
            copyBtn.BackgroundColor3 = Color3.fromRGB(28, 32, 46)
            copyBtn.BorderSizePixel = 0
            copyBtn.Text = "📋 Copy"
            copyBtn.TextColor3 = Color3.fromRGB(170, 210, 255)
            copyBtn.Font = Enum.Font.GothamSemibold
            copyBtn.TextSize = 10
            Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 4)
            copyBtn.MouseButton1Click:Connect(function()
                if copyToClipboard(formatChangelogText(entry)) then
                    notify("📋 Changelog v" .. entry.version .. " disalin!", 2)
                else
                    notify("✕ Clipboard tidak didukung!", 2)
                end
            end)

            for i, item in ipairs(filtered) do
                createChangeRow(fr, item, i + 1)
            end
        end
    end

    if shownCount == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 32)
        empty.BackgroundTransparency = 1
        empty.Text = "Tidak ada perubahan pada kategori ini."
        empty.TextColor3 = Color3.fromRGB(140, 145, 165)
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 12
        empty.Parent = logsContainer
    end
end

local filterDefs = {
    { key = "ALL", label = "Semua", w = 68 },
    { key = "NEW", label = "NEW",   w = 56 },
    { key = "FIX", label = "FIX",   w = 52 },
    { key = "IMP", label = "IMP",   w = 52 },
}
for i, fd in ipairs(filterDefs) do
    local fb = Instance.new("TextButton", clFilterBar)
    fb.Size = UDim2.new(0, fd.w, 1, 0)
    fb.BackgroundColor3 = Color3.fromRGB(25, 25, 34)
    fb.BorderSizePixel = 0
    fb.Text = fd.label
    fb.TextColor3 = Color3.fromRGB(175, 185, 205)
    fb.Font = Enum.Font.GothamBold
    fb.TextSize = 11
    fb.LayoutOrder = i
    Instance.new("UICorner", fb).CornerRadius = UDim.new(0, 5)
    filterButtons[fd.key] = fb
    fb.MouseButton1Click:Connect(function()
        renderChangelogs(fd.key)
    end)
end

local copyLatestBtn = Instance.new("TextButton", clFilterBar)
copyLatestBtn.Size = UDim2.new(0, 118, 1, 0)
copyLatestBtn.BackgroundColor3 = Color3.fromRGB(25, 45, 70)
copyLatestBtn.BorderSizePixel = 0
copyLatestBtn.Text = "📋 Copy Terbaru"
copyLatestBtn.TextColor3 = Color3.fromRGB(140, 210, 255)
copyLatestBtn.Font = Enum.Font.GothamBold
copyLatestBtn.TextSize = 11
copyLatestBtn.LayoutOrder = 10
Instance.new("UICorner", copyLatestBtn).CornerRadius = UDim.new(0, 5)
copyLatestBtn.MouseButton1Click:Connect(function()
    if copyToClipboard(formatChangelogText(CHANGELOGS[1])) then
        notify("📋 Changelog v" .. CHANGELOGS[1].version .. " disalin!", 2)
    else
        notify("✕ Clipboard tidak didukung!", 2)
    end
end)

renderChangelogs("ALL")

-- What's New Modal Popup
showWhatsNewModal = function(forceShow)
    if not forceShow and readLastSeenVersion() == HUB_VERSION then
        return
    end
    local existing = ScreenGui:FindFirstChild("WhatsNewOverlay")
    if existing then existing:Destroy() end

    local latest = CHANGELOGS[1]
    local overlay = Instance.new("Frame")
    overlay.Name = "WhatsNewOverlay"
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    overlay.BackgroundTransparency = 0.45
    overlay.BorderSizePixel = 0
    overlay.ZIndex = 60
    overlay.Parent = ScreenGui

    local modal = Instance.new("Frame", overlay)
    modal.Size = UDim2.new(0, 420, 0, 0)
    modal.Position = UDim2.new(0.5, -210, 0.5, 0)
    modal.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
    modal.BorderSizePixel = 0
    modal.ClipsDescendants = true
    modal.ZIndex = 61
    Instance.new("UICorner", modal).CornerRadius = UDim.new(0, 10)
    local mStroke = Instance.new("UIStroke", modal)
    mStroke.Color = Color3.fromRGB(0, 150, 255)
    mStroke.Thickness = 2

    local mHeader = Instance.new("Frame", modal)
    mHeader.Size = UDim2.new(1, 0, 0, 44)
    mHeader.BackgroundColor3 = Color3.fromRGB(20, 26, 42)
    mHeader.BorderSizePixel = 0
    mHeader.ZIndex = 62
    Instance.new("UICorner", mHeader).CornerRadius = UDim.new(0, 10)

    local mTitle = Instance.new("TextLabel", mHeader)
    mTitle.Size = UDim2.new(1, -50, 0, 22)
    mTitle.Position = UDim2.new(0, 14, 0, 4)
    mTitle.BackgroundTransparency = 1
    mTitle.Text = "✨ What's New — NDXHUB V" .. latest.version
    mTitle.TextColor3 = Color3.fromRGB(255, 215, 70)
    mTitle.Font = Enum.Font.GothamBold
    mTitle.TextSize = 14
    mTitle.TextXAlignment = Enum.TextXAlignment.Left
    mTitle.ZIndex = 63

    local mSub = Instance.new("TextLabel", mHeader)
    mSub.Size = UDim2.new(1, -50, 0, 14)
    mSub.Position = UDim2.new(0, 14, 0, 25)
    mSub.BackgroundTransparency = 1
    mSub.Text = "Dirilis: " .. latest.date .. "  •  " .. tostring(#latest.changes) .. " pembaruan"
    mSub.TextColor3 = Color3.fromRGB(150, 175, 210)
    mSub.Font = Enum.Font.Gotham
    mSub.TextSize = 10
    mSub.TextXAlignment = Enum.TextXAlignment.Left
    mSub.ZIndex = 63

    local mScroll = Instance.new("ScrollingFrame", modal)
    mScroll.Size = UDim2.new(1, -24, 1, -104)
    mScroll.Position = UDim2.new(0, 12, 0, 52)
    mScroll.BackgroundTransparency = 1
    mScroll.BorderSizePixel = 0
    mScroll.ScrollBarThickness = 3
    mScroll.ScrollBarImageColor3 = Color3.fromRGB(0, 150, 255)
    mScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    mScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    mScroll.ZIndex = 62
    local mList = Instance.new("UIListLayout", mScroll)
    mList.SortOrder = Enum.SortOrder.LayoutOrder
    mList.Padding = UDim.new(0, 6)

    for i, item in ipairs(latest.changes) do
        createChangeRow(mScroll, item, i)
    end
    for _, d in pairs(mScroll:GetDescendants()) do
        if d:IsA("GuiObject") then d.ZIndex = 63 end
    end

    local function closeModal()
        saveLastSeenVersion(HUB_VERSION)
        TweenService:Create(modal, TweenInfo.new(0.22), {
            Size = UDim2.new(0, 420, 0, 0),
            Position = UDim2.new(0.5, -210, 0.5, 0)
        }):Play()
        task.delay(0.24, function()
            if overlay and overlay.Parent then overlay:Destroy() end
        end)
    end

    local mCloseX = Instance.new("TextButton", mHeader)
    mCloseX.Size = UDim2.new(0, 32, 0, 32)
    mCloseX.Position = UDim2.new(1, -38, 0.5, -16)
    mCloseX.BackgroundTransparency = 1
    mCloseX.Text = "✕"
    mCloseX.TextColor3 = Color3.fromRGB(255, 90, 90)
    mCloseX.Font = Enum.Font.GothamBold
    mCloseX.TextSize = 16
    mCloseX.ZIndex = 63
    mCloseX.MouseButton1Click:Connect(closeModal)

    local mAllBtn = Instance.new("TextButton", modal)
    mAllBtn.Size = UDim2.new(0.48, -14, 0, 32)
    mAllBtn.Position = UDim2.new(0, 12, 1, -42)
    mAllBtn.BackgroundColor3 = Color3.fromRGB(28, 34, 52)
    mAllBtn.BorderSizePixel = 0
    mAllBtn.Text = "📖 Semua Changelogs"
    mAllBtn.TextColor3 = Color3.fromRGB(160, 210, 255)
    mAllBtn.Font = Enum.Font.GothamBold
    mAllBtn.TextSize = 12
    mAllBtn.ZIndex = 63
    Instance.new("UICorner", mAllBtn).CornerRadius = UDim.new(0, 6)
    mAllBtn.MouseButton1Click:Connect(function()
        closeModal()
        MainFrame.Visible = true
        for n, t in pairs(tabs) do
            t.btn.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
            t.label.TextColor3 = Color3.fromRGB(175, 175, 200)
            pages[n].Visible = false
        end
        tabs["Changelogs"].btn.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
        tabs["Changelogs"].label.TextColor3 = Color3.fromRGB(255, 255, 255)
        pages["Changelogs"].Visible = true
        currentTab = "Changelogs"
    end)

    local mOkBtn = Instance.new("TextButton", modal)
    mOkBtn.Size = UDim2.new(0.52, -14, 0, 32)
    mOkBtn.Position = UDim2.new(0.48, 2, 1, -42)
    mOkBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 225)
    mOkBtn.BorderSizePixel = 0
    mOkBtn.Text = "✓ Mengerti"
    mOkBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    mOkBtn.Font = Enum.Font.GothamBold
    mOkBtn.TextSize = 12
    mOkBtn.ZIndex = 63
    Instance.new("UICorner", mOkBtn).CornerRadius = UDim.new(0, 6)
    mOkBtn.MouseButton1Click:Connect(closeModal)

    TweenService:Create(modal, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 420, 0, 310),
        Position = UDim2.new(0.5, -210, 0.5, -155)
    }):Play()
end

-- Auto-show What's New once when updated to a new version
task.delay(0.8, function()
    if ScreenGui and ScreenGui.Parent then
        showWhatsNewModal(false)
    end
end)

-- FIRST TAB

tabs["Player"].btn.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
tabs["Player"].label.TextColor3 = Color3.fromRGB(255, 255, 255)
pages["Player"].Visible = true; currentTab = "Player"

-- CLOSE / MINIMIZE / INSERT
CloseBtn.MouseButton1Click:Connect(function()
    TweenService:Create(MainFrame, TweenInfo.new(0.3), {Size = UDim2.new(0, 560, 0, 0), Position = UDim2.new(0.5, -280, 0.5, 0)}):Play()
    task.delay(0.35, function() ScreenGui:Destroy() end) end)
local minimized = false
MinBtn.MouseButton1Click:Connect(function() minimized = not minimized
    TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back),
        {Size = minimized and UDim2.new(0, 560, 0, 38) or UDim2.new(0, 560, 0, 410)}):Play() end)
UserInputService.InputBegan:Connect(function(input, gpe) if gpe then return end
    if input.KeyCode == Enum.KeyCode.Insert then MainFrame.Visible = not MainFrame.Visible end end)
UserInputService.InputBegan:Connect(function(input, gpe) if gpe then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        notify("🚨 Panic! Closing hub & cleaning up...", 2)
        cleanupAll()
        ScreenGui:Destroy()
    end end)

-- ══════════════════════════════════════════════════
--  MAIN ENGINE
-- ══════════════════════════════════════════════════

-- Flight Functions Implementation
startFly = function()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:WaitForChild("HumanoidRootPart", 5)
    if not root then return end
    
    stopFly()
    flying = true
    
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = root
    
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
    flyBG.D = 200
    flyBG.P = 1e4
    flyBG.Parent = root
    
    _G.NDX.Connections.FlyLoop = RunService.RenderStepped:Connect(function()
        if flying and flyBV and flyBV.Parent and root and root.Parent then
            local cam = workspace.CurrentCamera
            local dir = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, 1, 0) end
            if dir.Magnitude > 0 then dir = dir.Unit end
            flyBV.Velocity = dir * (sliderValues["Fly Speed"] or 100)
            flyBG.CFrame = cam.CFrame
        else
            stopFly()
        end
    end)
end

stopFly = function()
    flying = false
    if _G.NDX.Connections.FlyLoop then
        _G.NDX.Connections.FlyLoop:Disconnect()
        _G.NDX.Connections.FlyLoop = nil
    end
    if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
end

-- Built-in Kill Aura Loop
task.spawn(function()
    while ScreenGui and ScreenGui.Parent do
        local delayTime = (_G.NDX and _G.NDX.KillAuraSpeed) or 0.2
        task.wait(delayTime)
        if _G.NDX and _G.NDX.KillAura then
            pcall(function()
                local char = LocalPlayer.Character
                if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").Health > 0 then
                    local tool = char:FindFirstChildOfClass("Tool")
                    if not tool then
                        local bp = LocalPlayer:FindFirstChild("Backpack")
                        local t = bp and bp:FindFirstChildOfClass("Tool")
                        if t then
                            t.Parent = char
                            tool = t
                        end
                    end
                    if tool then
                        local range = _G.NDX.KillAuraRange or 25
                        if _G.NDX.KillAuraMulti then
                            -- Multi-target: hit all players in range
                            local handle = tool:FindFirstChild("Handle")
                            tool:Activate()
                            for _, p in pairs(Players:GetPlayers()) do
                                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChildOfClass("Humanoid") and p.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
                                    local d = (p.Character.HumanoidRootPart.Position - char.HumanoidRootPart.Position).Magnitude
                                    if d < range then
                                        if handle and firetouchinterest then
                                            for _, part in pairs(p.Character:GetChildren()) do
                                                if part:IsA("BasePart") then
                                                    firetouchinterest(part, handle, 0)
                                                    firetouchinterest(part, handle, 1)
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        else
                            -- Single-target: hit nearest player only
                            local nearest, dist = nil, range
                            for _, p in pairs(Players:GetPlayers()) do
                                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChildOfClass("Humanoid") and p.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
                                    local d = (p.Character.HumanoidRootPart.Position - char.HumanoidRootPart.Position).Magnitude
                                    if d < dist then
                                        nearest = p.Character
                                        dist = d
                                    end
                                end
                            end
                            if nearest then
                                tool:Activate()
                                local handle = tool:FindFirstChild("Handle")
                                if handle and firetouchinterest then
                                    for _, part in pairs(nearest:GetChildren()) do
                                        if part:IsA("BasePart") then
                                            firetouchinterest(part, handle, 0)
                                            firetouchinterest(part, handle, 1)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

-- Character Added Hook (Respawn setup)
_G.NDX.Connections.CharAdded = LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)
    isGodMode = false
    if toggleStates["Fly"] then 
        stopFly()
        task.wait(0.5)
        startFly() 
    end
end)

notify("🔥 NDXHUB | V" .. HUB_VERSION .. " Loaded!  |  Press INSERT", 4)
print("[NDXHUB | V" .. HUB_VERSION .. "] Loaded. Press INSERT to toggle. Press RIGHT SHIFT to panic-close.")