local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local PlayerDataService = {}
PlayerDataService._profiles = {}
PlayerDataService._store = DataStoreService:GetDataStore("ParcelPandemoniumPlayerData_v1")

local function deepCopy(source)
    local copy = {}
    for key, value in pairs(source) do
        if type(value) == "table" then
            copy[key] = deepCopy(value)
        else
            copy[key] = value
        end
    end
    return copy
end

function PlayerDataService:_defaultProfile()
    return {
        Money = self._context.Config.Economy.StartingMoney,
        Reputation = self._context.Config.Economy.StartingReputation,
        ComboCount = 0,
        OwnedUpgrades = {},
        OwnedCosmetics = {},
        EquippedCosmetics = {},
        SquadMode = false,
        PreferredRegionKey = "Suburbia",
        UnlockedRegions = {
            Suburbia = true,
        },
        Stats = {
            DeliveriesCompleted = 0,
            DeliveriesFailed = 0,
        },
    }
end

function PlayerDataService:_key(player)
    return "player_" .. player.UserId
end

function PlayerDataService:_emit(player)
    local remote = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.PlayerDataUpdated)
    if remote then
        remote:FireClient(player, deepCopy(self._profiles[player.UserId]))
    end
end

function PlayerDataService:_load(player)
    local profile = self:_defaultProfile()
    local ok, stored = pcall(function()
        return self._store:GetAsync(self:_key(player))
    end)

    if ok and type(stored) == "table" then
        for key, value in pairs(stored) do
            profile[key] = value
        end
    end

    self._profiles[player.UserId] = profile
    self:_emit(player)
end

function PlayerDataService:_save(player)
    local profile = self._profiles[player.UserId]
    if not profile then
        return
    end

    pcall(function()
        self._store:SetAsync(self:_key(player), profile)
    end)
end

function PlayerDataService:Init(context)
    self._context = context

    Players.PlayerAdded:Connect(function(player)
        self:_load(player)
    end)

    Players.PlayerRemoving:Connect(function(player)
        self:_save(player)
        self._profiles[player.UserId] = nil
    end)

    game:BindToClose(function()
        for _, player in ipairs(Players:GetPlayers()) do
            self:_save(player)
        end
    end)
end

function PlayerDataService:Get(player)
    return self._profiles[player.UserId]
end

function PlayerDataService:AdjustMoney(player, amount)
    local profile = self:Get(player)
    if not profile then
        return
    end
    profile.Money += amount
    self:_emit(player)
end

function PlayerDataService:AdjustReputation(player, amount)
    local profile = self:Get(player)
    if not profile then
        return
    end
    profile.Reputation += amount
    self:_emit(player)
end

function PlayerDataService:SetCombo(player, comboCount)
    local profile = self:Get(player)
    if not profile then
        return
    end
    profile.ComboCount = comboCount
    self:_emit(player)
end

function PlayerDataService:MarkDelivery(player, wasSuccess)
    local profile = self:Get(player)
    if not profile then
        return
    end

    if wasSuccess then
        profile.Stats.DeliveriesCompleted += 1
    else
        profile.Stats.DeliveriesFailed += 1
    end

    self:_emit(player)
end

function PlayerDataService:SetPreferredRegion(player, regionKey)
    local profile = self:Get(player)
    if not profile then
        return
    end

    profile.PreferredRegionKey = regionKey
    self:_emit(player)
end

return PlayerDataService
