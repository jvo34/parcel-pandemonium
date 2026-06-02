local Players = game:GetService("Players")

local SquadService = {}
SquadService._squadPlayers = {}

local function getRoot(player)
    local character = player.Character
    if not character then
        return nil
    end
    return character:FindFirstChild("HumanoidRootPart")
end

function SquadService:Init(context)
    self._context = context

    local toggleRemote = context.Services.RemoteService:GetRemote(context.Config.Remotes.RequestToggleSquadMode)
    toggleRemote.OnServerInvoke = function(player)
        return self:ToggleSquadMode(player)
    end

    Players.PlayerRemoving:Connect(function(player)
        self._squadPlayers[player.UserId] = nil
    end)
end

function SquadService:ToggleSquadMode(player)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data then
        return false, "Data not loaded."
    end

    data.SquadMode = not data.SquadMode
    self._squadPlayers[player.UserId] = data.SquadMode and true or nil
    self._context.Services.PlayerDataService:_emit(player)

    local statusRemote = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.SquadStatusUpdated)
    if statusRemote then
        statusRemote:FireClient(player, {
            enabled = data.SquadMode,
        })
    end

    return true, data.SquadMode and "Squad Mode enabled" or "Squad Mode disabled"
end

function SquadService:GetSquadMultiplier(player)
    local data = self._context.Services.PlayerDataService:Get(player)
    if not data or not data.SquadMode then
        return 1
    end

    local root = getRoot(player)
    if not root then
        return 1
    end

    local nearbyCount = 0
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player then
            local otherData = self._context.Services.PlayerDataService:Get(other)
            if otherData and otherData.SquadMode then
                local otherRoot = getRoot(other)
                if otherRoot then
                    local distance = (root.Position - otherRoot.Position).Magnitude
                    if distance <= self._context.Config.Squads.NearbyDistance then
                        nearbyCount += 1
                    end
                end
            end
        end
    end

    if nearbyCount <= 0 then
        return 1
    end

    local bonus = self._context.Config.Squads.BaseBonus + ((nearbyCount - 1) * self._context.Config.Squads.AdditionalMemberBonus)
    return math.min(bonus, self._context.Config.Economy.MaxSquadMultiplier)
end

return SquadService
