local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local WorldService = {}

local REGION_SPACING = 350
local DESTINATIONS_PER_REGION = 4

local RESCUE_MIN_Y = -10

local function getSafeSpawnCFrame()
    local safetySpawn = Workspace:FindFirstChild("SafetySpawn")
    if safetySpawn and safetySpawn:IsA("BasePart") then
        return safetySpawn.CFrame + Vector3.new(0, 5, 0)
    end

    return CFrame.new(0, 12, 0)
end

local function restoreHumanoidMobility(humanoid, baseWalkSpeed, baseJumpPower)
    if not humanoid then
        return
    end

    humanoid.PlatformStand = false
    humanoid.Sit = false
    humanoid.AutoRotate = true
    if humanoid.WalkSpeed < 8 then
        humanoid.WalkSpeed = baseWalkSpeed
    end
    if humanoid.JumpPower < 10 then
        humanoid.JumpPower = baseJumpPower
    end
end

local function rescueCharacterIfNeeded(character, baseWalkSpeed, baseJumpPower)
    if not character then
        return
    end

    local hrp = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not hrp then
        return
    end

    if hrp.Position.Y < RESCUE_MIN_Y then
        character:PivotTo(getSafeSpawnCFrame())
    end

    restoreHumanoidMobility(humanoid, baseWalkSpeed, baseJumpPower)
end

local function createPart(props)
    local part = Instance.new("Part")
    part.Name = props.Name
    part.Size = props.Size
    part.Position = props.Position
    part.Anchored = true
    part.Material = props.Material or Enum.Material.SmoothPlastic
    part.Color = props.Color or Color3.fromRGB(255, 255, 255)
    part.CanCollide = props.CanCollide ~= false
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    return part
end

local function createDestinationPart(region, index, baseOffset)
    local part = Instance.new("Part")
    part.Name = string.format("%s_Destination_%d", region.Key, index)
    part.Size = Vector3.new(10, 1, 10)
    part.Anchored = true
    part.Material = Enum.Material.Neon
    part.Color = Color3.fromRGB(255, 221, 79)
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Position = Vector3.new(baseOffset + (index * 25), 3, (index % 2 == 0) and 45 or -45)
    part:SetAttribute("RegionKey", region.Key)
    return part
end

local function createSuburbiaHouse(basePosition, color)
    local house = Instance.new("Model")
    house.Name = "SuburbiaHouse"

    local body = createPart({
        Name = "Body",
        Size = Vector3.new(20, 14, 16),
        Position = basePosition + Vector3.new(0, 7, 0),
        Material = Enum.Material.SmoothPlastic,
        Color = color,
    })
    body.Parent = house

    local roof = createPart({
        Name = "Roof",
        Size = Vector3.new(22, 3, 18),
        Position = basePosition + Vector3.new(0, 15.5, 0),
        Material = Enum.Material.Slate,
        Color = Color3.fromRGB(95, 96, 111),
    })
    roof.Parent = house

    local driveway = createPart({
        Name = "Driveway",
        Size = Vector3.new(8, 0.3, 14),
        Position = basePosition + Vector3.new(-7, 0.2, 12),
        Material = Enum.Material.Concrete,
        Color = Color3.fromRGB(173, 176, 182),
    })
    driveway.Parent = house

    return house
end

local function createTree(basePosition)
    local tree = Instance.new("Model")
    tree.Name = "Tree"

    local trunk = createPart({
        Name = "Trunk",
        Size = Vector3.new(2, 8, 2),
        Position = basePosition + Vector3.new(0, 4, 0),
        Material = Enum.Material.Wood,
        Color = Color3.fromRGB(107, 70, 44),
    })
    trunk.Parent = tree

    local leaves = createPart({
        Name = "Leaves",
        Size = Vector3.new(8, 8, 8),
        Position = basePosition + Vector3.new(0, 10, 0),
        Material = Enum.Material.Grass,
        Color = Color3.fromRGB(54, 135, 58),
    })
    leaves.Shape = Enum.PartType.Ball
    leaves.Parent = tree

    return tree
end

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

    local baseWalkSpeed = self._context.Config.Player.BaseWalkSpeed
    local baseJumpPower = self._context.Config.Player.BaseJumpPower
    local function hookCharacter(player)
        player.CharacterAdded:Connect(function(character)
            task.defer(function()
                local timeoutAt = os.clock() + 5
                repeat
                    rescueCharacterIfNeeded(character, baseWalkSpeed, baseJumpPower)
                    if os.clock() >= timeoutAt then
                        break
                    end
                    task.wait(0.4)
                until not character.Parent
            end)
        end)
    end

    for _, existingPlayer in ipairs(Players:GetPlayers()) do
        hookCharacter(existingPlayer)
        if existingPlayer.Character then
            task.defer(function()
                rescueCharacterIfNeeded(existingPlayer.Character, baseWalkSpeed, baseJumpPower)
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

    if #mapArt:GetChildren() > 0 then
        return
    end

    local baseGround = createPart({
        Name = "SpawnGround",
        Size = Vector3.new(320, 1, 260),
        Position = Vector3.new(0, 0, 0),
        Material = Enum.Material.Grass,
        Color = Color3.fromRGB(89, 168, 96),
    })
    baseGround.Parent = mapArt

    local roadMain = createPart({
        Name = "MainRoad",
        Size = Vector3.new(24, 0.4, 280),
        Position = Vector3.new(0, 0.25, 0),
        Material = Enum.Material.Asphalt,
        Color = Color3.fromRGB(58, 62, 70),
    })
    roadMain.Parent = mapArt

    local roadCross = createPart({
        Name = "CrossRoad",
        Size = Vector3.new(260, 0.4, 22),
        Position = Vector3.new(0, 0.26, 35),
        Material = Enum.Material.Asphalt,
        Color = Color3.fromRGB(58, 62, 70),
    })
    roadCross.Parent = mapArt

    local strip1 = createPart({
        Name = "RoadStripe1",
        Size = Vector3.new(1, 0.05, 260),
        Position = Vector3.new(0, 0.5, 0),
        Material = Enum.Material.Neon,
        Color = Color3.fromRGB(245, 215, 88),
    })
    strip1.Parent = mapArt

    local housePositions = {
        Vector3.new(-48, 0, -42),
        Vector3.new(48, 0, -42),
        Vector3.new(-80, 0, 78),
        Vector3.new(80, 0, 78),
    }
    local colors = {
        Color3.fromRGB(253, 236, 188),
        Color3.fromRGB(197, 226, 255),
        Color3.fromRGB(255, 208, 208),
        Color3.fromRGB(221, 246, 214),
    }

    for i, position in ipairs(housePositions) do
        local house = createSuburbiaHouse(position, colors[i])
        house.Parent = mapArt
    end

    local treePositions = {
        Vector3.new(-25, 0, -80),
        Vector3.new(22, 0, -88),
        Vector3.new(-106, 0, 30),
        Vector3.new(112, 0, 18),
        Vector3.new(-124, 0, -25),
        Vector3.new(125, 0, -32),
    }

    for _, position in ipairs(treePositions) do
        local tree = createTree(position)
        tree.Parent = mapArt
    end

    for i, region in ipairs(self._context.RegionCatalog) do
        local gateway = createPart({
            Name = region.Key .. "Gateway",
            Size = Vector3.new(26, 20, 2),
            Position = Vector3.new((i * REGION_SPACING) - 10, 10, 0),
            Material = Enum.Material.Neon,
            Color = (i == 1) and Color3.fromRGB(86, 224, 142) or Color3.fromRGB(109, 184, 255),
            CanCollide = false,
        })
        gateway.Transparency = 0.35
        gateway.Parent = mapArt

        local beam = createPart({
            Name = region.Key .. "Beacon",
            Size = Vector3.new(6, 46, 6),
            Position = Vector3.new((i * REGION_SPACING), 23, 0),
            Material = Enum.Material.Neon,
            Color = Color3.fromRGB(255, 236, 128),
            CanCollide = false,
        })
        beam.Transparency = 0.55
        beam.Parent = mapArt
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
            local baseOffset = i * REGION_SPACING
            for j = 1, DESTINATIONS_PER_REGION do
                local destination = createDestinationPart(region, j, baseOffset)
                destination.Parent = regionFolder
            end
        end
    end
end

function WorldService:GetDestinationsForRegion(regionKey)
    local regionFolder = self._destinationsFolder:FindFirstChild(regionKey)
    if not regionFolder then
        return {}
    end

    local destinations = {}
    for _, child in ipairs(regionFolder:GetChildren()) do
        if child:IsA("BasePart") then
            table.insert(destinations, child)
        end
    end

    return destinations
end

function WorldService:GetMapFolder()
    return self._mapFolder
end

function WorldService:GetMissionBoardPart()
    return self._missionBoard
end

function WorldService:GetDeliveryCounterPart()
    return self._deliveryCounter
end

return WorldService
