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

## Current Status — Phase 5

Phase 4 (trade, religion, laws, tech, diplomacy) is complete. Phase 5 adds narrative and atmosphere:

- **Chronicle polish** — categorized, color-coded history entries (war, trade, disaster, dynasty, etc.)
- **Dynasties** — family lines with succession bias; shown in inspect panel
- **Disasters** — drought, plague, wildfire, and blight (`data/disasters.json`)
- **Globe shader** — terrain chunks curve toward the poles for a spherical-planet feel
- **Sound** — procedural tones for births, deaths, tools, buildings, disasters, and trade

See `AGENT_CONTEXT.md` for full vision, architecture, and development roadmap.

## License

MIT
