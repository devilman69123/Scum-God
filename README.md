# Scum God

Android-first god simulation game built in Godot 4. Play as a deity over a pixel-realistic globe section — terraform terrain, spawn life, and watch emergent societies form.

## Requirements

- Godot 4.3+ (tested with 4.4)
- Android SDK for mobile export (optional)

## Quick Start

1. Open the project in Godot 4.3+
2. Press F5 to run
3. Use god tools to shape the world and spawn life

## Controls

| Input | Action |
|-------|--------|
| LMB / touch | Apply god tool |
| RMB | Inspect tile or entity |
| MMB drag / WASD | Pan camera |
| Mouse wheel | Zoom |
| HUD buttons | Switch tools, adjust brush, save/load |
| Long press (mobile) | Radial god tool menu |
| Speed buttons | Pause / 1× / 3× / 10× |

## Project Structure

```
Scum-God/
├── project.godot
├── data/           # JSON-driven biomes, spawns, buildings, names
├── scenes/         # main.tscn
└── scripts/
    ├── autoload/   # GameConfig, EventBus
    ├── world/      # Terrain, chunks, biomes, generation
    ├── entities/   # SimEntity, SpawnManager, VillageManager
    ├── god_powers/ # Terraform, spawn, building tools
    ├── systems/    # Save, chronicle, time, names
    ├── camera/
    └── ui/         # HUD, inspect panel, radial menu
```

## Current Status — Phase 6

Phase 5 (dynasties, disasters, chronicle polish, globe shader, audio) is complete. Phase 6 adds full god-level editing control:

- **World Editor** — Main tab → gear icon, or Inspect → "Edit in World Editor"
  - **Entity** — name, health, needs, job, position, village/dynasty, kill/heal/delete, spawn
  - **Village** — stockpile, faith, tech, laws, religion, relations, trigger disasters
  - **Tile** — elevation, moisture, temperature, fertility, biome
  - **World** — year/season/day, sim tick, custom chronicle entries
  - **Rules** — edit JSON data files live; save mods to `user://mods/data/`
  - **Scenario** — save/load scenarios; generate/import `SGOD1:` share codes
- **Mod loader** — drop JSON overrides in `user://mods/data/` to change game rules without rebuilding

See `AGENT_CONTEXT.md` for full vision, architecture, and development roadmap.

## License

MIT
