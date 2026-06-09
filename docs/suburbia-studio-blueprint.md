# Suburbia Studio Blueprint (Parcel Pandemonium)

This is a practical Roblox Studio build plan that matches the current scripted Suburbia layout in WorldService.
Use this when hand-building the map in Studio so gameplay systems still line up (deliveries, hazards, vehicles, NPC movement).

## 1) Coordinate System and Scope

- World origin: `(0, 0, 0)` is at YeetEx Hub area.
- Build plane: treat `Y = 0` as ground level.
- Main playable footprint: roughly `X = -70..560`, `Z = -190..190`.

Reference ground slab used by script:
- Size: `(680, 1, 420)`
- Position: `(220, -0.5, 0)`

## 2) Roads and Sidewalks

### East-West roads

- MainStreet: center `Z = 0`, width `26`, span `X = -60..520`
- OakAvenue: center `Z = -115`, width `20`, span `X = -60..520`
- MapleDrive: center `Z = 115`, width `20`, span `X = -60..520`

### North-South roads

- HubLane: center `X = -30`, width `18`, span `Z = -140..140`
- FirstSt: center `X = 80`, width `18`, span `Z = -140..140`
- SecondSt: center `X = 175`, width `18`, span `Z = -140..140`
- ThirdSt: center `X = 270`, width `18`, span `Z = -140..140`
- FourthSt: center `X = 365`, width `18`, span `Z = -140..140`
- FifthSt: center `X = 460`, width `18`, span `Z = -140..140`

### Sidewalk rule

- Sidewalk strips run parallel to each road, offset by `road half-width + 3` studs.
- Keep sidewalks continuous at intersections for smooth NPC motion and player readability.

## 3) Houses and Residential Blocks

House rows are centered at these Z lines:

- North-mid row: `Z = -57` (front faces toward +Z)
- South-mid row: `Z = 57` (front faces toward -Z)
- North-outer row: `Z = -155` (front faces toward +Z)
- South-outer row: `Z = 155` (front faces toward -Z)

### House center positions

- North-mid standard: `X = -5, 90, 355, 450`
- North-mid porch house: `X = 182`
- South-mid standard: `X = -5, 90, 355, 450`
- South-mid porch house: `X = 300`
- North-outer standard: `X = -5, 90, 275, 370`
- South-outer standard: `X = -5, 90, 183, 370`

### Porch hazard requirement

Porch hazards depend on porch-tagged parts from script.
If you hand-build porch parts and want PorchGuy behavior to remain correct, keep porch geometry near:

- Porch House A around `(182, -57)`
- Porch House B around `(300, 57)`

## 4) Special Zones (Place These Exactly)

- Park center: `(188, -57)`
- Strip mall center: `(228, 57)`
- Gas station center: `(-30, -155)`
- School center: `(410, 145)`
- Cul-de-sac center: `(500, 0)`
- Vehicle shop kiosk center: `(-55, 55)`

YeetEx HQ shell area:
- Main shell size `(55, 16, 44)` centered at `(-15, 8, 0)`

Delivery counter and mission board logic still expects hub gameplay near origin.

## 5) Delivery Destinations (Gameplay Alignment)

Delivery pads currently map to these named points:

- 1 Oak Lane: `(-5, -65)`
- 2 Oak Lane: `(90, -65)`
- 3 Porch House: `(182, -65)`
- 4 Maple Court: `(355, -65)`
- 5 Maple Court: `(450, -65)`
- 6 Elm Street: `(-5, 65)`
- 7 Elm Street: `(90, 65)`
- 8 Birch Way: `(300, 65)`
- 9 Birch Way: `(450, 65)`
- 10 North Circle: `(-5, -165)`
- 11 North Circle: `(90, -165)`
- 12 Crestview Drive: `(275, -165)`
- 13 Crestview Drive: `(370, -165)`
- 14 Pinecroft Avenue: `(-5, 165)`
- 15 Pinecroft Avenue: `(90, 165)`
- DonutStop: `(188, 68)`
- STUFF-4-LESS: `(228, 68)`
- FastFoodMart: `(268, 68)`
- YeetEx Gas Station: `(-30, -165)`
- Suburbia Elementary: `(410, 155)`
- Cul-de-Sac House: `(500, 0)`

## 6) Build Order (Fastest Workflow)

1. Terrain and base ground
- Paint broad grass first.
- Keep drivable road areas flat and smooth.

2. Roads and sidewalks
- Lay out road center lines using temporary guide parts.
- Build all roads before props/buildings to lock spacing.

3. Core landmarks
- Place Hub shell, strip mall, park, school, gas station, cul-de-sac.
- Verify line-of-sight and vehicle turning space around each.

4. Residential blocks
- Drop all house footprints at listed coordinates.
- Add porch houses in the two required locations.

5. Props and dressing
- Street lights, hydrants, stop signs, benches, trees, fences, parking paint.
- Keep collision simple (many decorative meshes should be non-collide).

6. Spawn and gameplay checks
- Test player spawn at hub area.
- Test delivery route readability from hub to farthest points.

## 7) Performance Rules (Important)

- Prefer simple parts/CSG over heavy mesh imports for repeated assets.
- Reuse materials/colors consistently; avoid too many unique textures.
- Keep decorative props mostly anchored and low-physics.
- Turn off collisions for tiny detail props.
- Use StreamingEnabled and sensible model organization by district.
- Keep sightlines clear on roads to avoid hidden collision frustration.

## 8) Optional Studio Enhancements (Safe)

- Add gentle elevation changes only in parks/yard edges, not road surfaces.
- Add a small pond feature in the park interior if it does not block routes.
- Add curb cuts at driveways for better vehicle feel.
- Add district folders in Workspace for quick iteration:
  - `Map_Suburbia_Roads`
  - `Map_Suburbia_Houses`
  - `Map_Suburbia_Landmarks`
  - `Map_Suburbia_Props`

## 9) Important Integration Note

Current WorldService auto-generates map art only when the `MapArt` folder is empty.

If you hand-build the map in Studio and place content under the expected map folder structure, script generation should not overwrite your built map art on runtime.

Recommended before test play:
- Confirm your built map exists under the map art folder used by WorldService.
- Keep naming readable and consistent for future scripted hooks.
