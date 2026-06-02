--[[
    VehicleService
    Spawns the player's best owned vehicle near them.
    Vehicles are unlocked via EquipmentService (RequestPurchaseUpgrade).
    Priority: SportsCar > HoverVan > MuscleCar > TurboVan > Motorbike > YeetEx Van (free)
--]]

local Debris = game:GetService("Debris")

local VehicleService = {}
VehicleService._lastSpawnAt = {}

local VEHICLE_PRIORITY = { "SportsCar", "HoverVan", "MuscleCar", "TurboVan", "Motorbike" }

local function weld(base, part)
    local w = Instance.new("WeldConstraint")
    w.Part0 = base
    w.Part1 = part
    w.Parent = base
end

local function makePart(props)
    local p = Instance.new("Part")
    p.Name          = props.Name or "Part"
    p.Size          = props.Size
    p.Material      = props.Material or Enum.Material.SmoothPlastic
    p.Color         = props.Color or Color3.fromRGB(200, 200, 200)
    p.TopSurface    = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.CanCollide    = props.CanCollide ~= false
    p.Anchored      = true
    if props.Transparency then p.Transparency = props.Transparency end
    if props.Shape then p.Shape = props.Shape end
    return p
end

local function addWheel(model, base, ox, oy, oz, radius)
    radius = radius or 1.4
    local w = makePart({
        Name = "Wheel", Size = Vector3.new(radius, radius * 2, radius * 2),
        Material = Enum.Material.Rubber, Color = Color3.fromRGB(28, 28, 28),
        Shape = Enum.PartType.Cylinder,
    })
    w.Orientation = Vector3.new(0, 0, 90)
    w.Position = base.Position + Vector3.new(ox, oy, oz)
    w.Parent = model
    weld(base, w)
end

local function addSeat(model, base, ox, oy, oz)
    local s = Instance.new("VehicleSeat")
    s.Name = "DriverSeat"
    s.Size = Vector3.new(2, 0.8, 2)
    s.Transparency = 0.7
    s.CanCollide = false
    s.Anchored = true
    s.Position = base.Position + Vector3.new(ox, oy, oz)
    s.Parent = model
    weld(base, s)
    return s
end

-- ── YeetEx Van / Turbo Van / Hover Van ──────────────────────────────────────
local function buildYeetExVan(color, tier)
    local model = Instance.new("Model")
    model.Name = tier == "HoverVan" and "YeetEx Hover Van"
        or tier == "TurboVan" and "YeetEx Turbo Van"
        or "YeetEx Van"

    local base = makePart({ Name="Base", Size=Vector3.new(9, 2, 13), Color=color })
    base.Parent = model
    model.PrimaryPart = base

    local cargo = makePart({ Name="Cargo", Size=Vector3.new(9, 3.2, 8), Color=color })
    cargo.Position = base.Position + Vector3.new(0, 2.6, 2.5)
    cargo.Parent = model
    weld(base, cargo)

    local cab = makePart({ Name="Cab", Size=Vector3.new(9, 2.8, 5), Color=color })
    cab.Position = base.Position + Vector3.new(0, 2.4, -4)
    cab.Parent = model
    weld(base, cab)

    local glass = makePart({
        Name="Windshield", Size=Vector3.new(8.6, 2.4, 0.3),
        Material=Enum.Material.Glass, Color=Color3.fromRGB(160, 215, 255),
        Transparency=0.45, CanCollide=false,
    })
    glass.Position = base.Position + Vector3.new(0, 2.8, -6.3)
    glass.Parent = model
    weld(base, glass)

    for _, sx in ipairs({ -4.6, 4.6 }) do
        local mirror = makePart({
            Name="Mirror", Size=Vector3.new(0.4, 0.6, 0.8),
            Material=Enum.Material.Metal, Color=Color3.fromRGB(180, 180, 180),
        })
        mirror.Position = base.Position + Vector3.new(sx, 2.8, -5.2)
        mirror.Parent = model
        weld(base, mirror)
    end

    local stripe = makePart({
        Name="BrandStripe", Size=Vector3.new(0.2, 0.6, 12.8),
        Material=Enum.Material.Neon, Color=Color3.fromRGB(80, 180, 255),
        Transparency=0.1, CanCollide=false,
    })
    stripe.Position = base.Position + Vector3.new(4.7, 0.8, 0)
    stripe.Parent = model
    weld(base, stripe)
    local stripe2 = stripe:Clone()
    stripe2.Position = base.Position + Vector3.new(-4.7, 0.8, 0)
    stripe2.Parent = model
    weld(base, stripe2)

    if tier == "HoverVan" then
        local glow = makePart({
            Name="HoverGlow", Size=Vector3.new(9.4, 0.4, 13.4),
            Material=Enum.Material.Neon, Color=Color3.fromRGB(98, 255, 220),
            Transparency=0.25, CanCollide=false,
        })
        glow.Position = base.Position + Vector3.new(0, -0.7, 0)
        glow.Parent = model
        weld(base, glow)
    end

    addWheel(model, base, -3.6, -1.0, -4.5)
    addWheel(model, base,  3.6, -1.0, -4.5)
    addWheel(model, base, -3.6, -1.0,  4.5)
    addWheel(model, base,  3.6, -1.0,  4.5)

    local seat = addSeat(model, base, 0, 3.0, -2.5)
    return model, seat
end

-- ── Motorbike ────────────────────────────────────────────────────────────────
local function buildMotorbike(color)
    local model = Instance.new("Model")
    model.Name = "YeetEx Motorbike"

    local base = makePart({ Name="Base", Size=Vector3.new(2.2, 1.2, 5.8), Color=color })
    base.Parent = model
    model.PrimaryPart = base

    local tank = makePart({
        Name="Tank", Size=Vector3.new(2.0, 1.0, 2.2),
        Color=Color3.fromRGB(50, 50, 50),
    })
    tank.Position = base.Position + Vector3.new(0, 1.1, 0.3)
    tank.Parent = model
    weld(base, tank)

    local bars = makePart({
        Name="Handlebars", Size=Vector3.new(3.4, 0.35, 0.35),
        Material=Enum.Material.Metal, Color=Color3.fromRGB(190, 190, 190),
    })
    bars.Position = base.Position + Vector3.new(0, 1.9, -2.2)
    bars.Parent = model
    weld(base, bars)

    local exhaust = makePart({
        Name="Exhaust", Size=Vector3.new(0.35, 0.35, 2.4),
        Material=Enum.Material.Metal, Color=Color3.fromRGB(160, 140, 100),
    })
    exhaust.Position = base.Position + Vector3.new(-1.2, -0.4, 1.5)
    exhaust.Parent = model
    weld(base, exhaust)

    addWheel(model, base, 0, -0.5, -2.2, 1.6)
    addWheel(model, base, 0, -0.5,  2.2, 1.6)

    local seat = addSeat(model, base, 0, 1.8, 0.4)
    return model, seat
end

-- ── Muscle Car / Sports Car ──────────────────────────────────────────────────
local function buildCar(color, isMuscle)
    local model = Instance.new("Model")
    model.Name = isMuscle and "Muscle Car" or "Sports Car"

    local bSize = isMuscle and Vector3.new(10, 2.0, 16) or Vector3.new(8.8, 1.8, 14)
    local base = makePart({ Name="Base", Size=bSize, Color=color })
    base.Parent = model
    model.PrimaryPart = base

    local cSize = isMuscle and Vector3.new(9.6, 2.4, 6.5) or Vector3.new(8.2, 2.0, 5.5)
    local cabin = makePart({ Name="Cabin", Size=cSize, Color=color })
    cabin.Position = base.Position + Vector3.new(0, 2.2, -0.5)
    cabin.Parent = model
    weld(base, cabin)

    local wsSize = isMuscle and Vector3.new(9.4, 2.0, 0.3) or Vector3.new(8.0, 1.8, 0.3)
    local ws = makePart({
        Name="Windshield", Size=wsSize,
        Material=Enum.Material.Glass, Color=Color3.fromRGB(160, 215, 255),
        Transparency=0.45, CanCollide=false,
    })
    ws.Position = base.Position + Vector3.new(0, 2.6, -4.0)
    ws.Parent = model
    weld(base, ws)

    if isMuscle then
        local scoop = makePart({
            Name="HoodScoop", Size=Vector3.new(3, 0.7, 3), Color=color,
        })
        scoop.Position = base.Position + Vector3.new(0, 1.4, -5.5)
        scoop.Parent = model
        weld(base, scoop)
    else
        local neon = makePart({
            Name="NeonUnderbody", Size=Vector3.new(8.6, 0.2, 13.6),
            Material=Enum.Material.Neon, Color=Color3.fromRGB(60, 100, 255),
            Transparency=0.15, CanCollide=false,
        })
        neon.Position = base.Position + Vector3.new(0, -0.8, 0)
        neon.Parent = model
        weld(base, neon)
    end

    local r  = isMuscle and 1.6 or 1.4
    local wx = isMuscle and 4.1 or 3.8
    local wz = isMuscle and 5.5 or 5.0
    addWheel(model, base, -wx, -0.8, -wz, r)
    addWheel(model, base,  wx, -0.8, -wz, r)
    addWheel(model, base, -wx, -0.8,  wz, r)
    addWheel(model, base,  wx, -0.8,  wz, r)

    local seat = addSeat(model, base, 0, 2.6, -1.5)
    return model, seat
end

-- ─────────────────────────────────────────────
-- Service
-- ─────────────────────────────────────────────

function VehicleService:_getBestVehicle(data)
    for _, id in ipairs(VEHICLE_PRIORITY) do
        if data.OwnedUpgrades[id] then
            return id
        end
    end
    return nil
end

function VehicleService:Init(context)
    self._context = context
    local requestSpawn = context.Services.RemoteService:GetRemote(
        context.Config.Remotes.RequestSpawnVehicle
    )
    requestSpawn.OnServerInvoke = function(player)
        return self:SpawnVehicle(player)
    end
end

function VehicleService:SpawnVehicle(player)
    local now  = os.clock()
    local last = self._lastSpawnAt[player.UserId] or 0
    if now - last < self._context.Config.Vehicles.SpawnCooldownSeconds then
        return false, "Vehicle bay on cooldown. Give dispatch a moment."
    end

    local worldFolder = self._context.Services.WorldService:GetMapFolder()
    if not worldFolder then return false, "World not ready." end

    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then return false, "Player data unavailable." end

    local character = player.Character
    if not character then return false, "Character not available." end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false, "Character root missing." end

    local best = self:_getBestVehicle(data)
    local model, seat, modelName, speed, torque, turnSpeed

    if best == "SportsCar" then
        model, seat   = buildCar(Color3.fromRGB(25, 25, 210), false)
        modelName, speed, torque, turnSpeed = "Sports Car", 72, 95000, 2.6
    elseif best == "HoverVan" then
        model, seat   = buildYeetExVan(Color3.fromRGB(98, 255, 220), "HoverVan")
        modelName, speed, torque, turnSpeed = "YeetEx Hover Van", 64, 90000, 2.5
    elseif best == "MuscleCar" then
        model, seat   = buildCar(Color3.fromRGB(165, 18, 18), true)
        modelName, speed, torque, turnSpeed = "Muscle Car", 58, 85000, 2.0
    elseif best == "TurboVan" then
        model, seat   = buildYeetExVan(Color3.fromRGB(255, 171, 79), "TurboVan")
        modelName, speed, torque, turnSpeed = "YeetEx Turbo Van", 52, 78000, 2.4
    elseif best == "Motorbike" then
        model, seat   = buildMotorbike(Color3.fromRGB(220, 50, 50))
        modelName, speed, torque, turnSpeed = "YeetEx Motorbike", 48, 55000, 3.5
    else
        model, seat   = buildYeetExVan(Color3.fromRGB(74, 145, 255), nil)
        modelName, speed, torque, turnSpeed = "YeetEx Van", 36, 65000, 2.25
    end

    model.Parent = worldFolder
    model:PivotTo(hrp.CFrame * CFrame.new(0, 2, -18))
    model.PrimaryPart.Anchored = false

    seat.MaxSpeed  = speed
    seat.Torque    = torque
    seat.TurnSpeed = turnSpeed

    Debris:AddItem(model, self._context.Config.Vehicles.LifetimeSeconds)
    self._lastSpawnAt[player.UserId] = now

    local notify = self._context.Services.RemoteService:GetRemote(
        self._context.Config.Remotes.Notification
    )
    if notify then
        notify:FireClient(player, modelName .. " deployed. Don't scratch it.")
    end

    local spawned = self._context.Services.RemoteService:GetRemote(
        self._context.Config.Remotes.VehicleSpawned
    )
    if spawned then
        spawned:FireClient(player, { modelName = modelName, maxSpeed = speed })
    end

    self._context.Services.TelemetryService:Increment("VehicleSpawns")
    return true, modelName .. " ready"
end

return VehicleService
