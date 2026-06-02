local RegionService = {}

function RegionService:Init(context)
    self._context = context

    local setRegionRemote = context.Services.RemoteService:GetRemote(context.Config.Remotes.RequestSetDeliveryRegion)
    if setRegionRemote then
        setRegionRemote.OnServerInvoke = function(player, regionKey, purchaseIfLocked)
            return self:SetSelectedRegion(player, regionKey, purchaseIfLocked)
        end
    end
end

function RegionService:GetUnlockCost(region)
    if not region or region.RequiredReputation <= 0 then
        return 0
    end

    return math.floor((region.RequiredReputation * 1.1) + 60)
end

function RegionService:GetRegionByKey(regionKey)
    for _, region in ipairs(self._context.RegionCatalog) do
        if region.Key == regionKey then
            return region
        end
    end
    return nil
end

function RegionService:GetHighestUnlockedRegion(player)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return self._context.RegionCatalog[1]
    end

    local highest = self._context.RegionCatalog[1]
    for _, region in ipairs(self._context.RegionCatalog) do
        if data.UnlockedRegions[region.Key] then
            highest = region
        end
    end

    return highest
end

function RegionService:GetSelectedRegion(player)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return self._context.RegionCatalog[1]
    end

    if data.PreferredRegionKey and data.UnlockedRegions[data.PreferredRegionKey] then
        local selected = self:GetRegionByKey(data.PreferredRegionKey)
        if selected then
            return selected
        end
    end

    return self:GetHighestUnlockedRegion(player)
end

function RegionService:SetSelectedRegion(player, regionKey, purchaseIfLocked)
    if type(regionKey) ~= "string" or regionKey == "" then
        return false, "Invalid region selection."
    end

    local region = self:GetRegionByKey(regionKey)
    if not region then
        return false, "Unknown region."
    end

    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return false, "Player data unavailable."
    end

    if not data.UnlockedRegions[regionKey] then
        if not purchaseIfLocked then
            local unlockCost = self:GetUnlockCost(region)
            return false, string.format("Region locked. Unlock for $%d.", unlockCost)
        end

        local unlockCost = self:GetUnlockCost(region)
        if data.Money < unlockCost then
            return false, string.format("Need $%d to unlock %s.", unlockCost, region.DisplayName)
        end

        self._context.Services.PlayerDataService:AdjustMoney(player, -unlockCost)
        data.UnlockedRegions[regionKey] = true

        local unlockRemote = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.RegionUnlocked)
        if unlockRemote then
            unlockRemote:FireClient(player, region)
        end

        local notifyRemote = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
        if notifyRemote then
            notifyRemote:FireClient(player, string.format("Unlocked %s for $%d", region.DisplayName, unlockCost))
        end
    end

    local deliveryService = self._context.Services.DeliveryService
    if deliveryService and deliveryService:GetActiveDelivery(player) then
        return false, "Finish your active delivery before changing level."
    end

    self._context.Services.PlayerDataService:SetPreferredRegion(player, regionKey)
    return true, string.format("Dispatch level set to %s", region.DisplayName)
end

function RegionService:TryUnlockRegions(player)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return
    end

    local unlockRemote = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.RegionUnlocked)
    local notifyRemote = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)

    for _, region in ipairs(self._context.RegionCatalog) do
        if data.Reputation >= region.RequiredReputation and not data.UnlockedRegions[region.Key] then
            data.UnlockedRegions[region.Key] = true
            if unlockRemote then
                unlockRemote:FireClient(player, region)
            end
            if notifyRemote then
                notifyRemote:FireClient(player, "New region unlocked: " .. region.DisplayName)
            end
        end
    end

    self._context.Services.PlayerDataService:_emit(player)
end

return RegionService
