local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HazardService = {}
HazardService._activeChasers = 0
HazardService._activeParcelDrops = {}

local MAX_ACTIVE_CHASERS = 20
local CHASER_LIFETIME = 12
local SQUIRREL_RECOVER_WINDOW = 10

local CHASER_STATS = {
    Dog = {
        Color = Color3.fromRGB(143, 101, 64),
        Speed = 38,
        SpeedVariance = 6,
        SlowAmount = 4,
        SlowDuration = 2,
    },
    Squirrel = {
        Color = Color3.fromRGB(116, 73, 42),
        Speed = 44,
        SlowAmount = 5,
        SlowDuration = 2.5,
        TimerPenaltySeconds = 10,
    },
    Penguin = {
        Color = Color3.fromRGB(56, 61, 69),
        Speed = 34,
        ChargeSpeed = 84,
        SlowAmount = 6,
        SlowDuration = 3,
        TelegraphSeconds = 0.8,
        ChargeSeconds = 0.9,
    },
    Goose = {
        Color = Color3.fromRGB(240, 245, 255),
        Speed = 42,
        SlowAmount = 5,
        SlowDuration = 2,
    },
}

local function getHumanoid(player)
    if not player.Character then
        return nil
    end
    return player.Character:FindFirstChildOfClass("Humanoid")
end

function HazardService:Init(context)
    self._context = context
    self._hazardFolder = Workspace:FindFirstChild("Hazards")
    if not self._hazardFolder then
        self._hazardFolder = Instance.new("Folder")
        self._hazardFolder.Name = "Hazards"
        self._hazardFolder.Parent = Workspace
    end

    self._activeParcelDrops = {}
end

local function getRoot(player)
    if not player.Character then
        return nil
    end
    return player.Character:FindFirstChild("HumanoidRootPart")
end

function HazardService:_spawnChaser(chaserType, targetPlayer)
    if self._activeChasers >= MAX_ACTIVE_CHASERS then
        return
    end

    local stats = CHASER_STATS[chaserType]
    if not stats then
        return
    end

    local root = getRoot(targetPlayer)
    if not root then
        return
    end

    self._activeChasers += 1

    local model = Instance.new("Model")
    model.Name = chaserType .. "Hazard"
    model.Parent = self._hazardFolder

    local body = Instance.new("Part")
    body.Name = "Body"
    body.Size = Vector3.new(2.2, 1.4, 3)
    body.Material = Enum.Material.SmoothPlastic
    body.Color = stats.Color
    body.TopSurface = Enum.SurfaceType.Smooth
    body.BottomSurface = Enum.SurfaceType.Smooth
    body.CanCollide = false
    body.Anchored = true
    body.Position = root.Position + Vector3.new(math.random(-16, 16), 2, math.random(-16, 16))
    body.Parent = model

    local head = Instance.new("Part")
    head.Name = "Head"
    head.Size = Vector3.new(1.4, 1.2, 1.4)
    head.Material = Enum.Material.SmoothPlastic
    head.Color = Color3.fromRGB(245, 245, 245)
    head.CanCollide = false
    head.Anchored = true
    head.Position = body.Position + Vector3.new(0, 0.9, -1.1)
    head.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = body
    weld.Part1 = head
    weld.Parent = body

    model.PrimaryPart = body

    local hitDebounce = {}
    local dodgeAwarded = {}
    local chargeState = {
        TelegraphEnd = 0,
        ChargeEnd = 0,
        NextChargeAt = os.clock() + (math.random(12, 30) / 10),
        Cycle = 0,
    }
    local speedOffset = math.random(-math.floor(stats.SpeedVariance or 0), math.floor(stats.SpeedVariance or 0))
    local flankSign = (math.random() < 0.5) and -1 or 1
    local flankDistance = math.random(8, 14)

    local alive = true
    local heartbeatConnection
    heartbeatConnection = RunService.Heartbeat:Connect(function(dt)
        if not alive or not model.Parent then
            return
        end

        local targetRoot = getRoot(targetPlayer)
        if not targetRoot or not body.Parent then
            return
        end

        local delta = targetRoot.Position - body.Position
        local distance = delta.Magnitude
        if distance < 2 then
            return
        end

        local now = os.clock()
        local speed = math.max(6, stats.Speed + speedOffset)

        if chaserType == "Penguin" then
            if now >= chargeState.NextChargeAt and now >= chargeState.ChargeEnd and now >= chargeState.TelegraphEnd then
                chargeState.TelegraphEnd = now + stats.TelegraphSeconds
                chargeState.ChargeEnd = chargeState.TelegraphEnd + stats.ChargeSeconds
                chargeState.NextChargeAt = chargeState.ChargeEnd + (math.random(16, 30) / 10)
                chargeState.Cycle += 1
                dodgeAwarded = {}
            end

            if now < chargeState.TelegraphEnd then
                speed = 8
                body.Color = Color3.fromRGB(255, 214, 94)
                head.Color = Color3.fromRGB(255, 227, 138)
            elseif now < chargeState.ChargeEnd then
                speed = stats.ChargeSpeed
                body.Color = Color3.fromRGB(120, 209, 255)
                head.Color = Color3.fromRGB(184, 236, 255)
            else
                body.Color = stats.Color
                head.Color = Color3.fromRGB(245, 245, 245)
            end
        end

        local targetPosition = targetRoot.Position
        if chaserType == "Dog" then
            local deliveryService = self._context.Services.DeliveryService
            local activeDelivery = deliveryService and deliveryService:GetActiveDelivery(targetPlayer)
            if activeDelivery and activeDelivery.destination then
                local routeVector = activeDelivery.destination.Position - targetRoot.Position
                if routeVector.Magnitude > 1 then
                    local routeDir = routeVector.Unit
                    local lateral = routeDir:Cross(Vector3.new(0, 1, 0))
                    if lateral.Magnitude < 0.1 then
                        lateral = targetRoot.CFrame.RightVector
                    end
                    targetPosition = targetRoot.Position + (lateral.Unit * flankDistance * flankSign) + (routeDir * 5)
                end
            end
        end

        local steering = targetPosition - body.Position
        if steering.Magnitude < 1 then
            return
        end

        local direction = steering.Unit
        local step = math.min(steering.Magnitude, speed * dt)
        local newPosition = body.Position + (direction * step)
        local newCFrame = CFrame.new(newPosition, newPosition + direction)
        body.CFrame = newCFrame
        head.CFrame = newCFrame * CFrame.new(0, 0.9, -1.1)

        for _, player in ipairs(Players:GetPlayers()) do
            local victimRoot = getRoot(player)
            local victimHumanoid = getHumanoid(player)
            if victimRoot and victimHumanoid then
                local hitDistance = (victimRoot.Position - newPosition).Magnitude

                if chaserType == "Penguin"
                    and now >= chargeState.TelegraphEnd
                    and now < chargeState.ChargeEnd
                    and hitDistance > 4
                    and hitDistance <= 8
                    and not dodgeAwarded[player.UserId]
                then
                    dodgeAwarded[player.UserId] = true
                    self._context.Services.PlayerDataService:AdjustMoney(player, 8)
                    self._context.Services.PlayerDataService:AdjustReputation(player, 2)
                    local notify = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
                    if notify then
                        notify:FireClient(player, "Clean dodge! +$8 and +2 reputation.")
                    end
                end

                if hitDistance <= 4 and not hitDebounce[player.UserId] then
                    hitDebounce[player.UserId] = true
                    victimRoot.AssemblyLinearVelocity = (victimRoot.Position - newPosition).Unit * 45 + Vector3.new(0, 20, 0)
                    victimHumanoid.WalkSpeed = math.max(8, victimHumanoid.WalkSpeed - stats.SlowAmount)

                    if chaserType == "Squirrel" then
                        self._context.Services.DeliveryService:ApplyTimePenalty(
                            player,
                            stats.TimerPenaltySeconds,
                            string.format("Squirrel theft! Dispatch timer reduced by %ds.", stats.TimerPenaltySeconds)
                        )
                        self:_startSquirrelParcelDrop(player)
                    end

                    task.delay(stats.SlowDuration, function()
                        if victimHumanoid.Parent then
                            self._context.Services.EquipmentService:ApplyMovementStats(player)
                        end
                        hitDebounce[player.UserId] = nil
                    end)
                end
            end
        end
    end)

    task.delay(CHASER_LIFETIME, function()
        alive = false
        if heartbeatConnection then
            heartbeatConnection:Disconnect()
        end
        if model.Parent then
            model:Destroy()
        end
        self._activeChasers = math.max(0, self._activeChasers - 1)
    end)
end

function HazardService:_clearParcelDrop(userId)
    local drop = self._activeParcelDrops[userId]
    if not drop then
        return
    end

    self._activeParcelDrops[userId] = nil
    if drop.promptConnection then
        drop.promptConnection:Disconnect()
    end
    if drop.part and drop.part.Parent then
        drop.part:Destroy()
    end
end

function HazardService:_startSquirrelParcelDrop(player)
    local deliveryService = self._context.Services.DeliveryService
    local activeDelivery = deliveryService:GetActiveDelivery(player)
    if not activeDelivery then
        return
    end

    if self._activeParcelDrops[player.UserId] then
        return
    end

    if not deliveryService:PlayerHasParcel(player) then
        return
    end

    local root = getRoot(player)
    if not root then
        return
    end

    deliveryService:RemovePlayerParcels(player)

    local parcel = Instance.new("Part")
    parcel.Name = "DroppedParcel_" .. tostring(player.UserId)
    parcel.Size = Vector3.new(1.5, 1.5, 1.5)
    parcel.Anchored = true
    parcel.CanCollide = false
    parcel.Material = Enum.Material.Cardboard
    parcel.Color = Color3.fromRGB(171, 126, 88)
    parcel.Position = root.Position + Vector3.new(math.random(-5, 5), 2, math.random(-5, 5))
    parcel.Parent = self._hazardFolder

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Recover Parcel"
    prompt.ObjectText = "Dropped Package"
    prompt.RequiresLineOfSight = false
    prompt.HoldDuration = 0.25
    prompt.MaxActivationDistance = 10
    prompt.Parent = parcel

    local notify = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
    if notify then
        notify:FireClient(player, "Squirrel stole your parcel. Recover it within 10 seconds!")
    end

    local drop = {
        part = parcel,
        expiresAt = os.clock() + SQUIRREL_RECOVER_WINDOW,
    }
    self._activeParcelDrops[player.UserId] = drop

    drop.promptConnection = prompt.Triggered:Connect(function(triggerPlayer)
        if triggerPlayer ~= player then
            return
        end

        if os.clock() > drop.expiresAt then
            return
        end

        local recovered = deliveryService:RestoreParcelForActiveDelivery(player)
        if recovered and notify then
            notify:FireClient(player, "Parcel recovered. Continue delivery!")
        end
        self:_clearParcelDrop(player.UserId)
    end)

    task.delay(SQUIRREL_RECOVER_WINDOW, function()
        if not self._activeParcelDrops[player.UserId] then
            return
        end

        self:_clearParcelDrop(player.UserId)
        local stillActive = deliveryService:GetActiveDelivery(player)
        if stillActive then
            deliveryService:ForceFailDelivery(player, "Squirrels escaped with the parcel.")
        end
    end)
end

function HazardService:_spawnDogPack(player)
    local packCount = math.random(2, 3)
    for _ = 1, packCount do
        self:_spawnChaser("Dog", player)
    end
end

function HazardService:Start()
    task.spawn(function()
        while true do
            task.wait(20)
            for _, player in ipairs(Players:GetPlayers()) do
                self:PulseRegionHazard(player)
            end
        end
    end)
end

function HazardService:PulseRegionHazard(player)
    local region = self._context.Services.RegionService:GetHighestUnlockedRegion(player)
    if not region then
        return
    end

    local notification = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)

    if region.Key == "PineRidgeForest" then
        if math.random() < 0.55 then
            self:_spawnChaser("Squirrel", player)
        else
            local humanoid = getHumanoid(player)
            if humanoid then
                local original = humanoid.WalkSpeed
                humanoid.WalkSpeed = math.max(10, original - 4)
                task.delay(4, function()
                    if humanoid.Parent then
                        self._context.Services.EquipmentService:ApplyMovementStats(player)
                    end
                end)
            end
        end
        if notification then
            notification:FireClient(player, "Forest chaos: squirrel raider or mud patch!")
        end
    elseif region.Key == "RockyMountains" then
        local boulder = Instance.new("Part")
        boulder.Shape = Enum.PartType.Ball
        boulder.Size = Vector3.new(8, 8, 8)
        boulder.Color = Color3.fromRGB(89, 89, 89)
        boulder.Material = Enum.Material.Slate
        boulder.Anchored = false
        boulder.Position = Vector3.new(math.random(750, 950), 40, math.random(-40, 40))
        boulder.Parent = self._hazardFolder
        Debris:AddItem(boulder, 8)
        if notification then
            notification:FireClient(player, "Rockslide warning: falling boulder!")
        end
    elseif region.Key == "Suburbia" then
        self:_spawnDogPack(player)
        if notification then
            notification:FireClient(player, "Dog pack released! Protect the parcel.")
        end
    elseif region.Key == "DustDevilDesert" then
        if notification then
            notification:FireClient(player, "Tumbleweeds rolling across the road.")
        end
    elseif region.Key == "MetroMadnessCity" then
        if notification then
            notification:FireClient(player, "Construction detour. Route compromised.")
        end
    elseif region.Key == "Antarctica" then
        self:_spawnChaser("Penguin", player)
        if notification then
            notification:FireClient(player, "Penguin is telegraphing a slide-charge. Watch for yellow cue.")
        end
    else
        self:_spawnChaser((math.random() < 0.5) and "Dog" or "Goose", player)
        if notification then
            notification:FireClient(player, "Chaos Dimension hazard surge detected.")
        end
    end
end

function HazardService:HandleChaosEvent(event)
    local notification = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
    if notification then
        notification:FireAllClients(string.format("Chaos Event: %s - %s", event.DisplayName, event.Description))
    end

    if event.Id == "UFOAbduction" then
        for _, player in ipairs(Players:GetPlayers()) do
            local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                hrp.AssemblyLinearVelocity = Vector3.new(0, 85, 0)
            end
        end
    elseif event.Id == "RunawayCarts" then
        for i = 1, 5 do
            local cart = Instance.new("Part")
            cart.Size = Vector3.new(4, 3, 2)
            cart.Material = Enum.Material.Metal
            cart.Color = Color3.fromRGB(165, 165, 165)
            cart.Anchored = false
            cart.Position = Vector3.new(math.random(-40, 60), 6, math.random(-40, 60))
            cart.Parent = self._hazardFolder
            cart.AssemblyLinearVelocity = Vector3.new(math.random(-40, 40), 0, math.random(-40, 40))
            Debris:AddItem(cart, 10)
        end
    elseif event.Id == "GooseInvasion" then
        for _, player in ipairs(Players:GetPlayers()) do
            self:_spawnChaser("Goose", player)
        end
    end
end

return HazardService
