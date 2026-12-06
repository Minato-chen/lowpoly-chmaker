# lowpoly-chmaker (Godot 4.7 Modular Character Studio — v1.0.0)

Based on **Low Poly Character Maker for Godot** by Fernando Lopez (2022, CC-BY 4.0), heavily expanded and rebuilt for **Godot 4.7 + Blender 5.2** as a production-ready modular low-poly / 3D pixel-art character workshop.

---

## Key Features (`v1.0.0`)

- **200+ Clip-Checked Modular Parts (Male & Female)**:
  - Separate two-piece outfits (`shirt` + `pants` / skirts, `jacket`, `shoes`, `belt`, `glasses`, `helmet`, `hair`, `facial`, `eyes`, `browns`, `mouth`) plus dedicated **`back`** (hiking pack, daypack, bedroll, messenger, guitar, forager basket) and **`neck`** (scarf, bandana, towel, retro camera, DSLR, courier badge) slots.
  - 24 curated `role_*.npc` career presets (12 archetypes × M/F) and seasonal filtering (`Spring / Summer / Autumn / Winter`).
- **Dual-Color (Accent) + 60-30-10 Seasonal Harmony**:
  - Primary `Color` + secondary `Acc.` accent color pickers on multi-material parts (automatically protecting eye sclera & buckles), baked identically into exported GLBs.
  - Smart 60-30-10 seasonal randomization (grounded neutral bottoms, contrasting tops, pop accents) + one-click **`Recolor`** (re-rolls palette while keeping all equipped parts).
- **Artist-Friendly Studio UI (Auto HiDPI / MacBook Air Retina Ready)**:
  - Automatic Retina UI scaling (`UI 155%` on 2× screens) + live **`UI %`** zoom cycle (`Auto / 125% / 150% / 175% / 100%`).
  - Per-slot **`Lock`** toggles (preserve face/outfit/empty slots across Randomize & Recolor), readable **direct part dropdowns**, **`Roles`** filter toggle, **`Del`** preset deletion (with confirmation), and 32-step **Undo / Redo**.
  - **Preview Controls**: `Standing / Seated / Working / Sleeping / Walk / Rest`, **`0.5x`** slow-motion toggle, **`Campfire`** pixel shader + **`Pixel 270p`** virtual resolution preview, **Lighting** (`Studio / Daylight / Sunset / Night`), **Background** (`Dark / Meadow / Snow / Night`), and camera presets (`Full / Face / Back / Side`).
- **Batch Production & Export Pipeline**:
  - Human-readable **JSON v2 `.npc`** presets (backward-compatible with legacy binary `.npc` files).
  - Configurable **`Gen Pool`** dialog (season, count per gender, senior ratio %, append mode with cross-file de-duplication, and one-click **Contact Sheet** PNG rendering to `character_maker/exports/`).
  - **Incremental `Batch All`** export (SHA-256 spec hash + `.blend` mtime cache; unchanged characters skip in ~1ms), automatic **`128×128` transparent portrait PNG** capture, and **`export_manifest.json`** roster/tag output.
  - Configurable **`Paths`** dialog (saved to `user://chmaker_settings.cfg`; also supports `CHMAKER_BLENDER_BIN` and `CHMAKER_EXPORT_ROOT` environment variables).

---

## Quick Start & Shortcuts

1. Open `lowpoly_chmaker/project.godot` in **Godot 4.7+** and run the main scene (`character_maker/scenes/npc_editor.tscn`).
2. Click **`Paths`** in the left toolbar if your Blender executable or target export directory differs from the auto-detected defaults.
3. Useful shortcuts:
   - **Left-drag**: Orbit camera · **Right-drag / Middle-drag / Shift + Left-drag**: Pan vertically · **Scroll / Pinch**: Zoom · **Double-click**: Reset view
   - **`Cmd/Ctrl + Z`** / **`Cmd/Ctrl + Shift + Z`** (or `Cmd/Ctrl + Y`): Undo / Redo
   - **`Batch All`**: Incremental export (changed/new `.npc` only) · **`Shift + Batch All`**: Force full rebuild of all presets

---

## Original Project Notes & License

Original project: [fernandolv33/lowpoly-chmaker](https://github.com/fernandolv33/lowpoly-chmaker) by Fernando Lopez (2022).

### License — Creative Commons CC-BY 4.0

You are free to:
- **Share** — copy and redistribute the material in any medium or format
- **Adapt** — remix, transform, and build upon the material for any purpose, even commercially

Under the following terms:
- **Attribution** — You must give appropriate credit, provide a link to the license, and indicate if changes were made.
- **No additional restrictions** — You may not apply legal terms or technological measures that legally restrict others from doing anything the license permits.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
