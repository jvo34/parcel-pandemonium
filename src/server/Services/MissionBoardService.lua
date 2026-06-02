local MissionBoardService = {}

function MissionBoardService:Init(context)
    self._context = context
end

function MissionBoardService:Start()
    local boardPart = self._context.Services.WorldService:GetMissionBoardPart()
    if not boardPart then
        return
    end

    local prompt = boardPart:FindFirstChildOfClass("ProximityPrompt")
    if not prompt then
        prompt = Instance.new("ProximityPrompt")
        prompt.Name = "AcceptDeliveryPrompt"
        prompt.ActionText = "Accept Delivery"
        prompt.ObjectText = "YeetEx Mission Board"
        prompt.RequiresLineOfSight = false
        prompt.MaxActivationDistance = 12
        prompt.HoldDuration = 0.2
        prompt.Parent = boardPart
    end

    prompt.Triggered:Connect(function(player)
        local success, message = self._context.Services.DeliveryService:AcceptDelivery(player)
        local notify = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.Notification)
        if notify then
            notify:FireClient(player, message)
        end
    end)
end

return MissionBoardService
