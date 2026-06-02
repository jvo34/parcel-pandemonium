# Roblox Studio Setup

## Prerequisites

- Roblox Studio
- Rojo CLI
- Rojo Studio plugin

## Run Locally

1. Open terminal in this repository.
2. Run:
   - `rojo serve`
3. Open Roblox Studio and create/open a place.
4. Connect Rojo plugin to `default.project.json`.
5. Press Play.

## Test Flow

1. Spawn in and open the YeetEx HUD.
2. Accept a mission from the in-world mission board prompt or click "Accept Delivery".
3. Follow the waypoint marker to destination pads in the generated world.
4. Deliver while carrying your parcel tool.
5. Deploy a van from the HUD and test vehicle handling.
6. Purchase upgrades from Dispatch Shop buttons as money increases.
7. Keep delivering to unlock new regions and trigger more chaos.

## Multiplayer Test

- In Studio, use Test tab and launch multiple players.
- Confirm each player has isolated delivery assignment and combo state.
- Confirm chaos events broadcast globally.
- Confirm each player can deploy their own temporary vehicle without conflicts.

## Publishing

1. File -> Publish to Roblox As...
2. Configure game icon, description, and social links.
3. Enable API Services only if needed for external integrations.
4. Configure game passes and developer products after cosmetic catalog is ready.
