local TelemetryService = {}

function TelemetryService:Init(context)
    self._context = context
    self._counters = {
        DeliveriesAccepted = 0,
        DeliveriesSuccess = 0,
        DeliveriesFailed = 0,
        UpgradePurchases = 0,
        CosmeticPurchases = 0,
        VehicleSpawns = 0,
        ChaosEvents = 0,
    }
end

function TelemetryService:Start()
    task.spawn(function()
        while true do
            task.wait(self._context.Config.Telemetry.FlushIntervalSeconds)
            self:Flush()
        end
    end)
end

function TelemetryService:Increment(counterName, amount)
    amount = amount or 1
    if self._counters[counterName] == nil then
        self._counters[counterName] = 0
    end
    self._counters[counterName] += amount
end

function TelemetryService:Flush()
    print(string.format(
        "[Telemetry] Accepted=%d Success=%d Failed=%d Upgrades=%d Cosmetics=%d Vehicles=%d ChaosEvents=%d",
        self._counters.DeliveriesAccepted,
        self._counters.DeliveriesSuccess,
        self._counters.DeliveriesFailed,
        self._counters.UpgradePurchases,
        self._counters.CosmeticPurchases,
        self._counters.VehicleSpawns,
        self._counters.ChaosEvents
    ))
end

return TelemetryService
