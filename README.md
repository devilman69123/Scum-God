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

## Current Status — Phase 4

Phase 3 (tribes, borders, raiding) is complete. Phase 4 adds civilization systems:

- **Trade** — villages with Trade Routes tech exchange food and wood when relations are good
- **Religion** — each village follows a faith; shared religion improves relations
- **Laws** — communal stores, open borders, war ban, tithe (data-driven in `data/civilization.json`)
- **Tech tree** — villages earn research points and unlock irrigation, masonry, trade, envoys
- **Diplomacy UI** — Main tab handshake button opens the diplomacy panel with tribes, laws, tech, and relation stances

See `AGENT_CONTEXT.md` for full vision, architecture, and development roadmap.

## License

MIT
