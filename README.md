# Parcel Pandemonium: Special Delivery

Company: **YeetEx**  
Slogan: **"If it fits, it ships."**

Parcel Pandemonium is a humorous multiplayer Roblox delivery game where players survive absurd hazards while delivering packages.

## Current Build

This repository contains a modular Roblox game scaffold with a playable server-authoritative vertical slice:

- Delivery jobs with timers and combo rewards
- Money + reputation progression
- Region unlock progression
- Chaos Meter with escalating random events
- Mission board with ProximityPrompt contract pickup
- Waypoint marker guidance for active deliveries
- Vehicle dispatch system (van, turbo van, hover van tiers)
- Basic hazard pulses and world destination spawns
- NPC personality lines and post-delivery reviews
- Dynamic upgrade purchase flow from shared catalog
- Server telemetry counters for balancing and growth analysis
- DataStore-backed save data
- Client HUD with live status and action buttons

## Tech Setup

This project uses **Rojo** for source-controlled Roblox development.

1. Install Rojo: https://rojo.space/docs/installation/
2. Open Roblox Studio and this folder locally.
3. From this folder, start Rojo:
   - `rojo serve`
4. In Studio, use Rojo plugin to connect to `default.project.json`.
5. Press Play.

## Folder Layout

- `src/shared` shared catalogs and tuning values
- `src/server/Services` server systems
- `src/client` local UI and client interaction
- `docs` design notes and roadmap

## Core Gameplay Loop

1. Accept a delivery
2. Receive a parcel tool
3. Follow waypoint and survive hazards
4. Reach destination marker and deliver
5. Earn money and reputation
6. Chain successful deliveries for combo payouts
7. Unlock harder regions for higher rewards

## Included Services

- `DeliveryService` contracts, timers, validation, payouts
- `ChaosService` chaos meter and event cadence
- `HazardService` region hazard pulses and event reactions
- `VehicleService` drivable van spawning
- `MissionBoardService` in-world dispatch board interaction
- `TelemetryService` live event counters

## Next Recommended Steps

- Replace placeholder map geometry with polished region maps
- Add vehicle controller system and drivable delivery vans
- Add cosmetic shop UI and inventory equip UX
- Build live matchmaking and lobby flow
- Add analytics + balancing dashboards for retention and monetization
