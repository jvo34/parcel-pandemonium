local CosmeticService = {}

local function findCosmetic(catalog, cosmeticId)
    for _, item in ipairs(catalog) do
        if item.Id == cosmeticId then
            return item
        end
    end
    return nil
end

function CosmeticService:Init(context)
    self._context = context

    local purchaseRemote = context.Services.RemoteService:GetRemote(context.Config.Remotes.RequestPurchaseCosmetic)
    purchaseRemote.OnServerInvoke = function(player, cosmeticId)
        return self:PurchaseCosmetic(player, cosmeticId)
    end

    local equipRemote = context.Services.RemoteService:GetRemote(context.Config.Remotes.RequestEquipCosmetic)
    equipRemote.OnServerInvoke = function(player, cosmeticId)
        return self:EquipCosmetic(player, cosmeticId)
    end
end

function CosmeticService:PurchaseCosmetic(player, cosmeticId)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return false, "Data not loaded."
    end

    local cosmetic = findCosmetic(self._context.CosmeticCatalog, cosmeticId)
    if not cosmetic then
        return false, "Unknown cosmetic."
    end

    if data.OwnedCosmetics[cosmetic.Id] then
        return false, "Cosmetic already owned."
    end

    if data.Money < cosmetic.Cost then
        return false, "Not enough money for cosmetic."
    end

    data.Money -= cosmetic.Cost
    data.OwnedCosmetics[cosmetic.Id] = true

    self._context.Services.PlayerDataService:_emit(player)
    self._context.Services.TelemetryService:Increment("CosmeticPurchases")

    return true, "Purchased cosmetic: " .. cosmetic.DisplayName
end

function CosmeticService:EquipCosmetic(player, cosmeticId)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return false, "Data not loaded."
    end

    local cosmetic = findCosmetic(self._context.CosmeticCatalog, cosmeticId)
    if not cosmetic then
        return false, "Unknown cosmetic."
    end

    if not data.OwnedCosmetics[cosmetic.Id] then
        return false, "Buy this cosmetic first."
    end

    data.EquippedCosmetics[cosmetic.Type] = cosmetic.Id
    self._context.Services.PlayerDataService:_emit(player)

    return true, "Equipped: " .. cosmetic.DisplayName
end

return CosmeticService
