# Vehicle model spec (for Gemini)
Real brand names are used (Honda Civic, Ford F-150, etc.; catalog in `Scripts/Shared/Config/Vehicles.luau`). Each model is placed in
`ServerStorage/Vehicles/<id>` where `<id>` matches the catalog id (e.g. `honda_civic`).

Required structure
- `Model` with a `PrimaryPart` named `Body`, anchored = false, all other parts welded to it.
- One `VehicleSeat` named `DriverSeat` plus `Seat` parts named `Seat_2`, `Seat_3`... (count = `seats` in the catalog).
- Wheels named `Wheel_FL`, `Wheel_FR`, `Wheel_RL`, `Wheel_RR` (cylinders, axis along X), centered on their axles.
- Real-world scale (1 stud = ~0.28 m); origin at the center of the body bottom.
- Optional: `Lights_Head`, `Lights_Brake`, `Lights_Reverse` folders of parts/lights for later toggling.
- No scripts inside the model. Behavior is code-driven.

The chassis/handling layer is the next engineering milestone; models built to this spec will plug into it without rework.

UOD vehicles (later): livery, packages and restrictions are ESTABLISHED canon (see `Config/UODFleet.luau`). Do not invent extra lighting patterns or equipment.
