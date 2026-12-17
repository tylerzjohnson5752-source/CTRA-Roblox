# Avatar asset spec (for Gemini)
Fill in `assetId` in `Scripts/Shared/Config/Customization.luau` (0 = not supplied). Option names can be changed freely.

- **Hair:** accessories (R15 attachment `HairAttachment`), authored **untextured and neutral/white** so the player's `hairColor` tint (applied to `Handle.Color`) works. Provide each style in the 8 listed names or tell me the new list.
- **Faces:** classic face decal asset ids.
- **Shirts/Pants:** classic clothing template ids (or tell me if you prefer layered clothing, and I'll switch to `SetAccessories`).
- **Item icons:** `rbxassetid://` strings in `Config/Items.luau` (`icon`).
- **UI:** restyle through `Scripts/Client/UI/Theme.luau` (colors/fonts/radius). Layout lives in the screen files; send me per-screen specs (states, data fields) and I'll wire them.
