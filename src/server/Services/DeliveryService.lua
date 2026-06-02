local Players = game:GetService("Players")

local DeliveryService = {}
DeliveryService._activeDeliveries = {}
DeliveryService._lastAcceptAt = {}

local function createParcelTool(packageName)
    local tool = Instance.new("Tool")
    tool.Name = "Parcel: " .. packageName
    tool.RequiresHandle = true
    tool.CanBeDropped = false

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(1.2, 1.2, 1.2)
    handle.Material = Enum.Material.Cardboard
    handle.Color = Color3.fromRGB(168, 124, 84)
    handle.Parent = tool

    return tool
end

local function hasParcel(player)
    if not player.Character then
        return false
    end

    for _, child in ipairs(player.Character:GetChildren()) do
        if child:IsA("Tool") and string.find(child.Name, "Parcel:", 1, true) then
            return true
        end
    end

    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, child in ipairs(backpack:GetChildren()) do
            if child:IsA("Tool") and string.find(child.Name, "Parcel:", 1, true) then
                return true
            end
        end
    end

    return false
end

local function removeParcels(player)
    if player.Character then
        for _, child in ipairs(player.Character:GetChildren()) do
            if child:IsA("Tool") and string.find(child.Name, "Parcel:", 1, true) then
                child:Destroy()
            end
        end
    end

    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, child in ipairs(backpack:GetChildren()) do
            if child:IsA("Tool") and string.find(child.Name, "Parcel:", 1, true) then
                child:Destroy()
            end
        end
    end
end

function DeliveryService:Init(context)
    self._context = context

    local acceptRemote = context.Services.RemoteService:GetRemote(context.Config.Remotes.RequestAcceptDelivery)
    acceptRemote.OnServerInvoke = function(player)
        return self:AcceptDelivery(player)
    end

    Players.PlayerRemoving:Connect(function(player)
        self._activeDeliveries[player.UserId] = nil
        self._lastAcceptAt[player.UserId] = nil
    end)
end

function DeliveryService:Start()
    task.spawn(function()
        while true do
            task.wait(0.25)
            self:_pollDeliveries()
        end
    end)
end

function DeliveryService:_buildDeliveryForPlayer(player)
    local region = self._context.Services.RegionService:GetSelectedRegion(player)
    local destinations = self._context.Services.WorldService:GetDestinationsForRegion(region.Key)
    if #destinations == 0 then
        return nil, "No destinations are available."
    end

    local destination = destinations[math.random(1, #destinations)]
    local packageName = self._context.DeliveryCatalog[math.random(1, #self._context.DeliveryCatalog)]

    local regionScale = region.RewardMultiplier
    local rewardMoney = math.floor((40 + math.random(0, 25)) * regionScale)
    local rewardReputation = math.floor((10 + math.random(0, 6)) * regionScale)

    local timeLimit = math.max(
        self._context.Config.Delivery.MinTimeSeconds,
        self._context.Config.Delivery.BaseTimeSeconds - ((region.Id - 1) * 7)
    )

    return {
        playerUserId = player.UserId,
        region = region,
        packageName = packageName,
        destination = destination,
        rewardMoney = rewardMoney,
        rewardReputation = rewardReputation,
        deadline = os.clock() + timeLimit,
        createdAt = os.clock(),
    }
end

function DeliveryService:_emitDeliveryAssigned(player, delivery)
    local assigned = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.DeliveryAssigned)
    if assigned then
        assigned:FireClient(player, {
            packageName = delivery.packageName,
            regionName = delivery.region.DisplayName,
            destinationName = delivery.destination.Name,
            destinationPosition = delivery.destination.Position,
            rewardMoney = delivery.rewardMoney,
            rewardReputation = delivery.rewardReputation,
            deadline = delivery.deadline,
        })
    end
end

function DeliveryService:ApplyTimePenalty(player, penaltySeconds, reason)
    local delivery = self._activeDeliveries[player.UserId]
    if not delivery then
        return false
    end

    local now = os.clock()
    local hardFloor = now + 6
    delivery.deadline = math.max(hardFloor, delivery.deadline - penaltySeconds)

    self:_emitDeliveryAssigned(player, delivery)

    local notify = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
    if notify then
        notify:FireClient(player, reason or string.format("Delivery timer reduced by %ds!", penaltySeconds))
    end

    return true
end

function DeliveryService:AcceptDelivery(player)
    if not player then
        return false, "No player context."
    end

    local now = os.clock()
    local lastAccept = self._lastAcceptAt[player.UserId] or 0
    if now - lastAccept < self._context.Config.Delivery.AcceptCooldownSeconds then
        return false, "Give dispatch a moment to print your paperwork."
    end

    if self._activeDeliveries[player.UserId] then
        return false, "Finish your current delivery first."
    end

    local delivery, err = self:_buildDeliveryForPlayer(player)
    if not delivery then
        return false, err
    end

    self._lastAcceptAt[player.UserId] = now
    self._activeDeliveries[player.UserId] = delivery
    self._context.Services.TelemetryService:Increment("DeliveriesAccepted")

    local parcelTool = createParcelTool(delivery.packageName)
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        parcelTool.Parent = backpack
    else
        parcelTool.Parent = player
    end

    local customerName, customerLine = self._context.Services.NPCService:GetRandomCustomerLine()
    local notify = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
    if notify then
        notify:FireClient(player, string.format("%s says: %s", customerName, customerLine))
    end

    self:_emitDeliveryAssigned(player, delivery)

    local waypoint = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.WaypointUpdated)
    if waypoint then
        waypoint:FireClient(player, {
            enabled = true,
            worldPosition = delivery.destination.Position + Vector3.new(0, self._context.Config.Delivery.MarkerHeight, 0),
            label = string.format("Deliver %s", delivery.packageName),
        })
    end

    return true, "Delivery assigned: " .. delivery.packageName
end

function DeliveryService:_pollDeliveries()
    for _, player in ipairs(Players:GetPlayers()) do
        local delivery = self._activeDeliveries[player.UserId]
        if delivery then
            self:_checkDeliveryState(player, delivery)
        end
    end
end

function DeliveryService:_resolveDelivery(player, delivery, wasSuccess, failReason)
    self._activeDeliveries[player.UserId] = nil

    local dataService = self._context.Services.PlayerDataService
    local chaosService = self._context.Services.ChaosService

    if wasSuccess then
        self._context.Services.TelemetryService:Increment("DeliveriesSuccess")
        local data = dataService:Get(player)
        local comboCount = data and data.ComboCount or 0
        local comboMultiplier = math.clamp(
            self._context.Config.Economy.BaseComboMultiplier + (comboCount * self._context.Config.Economy.ComboStep),
            self._context.Config.Economy.BaseComboMultiplier,
            self._context.Config.Economy.MaxComboMultiplier
        )

        local chaosMultiplier = chaosService:GetRewardMultiplier()
        local squadMultiplier = self._context.Services.SquadService:GetSquadMultiplier(player)
        local totalMultiplier = comboMultiplier * chaosMultiplier * squadMultiplier
        local payout = math.floor(delivery.rewardMoney * totalMultiplier)
        local reputationGain = math.floor(delivery.rewardReputation * math.max(1, chaosMultiplier - 0.15))

        dataService:AdjustMoney(player, payout)
        dataService:AdjustReputation(player, reputationGain)
        dataService:SetCombo(player, comboCount + 1)
        dataService:MarkDelivery(player, true)

        self._context.Services.RegionService:TryUnlockRegions(player)

        chaosService:AddChaos(self._context.Config.Chaos.DeliverySuccessIncrease)

        local review = self._context.Services.NPCService:GetRandomReview()
        local resolved = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.DeliveryResolved)
        if resolved then
            resolved:FireClient(player, {
                success = true,
                packageName = delivery.packageName,
                payout = payout,
                reputationGain = reputationGain,
                comboMultiplier = comboMultiplier,
                chaosMultiplier = chaosMultiplier,
                squadMultiplier = squadMultiplier,
                review = review,
            })
        end
    else
        self._context.Services.TelemetryService:Increment("DeliveriesFailed")
        dataService:SetCombo(player, 0)
        dataService:MarkDelivery(player, false)
        chaosService:AddChaos(self._context.Config.Chaos.DeliveryFailIncrease)

        local resolved = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.DeliveryResolved)
        if resolved then
            resolved:FireClient(player, {
                success = false,
                packageName = delivery.packageName,
                reason = failReason or "Delivery failed.",
            })
        end
    end

    removeParcels(player)

    local waypoint = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.WaypointUpdated)
    if waypoint then
        waypoint:FireClient(player, {
            enabled = false,
        })
    end
end

function DeliveryService:_checkDeliveryState(player, delivery)
    if os.clock() > delivery.deadline then
        self:_resolveDelivery(player, delivery, false, "Delivery timed out.")
        return
    end

    if not player.Character then
        return
    end

    local hrp = player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return
    end

    local distance = (hrp.Position - delivery.destination.Position).Magnitude
    if distance <= self._context.Config.Delivery.DestinationReachDistance then
        if hasParcel(player) then
            self:_resolveDelivery(player, delivery, true)
        else
            self:_resolveDelivery(player, delivery, false, "Package missing at destination.")
        end
    end
end

function DeliveryService:GetActiveDelivery(player)
    return self._activeDeliveries[player.UserId]
end

function DeliveryService:ForceFailDelivery(player, reason)
    local delivery = self._activeDeliveries[player.UserId]
    if not delivery then
        return false
    end

    self:_resolveDelivery(player, delivery, false, reason or "Delivery failed.")
    return true
end

function DeliveryService:PlayerHasParcel(player)
    return hasParcel(player)
end

function DeliveryService:RemovePlayerParcels(player)
    removeParcels(player)
end

function DeliveryService:RestoreParcelForActiveDelivery(player)
    local delivery = self._activeDeliveries[player.UserId]
    if not delivery then
        return false
    end

    if hasParcel(player) then
        return true
    end

    local parcelTool = createParcelTool(delivery.packageName)
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        parcelTool.Parent = backpack
    else
        parcelTool.Parent = player
    end

    return true
end

return DeliveryService
