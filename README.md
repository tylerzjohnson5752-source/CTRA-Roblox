# CTRA-Roblox

**Central Tactical Regulation Agency | Roblox Roleplay Development**

The repository is organized by project area so developers can find lore, systems, scripts, world content, models, interface work, and assets without digging through one giant folder.

## Project tree

```text
CTRA-Roblox/
├── README.md
├── Backstory/                 # CTRA setting and history
│   └── Backstory.txt
├── Branches/                  # Agency branch canon
│   ├── Branches.txt
│   ├── CNC/
│   ├── Medical/
│   └── UOD/
│       ├── UOD.txt
│       └── Motorpool/
├── Paygrades/                 # Master paygrade registry
│   └── Paygrades.txt
├── Facilities/                # Bases, forts, installments, hospitals, detention
│   └── Facilities.txt
├── Systems/                   # Feature references and implementation areas
│   └── ClearLine/
│       └── ClearLine.txt
├── Scripts/                   # Roblox code
│   ├── Server/
│   ├── Client/
│   └── Shared/
├── Map/                       # World layout and environment
├── Models/                    # Reusable Roblox models
├── UI/                        # Screens, HUDs, menus, components
├── Assets/                    # Audio, images, textures, animations
└── Documentation/             # Canon rules and documentation index
    ├── CanonRules.txt
    └── README.md
```

## Development folder responsibilities

- **Scripts/Server** — authoritative gameplay, permissions, validation, and persistence.
- **Scripts/Client** — player input, camera, and client-only presentation.
- **Scripts/Shared** — reusable modules, types, and shared configuration.
- **Map** — terrain, roads, building placement, and interiors.
- **Models** — vehicles, buildings, characters, equipment, and props.
- **UI** — menus, HUDs, registration, locker, CAD, and reusable components.
- **Assets** — audio, images, textures, and animations.
- **Systems** — system-level documentation and planning, such as ClearLine.

## Start here

- [Documentation index](Documentation/README.md)
- [Canon rules](Documentation/CanonRules.txt)
- [Backstory](Backstory/Backstory.txt)
- [Branch directory](Branches/Branches.txt)
- [Paygrades](Paygrades/Paygrades.txt)
- [Facilities](Facilities/Facilities.txt)
- [UOD](Branches/UOD/UOD.txt)
- [UOD Motorpool](Branches/UOD/Motorpool/UODMOTORPOOL.txt)
- [ClearLine CAD](Systems/ClearLine/ClearLine.txt)

Folders with only a README are placeholders for future work, not completed features. Gold is the final authority on CTRA canon and project approvals. Preserve established names, ranks, codes, permissions, and configurations. Mark missing information as unconfirmed instead of inventing it.
