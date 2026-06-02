# Analytics Events (Server Telemetry)

This build includes lightweight server telemetry counters via TelemetryService.

## Counters

- DeliveriesAccepted
- DeliveriesSuccess
- DeliveriesFailed
- UpgradePurchases
- VehicleSpawns
- ChaosEvents

## Current Behavior

- Counters accumulate in memory and print every 60 seconds.
- Console format:
  - `[Telemetry] Accepted=... Success=... Failed=... Upgrades=... Vehicles=... ChaosEvents=...`

## Why This Matters

- Measure delivery completion rate and failure frustration.
- Monitor upgrade conversion and progression pacing.
- Track how often chaos is firing relative to retention.
- Validate whether vehicle deploy is meaningfully used.

## Next Iteration

- Persist telemetry to external endpoint through secure HTTP service.
- Add per-region and per-session segmentation.
- Add average delivery duration and timeout reasons.
