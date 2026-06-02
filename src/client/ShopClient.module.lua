--[[
    ShopClient  (ModuleScript under StarterPlayerScripts)
    Full-screen vehicle + gear shop overlay.

    Tabs: VEHICLES | MOVEMENT | GEAR
    Grid of cards from UpgradeCatalog.
    "Buy" button → invokes RequestPurchaseUpgrade → toast result.
    Opened/closed by HUDMain's Shop button.
--]]

local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player    = Players.LocalPlayer
local playerGui = player.PlayerGui

local ShopClient = {}
ShopClient._gui      = nil
ShopClient._money    = 0
ShopClient._owned    = {}
ShopClient._activeTab = "Vehicles"

-- ─────────────────────────────────────────────
-- UI helpers
-- ─────────────────────────────────────────────

local function fr(props)
    local f = Instance.new("Frame")
    f.BackgroundColor3       = props.color or Color3.fromRGB(28, 28, 38)
    f.BackgroundTransparency = props.trans or 0
    f.BorderSizePixel        = 0
    f.Size                   = props.size
    f.Position               = props.pos or UDim2.new(0,0,0,0)
    f.Name                   = props.name or "Frame"
    f.ZIndex                 = props.z or 1
    if props.clip ~= false then f.ClipsDescendants = false end
    if props.parent then f.Parent = props.parent end
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, props.cr or 10)
    c.Parent = f
    return f
end

local function txt(props)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Size       = props.size or UDim2.fromScale(1,1)
    t.Position   = props.pos  or UDim2.new(0,0,0,0)
    t.Font       = props.font or Enum.Font.GothamBold
    t.TextSize   = props.ts   or 16
    t.TextColor3 = props.color or Color3.fromRGB(255,255,255)
    t.Text       = props.text  or ""
    t.TextXAlignment = props.xa or Enum.TextXAlignment.Center
    t.TextWrapped = true
    t.Name       = props.name  or "Label"
    t.ZIndex     = props.z or 2
    if props.parent then t.Parent = props.parent end
    return t
end

local function btn(props)
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = props.color or Color3.fromRGB(255, 200, 60)
    b.BorderSizePixel  = 0
    b.Size             = props.size
    b.Position         = props.pos  or UDim2.new(0,0,0,0)
    b.Font             = Enum.Font.GothamBlack
    b.TextSize         = props.ts   or 18
    b.TextColor3       = props.tc   or Color3.fromRGB(30,30,30)
    b.Text             = props.text or "BUY"
    b.Name             = props.name or "Btn"
    b.ZIndex           = props.z    or 4
    if props.parent then b.Parent = props.parent end
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, props.cr or 8)
    c.Parent = b
    return b
end

-- ─────────────────────────────────────────────
-- Catalog (mirrors UpgradeCatalog.lua)
-- Keep in sync with shared/UpgradeCatalog.lua
-- ─────────────────────────────────────────────

local CATALOG = {
    -- Movement
    { Id="Rollerblades",  DisplayName="Rollerblades",       Cost=250,  Type="Movement", Icon="🛼", Desc="Glide the streets. +15% speed" },
    { Id="Skateboard",    DisplayName="Skateboard",         Cost=150,  Type="Movement", Icon="🛹", Desc="Classic ride. +20% speed" },
    { Id="Bike",          DisplayName="Delivery Bike",      Cost=350,  Type="Movement", Icon="🚲", Desc="Two wheels, more reach. +38% speed" },
    { Id="RocketSkates",  DisplayName="Rocket Skates",      Cost=800,  Type="Movement", Icon="🚀", Desc="Turbo rollerblades. +35% speed" },
    { Id="Hoverboard",    DisplayName="Hoverboard",         Cost=1600, Type="Movement", Icon="🏄", Desc="Float above the chaos. +55% speed" },
    -- Gear
    { Id="ExtraDeliverySlot", DisplayName="Extra Parcel Slot", Cost=2800, Type="Gear", Icon="📦", Desc="Carry 1 more package at once." },
    { Id="DeliveryDrone", DisplayName="Delivery Drone",    Cost=2200, Type="Gear", Icon="🚁", Desc="Auto-delivers nearby packages." },
    { Id="PackageCannon", DisplayName="Package Cannon",    Cost=3200, Type="Gear", Icon="💥", Desc="Shoot parcels at the doorstep." },
    -- Vehicles
    { Id="Motorbike",     DisplayName="YeetEx Motorbike",  Cost=1800, Type="Vehicle", Icon="🏍️", Desc="Fast nimble bike. Weaves through traffic." },
    { Id="TurboVan",      DisplayName="Turbo Van",         Cost=4200, Type="Vehicle", Icon="🚐", Desc="Upgraded delivery van. Hauls faster." },
    { Id="MuscleCar",     DisplayName="Muscle Car",        Cost=3600, Type="Vehicle", Icon="🚗", Desc="Raw American power." },
    { Id="SportsCar",     DisplayName="Sports Car",        Cost=5500, Type="Vehicle", Icon="🏎️", Desc="Top speed. Neon underbody." },
    { Id="HoverVan",      DisplayName="Hover Van",         Cost=6500, Type="Vehicle", Icon="🛸", Desc="Levitates. Nothing stops it." },
}

local TAB_TYPES = {
    Vehicles = "Vehicle",
    Movement = "Movement",
    Gear     = "Gear",
}

-- ─────────────────────────────────────────────
-- Build UI
-- ─────────────────────────────────────────────

function ShopClient:_build()
    local sg = Instance.new("ScreenGui")
    sg.Name            = "ParcelShop"
    sg.ResetOnSpawn    = false
    sg.IgnoreGuiInset  = true
    sg.DisplayOrder    = 20
    sg.Enabled         = false
    sg.Parent          = playerGui

    -- Darkened overlay
    local overlay = fr({ name="Overlay", size=UDim2.fromScale(1,1),
        color=Color3.fromRGB(0,0,0), trans=0.5, z=1, cr=0, parent=sg })

    -- Main panel
    local panel = fr({ name="Panel",
        size=UDim2.fromOffset(740, 520),
        pos=UDim2.new(0.5,-370,0.5,-260),
        color=Color3.fromRGB(18,18,28), trans=0.05, z=2, cr=14, parent=sg })

    -- Close button
    local closeBtn = btn({ name="CloseBtn", parent=panel,
        size=UDim2.fromOffset(38,38), pos=UDim2.new(1,-46,0,8),
        color=Color3.fromRGB(200,50,50), text="✕", ts=18, tc=Color3.fromRGB(255,255,255), z=10 })

    -- Title + balance
    txt({ name="Title", parent=panel,
        size=UDim2.new(1,-100,0,42), pos=UDim2.new(0,16,0,4),
        text="🛒  YeetEx Fleet & Gear Shop", ts=22,
        color=Color3.fromRGB(255,230,80), xa=Enum.TextXAlignment.Left })

    local balLabel = txt({ name="Balance", parent=panel,
        size=UDim2.new(0,160,0,28), pos=UDim2.new(1,-220,0,10),
        text="💰 $0", ts=16, color=Color3.fromRGB(180,255,180), xa=Enum.TextXAlignment.Right })

    -- Tabs
    local tabBar = fr({ name="TabBar", size=UDim2.new(1,-28,0,38),
        pos=UDim2.new(0,14,0,46), color=Color3.fromRGB(30,30,44), trans=0, cr=8, z=3, parent=panel })
    local tabs   = {}
    local tabNames = { "Vehicles", "Movement", "Gear" }
    for i, tabName in ipairs(tabNames) do
        local tb = btn({ name="Tab_"..tabName, parent=tabBar,
            size=UDim2.new(1/#tabNames, 0, 1, 0),
            pos=UDim2.new((i-1)/#tabNames, 0, 0, 0),
            color=Color3.fromRGB(40,40,60), text=tabName, ts=15,
            tc=Color3.fromRGB(200,200,220), cr=6, z=4 })
        tabs[tabName] = tb
    end

    -- Item grid scroll frame
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name               = "ItemGrid"
    scroll.Size               = UDim2.new(1,-28,1,-100)
    scroll.Position           = UDim2.new(0,14,0,90)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = Color3.fromRGB(100,100,130)
    scroll.BorderSizePixel    = 0
    scroll.ZIndex             = 3
    scroll.Parent             = panel

    local grid = Instance.new("UIGridLayout")
    grid.CellSize    = UDim2.fromOffset(210, 120)
    grid.CellPadding = UDim2.fromOffset(10, 10)
    grid.Parent      = scroll

    self._gui = sg
    self._refs = {
        balLabel = balLabel,
        tabs     = tabs,
        scroll   = scroll,
        panel    = panel,
    }

    closeBtn.Activated:Connect(function() sg.Enabled = false end)
    overlay.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            sg.Enabled = false
        end
    end)

    for _, tabName in ipairs(tabNames) do
        tabs[tabName].Activated:Connect(function()
            self._activeTab = tabName
            self:_populateGrid()
            self:_highlightTab()
        end)
    end

    self:_populateGrid()
    self:_highlightTab()
end

function ShopClient:_highlightTab()
    for name, tb in pairs(self._refs.tabs) do
        if name == self._activeTab then
            tb.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
            tb.TextColor3       = Color3.fromRGB(30, 30, 30)
        else
            tb.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
            tb.TextColor3       = Color3.fromRGB(200, 200, 220)
        end
    end
end

function ShopClient:_populateGrid()
    local scroll   = self._refs.scroll
    local typeFilter = TAB_TYPES[self._activeTab]

    -- Clear existing cards
    for _, child in ipairs(scroll:GetChildren()) do
        if not child:IsA("UIGridLayout") then child:Destroy() end
    end

    local items = {}
    for _, item in ipairs(CATALOG) do
        if item.Type == typeFilter then
            table.insert(items, item)
        end
    end

    for _, item in ipairs(items) do
        local owned   = self._owned[item.Id] == true
        local afford  = self._money >= item.Cost
        local card    = fr({ name="Card_"..item.Id, parent=scroll,
            size=UDim2.fromOffset(210, 120),
            color=owned and Color3.fromRGB(30,60,30) or Color3.fromRGB(30,30,50),
            trans=0, cr=10, z=4 })

        -- Icon + name
        txt({ name="Icon", parent=card,
            size=UDim2.new(0,44,0,44), pos=UDim2.new(0,6,0,6),
            text=item.Icon, ts=28, color=Color3.fromRGB(255,255,255) })
        txt({ name="Name", parent=card,
            size=UDim2.new(1,-56,0,22), pos=UDim2.new(0,52,0,6),
            text=item.DisplayName, ts=13, xa=Enum.TextXAlignment.Left,
            color=Color3.fromRGB(255,240,180) })
        txt({ name="Desc", parent=card,
            size=UDim2.new(1,-12,0,30), pos=UDim2.new(0,6,0,50),
            text=item.Desc, ts=11, xa=Enum.TextXAlignment.Left,
            color=Color3.fromRGB(180,180,200) })

        if owned then
            txt({ name="OwnedTag", parent=card,
                size=UDim2.new(1,-12,0,24), pos=UDim2.new(0,6,1,-30),
                text="✅ OWNED", ts=13,
                color=Color3.fromRGB(80, 255, 120) })
        else
            local buyBtn = btn({ name="BuyBtn", parent=card,
                size=UDim2.new(1,-12,0,26), pos=UDim2.new(0,6,1,-32),
                text="$" .. item.Cost, ts=13,
                color=afford and Color3.fromRGB(255,200,50) or Color3.fromRGB(90,90,100),
                tc=afford and Color3.fromRGB(30,30,30) or Color3.fromRGB(160,160,160),
                cr=6, z=6 })

            buyBtn.Activated:Connect(function()
                self:_attemptPurchase(item)
            end)
        end
    end

    -- Update scroll canvas size
    local rows = math.ceil(#items / 3)
    scroll.CanvasSize = UDim2.fromOffset(0, rows * 130 + 20)
end

function ShopClient:_attemptPurchase(item)
    local rf = ReplicatedStorage:FindFirstChild("RequestPurchaseUpgrade")
    if not rf then return end

    local success, result = rf:InvokeServer(item.Id)

    -- Find HUD for toast
    local hudGui = playerGui:FindFirstChild("ParcelHUD")
    local function toast(msg, color)
        -- Fire Notification remote for HUD to pick up
        local notifRE = ReplicatedStorage:FindFirstChild("Notification")
        if notifRE then
            notifRE:FireClient(player, msg, color)
        end
        -- Fallback: directly call HUDMain if loaded
        if hudGui then
            -- HUD shows toast via its own remote connection; nothing extra needed
        end
    end

    if success then
        self._owned[item.Id] = true
        toast("✅ Purchased: " .. item.DisplayName, Color3.fromRGB(80, 255, 120))
        self:_populateGrid()
    else
        local reason = type(result) == "string" and result or "Purchase failed."
        if reason:find("[Ii]nsufficient") then
            toast("💸 Not enough YeetBucks! Need $" .. item.Cost, Color3.fromRGB(255, 100, 60))
        else
            toast("❌ " .. reason, Color3.fromRGB(255, 80, 80))
        end
    end
end

-- ─────────────────────────────────────────────
-- Remote listeners
-- ─────────────────────────────────────────────

function ShopClient:_connectRemotes(config)
    local RS = ReplicatedStorage
    local dataUpdated = RS:WaitForChild(config.Remotes.PlayerDataUpdated, 10)
    if dataUpdated then
        dataUpdated.OnClientEvent:Connect(function(data)
            self._money = data.Money or 0
            if self._refs then
                self._refs.balLabel.Text = "💰 $" .. self._money
            end
            -- Sync owned upgrades
            self._owned = {}
            for _, id in ipairs(data.OwnedUpgrades or {}) do
                self._owned[id] = true
            end
            -- Refresh grid if shop is open
            if self._gui and self._gui.Enabled then
                self:_populateGrid()
            end
        end)
    end
end

-- ─────────────────────────────────────────────
-- Public Init
-- ─────────────────────────────────────────────

function ShopClient:Init(config)
    local existing = playerGui:FindFirstChild("ParcelShop")
    if existing then existing:Destroy() end

    self:_build()
    self:_connectRemotes(config)
end

return ShopClient
