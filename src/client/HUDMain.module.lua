--[[
    HUDMain  (ModuleScript under StarterPlayerScripts)
    Full in-game HUD for Parcel Pandemonium.

    Layout:
     ┌─────────────────────────────────────────────────┐
     │  [💰 $xxx  ⭐ Rep xxx  🔥 x3 COMBO]           │  ← top bar
     │                                                  │
     │  [📦 Delivery panel ←]         [CHAOS ████░░] → │
     │  Package:  Parcel               timer: 0:45      │
     │  Deliver to: DonutStop          dist: 120m       │
     │                                                  │
     │                [toast notifications]             │
     │                                                  │
     │                                     [🚗] [🛒]  │  ← bottom-right buttons
     └─────────────────────────────────────────────────┘
     
    Waypoint: screen-edge arrow that always points toward delivery target.
--]]

local Players        = game:GetService("Players")
local RunService     = game:GetService("RunService")
local TweenService   = game:GetService("TweenService")

local player     = Players.LocalPlayer
local playerGui  = player.PlayerGui
local camera     = workspace.CurrentCamera

-- Wait for Config / Remotes (loaded by GameClient before requiring us)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HUDMain = {}
HUDMain._gui = nil
HUDMain._deliveryTarget = nil   -- Vector3 position of current delivery
HUDMain._deliveryName   = nil
HUDMain._deliveryEnd    = 0     -- os.clock() deadline

-- ─────────────────────────────────────────────
-- UI helpers
-- ─────────────────────────────────────────────

local function frame(props)
    local f = Instance.new("Frame")
    f.BackgroundColor3    = props.BackgroundColor3 or Color3.fromRGB(30, 30, 40)
    f.BackgroundTransparency = props.BackgroundTransparency or 0.28
    f.BorderSizePixel     = 0
    f.Size                = props.Size
    f.Position            = props.Position or UDim2.new(0,0,0,0)
    f.Name                = props.Name or "Frame"
    f.ZIndex              = props.ZIndex or 1
    if props.Parent then f.Parent = props.Parent end
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, props.CornerRadius or 10)
    corner.Parent = f
    return f
end

local function label(props)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Size      = props.Size  or UDim2.fromScale(1, 1)
    t.Position  = props.Position or UDim2.new(0,0,0,0)
    t.Font      = props.Font or Enum.Font.GothamBold
    t.TextSize  = props.TextSize or 16
    t.TextColor3 = props.TextColor3 or Color3.fromRGB(255, 255, 255)
    t.Text      = props.Text or ""
    t.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    t.Name      = props.Name or "Label"
    t.ZIndex    = props.ZIndex or 2
    if props.Parent then t.Parent = props.Parent end
    return t
end

local function button(props)
    local b = Instance.new("TextButton")
    b.BackgroundColor3    = props.BackgroundColor3 or Color3.fromRGB(255, 200, 60)
    b.BackgroundTransparency = props.BackgroundTransparency or 0
    b.BorderSizePixel     = 0
    b.Size                = props.Size
    b.Position            = props.Position or UDim2.new(0,0,0,0)
    b.Font                = props.Font or Enum.Font.GothamBlack
    b.TextSize            = props.TextSize or 18
    b.TextColor3          = props.TextColor3 or Color3.fromRGB(30, 30, 30)
    b.Text                = props.Text or "BUTTON"
    b.Name                = props.Name or "Button"
    b.ZIndex              = props.ZIndex or 3
    if props.Parent then b.Parent = props.Parent end
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, props.CornerRadius or 10)
    corner.Parent = b
    return b
end

-- ─────────────────────────────────────────────
-- Build HUD
-- ─────────────────────────────────────────────

function HUDMain:_build()
    local sg = Instance.new("ScreenGui")
    sg.Name                  = "ParcelHUD"
    sg.ResetOnSpawn          = false
    sg.IgnoreGuiInset        = true
    sg.DisplayOrder          = 10
    sg.Parent                = playerGui

    -- ── Top Bar ─────────────────────────────
    local topBar = frame({
        Name = "TopBar",
        Size = UDim2.new(1, 0, 0, 44),
        Position = UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = Color3.fromRGB(20, 20, 28),
        BackgroundTransparency = 0.22,
        CornerRadius = 0,
        Parent = sg,
        ZIndex = 4,
    })
    local money = label({
        Name = "MoneyLabel", Parent = topBar,
        Size = UDim2.new(0, 200, 1, 0),
        Position = UDim2.new(0, 16, 0, 0),
        Text = "💰 $0", TextSize = 20, TextColor3 = Color3.fromRGB(255, 230, 80),
    })
    local rep = label({
        Name = "RepLabel", Parent = topBar,
        Size = UDim2.new(0, 200, 1, 0),
        Position = UDim2.new(0, 230, 0, 0),
        Text = "⭐ Rep 0", TextSize = 20, TextColor3 = Color3.fromRGB(180, 230, 255),
    })
    local combo = label({
        Name = "ComboLabel", Parent = topBar,
        Size = UDim2.new(0, 200, 1, 0),
        Position = UDim2.new(0, 450, 0, 0),
        Text = "", TextSize = 22, TextColor3 = Color3.fromRGB(255, 120, 60),
        TextXAlignment = Enum.TextXAlignment.Center,
    })

    -- ── Delivery Panel (left) ─────────────────
    local delivPanel = frame({
        Name = "DeliveryPanel",
        Size = UDim2.new(0, 230, 0, 130),
        Position = UDim2.new(0, 14, 0, 54),
        BackgroundColor3 = Color3.fromRGB(20, 20, 28),
        BackgroundTransparency = 0.25,
        Parent = sg, ZIndex = 3,
    })
    label({ Name="DPTitle", Parent=delivPanel,
        Size=UDim2.new(1,0,0,24), Text="📦 DELIVERY", TextSize=13,
        TextColor3=Color3.fromRGB(255, 230, 80),
        TextXAlignment=Enum.TextXAlignment.Center })
    local dpPackage = label({ Name="DPPackage", Parent=delivPanel,
        Size=UDim2.new(1,-16,0,22), Position=UDim2.new(0,8,0,26),
        Text="Package: —", TextSize=13, TextColor3=Color3.fromRGB(200,200,200) })
    local dpDest = label({ Name="DPDest", Parent=delivPanel,
        Size=UDim2.new(1,-16,0,22), Position=UDim2.new(0,8,0,48),
        Text="To: —", TextSize=13, TextColor3=Color3.fromRGB(180,255,180) })
    local dpTimer = label({ Name="DPTimer", Parent=delivPanel,
        Size=UDim2.new(1,-16,0,22), Position=UDim2.new(0,8,0,70),
        Text="Timer: —", TextSize=16, TextColor3=Color3.fromRGB(255, 200, 80),
        TextXAlignment=Enum.TextXAlignment.Center })
    local dpDist = label({ Name="DPDist", Parent=delivPanel,
        Size=UDim2.new(1,-16,0,22), Position=UDim2.new(0,8,0,96),
        Text="Dist: —", TextSize=13, TextColor3=Color3.fromRGB(140,200,255) })

    -- ── Chaos Bar (right) ────────────────────
    local chaosPanel = frame({
        Name = "ChaosPanel",
        Size = UDim2.new(0, 190, 0, 52),
        Position = UDim2.new(1, -204, 0, 54),
        BackgroundColor3 = Color3.fromRGB(20, 20, 28),
        BackgroundTransparency = 0.25,
        Parent = sg, ZIndex = 3,
    })
    label({ Name="ChaosTitle", Parent=chaosPanel,
        Size=UDim2.new(1,0,0,20), Text="🌀 CHAOS", TextSize=13,
        TextColor3=Color3.fromRGB(255, 100, 80), TextXAlignment=Enum.TextXAlignment.Center })
    local chaosBg = frame({
        Name="ChaosBg", Parent=chaosPanel,
        Size=UDim2.new(1,-16,0,16), Position=UDim2.new(0,8,0,24),
        BackgroundColor3=Color3.fromRGB(40,40,50), BackgroundTransparency=0,
        CornerRadius=6, ZIndex=4 })
    local chaosFill = frame({
        Name="ChaosFill", Parent=chaosBg,
        Size=UDim2.new(0,0,1,0), Position=UDim2.new(0,0,0,0),
        BackgroundColor3=Color3.fromRGB(255,80,60), BackgroundTransparency=0,
        CornerRadius=6, ZIndex=5 })

    -- ── Bottom-right Buttons ─────────────────
    local btnVehicle = button({
        Name="BtnVehicle", Parent=sg,
        Size=UDim2.new(0, 80, 0, 54),
        Position=UDim2.new(1, -176, 1, -70),
        Text="🚗\nVehicle", TextSize=14,
        BackgroundColor3=Color3.fromRGB(60, 130, 255), TextColor3=Color3.fromRGB(255,255,255),
        ZIndex=5,
    })
    local btnShop = button({
        Name="BtnShop", Parent=sg,
        Size=UDim2.new(0, 80, 0, 54),
        Position=UDim2.new(1, -88, 1, -70),
        Text="🛒\nShop", TextSize=14,
        BackgroundColor3=Color3.fromRGB(255, 180, 40), TextColor3=Color3.fromRGB(30,30,30),
        ZIndex=5,
    })

    -- ── Toast Notification area ─────────────
    local toastHolder = Instance.new("Frame")
    toastHolder.Name = "ToastHolder"
    toastHolder.BackgroundTransparency = 1
    toastHolder.Size = UDim2.new(0, 480, 0, 200)
    toastHolder.Position = UDim2.new(0.5, -240, 0, 60)
    toastHolder.ZIndex = 20
    toastHolder.Parent = sg

    -- ── Waypoint Arrow ───────────────────────
    local wpArrow = Instance.new("ImageLabel")
    wpArrow.Name  = "WaypointArrow"
    wpArrow.Size  = UDim2.fromOffset(44, 44)
    wpArrow.BackgroundTransparency = 1
    -- Use a simple triangle emoji via TextLabel instead (no asset upload needed)
    wpArrow.Visible = false
    wpArrow.ZIndex  = 15
    wpArrow.Parent  = sg

    -- Triangle via TextLabel overlay
    local wpTxt = Instance.new("TextLabel")
    wpTxt.Name                = "WaypointTxt"
    wpTxt.BackgroundTransparency = 1
    wpTxt.Size                = UDim2.fromOffset(44, 44)
    wpTxt.Font                = Enum.Font.GothamBlack
    wpTxt.TextSize            = 36
    wpTxt.TextColor3          = Color3.fromRGB(255, 230, 60)
    wpTxt.Text                = "▲"
    wpTxt.ZIndex              = 16
    wpTxt.Parent              = sg

    self._gui = sg
    self._labels = {
        money = money,
        rep   = rep,
        combo = combo,
        dpPackage = dpPackage,
        dpDest    = dpDest,
        dpTimer   = dpTimer,
        dpDist    = dpDist,
        chaosFill = chaosFill,
        toastHolder = toastHolder,
        wpTxt     = wpTxt,
    }
    self._buttons = { vehicle = btnVehicle, shop = btnShop }

    -- Wire buttons
    btnVehicle.Activated:Connect(function()
        self:_callVehicle()
    end)
    btnShop.Activated:Connect(function()
        self:_openShop()
    end)
end

-- ─────────────────────────────────────────────
-- Toast notifications
-- ─────────────────────────────────────────────

function HUDMain:_showToast(msg, color)
    color = color or Color3.fromRGB(255, 235, 80)
    local holder = self._labels.toastHolder
    if not holder then return end

    local toast = Instance.new("Frame")
    toast.Size               = UDim2.new(1, 0, 0, 46)
    toast.BackgroundColor3   = Color3.fromRGB(20, 20, 28)
    toast.BackgroundTransparency = 0.18
    toast.BorderSizePixel    = 0
    toast.LayoutOrder        = os.clock()
    toast.Position           = UDim2.new(0, 0, 0, 0)
    toast.ZIndex             = 21
    toast.Parent             = holder
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = toast
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Size       = UDim2.fromScale(1, 1)
    t.Font       = Enum.Font.GothamBold
    t.TextSize   = 14
    t.TextColor3 = color
    t.Text       = msg
    t.TextWrapped = true
    t.ZIndex     = 22
    t.Parent     = toast

    -- Slide in, wait, slide out
    toast.Position = UDim2.new(-1.05, 0, 0, 0)
    local tweenIn = TweenService:Create(toast,
        TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        { Position = UDim2.new(0, 0, 0, 0) })
    tweenIn:Play()

    task.delay(3.5, function()
        local tweenOut = TweenService:Create(toast,
            TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
            { Position = UDim2.new(-1.05, 0, 0, 0) })
        tweenOut:Play()
        tweenOut.Completed:Wait()
        if toast.Parent then toast:Destroy() end
    end)
end

-- ─────────────────────────────────────────────
-- Waypoint arrow
-- ─────────────────────────────────────────────

function HUDMain:_updateWaypoint()
    local wpTxt = self._labels.wpTxt
    if not wpTxt then return end

    if not self._deliveryTarget then
        wpTxt.Visible = false
        return
    end

    local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then wpTxt.Visible = false; return end

    local screenPos, onScreen = camera:WorldToViewportPoint(self._deliveryTarget)
    local vp = camera.ViewportSize
    local margin = 30

    wpTxt.Visible = true

    if onScreen and screenPos.Z > 0 then
        -- Target visible — show arrow pointing down at it
        wpTxt.Position = UDim2.fromOffset(screenPos.X - 22, screenPos.Y - 50)
        wpTxt.Rotation = 180  -- pointing down = ▼
    else
        -- Off-screen — point edge arrow toward target
        local center = Vector2.new(vp.X / 2, vp.Y / 2)
        local dir2d
        if screenPos.Z < 0 then
            dir2d = (center - Vector2.new(screenPos.X, screenPos.Y)).Unit
        else
            dir2d = (Vector2.new(screenPos.X, screenPos.Y) - center).Unit
        end

        -- Clamp to screen edge
        local angle = math.atan2(dir2d.Y, dir2d.X)
        local ex = math.clamp(center.X + dir2d.X * 500, margin, vp.X - margin)
        local ez = math.clamp(center.Y + dir2d.Y * 500, margin, vp.Y - margin)
        wpTxt.Position = UDim2.fromOffset(ex - 22, ez - 22)
        wpTxt.Rotation = math.deg(angle) + 90  -- ▲ base points up, rotate toward target
    end
end

-- ─────────────────────────────────────────────
-- Per-frame update (timer + waypoint)
-- ─────────────────────────────────────────────

function HUDMain:_startLoop()
    RunService.RenderStepped:Connect(function()
        local labels = self._labels
        if not labels then return end

        -- Delivery timer
        if self._deliveryEnd > 0 then
            local remaining = math.max(0, self._deliveryEnd - os.clock())
            local m = math.floor(remaining / 60)
            local s = math.floor(remaining % 60)
            labels.dpTimer.Text = string.format("⏱ %d:%02d", m, s)
            -- Color warning
            if remaining < 15 then
                labels.dpTimer.TextColor3 = Color3.fromRGB(255, 60, 60)
            elseif remaining < 30 then
                labels.dpTimer.TextColor3 = Color3.fromRGB(255, 160, 60)
            else
                labels.dpTimer.TextColor3 = Color3.fromRGB(255, 230, 80)
            end

            -- Distance
            local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if hrp and self._deliveryTarget then
                local dist = (hrp.Position - self._deliveryTarget).Magnitude
                labels.dpDist.Text = string.format("📍 %.0f studs", dist)
            end
        else
            labels.dpTimer.Text = "Timer: —"
            labels.dpTimer.TextColor3 = Color3.fromRGB(255, 230, 80)
            labels.dpDist.Text = "Dist: —"
        end

        self:_updateWaypoint()
    end)
end

-- ─────────────────────────────────────────────
-- Remote events
-- ─────────────────────────────────────────────

function HUDMain:_connectRemotes(config)
    local RS = ReplicatedStorage

    -- PlayerDataUpdated (money, rep, combo, ownedUpgrades)
    local dataUpdated = RS:WaitForChild(config.Remotes.PlayerDataUpdated, 10)
    if dataUpdated then
        dataUpdated.OnClientEvent:Connect(function(data)
            local labels = self._labels
            if not labels then return end
            labels.money.Text = "💰 $" .. (data.Money or 0)
            labels.rep.Text   = "⭐ " .. (data.Reputation or 0) .. " Rep"
            local combo = data.ComboCount or 0
            if combo >= 2 then
                labels.combo.Text = "🔥 x" .. combo .. " COMBO"
            else
                labels.combo.Text = ""
            end
        end)
    end

    -- DeliveryAssigned
    local delivAssigned = RS:WaitForChild(config.Remotes.DeliveryAssigned, 10)
    if delivAssigned then
        delivAssigned.OnClientEvent:Connect(function(info)
            -- info = { PackageName, DestinationName, DestinationPosition, TimeLimit }
            self._deliveryTarget = info.DestinationPosition
            self._deliveryName   = info.DestinationName
            self._deliveryEnd    = os.clock() + (info.TimeLimit or 90)
            local labels = self._labels
            if labels then
                labels.dpPackage.Text = "📦 " .. (info.PackageName or "Parcel")
                labels.dpDest.Text    = "📬 " .. (info.DestinationName or "?")
            end
        end)
    end

    -- DeliveryResolved (success or fail)
    local delivResolved = RS:WaitForChild(config.Remotes.DeliveryResolved, 10)
    if delivResolved then
        delivResolved.OnClientEvent:Connect(function(result)
            self._deliveryTarget = nil
            self._deliveryEnd    = 0
            local labels = self._labels
            if labels then
                labels.dpPackage.Text = "Package: —"
                labels.dpDest.Text    = "To: —"
                labels.dpTimer.Text   = "Timer: —"
                labels.dpDist.Text    = "Dist: —"
            end
            if result and result.Success then
                self:_showToast("✅ Delivered! +" .. (result.Reward or 0) .. " | +" ..
                    (result.RepGain or 0) .. " Rep", Color3.fromRGB(80, 255, 140))
            elseif result then
                self:_showToast("❌ " .. (result.Reason or "Delivery failed."),
                    Color3.fromRGB(255, 80, 80))
            end
        end)
    end

    -- Notification (general toasts)
    local notif = RS:WaitForChild(config.Remotes.Notification, 10)
    if notif then
        notif.OnClientEvent:Connect(function(msg, color)
            self:_showToast(msg or "", color)
        end)
    end

    -- ChaosUpdated (0-1 chaos level)
    local chaosUpdated = RS:WaitForChild(config.Remotes.ChaosUpdated, 10)
    if chaosUpdated then
        chaosUpdated.OnClientEvent:Connect(function(level)
            local fill = self._labels.chaosFill
            if not fill then return end
            local clamped = math.clamp(level or 0, 0, 1)
            TweenService:Create(fill, TweenInfo.new(0.4), {
                Size = UDim2.new(clamped, 0, 1, 0) }):Play()
            -- Color: green→yellow→red
            if clamped < 0.4 then
                fill.BackgroundColor3 = Color3.fromRGB(60, 210, 80)
            elseif clamped < 0.75 then
                fill.BackgroundColor3 = Color3.fromRGB(255, 190, 40)
            else
                fill.BackgroundColor3 = Color3.fromRGB(255, 60, 40)
            end
        end)
    end

    -- WaypointUpdated (server can push a new target position)
    local waypointUpdated = RS:WaitForChild(config.Remotes.WaypointUpdated, 10)
    if waypointUpdated then
        waypointUpdated.OnClientEvent:Connect(function(pos)
            self._deliveryTarget = pos
        end)
    end
end

function HUDMain:_callVehicle()
    local RS   = ReplicatedStorage
    local rf   = RS:FindFirstChild("RequestSpawnVehicle")
    if not rf then return end
    local ok, msg = rf:InvokeServer()
    if not ok then
        self:_showToast(msg or "Vehicle not available.", Color3.fromRGB(255, 160, 60))
    end
end

function HUDMain:_openShop()
    -- Signal ShopClient (it listens for this)
    local shopGui = playerGui:FindFirstChild("ParcelShop")
    if shopGui then
        shopGui.Enabled = not shopGui.Enabled
    end
end

-- ─────────────────────────────────────────────
-- Public Init
-- ─────────────────────────────────────────────

function HUDMain:Init(config)
    -- Remove existing HUD if any
    local existing = playerGui:FindFirstChild("ParcelHUD")
    if existing then existing:Destroy() end

    self:_build()
    self:_startLoop()
    self:_connectRemotes(config)
end

return HUDMain
