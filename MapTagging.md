# Map tagging contract (for whoever builds in Studio)
Tag objects with CollectionService tags (Studio > Tag Editor). Server code turns them into interactions automatically.

| Tag | Object | Attributes |
|---|---|---|
| `CTRA_Shop` | Counter/register Part or Model | `ShopId` (string): `convenience`, `diner`, `electronics` |
| `CTRA_ATM` | ATM Part or Model | none |
| `CTRA_JobCenter` | Job center counter | none |
| `CTRA_Dealership` | Dealership desk | none |
| `CTRA_Spawn` | Civilian spawn Part (random pick) | none |

Purchases are range-checked server-side against the tagged object (`Constants.SERVICE_DISTANCE`). If nothing with a tag exists, Studio playtests
bypass the range check so systems can be tested on an empty baseplate. Published servers do not.
