# DispatchBridge contract (for ChatGPT / ClearLine)
Core systems EMIT events; they never call CAD code. Connect to `DispatchBridge.Events` (server, `Scripts/Server/Bridges/DispatchBridge.luau`).
Choose the transport (HttpService / MessagingService / etc.); that design is yours.

Envelope (v1): `{ version = 1, type = string, t = unix_seconds, payload = table }`

| type | payload | status |
|---|---|---|
| `call_911` | `userId, characterName, phoneNumber, description (broadcast-filtered), position {x,y,z}` | live |
| `vehicle_spawned` | `ownerUserId, plate, make, model` | live |
| `unit_on_duty` / `unit_off_duty` | n/a | planned (needs CTRA authorization system) |
| `arrest_made`, `panic` | n/a | planned |

Notes
- ClearLine sector codes (SSCC) are **not** computed. We only pass raw positions; the allowlist belongs to Gold/ChatGPT.
- `VehicleService.getActiveVehicles()` returns live civilian vehicles for roster/lookup.
- Dispatchers have no paygrade/callsign (canon); this layer assigns none.
- Any player-written text you display to other users must already be filtered. `description` is.
