local Players = game:GetService("Players")

local EquipmentService = {}

local function findUpgradeById(upgrades, upgradeId)
    for _, upgrade in ipairs(upgrades) do
        if upgrade.Id == upgradeId then
            return upgrade
        end
    end
    return nil
end

function EquipmentService:Init(context)
    self._context = context

    local purchaseRemote = context.Services.RemoteService:GetRemote(context.Config.Remotes.RequestPurchaseUpgrade)
    purchaseRemote.OnServerInvoke = function(player, upgradeId)
        return self:PurchaseUpgrade(player, upgradeId)
    end

    Players.PlayerAdded:Connect(function(player)
        player.CharacterAdded:Connect(function()
            task.wait(0.2)
            self:ApplyMovementStats(player)
        end)
    end)
end

function EquipmentService:ApplyMovementStats(player)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data or not player.Character then
        return
    end

    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    local maxMultiplier = 1
    for upgradeId, owned in pairs(data.OwnedUpgrades) do
        if owned then
            local upgrade = findUpgradeById(self._context.UpgradeCatalog, upgradeId)
            if upgrade and upgrade.WalkSpeedMultiplier then
                maxMultiplier = math.max(maxMultiplier, upgrade.WalkSpeedMultiplier)
            end
        end
    end

    humanoid.WalkSpeed = self._context.Config.Player.BaseWalkSpeed * maxMultiplier
    humanoid.JumpPower = self._context.Config.Player.BaseJumpPower
end

function EquipmentService:PurchaseUpgrade(player, upgradeId)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return false, "Data not loaded yet."
    end

    local upgrade = findUpgradeById(self._context.UpgradeCatalog, upgradeId)
    if not upgrade then
        return false, "Unknown upgrade."
    end

    if data.OwnedUpgrades[upgrade.Id] then
        return false, "Already owned."
    end

    if data.Money < upgrade.Cost then
        return false, "Not enough money."
    end

    data.Money -= upgrade.Cost
    data.OwnedUpgrades[upgrade.Id] = true

    self._context.Services.TelemetryService:Increment("UpgradePurchases")

    self._context.Services.PlayerDataService:_emit(player)
    self:ApplyMovementStats(player)

    local notification = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
    if notification then
        notification:FireClient(player, "Purchased: " .. upgrade.DisplayName)
    end

    return true, "Purchased " .. upgrade.DisplayName
end

return EquipmentService
