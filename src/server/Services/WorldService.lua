--[[
    WorldService
    Generates the Suburbia neighborhood on server start.
    All other regions keep placeholder destinations along the X-axis.

    SUBURBIA LAYOUT (top-down, Y=0 ground)
    ──────────────────────────────────────
    Roads (asphalt):
      Main Street   Z=0,    X=-60..520, width=26
      Oak Avenue    Z=-115, X=-60..520, width=20
      Maple Drive   Z=115,  X=-60..520, width=20
      Hub Lane      X=-30,  Z=-140..140, width=18
      First St      X=80,   Z=-140..140, width=18
      Second St     X=175,  Z=-140..140, width=18
      Third St      X=270,  Z=-140..140, width=18
      Fourth St     X=365,  Z=-140..140, width=18
      Fifth St      X=460,  Z=-140..140, width=18

    Special zones:
      YeetEx Hub      X=-50..50, Z=-40..40  (delivery counter + mission board already at 0,2,0)
      Park            X=155..220, Z=-105..-15
      Strip Mall      X=155..300, Z=20..105  (3 shops)
      Gas Station     X=-50, Z=-155
      School          X=340..460, Z=120..170
      Cul-de-sac      X=490, Z=0 (end of Main Street)
--]]

local Players   = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local WorldService = {}

local REGION_SPACING          = 350
local DESTINATIONS_PER_REGION = 4
local RESCUE_MIN_Y            = -10

-- ─────────────────────────────────────────────
-- Safe-spawn / rescue helpers (unchanged)
-- ─────────────────────────────────────────────

local function getSafeSpawnCFrame()
    local s = Workspace:FindFirstChild("SafetySpawn")
    if s and s:IsA("BasePart") then
        return s.CFrame + Vector3.new(0, 5, 0)
    end
    return CFrame.new(0, 12, 0)
end

local function restoreHumanoidMobility(humanoid, baseWalk, baseJump)
    if not humanoid then return end
    humanoid.PlatformStand = false
    humanoid.Sit           = false
    humanoid.AutoRotate    = true
    if humanoid.WalkSpeed < 8  then humanoid.WalkSpeed  = baseWalk end
    if humanoid.JumpPower < 10 then humanoid.JumpPower  = baseJump end
end

local function rescueCharacterIfNeeded(character, baseWalk, baseJump)
    if not character then return end
    local hrp      = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not hrp then return end
    if hrp.Position.Y < RESCUE_MIN_Y then
        character:PivotTo(getSafeSpawnCFrame())
    end
    restoreHumanoidMobility(humanoid, baseWalk, baseJump)
end

-- ─────────────────────────────────────────────
-- Part factory
-- ─────────────────────────────────────────────

local function p(props)
    local part = Instance.new("Part")
    part.Name           = props.Name or "Part"
    part.Size           = props.Size
    part.Position       = props.Position or Vector3.new(0, 0, 0)
    part.Anchored       = true
    part.Material       = props.Material or Enum.Material.SmoothPlastic
    part.Color          = props.Color or Color3.fromRGB(200, 200, 200)
    part.CanCollide     = props.CanCollide ~= false
    part.TopSurface     = Enum.SurfaceType.Smooth
    part.BottomSurface  = Enum.SurfaceType.Smooth
    if props.Transparency then part.Transparency = props.Transparency end
    if props.Shape        then part.Shape        = props.Shape        end
    return part
end

local function weld(base, part)
    local w = Instance.new("WeldConstraint")
    w.Part0 = base; w.Part1 = part; w.Parent = base
end

local function label(part, text, fontSize)
    local bg = Instance.new("BillboardGui")
    bg.Size         = UDim2.fromOffset(220, 44)
    bg.StudsOffset  = Vector3.new(0, 5, 0)
    bg.AlwaysOnTop  = false
    bg.Parent       = part
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Size      = UDim2.fromScale(1, 1)
    t.Font      = Enum.Font.GothamBold
    t.TextSize  = fontSize or 14
    t.TextColor3 = Color3.fromRGB(255, 240, 120)
    t.Text      = text
    t.Parent    = bg
end

-- ─────────────────────────────────────────────
-- Suburbia builders
-- ─────────────────────────────────────────────

local GRASS   = Color3.fromRGB(89, 168, 96)
local ASPHALT = Color3.fromRGB(55, 58, 66)
local CONCRETE= Color3.fromRGB(175, 178, 184)
local SIDEWALK_COLOR = Color3.fromRGB(196, 200, 206)

-- House color palette
local HOUSE_COLORS = {
    Color3.fromRGB(253, 235, 186),
    Color3.fromRGB(200, 225, 255),
    Color3.fromRGB(255, 210, 210),
    Color3.fromRGB(220, 248, 213),
    Color3.fromRGB(255, 240, 200),
    Color3.fromRGB(230, 215, 255),
    Color3.fromRGB(255, 225, 175),
    Color3.fromRGB(210, 240, 240),
}
local ROOF_COLORS = {
    Color3.fromRGB(90, 90, 105),
    Color3.fromRGB(100, 75, 60),
    Color3.fromRGB(75, 85, 80),
    Color3.fromRGB(110, 95, 70),
}

-- Build a suburban house. cx,cz = center of house footprint.
-- faceZ: direction of front (+1 = faces +Z, -1 = faces -Z)
local function buildHouse(parent, cx, cz, colorIdx, faceZ)
    faceZ = faceZ or 1
    colorIdx = colorIdx or 1
    local hColor = HOUSE_COLORS[(colorIdx - 1) % #HOUSE_COLORS + 1]
    local rColor = ROOF_COLORS[(colorIdx - 1) % #ROOF_COLORS + 1]

    -- Main body
    local body = p({ Name="HouseBody", Size=Vector3.new(20, 14, 16),
        Position=Vector3.new(cx, 7, cz), Material=Enum.Material.SmoothPlastic, Color=hColor })
    body.Parent = parent

    -- Roof (peaked triangular prism approximated as wedge pair)
    local roofBase = p({ Name="RoofBase", Size=Vector3.new(22, 2, 18),
        Position=Vector3.new(cx, 15.5, cz), Material=Enum.Material.Slate, Color=rColor })
    roofBase.Parent = parent

    -- Garage (attached to side)
    local garageX = cx + 11
    local garage = p({ Name="Garage", Size=Vector3.new(10, 12, 14),
        Position=Vector3.new(garageX, 6, cz), Material=Enum.Material.SmoothPlastic, Color=hColor })
    garage.Parent = parent

    -- Garage door
    local gdoor = p({ Name="GarageDoor", Size=Vector3.new(9.8, 9, 0.2),
        Position=Vector3.new(garageX, 5, cz - 7 * faceZ),
        Material=Enum.Material.Metal, Color=Color3.fromRGB(220, 220, 220) })
    gdoor.Parent = parent

    -- Driveway (concrete strip toward road)
    local dwLen  = 14
    local dwZ    = cz - (8 + dwLen / 2) * faceZ
    local driveway = p({ Name="Driveway", Size=Vector3.new(8, 0.3, dwLen),
        Position=Vector3.new(garageX, 0.2, dwZ), Material=Enum.Material.Concrete, Color=CONCRETE })
    driveway.Parent = parent

    -- Front lawn
    local lawnZ = cz - 6 * faceZ
    local lawn = p({ Name="Lawn", Size=Vector3.new(20, 0.3, 10),
        Position=Vector3.new(cx, 0.2, lawnZ), Material=Enum.Material.Grass, Color=GRASS })
    lawn.Parent = parent

    -- Mailbox at end of driveway
    local mbZ = cz - (8 + dwLen - 1) * faceZ
    local post = p({ Name="MailboxPost", Size=Vector3.new(0.4, 2.5, 0.4),
        Position=Vector3.new(garageX - 3, 1.4, mbZ), Material=Enum.Material.Wood,
        Color=Color3.fromRGB(100, 75, 50) })
    post.Parent = parent
    local box = p({ Name="Mailbox", Size=Vector3.new(1.4, 1.0, 2.0),
        Position=Vector3.new(garageX - 3, 3.0, mbZ), Material=Enum.Material.Metal,
        Color=Color3.fromRGB(180, 180, 180) })
    box.Parent = parent

    -- Yard fence (front side only, 2 posts + rail)
    for fPost = -1, 1, 2 do
        local fp = p({ Name="FencePost", Size=Vector3.new(0.5, 2.8, 0.5),
            Position=Vector3.new(cx + fPost * 9.5, 1.5, lawnZ - 4 * faceZ),
            Material=Enum.Material.Wood, Color=Color3.fromRGB(230, 220, 200) })
        fp.Parent = parent
    end
    local rail = p({ Name="FenceRail", Size=Vector3.new(20, 0.4, 0.4),
        Position=Vector3.new(cx, 2.4, lawnZ - 4 * faceZ),
        Material=Enum.Material.Wood, Color=Color3.fromRGB(230, 220, 200) })
    rail.Parent = parent

    -- Tree in yard
    local treeX = cx - 6
    local trunk = p({ Name="Trunk", Size=Vector3.new(1.8, 8, 1.8),
        Position=Vector3.new(treeX, 4, lawnZ + 1 * faceZ),
        Material=Enum.Material.Wood, Color=Color3.fromRGB(100, 68, 42) })
    trunk.Parent = parent
    local leaves = p({ Name="Leaves", Size=Vector3.new(8, 8, 8),
        Position=Vector3.new(treeX, 10, lawnZ + 1 * faceZ),
        Material=Enum.Material.Grass, Color=Color3.fromRGB(54, 130, 58),
        Shape=Enum.PartType.Ball })
    leaves.Parent = parent
end

local function buildStreetLight(parent, x, z)
    local pole = p({ Name="LightPole", Size=Vector3.new(0.6, 16, 0.6),
        Position=Vector3.new(x, 8, z), Material=Enum.Material.Metal,
        Color=Color3.fromRGB(90, 90, 100) })
    pole.Parent = parent
    local arm = p({ Name="LightArm", Size=Vector3.new(0.4, 0.4, 4),
        Position=Vector3.new(x, 16.5, z - 1.5), Material=Enum.Material.Metal,
        Color=Color3.fromRGB(90, 90, 100) })
    arm.Parent = parent
    local bulb = p({ Name="LightBulb", Size=Vector3.new(1.2, 0.6, 1.8),
        Position=Vector3.new(x, 15.8, z - 3.2), Material=Enum.Material.Neon,
        Color=Color3.fromRGB(255, 248, 200) })
    bulb.Parent = parent
end

local function buildFireHydrant(parent, x, z)
    local base = p({ Name="Hydrant", Size=Vector3.new(1.4, 2.6, 1.4),
        Position=Vector3.new(x, 1.4, z), Material=Enum.Material.Metal,
        Color=Color3.fromRGB(200, 40, 40) })
    base.Parent = parent
    local cap = p({ Name="HydrantCap", Size=Vector3.new(1.8, 0.6, 1.8),
        Position=Vector3.new(x, 2.9, z), Material=Enum.Material.Metal,
        Color=Color3.fromRGB(200, 40, 40) })
    cap.Parent = parent
end

local function buildStopSign(parent, x, z)
    local post = p({ Name="StopSignPost", Size=Vector3.new(0.4, 10, 0.4),
        Position=Vector3.new(x, 5, z), Material=Enum.Material.Metal,
        Color=Color3.fromRGB(160, 160, 160) })
    post.Parent = parent
    local sign = p({ Name="StopSign", Size=Vector3.new(4, 4, 0.3),
        Position=Vector3.new(x, 10.5, z), Material=Enum.Material.SmoothPlastic,
        Color=Color3.fromRGB(200, 30, 30), Shape=Enum.PartType.Block })
    sign.Parent = parent
    label(sign, "STOP", 18)
end

local function buildPark(parent, cx, cz)
    -- Grass base
    local grass = p({ Name="ParkGrass", Size=Vector3.new(65, 0.5, 80),
        Position=Vector3.new(cx, 0.3, cz), Material=Enum.Material.Grass,
        Color=Color3.fromRGB(72, 180, 80) })
    grass.Parent = parent

    -- Fountain base
    local fBase = p({ Name="FountainBase", Size=Vector3.new(10, 1, 10),
        Position=Vector3.new(cx, 1, cz), Material=Enum.Material.Concrete, Color=CONCRETE })
    fBase.Parent = parent
    local fPool = p({ Name="FountainPool", Size=Vector3.new(8, 0.6, 8),
        Position=Vector3.new(cx, 1.4, cz), Material=Enum.Material.Neon,
        Color=Color3.fromRGB(100, 180, 255), Transparency=0.55 })
    fPool.Parent = parent
    local fSpout = p({ Name="FountainSpout", Size=Vector3.new(0.8, 4, 0.8),
        Position=Vector3.new(cx, 3.5, cz), Material=Enum.Material.Neon,
        Color=Color3.fromRGB(160, 210, 255), Transparency=0.3 })
    fSpout.Parent = parent

    -- Park benches
    local benchPositions = { {cx-18, cz}, {cx+18, cz}, {cx, cz-22}, {cx, cz+22} }
    for _, bp in ipairs(benchPositions) do
        local bx, bz = bp[1], bp[2]
        local seat = p({ Name="BenchSeat", Size=Vector3.new(5, 0.4, 1.4),
            Position=Vector3.new(bx, 1.8, bz), Material=Enum.Material.Wood,
            Color=Color3.fromRGB(140, 95, 55) })
        seat.Parent = parent
        local leg1 = p({ Name="BenchLeg", Size=Vector3.new(0.4, 1.8, 1.4),
            Position=Vector3.new(bx - 1.8, 1.0, bz), Material=Enum.Material.Metal,
            Color=Color3.fromRGB(100, 100, 110) })
        leg1.Parent = parent
        local leg2 = leg1:Clone()
        leg2.Position = Vector3.new(bx + 1.8, 1.0, bz)
        leg2.Parent = parent
    end

    -- Gazebo
    local gx, gz = cx - 20, cz - 10
    local gfloor = p({ Name="GazeboFloor", Size=Vector3.new(12, 0.5, 12),
        Position=Vector3.new(gx, 0.5, gz), Material=Enum.Material.Wood,
        Color=Color3.fromRGB(200, 170, 130) })
    gfloor.Parent = parent
    local groof = p({ Name="GazeboRoof", Size=Vector3.new(13.5, 1, 13.5),
        Position=Vector3.new(gx, 5.8, gz), Material=Enum.Material.Slate,
        Color=Color3.fromRGB(100, 80, 60) })
    groof.Parent = parent
    for _, corner in ipairs({ {-5,gz-5},{-5,gz+5},{5,gz-5},{5,gz+5} }) do
        local col = p({ Name="GazeboColumn", Size=Vector3.new(0.8, 6, 0.8),
            Position=Vector3.new(gx + corner[1], 3, corner[2]),
            Material=Enum.Material.Wood, Color=Color3.fromRGB(200, 170, 130) })
        col.Parent = parent
    end

    -- Park trees
    for _, tp in ipairs({ {cx+20,cz-25},{cx+25,cz+20},{cx-25,cz+28},{cx-22,cz-26},{cx+8,cz+30} }) do
        local tr = p({ Name="ParkTrunk", Size=Vector3.new(2, 10, 2),
            Position=Vector3.new(tp[1], 5, tp[2]), Material=Enum.Material.Wood,
            Color=Color3.fromRGB(100, 68, 42) })
        tr.Parent = parent
        local lv = p({ Name="ParkLeaves", Size=Vector3.new(10, 10, 10),
            Position=Vector3.new(tp[1], 13, tp[2]), Material=Enum.Material.Grass,
            Color=Color3.fromRGB(46, 138, 52), Shape=Enum.PartType.Ball })
        lv.Parent = parent
    end

    -- Pathways (concrete)
    for _, pp2 in ipairs({ {0,1}, {0,-1}, {1,0}, {-1,0} }) do
        local pathX = cx + pp2[1] * 18
        local pathZ = cz + pp2[2] * 18
        local pathW = pp2[1] ~= 0 and 28 or 2.5
        local pathD = pp2[2] ~= 0 and 28 or 2.5
        local path  = p({ Name="ParkPath", Size=Vector3.new(pathW, 0.4, pathD),
            Position=Vector3.new(pathX, 0.5, pathZ),
            Material=Enum.Material.Concrete, Color=CONCRETE })
        path.Parent = parent
    end

    label(fBase, "Suburbia Park", 16)
end

local function buildStripMall(parent, cx, cz)
    local shops = {
        { name="DonutStop",    color=Color3.fromRGB(255, 170, 60),  sign="🍩 DonutStop" },
        { name="STUFF-4-LESS", color=Color3.fromRGB(50, 130, 210),  sign="🛒 STUFF-4-LESS" },
        { name="FastFoodMart", color=Color3.fromRGB(220, 50, 50),   sign="🍔 FastFoodMart" },
    }
    -- One continuous building base
    local bldg = p({ Name="StripMallBase", Size=Vector3.new(120, 14, 30),
        Position=Vector3.new(cx, 7, cz), Material=Enum.Material.SmoothPlastic,
        Color=Color3.fromRGB(220, 215, 205) })
    bldg.Parent = parent

    local roof = p({ Name="StripMallRoof", Size=Vector3.new(121, 1.5, 31),
        Position=Vector3.new(cx, 14.8, cz), Material=Enum.Material.Concrete,
        Color=Color3.fromRGB(180, 178, 170) })
    roof.Parent = parent

    -- Individual shop fascias + signs
    for i, shop in ipairs(shops) do
        local sx = cx - 40 + (i - 1) * 40
        local fascia = p({ Name=shop.name.."Fascia", Size=Vector3.new(38, 4, 0.4),
            Position=Vector3.new(sx, 13, cz - 15.2), Material=Enum.Material.SmoothPlastic,
            Color=shop.color })
        fascia.Parent = parent
        label(fascia, shop.sign, 15)

        local door = p({ Name=shop.name.."Door", Size=Vector3.new(5, 9, 0.3),
            Position=Vector3.new(sx, 5, cz - 15.1), Material=Enum.Material.Glass,
            Color=Color3.fromRGB(160, 215, 255), Transparency=0.4 })
        door.Parent = parent
    end

    -- Parking lot
    local lot = p({ Name="ParkingLot", Size=Vector3.new(125, 0.3, 22),
        Position=Vector3.new(cx, 0.2, cz - 26), Material=Enum.Material.Asphalt,
        Color=ASPHALT })
    lot.Parent = parent

    -- Parking lines
    for i = 0, 5 do
        local linePart = p({ Name="ParkingLine", Size=Vector3.new(0.4, 0.05, 18),
            Position=Vector3.new(cx - 50 + i * 20, 0.38, cz - 26),
            Material=Enum.Material.Neon, Color=Color3.fromRGB(255, 255, 255) })
        linePart.Parent = parent
    end
end

local function buildGasStation(parent, cx, cz)
    -- Canopy
    local canopy = p({ Name="GasCanopy", Size=Vector3.new(32, 1.2, 20),
        Position=Vector3.new(cx, 9, cz), Material=Enum.Material.Metal,
        Color=Color3.fromRGB(220, 50, 50) })
    canopy.Parent = parent
    -- Canopy posts
    for _, pos in ipairs({ {cx-12,cz-8},{cx+12,cz-8},{cx-12,cz+8},{cx+12,cz+8} }) do
        local post = p({ Name="CanopyPost", Size=Vector3.new(1, 9.2, 1),
            Position=Vector3.new(pos[1], 4.6, pos[2]),
            Material=Enum.Material.Metal, Color=Color3.fromRGB(180, 180, 190) })
        post.Parent = parent
    end
    -- Gas pumps
    for _, gp in ipairs({ {cx-7, cz}, {cx+7, cz} }) do
        local pump = p({ Name="GasPump", Size=Vector3.new(1.8, 4.5, 1),
            Position=Vector3.new(gp[1], 2.5, gp[2]),
            Material=Enum.Material.SmoothPlastic, Color=Color3.fromRGB(245, 245, 245) })
        pump.Parent = parent
        local screen = p({ Name="PumpScreen", Size=Vector3.new(1.2, 1.2, 0.2),
            Position=Vector3.new(gp[1], 3.8, gp[2] - 0.6),
            Material=Enum.Material.Neon, Color=Color3.fromRGB(60, 200, 100) })
        screen.Parent = parent
    end
    -- Kiosk building
    local kiosk = p({ Name="GasKiosk", Size=Vector3.new(12, 10, 12),
        Position=Vector3.new(cx + 18, 5, cz),
        Material=Enum.Material.SmoothPlastic, Color=Color3.fromRGB(245, 245, 235) })
    kiosk.Parent = parent
    -- Kiosk sign
    local sign = p({ Name="GasSign", Size=Vector3.new(10, 3, 0.4),
        Position=Vector3.new(cx + 18, 11.5, cz - 6),
        Material=Enum.Material.Neon, Color=Color3.fromRGB(220, 50, 50) })
    sign.Parent = parent
    label(sign, "⛽ YeetEx GAS  OPEN 24/7", 14)
    -- Ground slab
    local slab = p({ Name="GasGroundSlab", Size=Vector3.new(46, 0.3, 26),
        Position=Vector3.new(cx, 0.2, cz),
        Material=Enum.Material.Concrete, Color=CONCRETE })
    slab.Parent = parent
end

local function buildSchool(parent, cx, cz)
    -- Main building (L-shape: main wing + annex)
    local main = p({ Name="SchoolMain", Size=Vector3.new(80, 18, 22),
        Position=Vector3.new(cx - 10, 9, cz), Material=Enum.Material.SmoothPlastic,
        Color=Color3.fromRGB(210, 195, 165) })
    main.Parent = parent
    local annex = p({ Name="SchoolAnnex", Size=Vector3.new(22, 14, 28),
        Position=Vector3.new(cx + 40, 7, cz + 10), Material=Enum.Material.SmoothPlastic,
        Color=Color3.fromRGB(210, 195, 165) })
    annex.Parent = parent
    local roof = p({ Name="SchoolRoof", Size=Vector3.new(82, 1.5, 24),
        Position=Vector3.new(cx - 10, 18.8, cz), Material=Enum.Material.Concrete,
        Color=Color3.fromRGB(160, 158, 148) })
    roof.Parent = parent

    -- Flag pole
    local pole = p({ Name="FlagPole", Size=Vector3.new(0.5, 22, 0.5),
        Position=Vector3.new(cx - 48, 11, cz - 12),
        Material=Enum.Material.Metal, Color=Color3.fromRGB(180, 180, 190) })
    pole.Parent = parent
    local flag = p({ Name="Flag", Size=Vector3.new(6, 4, 0.2),
        Position=Vector3.new(cx - 44, 21, cz - 12),
        Material=Enum.Material.Fabric, Color=Color3.fromRGB(200, 30, 30) })
    flag.Parent = parent

    -- Parking lot
    local lot = p({ Name="SchoolParking", Size=Vector3.new(84, 0.3, 20),
        Position=Vector3.new(cx - 10, 0.2, cz - 20),
        Material=Enum.Material.Asphalt, Color=ASPHALT })
    lot.Parent = parent

    -- Playground
    local playground = p({ Name="Playground", Size=Vector3.new(30, 0.5, 30),
        Position=Vector3.new(cx + 50, 0.4, cz),
        Material=Enum.Material.Grass, Color=Color3.fromRGB(72, 180, 80) })
    playground.Parent = parent

    -- Sign
    local msign = p({ Name="SchoolSign", Size=Vector3.new(18, 3, 0.4),
        Position=Vector3.new(cx - 10, 20, cz - 11),
        Material=Enum.Material.Neon, Color=Color3.fromRGB(50, 80, 200) })
    msign.Parent = parent
    label(msign, "🏫 Suburbia Elementary School", 13)
end

local function buildVehicleShop(parent, cx, cz)
    local kiosk = p({ Name="VehicleShopKiosk", Size=Vector3.new(14, 10, 10),
        Position=Vector3.new(cx, 5, cz),
        Material=Enum.Material.SmoothPlastic, Color=Color3.fromRGB(74, 145, 255) })
    kiosk.Parent = parent
    local roof2 = p({ Name="VehicleShopRoof", Size=Vector3.new(16, 1, 12),
        Position=Vector3.new(cx, 10.6, cz),
        Material=Enum.Material.Neon, Color=Color3.fromRGB(80, 180, 255) })
    roof2.Parent = parent

    local sign = p({ Name="VehicleShopSign", Size=Vector3.new(12, 3, 0.4),
        Position=Vector3.new(cx, 12, cz - 5),
        Material=Enum.Material.Neon, Color=Color3.fromRGB(255, 220, 60) })
    sign.Parent = parent
    label(sign, "🚗 YeetEx Fleet Shop", 15)

    -- ProximityPrompt on kiosk
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Browse Fleet"
    prompt.ObjectText = "YeetEx Fleet Shop"
    prompt.RequiresLineOfSight = false
    prompt.MaxActivationDistance = 14
    prompt.HoldDuration = 0.0
    prompt.Parent = kiosk

    return kiosk
end

local function buildCulDeSac(parent, x, z)
    -- Circular turnaround
    local circle = p({ Name="CulDeSac", Size=Vector3.new(36, 0.4, 36),
        Position=Vector3.new(x, 0.25, z),
        Material=Enum.Material.Asphalt, Color=ASPHALT,
        Shape=Enum.PartType.Cylinder })
    circle.Parent = parent
    -- Center island
    local island = p({ Name="CulDeSacIsland", Size=Vector3.new(12, 0.6, 12),
        Position=Vector3.new(x, 0.55, z),
        Material=Enum.Material.Grass, Color=GRASS,
        Shape=Enum.PartType.Cylinder })
    island.Parent = parent
    -- Island tree
    local itr = p({ Name="IslandTrunk", Size=Vector3.new(2, 9, 2),
        Position=Vector3.new(x, 4.5, z),
        Material=Enum.Material.Wood, Color=Color3.fromRGB(100, 68, 42) })
    itr.Parent = parent
    local ilv = p({ Name="IslandLeaves", Size=Vector3.new(9, 9, 9),
        Position=Vector3.new(x, 11, z), Material=Enum.Material.Grass,
        Color=Color3.fromRGB(54, 130, 58), Shape=Enum.PartType.Ball })
    ilv.Parent = parent
end

local function buildPorchHouse(parent, cx, cz, colorIdx, faceZ)
    -- Regular house with extra porch element for PorchGuy hazard spawning
    buildHouse(parent, cx, cz, colorIdx, faceZ)
    -- Porch extension
    local porchZ = cz - 9 * faceZ
    local porch = p({ Name="Porch", Size=Vector3.new(22, 1.5, 6),
        Position=Vector3.new(cx, 1.3, porchZ),
        Material=Enum.Material.Wood, Color=Color3.fromRGB(200, 165, 115) })
    porch.Parent = parent
    -- Rocking chair
    local chair = p({ Name="RockingChair", Size=Vector3.new(2.2, 2.2, 2.2),
        Position=Vector3.new(cx + 6, 2.8, porchZ - 1),
        Material=Enum.Material.Wood, Color=Color3.fromRGB(160, 125, 85) })
    chair.Parent = parent
    -- Attribute to tag for hazard spawning
    porch:SetAttribute("IsPorch", true)
    porch:SetAttribute("PorchHouseX", cx)
    porch:SetAttribute("PorchHouseZ", cz)
end

-- ─────────────────────────────────────────────
-- Destination part factory
-- ─────────────────────────────────────────────

local function makeDestPad(folder, name, x, z)
    local pad = p({ Name=name, Size=Vector3.new(10, 0.6, 10),
        Position=Vector3.new(x, 1.0, z),
        Material=Enum.Material.Neon, Color=Color3.fromRGB(255, 221, 79) })
    pad:SetAttribute("RegionKey", "Suburbia")
    pad.Parent = folder

    -- Billboard label
    local bg = Instance.new("BillboardGui")
    bg.Size        = UDim2.fromOffset(200, 42)
    bg.StudsOffset = Vector3.new(0, 6, 0)
    bg.AlwaysOnTop = false
    bg.Parent      = pad
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Size       = UDim2.fromScale(1, 1)
    t.Font       = Enum.Font.GothamBold
    t.TextSize   = 13
    t.TextColor3 = Color3.fromRGB(255, 240, 120)
    t.Text       = name
    t.Parent     = bg
end

local function createDestinationPart(region, index, baseOffset)
    local part = p({
        Name     = string.format("%s_Destination_%d", region.Key, index),
        Size     = Vector3.new(10, 1, 10),
        Position = Vector3.new(baseOffset + (index * 25), 3, (index % 2 == 0) and 45 or -45),
        Material = Enum.Material.Neon,
        Color    = Color3.fromRGB(255, 221, 79),
    })
    part:SetAttribute("RegionKey", region.Key)
    return part
end

-- ─────────────────────────────────────────────
-- Full Suburbia build
-- ─────────────────────────────────────────────

local function buildSuburbia(mapArt)
    -- ── Ground ──────────────────────────────────────────────────────────────
    local ground = p({ Name="SuburbiaGround", Size=Vector3.new(680, 1, 420),
        Position=Vector3.new(220, -0.5, 0),
        Material=Enum.Material.Grass, Color=GRASS })
    ground.Parent = mapArt

    local sidewalkColor = SIDEWALK_COLOR

    -- ── E-W Roads ────────────────────────────────────────────────────────────
    local function ew(name, zPos, width)
        local road = p({ Name=name, Size=Vector3.new(600, 0.45, width),
            Position=Vector3.new(238, 0.25, zPos),
            Material=Enum.Material.Asphalt, Color=ASPHALT })
        road.Parent = mapArt
        -- Center line
        local cl = p({ Name=name.."Line", Size=Vector3.new(600, 0.05, 0.8),
            Position=Vector3.new(238, 0.5, zPos),
            Material=Enum.Material.Neon, Color=Color3.fromRGB(255, 255, 180) })
        cl.Parent = mapArt
        -- Sidewalks either side
        for _, side in ipairs({ 1, -1 }) do
            local sw = p({ Name=name.."Sidewalk"..side, Size=Vector3.new(600, 0.35, 5),
                Position=Vector3.new(238, 0.2, zPos + side * (width / 2 + 3)),
                Material=Enum.Material.Concrete, Color=sidewalkColor })
            sw.Parent = mapArt
        end
    end
    ew("MainStreet",   0,   26)
    ew("OakAvenue",  -115,  20)
    ew("MapleDrive",  115,  20)

    -- ── N-S Streets ───────────────────────────────────────────────────────────
    local function ns(name, xPos, width)
        local road = p({ Name=name, Size=Vector3.new(width, 0.46, 310),
            Position=Vector3.new(xPos, 0.26, 0),
            Material=Enum.Material.Asphalt, Color=ASPHALT })
        road.Parent = mapArt
        -- Sidewalks
        for _, side in ipairs({ 1, -1 }) do
            local sw = p({ Name=name.."Sidewalk"..side, Size=Vector3.new(5, 0.35, 310),
                Position=Vector3.new(xPos + side * (width / 2 + 3), 0.21, 0),
                Material=Enum.Material.Concrete, Color=sidewalkColor })
            sw.Parent = mapArt
        end
    end
    ns("HubLane",   -30, 18)
    ns("FirstSt",    80, 18)
    ns("SecondSt",  175, 18)
    ns("ThirdSt",   270, 18)
    ns("FourthSt",  365, 18)
    ns("FifthSt",   460, 18)

    -- ── Street props at intersections ────────────────────────────────────────
    local streetXs = { -30, 80, 175, 270, 365, 460 }
    local avenueZs = { 0, -115, 115 }
    for _, sx in ipairs(streetXs) do
        for _, az in ipairs(avenueZs) do
            buildStreetLight(mapArt, sx - 14, az - 14)
            buildFireHydrant(mapArt, sx - 16, az + 16)
        end
        buildStopSign(mapArt, sx + 14, -8)
        buildStopSign(mapArt, sx - 14, 8)
    end

    -- ── Houses ───────────────────────────────────────────────────────────────
    -- Between Main (Z=0) and Oak Ave (Z=-115): Z=-57, facing +Z (south)
    local northMidZ = -57
    for i, hx in ipairs({ -5, 90, 355, 450 }) do
        buildHouse(mapArt, hx, northMidZ, i, 1)
    end
    -- Porch houses (for Karen + PorchGuy hazard spawns)
    buildPorchHouse(mapArt, 182, northMidZ, 5, 1)

    -- Between Main (Z=0) and Maple Drive (Z=115): Z=57, facing -Z (north)
    local southMidZ = 57
    for i, hx in ipairs({ -5, 90, 355, 450 }) do
        buildHouse(mapArt, hx, southMidZ, i + 4, -1)
    end
    buildPorchHouse(mapArt, 300, southMidZ, 6, -1)

    -- North of Oak Ave (Z=-115): Z=-155, facing +Z
    local northOuterZ = -155
    for i, hx in ipairs({ -5, 90, 275, 370 }) do
        buildHouse(mapArt, hx, northOuterZ, i + 1, 1)
    end

    -- South of Maple Drive (Z=115): Z=155, facing -Z
    local southOuterZ = 155
    for i, hx in ipairs({ -5, 90, 183, 370 }) do
        buildHouse(mapArt, hx, southOuterZ, i + 2, -1)
    end

    -- ── Special zones ────────────────────────────────────────────────────────
    buildPark(mapArt, 188, -57)   -- center-north block
    buildStripMall(mapArt, 228, 57)  -- center-south block (cx=228 = midpoint 155..300)
    buildGasStation(mapArt, -30, -155)
    buildSchool(mapArt, 410, 145)
    buildCulDeSac(mapArt, 500, 0)
    buildVehicleShop(mapArt, -55, 55)   -- near hub, south side

    -- ── YeetEx Hub building shell (visual wrap around existing counter) ──────
    local hubBldg = p({ Name="YeetExHQ", Size=Vector3.new(55, 16, 44),
        Position=Vector3.new(-15, 8, 0),
        Material=Enum.Material.SmoothPlastic, Color=Color3.fromRGB(74, 145, 255) })
    hubBldg.Parent = mapArt
    local hubRoof = p({ Name="YeetExHQRoof", Size=Vector3.new(57, 1.5, 46),
        Position=Vector3.new(-15, 16.8, 0),
        Material=Enum.Material.Neon, Color=Color3.fromRGB(80, 180, 255) })
    hubRoof.Parent = mapArt
    local hubSign = p({ Name="YeetExHQSign", Size=Vector3.new(28, 5, 0.4),
        Position=Vector3.new(-15, 18.5, -22),
        Material=Enum.Material.Neon, Color=Color3.fromRGB(255, 220, 60) })
    hubSign.Parent = mapArt
    label(hubSign, "📦 YeetEx DISPATCH HQ", 16)

    -- ── Region gateways for non-Suburbia regions ─────────────────────────────
    -- (unchanged from original)
end

-- ─────────────────────────────────────────────
-- Service
-- ─────────────────────────────────────────────

function WorldService:Init(context)
    self._context = context

    local mapFolder = Workspace:FindFirstChild("ParcelPandemonium")
    if not mapFolder then
        mapFolder = Instance.new("Folder")
        mapFolder.Name = "ParcelPandemonium"
        mapFolder.Parent = Workspace
    end
    self._mapFolder = mapFolder

    self._destinationsFolder = mapFolder:FindFirstChild("DeliveryDestinations")
    if not self._destinationsFolder then
        self._destinationsFolder = Instance.new("Folder")
        self._destinationsFolder.Name = "DeliveryDestinations"
        self._destinationsFolder.Parent = mapFolder
    end

    self._hubFolder = mapFolder:FindFirstChild("Hub")
    if not self._hubFolder then
        self._hubFolder = Instance.new("Folder")
        self._hubFolder.Name = "Hub"
        self._hubFolder.Parent = mapFolder
    end

    -- DeliveryCounter (unchanged position)
    local spawnPart = self._hubFolder:FindFirstChild("DeliveryCounter")
    if not spawnPart then
        spawnPart = Instance.new("Part")
        spawnPart.Name = "DeliveryCounter"
        spawnPart.Size = Vector3.new(28, 1, 24)
        spawnPart.Anchored = true
        spawnPart.Material = Enum.Material.SmoothPlastic
        spawnPart.Color = Color3.fromRGB(79, 167, 255)
        spawnPart.Position = Vector3.new(0, 2, 0)
        spawnPart.Parent = self._hubFolder
    end
    self._deliveryCounter = spawnPart

    -- Mission Board
    local board = self._hubFolder:FindFirstChild("MissionBoard")
    if not board then
        board = Instance.new("Part")
        board.Name = "MissionBoard"
        board.Size = Vector3.new(8, 7, 1)
        board.Anchored = true
        board.Material = Enum.Material.WoodPlanks
        board.Color = Color3.fromRGB(123, 89, 64)
        board.Position = spawnPart.Position + Vector3.new(0, 4, -10)
        board.Parent = self._hubFolder

        local sign = Instance.new("BillboardGui")
        sign.Name = "Header"
        sign.Size = UDim2.fromOffset(250, 60)
        sign.StudsOffset = Vector3.new(0, 4.5, 0)
        sign.AlwaysOnTop = true
        sign.Parent = board

        local text = Instance.new("TextLabel")
        text.BackgroundTransparency = 1
        text.Size = UDim2.fromScale(1, 1)
        text.Font = Enum.Font.GothamBlack
        text.TextSize = 20
        text.TextColor3 = Color3.fromRGB(255, 228, 120)
        text.Text = "YeetEx Dispatch"
        text.Parent = sign
    end
    self._missionBoard = board

    self:_ensureDestinations()
    self:_ensureStarterMap()

    -- Character rescue loop
    local baseWalk = self._context.Config.Player.BaseWalkSpeed
    local baseJump = self._context.Config.Player.BaseJumpPower
    local function hookCharacter(player)
        player.CharacterAdded:Connect(function(character)
            task.defer(function()
                local timeoutAt = os.clock() + 5
                repeat
                    rescueCharacterIfNeeded(character, baseWalk, baseJump)
                    if os.clock() >= timeoutAt then break end
                    task.wait(0.4)
                until not character.Parent
            end)
        end)
    end
    for _, existing in ipairs(Players:GetPlayers()) do
        hookCharacter(existing)
        if existing.Character then
            task.defer(function()
                rescueCharacterIfNeeded(existing.Character, baseWalk, baseJump)
            end)
        end
    end
    Players.PlayerAdded:Connect(hookCharacter)
end

function WorldService:_ensureStarterMap()
    local mapArt = self._mapFolder:FindFirstChild("MapArt")
    if not mapArt then
        mapArt = Instance.new("Folder")
        mapArt.Name = "MapArt"
        mapArt.Parent = self._mapFolder
    end
    if #mapArt:GetChildren() > 0 then return end  -- already built

    buildSuburbia(mapArt)

    -- Non-Suburbia region gateways (visual portals along X-axis)
    for i, region in ipairs(self._context.RegionCatalog) do
        if region.Key ~= "Suburbia" then
            local gx = i * REGION_SPACING
            local gateway = p({
                Name = region.Key .. "Gateway",
                Size = Vector3.new(26, 20, 2),
                Position = Vector3.new(gx - 10, 10, 0),
                Material = Enum.Material.Neon,
                Color = Color3.fromRGB(109, 184, 255),
                CanCollide = false,
            })
            gateway.Transparency = 0.35
            gateway.Parent = mapArt

            local beam = p({
                Name = region.Key .. "Beacon",
                Size = Vector3.new(6, 46, 6),
                Position = Vector3.new(gx, 23, 0),
                Material = Enum.Material.Neon,
                Color = Color3.fromRGB(255, 236, 128),
                CanCollide = false,
            })
            beam.Transparency = 0.55
            beam.Parent = mapArt
        end
    end

    print("[WorldService] Suburbia map generated.")
end

function WorldService:_placeSuburbiaDestinations(folder)
    -- 20 named delivery pads spread across the Suburbia neighborhood
    local dests = {
        { "1 Oak Lane",             -5,   -65 },
        { "2 Oak Lane",              90,  -65 },
        { "3 Porch House",           182, -65 },
        { "4 Maple Court",           355, -65 },
        { "5 Maple Court",           450, -65 },
        { "6 Elm Street",            -5,   65 },
        { "7 Elm Street",             90,  65 },
        { "8 Birch Way",             300,  65 },
        { "9 Birch Way",             450,  65 },
        { "10 North Circle",          -5, -165 },
        { "11 North Circle",          90, -165 },
        { "12 Crestview Drive",      275, -165 },
        { "13 Crestview Drive",      370, -165 },
        { "14 Pinecroft Avenue",      -5,  165 },
        { "15 Pinecroft Avenue",      90,  165 },
        { "DonutStop",               188,  68  },
        { "STUFF-4-LESS",            228,  68  },
        { "FastFoodMart",            268,  68  },
        { "YeetEx Gas Station",      -30, -165 },
        { "Suburbia Elementary",     410,  155 },
        { "Cul-de-Sac House",        500,   0  },
    }
    for _, d in ipairs(dests) do
        makeDestPad(folder, d[1], d[2], d[3])
    end
end

function WorldService:_ensureDestinations()
    for i, region in ipairs(self._context.RegionCatalog) do
        local regionFolder = self._destinationsFolder:FindFirstChild(region.Key)
        if not regionFolder then
            regionFolder = Instance.new("Folder")
            regionFolder.Name = region.Key
            regionFolder.Parent = self._destinationsFolder
        end

        if #regionFolder:GetChildren() == 0 then
            if region.Key == "Suburbia" then
                self:_placeSuburbiaDestinations(regionFolder)
            else
                local baseOffset = i * REGION_SPACING
                for j = 1, DESTINATIONS_PER_REGION do
                    local dest = createDestinationPart(region, j, baseOffset)
                    dest.Parent = regionFolder
                end
            end
        end
    end
end

function WorldService:GetDestinationsForRegion(regionKey)
    local regionFolder = self._destinationsFolder:FindFirstChild(regionKey)
    if not regionFolder then return {} end
    local out = {}
    for _, child in ipairs(regionFolder:GetChildren()) do
        if child:IsA("BasePart") then
            table.insert(out, child)
        end
    end
    return out
end

function WorldService:GetMapFolder()        return self._mapFolder        end
function WorldService:GetMissionBoardPart() return self._missionBoard     end
function WorldService:GetDeliveryCounterPart() return self._deliveryCounter end

-- Returns all porch parts (used by HazardService to spawn PorchGuys)
function WorldService:GetPorchParts()
    local porches = {}
    local mapArt = self._mapFolder:FindFirstChild("MapArt")
    if not mapArt then return porches end
    for _, child in ipairs(mapArt:GetDescendants()) do
        if child:IsA("BasePart") and child:GetAttribute("IsPorch") then
            table.insert(porches, child)
        end
    end
    return porches
end

return WorldService
