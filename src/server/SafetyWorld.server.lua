local Workspace = game:GetService("Workspace")

local floor = Workspace:FindFirstChild("SafetyBaseplate")
if not floor then
    floor = Instance.new("Part")
    floor.Name = "SafetyBaseplate"
    floor.Size = Vector3.new(3000, 40, 3000)
    floor.Position = Vector3.new(0, -20, 0)
    floor.Anchored = true
    floor.Material = Enum.Material.Concrete
    floor.Color = Color3.fromRGB(114, 126, 147)
    floor.TopSurface = Enum.SurfaceType.Smooth
    floor.BottomSurface = Enum.SurfaceType.Smooth
    floor.Parent = Workspace
end

local spawn = Workspace:FindFirstChild("SafetySpawn")
if not spawn then
    spawn = Instance.new("SpawnLocation")
    spawn.Name = "SafetySpawn"
    spawn.Size = Vector3.new(16, 1, 16)
    spawn.Position = Vector3.new(0, 6, 0)
    spawn.Anchored = true
    spawn.Neutral = true
    spawn.Material = Enum.Material.Neon
    spawn.Color = Color3.fromRGB(125, 200, 255)
    spawn.TopSurface = Enum.SurfaceType.Smooth
    spawn.BottomSurface = Enum.SurfaceType.Smooth
    spawn.Parent = Workspace
end

spawn.CanCollide = true
spawn.Enabled = true

local regionCatalog = {
    { Key = "Suburbia" },
    { Key = "PineRidgeForest" },
    { Key = "RockyMountains" },
    { Key = "DustDevilDesert" },
    { Key = "MetroMadnessCity" },
    { Key = "Antarctica" },
    { Key = "ChaosDimension" },
}

local REGION_SPACING = 350
local DESTINATIONS_PER_REGION = 4

local function createPart(name, size, position, material, color)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Anchored = true
    part.Material = material
    part.Color = color
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    return part
end

local mapFolder = Workspace:FindFirstChild("ParcelPandemonium")
if not mapFolder then
    mapFolder = Instance.new("Folder")
    mapFolder.Name = "ParcelPandemonium"
    mapFolder.Parent = Workspace
end

local mapArt = mapFolder:FindFirstChild("MapArt")
if not mapArt then
    mapArt = Instance.new("Folder")
    mapArt.Name = "MapArt"
    mapArt.Parent = mapFolder
end

if #mapArt:GetChildren() == 0 then
    local grass = createPart("SpawnGround", Vector3.new(320, 1, 260), Vector3.new(0, 0, 0), Enum.Material.Grass, Color3.fromRGB(89, 168, 96))
    grass.Parent = mapArt

    local road = createPart("MainRoad", Vector3.new(24, 0.4, 280), Vector3.new(0, 0.25, 0), Enum.Material.Asphalt, Color3.fromRGB(58, 62, 70))
    road.Parent = mapArt

    local crossRoad = createPart("CrossRoad", Vector3.new(260, 0.4, 22), Vector3.new(0, 0.26, 35), Enum.Material.Asphalt, Color3.fromRGB(58, 62, 70))
    crossRoad.Parent = mapArt

    local stripe = createPart("RoadStripe", Vector3.new(1, 0.05, 260), Vector3.new(0, 0.5, 0), Enum.Material.Neon, Color3.fromRGB(245, 215, 88))
    stripe.Parent = mapArt

    for i, region in ipairs(regionCatalog) do
        local beacon = createPart(region.Key .. "Beacon", Vector3.new(6, 44, 6), Vector3.new((i * REGION_SPACING), 22, 0), Enum.Material.Neon, Color3.fromRGB(255, 236, 128))
        beacon.Transparency = 0.6
        beacon.CanCollide = false
        beacon.Parent = mapArt
    end
end

local hubFolder = mapFolder:FindFirstChild("Hub")
if not hubFolder then
    hubFolder = Instance.new("Folder")
    hubFolder.Name = "Hub"
    hubFolder.Parent = mapFolder
end

local deliveryCounter = hubFolder:FindFirstChild("DeliveryCounter")
if not deliveryCounter then
    deliveryCounter = createPart("DeliveryCounter", Vector3.new(28, 1, 24), Vector3.new(0, 2, 0), Enum.Material.SmoothPlastic, Color3.fromRGB(79, 167, 255))
    deliveryCounter.Parent = hubFolder
end

local missionBoard = hubFolder:FindFirstChild("MissionBoard")
if not missionBoard then
    missionBoard = createPart("MissionBoard", Vector3.new(8, 7, 1), deliveryCounter.Position + Vector3.new(0, 4, -10), Enum.Material.WoodPlanks, Color3.fromRGB(123, 89, 64))
    missionBoard.Parent = hubFolder
end

local destinationsFolder = mapFolder:FindFirstChild("DeliveryDestinations")
if not destinationsFolder then
    destinationsFolder = Instance.new("Folder")
    destinationsFolder.Name = "DeliveryDestinations"
    destinationsFolder.Parent = mapFolder
end

for i, region in ipairs(regionCatalog) do
    local regionFolder = destinationsFolder:FindFirstChild(region.Key)
    if not regionFolder then
        regionFolder = Instance.new("Folder")
        regionFolder.Name = region.Key
        regionFolder.Parent = destinationsFolder
    end

    if #regionFolder:GetChildren() == 0 then
        local baseOffset = i * REGION_SPACING
        for j = 1, DESTINATIONS_PER_REGION do
            local destination = createPart(
                string.format("%s_Destination_%d", region.Key, j),
                Vector3.new(10, 1, 10),
                Vector3.new(baseOffset + (j * 25), 3, (j % 2 == 0) and 45 or -45),
                Enum.Material.Neon,
                Color3.fromRGB(255, 221, 79)
            )
            destination:SetAttribute("RegionKey", region.Key)
            destination.Parent = regionFolder
        end
    end
end
