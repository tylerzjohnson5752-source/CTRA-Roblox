# Phase 1 Status — Civilian Life Foundation
Lead Developer: Claude · Status date: 2026-12-16

## How to run it
1. Install Rokit, then `rokit install` (pins Rojo + StyLua).
2. `rojo serve` in the repo root, then connect from Roblox Studio (Rojo plugin) to a new Baseplate place.
3. Studio > Game Settings > Security: enable **Studio Access to API Services** (otherwise saves run in memory only and nothing persists).
4. Studio > Workspace: set **StreamingEnabled = true** (required for the full map; set manually, not via Rojo).
5. Create `ServerStorage > Vehicles` (Folder) for vehicle models (empty is fine for now).
6. Play. Test shortcuts (Studio only): **F6** shop, **F7** ATM, **F8** job center, **F9** dealership. **B** = Pocket, **P** = Phone.

> **Honest status:** this code was written without access to Roblox Studio or a Luau compiler. It has passed structural checks
> (balanced blocks, resolved requires, remote names matching `NetDefs`) but has NOT been run. Expect a first-playtest bug pass.
> Please paste any Output-window errors back to me and I will fix them.

## Built
| System | Notes |
|---|---|
| Rojo project, folder mapping | Uses the existing `Scripts/Shared|Server|Client` layout |
| Networking | Schema list (`NetDefs`), rate limiting, argument validation, pcall'd handlers |
| Persistence | Session-locked DataStore profiles, autosave, schema migrations, in-memory fallback in Studio |
| Character creation | Name/age/gender/ethnicity/skin/hair/face/build/outfit, live 3D preview, server validation + Roblox text filtering |
| Pocket inventory | Custom button + panel (default hotbar hidden), slot move/merge/swap, use, discard, State ID with character data |
| Economy | Cash + bank, ATM deposit/withdraw, bank transfer by phone number, ledger, shops, job paychecks |
| Needs | Hunger/thirst with consumables |
| Phone | Number assignment (globally unique), Contacts, Messages (filtered), Bank, Garage, 911 |
| Vehicle ownership | Dealership purchase, garage, plates, spawn/despawn, lock, seat guard |
| Contracts | DispatchBridge (ChatGPT), VehicleModelSpec + AvatarAssetSpec (Gemini), MapTagging (builders) |

## NOT built yet (be aware)
- **The map.** See `Map/ATL_Plan.md`. This is the largest workload and needs your decisions first.
- **Vehicle driving physics/chassis.** Needs Studio playtesting to tune; next milestone. Spawning/ownership is done and waits on models.
- **Real asset IDs** (hair, faces, clothes, icons): all `0` until Gemini supplies them. The creator works without them (default avatar + skin tone + scale).
- **Cross-server** phone messages and transfers (same-server only in Phase 1).
- **CTRA branches/ranks/authorization**: intentionally not started (canon access rules are UNCONFIRMED). UOD fleet exists as **data only**.
- Civilian job *gameplay* (jobs are paycheck scaffolds), housing, licenses/DMV, hospital respawn.

## Known limitations / risks
- Passive paycheck jobs are AFK-farmable; keep pay low until real job gameplay replaces them.
- Hair tint requires untextured hair meshes (see AvatarAssetSpec).
- Type checking is `--!nonstrict` for now; tighten once the code has been compiled in Studio.
- Plates are unique per server; global uniqueness is a later pass (collision odds are tiny).
