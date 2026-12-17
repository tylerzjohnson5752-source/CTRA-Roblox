# ATL Map Plan (PROPOSED — nothing here is CTRA canon)
Status: awaiting Gold's answers to `Documentation/CanonRequests.md` items 1-4.

## Reality check
"Build the whole map" with most buildings enterable is the biggest workload in the project (thousands of buildings, roads, interiors).
It cannot be produced in one pass and cannot be created from chat; it needs a **pipeline + tagged content + Studio build time**. This plan is how we do it safely.

## Real Atlanta anchors (public geography, for layout only)
Downtown (Five Points, Centennial Olympic Park, State Capitol, stadiums), Midtown (Piedmont Park, Peachtree St, Atlantic Station),
Buckhead (Peachtree Rd, malls), Old Fourth Ward / BeltLine, Little Five Points, Inman Park, Virginia-Highland, West End, Grant Park,
East Atlanta, Hartsfield-Jackson airport (south), highways I-75/85 "Connector", I-20, I-285 Perimeter, GA-400, MARTA rail lines.

## Proposed build order
1. **Terrain + highway skeleton** (I-285 loop, I-75/85, I-20, GA-400) to lock scale and navigation.
2. **Road grid** per district via a Studio plugin from a simple road-spline data file (I write the plugin; data comes from a map sketch or OSM export run on your machine).
3. **Modular building kit** (shells with doors that tag `CTRA_*` where relevant) and a **small interior kit library** (house, apartment, store, diner, office, clinic) so "most buildings enterable" is achievable by reuse.
4. **Civilian infrastructure first:** spawns, shops, ATMs, job center, dealership, gas stations, residential blocks.
5. **Emergency/CTRA sites** only after Gold names and places them (canon: UNCONFIRMED).
6. **Airport, MARTA, ports** last (flight and transit systems depend on them).

## Technical rules
- StreamingEnabled on; one `.rbxm` per district under `Map/` so builders don't overwrite each other (binary merge conflicts).
- Interiors as separate streamable models; avoid parts-per-building bloat (target budgets agreed after the first district is measured).
- Ground tagging via the contract in `Documentation/Contracts/MapTagging.md`.
