# CTRA Documentation Index

This directory contains the project's organized design and canon references. Use this index to find the right document before implementing or changing a feature.

## Directory map

```text
docs/
├── README.md
├── branches/
│   ├── cnc/
│   │   └── CNC.txt
│   ├── medical/
│   │   └── MedCore.txt
│   └── uod/
│       ├── UOD.txt
│       └── motorpool/
│           ├── UODMOTORPOOL.txt
│           └── UODMOTOR SPEC.txt
├── facilities/
│   └── Facilities.txt
├── governance/
│   └── CanonRules.txt
├── lore/
│   └── Backstory.txt
├── organization/
│   ├── Branches.txt
│   └── Paygrades.txt
└── systems/
    └── ClearLine.txt
```

## Documents

### Lore

| Document | Purpose |
| --- | --- |
| [Backstory.txt](lore/Backstory.txt) | CTRA's setting, origin, and institutional history. |

### Agency organization

| Document | Purpose |
| --- | --- |
| [Branches.txt](organization/Branches.txt) | Agency branch directory, executive designations, and personnel terminology. |
| [Paygrades.txt](organization/Paygrades.txt) | Master paygrade registry, prefixes, and branch applicability. |

### Governance and canon

| Document | Purpose |
| --- | --- |
| [CanonRules.txt](governance/CanonRules.txt) | Canon authority, documentation status labels, and project-wide rules. |

### Facilities

| Document | Purpose |
| --- | --- |
| [Facilities.txt](facilities/Facilities.txt) | Facility terminology, known locations, security, medical, and detention infrastructure. |

### Branch references

| Document | Purpose |
| --- | --- |
| [UOD.txt](branches/uod/UOD.txt) | UOD identity, sectors, personnel, Civil functions, speed units, AIU, and motorpool rules. |
| [UODMOTORPOOL.txt](branches/uod/motorpool/UODMOTORPOOL.txt) | UOD fleet register, vehicle configurations, package permissions, and availability. |
| [UODMOTOR SPEC.txt](branches/uod/motorpool/UODMOTOR%20SPEC.txt) | Detailed vehicle packages, equipment, lighting, checkout rules, and technical gaps. |
| [CNC.txt](branches/cnc/CNC.txt) | CTRA Naval Command structure, divisions, responsibilities, and facility reference. |
| [MedCore.txt](branches/medical/MedCore.txt) | Medical Force / Med Core components, personnel terminology, Medicare Stationary, and Crisis Management notes. |

### Systems

| Document | Purpose |
| --- | --- |
| [ClearLine.txt](systems/ClearLine.txt) | ClearLine CAD identity, features, sector-key format, registration, and server-side validation requirements. |

## How to use these references

1. Read the most relevant document before implementing a feature.
2. Check related documents when a feature crosses branch boundaries. For example, UOD vehicle checkout may involve both the UOD reference and the two motorpool documents.
3. Preserve the document's established names, codes, titles, and restrictions.
4. Treat unknown details as unknown. Do not invent missing ranks, sector codes, vehicle specifications, facility names, or permissions.
5. Keep related documents synchronized when a confirmed rule affects more than one area.
6. Update this index and any relative cross-references whenever a document is moved or renamed.

## Canon status

Use the status meanings defined in [CanonRules.txt](governance/CanonRules.txt):

- **ESTABLISHED** — confirmed canon.
- **PROPOSED** — suggested and awaiting Gold's approval.
- **UNCONFIRMED** — not established in the available canon.
- **CLASSIFIED** — restricted to authorized documentation.
- **OBSOLETE** — superseded and not current.

Gold is the final authority on canon and project approvals.
