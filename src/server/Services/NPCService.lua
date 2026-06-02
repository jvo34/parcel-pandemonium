--[[
    NPCService
    - Provides dialogue helpers for DeliveryService
    - Spawns ambient pedestrians wandering the Suburbia streets
    - Pedestrians are purely cosmetic (no hit logic); they make the world feel alive
--]]

local RunService = game:GetService("RunService")
local Debris     = game:GetService("Debris")
local Workspace  = game:GetService("Workspace")

local NPCService = {}

local PED_COLORS = {
    Color3.fromRGB(255, 220, 180),
    Color3.fromRGB(200, 160, 120),
    Color3.fromRGB(140, 100, 70),
    Color3.fromRGB(240, 200, 160),
    Color3.fromRGB(100, 75, 55),
}
local SHIRT_COLORS = {
    Color3.fromRGB(255, 80,  80),
    Color3.fromRGB(60,  120, 220),
    Color3.fromRGB(60,  180, 80),
    Color3.fromRGB(220, 200, 60),
    Color3.fromRGB(160, 60,  200),
    Color3.fromRGB(255, 140, 40),
    Color3.fromRGB(255, 255, 255),
    Color3.fromRGB(40,  40,  40),
}

local PEDESTRIAN_ROUTES = {
    -- { startX, startZ, endX, endZ } (walk along sidewalks)
    { -20, -118, 460, -118 },   -- along Oak Ave north sidewalk
    { 460,  118, -20,  118 },   -- along Maple Drive south sidewalk
    { -20,   -8, 460,   -8 },   -- along Main Street north sidewalk
    {  83, -135,  83,  135 },   -- First St
    { 178, -135, 178,  135 },   -- Second St
    { 273, -135, 273,  135 },   -- Third St
    { 368, -135, 368,  135 },   -- Fourth St
}

local DIALOGUE_SNIPPETS = {
    "Did you hear about the HOA meeting?",
    "My Amazon order still hasn't arrived.",
    "The squirrels are getting bolder.",
    "I saw that drone again.",
    "Free wi-fi at the gas station now!",
    "Someone left a flamingo on my lawn.",
    "The new donut place is amazing.",
    "Traffic on Main St is terrible.",
    "My fence is DEFINITELY on MY side.",
    "I told Jerry to mow his lawn.",
}

local function makePart(props)
    local part = Instance.new("Part")
    part.Name          = props.Name or "Part"
    part.Size          = props.Size
    part.Position      = props.Position or Vector3.new(0, 0, 0)
    part.Anchored      = true
    part.Material      = props.Material or Enum.Material.SmoothPlastic
    part.Color         = props.Color or Color3.fromRGB(200, 200, 200)
    part.CanCollide    = props.CanCollide ~= false
    part.TopSurface    = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    return part
end

local function weld(a, b)
    local w = Instance.new("WeldConstraint")
    w.Part0 = a; w.Part1 = b; w.Parent = a
end

local function buildPedestrian(folder)
    local skinColor  = PED_COLORS [math.random(1, #PED_COLORS)]
    local shirtColor = SHIRT_COLORS[math.random(1, #SHIRT_COLORS)]
    local pantsColor = SHIRT_COLORS[math.random(1, #SHIRT_COLORS)]

    local model = Instance.new("Model")
    model.Name = "Pedestrian"

    -- Torso
    local torso = makePart({ Name="Torso", Size=Vector3.new(2, 2.5, 1.2),
        Color=shirtColor, Material=Enum.Material.SmoothPlastic })
    torso.Parent = model
    model.PrimaryPart = torso

    -- Head
    local head = makePart({ Name="Head", Size=Vector3.new(1.8, 1.8, 1.8),
        Color=skinColor, Material=Enum.Material.SmoothPlastic })
    head.Position = torso.Position + Vector3.new(0, 2.2, 0)
    head.Parent = model
    weld(torso, head)

    -- Arms
    for _, side in ipairs({ -1.6, 1.6 }) do
        local arm = makePart({ Name="Arm", Size=Vector3.new(0.8, 2.2, 0.9),
            Color=skinColor })
        arm.Position = torso.Position + Vector3.new(side, 0, 0)
        arm.Parent = model
        weld(torso, arm)
    end

    -- Legs
    for _, side in ipairs({ -0.55, 0.55 }) do
        local leg = makePart({ Name="Leg", Size=Vector3.new(0.9, 2.2, 0.9),
            Color=pantsColor })
        leg.Position = torso.Position + Vector3.new(side, -2.4, 0)
        leg.Parent = model
        weld(torso, leg)
    end

    -- Occasional dialogue bubble (random chance)
    if math.random() < 0.4 then
        local bg = Instance.new("BillboardGui")
        bg.Size        = UDim2.fromOffset(180, 36)
        bg.StudsOffset = Vector3.new(0, 3.5, 0)
        bg.AlwaysOnTop = false
        bg.Parent      = head
        local t = Instance.new("TextLabel")
        t.BackgroundTransparency = 0.15
        t.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        t.Size = UDim2.fromScale(1, 1)
        t.Font = Enum.Font.Gotham
        t.TextSize = 11
        t.TextColor3 = Color3.fromRGB(40, 40, 40)
        t.Text = DIALOGUE_SNIPPETS[math.random(1, #DIALOGUE_SNIPPETS)]
        t.Parent = bg
        local uic = Instance.new("UICorner")
        uic.CornerRadius = UDim.new(0, 6)
        uic.Parent = t
    end

    model.Parent = folder
    return model
end

function NPCService:Init(context)
    self._context = context
end

function NPCService:Start()
    -- Give WorldService time to build the map first
    task.delay(2, function()
        self:_spawnAmbientPedestrians()
    end)
end

function NPCService:_spawnAmbientPedestrians()
    local mapFolder = self._context.Services.WorldService:GetMapFolder()
    if not mapFolder then return end

    local pedFolder = mapFolder:FindFirstChild("Pedestrians")
    if not pedFolder then
        pedFolder = Instance.new("Folder")
        pedFolder.Name = "Pedestrians"
        pedFolder.Parent = mapFolder
    end

    -- Spawn ~20 pedestrians across routes
    for i = 1, 20 do
        local route = PEDESTRIAN_ROUTES[((i - 1) % #PEDESTRIAN_ROUTES) + 1]
        local t     = math.random()  -- 0-1 starting position along route
        local startX = route[1] + (route[3] - route[1]) * t
        local startZ = route[2] + (route[4] - route[2]) * t

        local model = buildPedestrian(pedFolder)
        model.PrimaryPart.Position = Vector3.new(startX, 4, startZ)

        local speed     = math.random(5, 10)
        local progress  = t  -- normalized 0-1 along route
        local direction = 1

        task.spawn(function()
            while model.Parent do
                task.wait(0.05)
                if not model.PrimaryPart then break end

                progress = progress + (speed * 0.05 / (
                    Vector3.new(route[3] - route[1], 0, route[4] - route[2]).Magnitude + 0.001
                )) * direction

                if progress >= 1 then progress = 1; direction = -1
                elseif progress <= 0 then progress = 0; direction = 1 end

                local nx = route[1] + (route[3] - route[1]) * progress
                local nz = route[2] + (route[4] - route[2]) * progress
                local newPos = Vector3.new(nx, 4, nz)
                local lookDir = (newPos - model.PrimaryPart.Position)
                if lookDir.Magnitude > 0.01 then
                    model.PrimaryPart.CFrame = CFrame.new(newPos, newPos + lookDir.Unit)
                else
                    model.PrimaryPart.CFrame = CFrame.new(newPos)
                end

                -- Propagate to welded children
                for _, child in ipairs(model:GetDescendants()) do
                    if child:IsA("BasePart") and child ~= model.PrimaryPart then
                        -- WeldConstraints handle it automatically
                    end
                end
            end
        end)
    end
end

function NPCService:GetRandomCustomerLine()
    local customers = self._context.NPCDialogue.Customers
    local customer  = customers[math.random(1, #customers)]
    local line      = customer.Lines[math.random(1, #customer.Lines)]
    return customer.Name, line
end

function NPCService:GetRandomReview()
    local reviews = self._context.NPCDialogue.Reviews
    return reviews[math.random(1, #reviews)]
end

return NPCService
