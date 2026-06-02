local Debris = game:GetService("Debris")

local VehicleService = {}
VehicleService._lastSpawnAt = {}

local function buildVan(modelName, color)
    local model = Instance.new("Model")
    model.Name = modelName

    local base = Instance.new("Part")
    base.Name = "Base"
    base.Size = Vector3.new(9, 2, 13)
    base.Material = Enum.Material.SmoothPlastic
    base.Color = color
    base.TopSurface = Enum.SurfaceType.Smooth
    base.BottomSurface = Enum.SurfaceType.Smooth
    base.Anchored = false
    base.Parent = model

    local seat = Instance.new("VehicleSeat")
    seat.Name = "DriverSeat"
    seat.Size = Vector3.new(2, 1, 2)
    seat.Position = base.Position + Vector3.new(0, 1.5, -2)
    seat.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = base
    weld.Part1 = seat
    weld.Parent = base

    local primary = base
    model.PrimaryPart = primary

    for i = 1, 4 do
        local wheel = Instance.new("Part")
        wheel.Name = "Wheel" .. i
        wheel.Shape = Enum.PartType.Cylinder
        wheel.Size = Vector3.new(2, 2, 2)
        wheel.Material = Enum.Material.Rubber
        wheel.Color = Color3.fromRGB(40, 40, 40)
        wheel.Orientation = Vector3.new(0, 0, 90)
        wheel.Parent = model

        local x = (i <= 2) and -3.5 or 3.5
        local z = (i % 2 == 0) and -5 or 5
        wheel.Position = base.Position + Vector3.new(x, -1.4, z)

        local wheelWeld = Instance.new("WeldConstraint")
        wheelWeld.Part0 = base
        wheelWeld.Part1 = wheel
        wheelWeld.Parent = base
    end

    return model, seat
end

function VehicleService:Init(context)
    self._context = context

    local requestSpawn = context.Services.RemoteService:GetRemote(context.Config.Remotes.RequestSpawnVehicle)
    requestSpawn.OnServerInvoke = function(player)
        return self:SpawnVehicle(player)
    end
end

function VehicleService:SpawnVehicle(player)
    local now = os.clock()
    local last = self._lastSpawnAt[player.UserId] or 0
    if now - last < self._context.Config.Vehicles.SpawnCooldownSeconds then
        return false, "Vehicle bay cooldown active."
    end

    local worldFolder = self._context.Services.WorldService:GetMapFolder()
    if not worldFolder then
        return false, "World not ready."
    end

    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return false, "Player data unavailable."
    end

    local speed = self._context.Config.Vehicles.BaseMaxSpeed
    local modelName = "YeetEx Van"
    local color = Color3.fromRGB(74, 145, 255)

    if data.OwnedUpgrades.HoverVan then
        speed = self._context.Config.Vehicles.HoverMaxSpeed
        modelName = "YeetEx Hover Van"
        color = Color3.fromRGB(98, 255, 220)
    elseif data.OwnedUpgrades.TurboVan then
        speed = self._context.Config.Vehicles.TurboMaxSpeed
        modelName = "YeetEx Turbo Van"
        color = Color3.fromRGB(255, 171, 79)
    end

    local character = player.Character
    if not character then
        return false, "Character not available."
    end

    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return false, "Character root missing."
    end

    local model, seat = buildVan(modelName, color)
    model.Parent = worldFolder
    model:PivotTo(hrp.CFrame * CFrame.new(0, 0, -20))

    seat.MaxSpeed = speed
    seat.Torque = 65000
    seat.TurnSpeed = 2.25

    Debris:AddItem(model, self._context.Config.Vehicles.LifetimeSeconds)
    self._lastSpawnAt[player.UserId] = now

    local notify = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
    if notify then
        notify:FireClient(player, modelName .. " deployed.")
    end

    local spawned = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.VehicleSpawned)
    if spawned then
        spawned:FireClient(player, {
            modelName = modelName,
            maxSpeed = speed,
        })
    end

    self._context.Services.TelemetryService:Increment("VehicleSpawns")

    return true, modelName .. " ready"
end

return VehicleService
