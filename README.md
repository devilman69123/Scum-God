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

## Current Status — Phase 2

Phase 1 (terrain, biomes, basic AI, god tools) and Phase 2 foundations are implemented:

- **Save/load** — full world + entity + village state to `user://saves/`
- **Human names** — procedural name generator from `data/names.json`
- **Chronicle log** — emergent history entries (births, deaths, villages, buildings)
- **Needs** — hunger, thirst, warmth with shelter seeking
- **Buildings** — hut (shelter), farm (food production), granary (storage)
- **Villages** — stockpile, job assignment (farmer)
- **Day/night + seasons** — time manager with overlay
- **Sim speed** — pause, 1×, 3×, 10× controls
- **Mobile radial menu** — long-press tool picker

See `AGENT_CONTEXT.md` for full vision, architecture, and development roadmap.

## License

MIT
