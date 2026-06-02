local ChaosService = {}

function ChaosService:Init(context)
    self._context = context
    self._meter = 0
end

function ChaosService:Start()
    task.spawn(function()
        while true do
            task.wait(self._context.Config.Chaos.TickSeconds)
            self:AddChaos(self._context.Config.Chaos.BaseIncreasePerTick)
            self:_attemptChaosEvent()
        end
    end)
end

function ChaosService:GetMeter()
    return self._meter
end

function ChaosService:GetRewardMultiplier()
    return 1 + (self._meter / 100)
end

function ChaosService:AddChaos(amount)
    self._meter = math.clamp(self._meter + amount, 0, self._context.Config.Chaos.MeterMax)
    local remote = self._context.Services.RemoteService:GetRemote(self._context.Config.Remotes.ChaosUpdated)
    if remote then
        remote:FireAllClients(self._meter)
    end
end

function ChaosService:_attemptChaosEvent()
    local normalized = self._meter / self._context.Config.Chaos.MeterMax
    local chance = self._context.Config.Chaos.EventCheckBaseChance
        + (self._context.Config.Chaos.EventCheckMaxChance - self._context.Config.Chaos.EventCheckBaseChance) * normalized

    if math.random() <= chance then
        local events = self._context.ChaosEvents
        local event = events[math.random(1, #events)]
        self._context.Services.HazardService:HandleChaosEvent(event)
        self._context.Services.TelemetryService:Increment("ChaosEvents")
    end
end

return ChaosService
