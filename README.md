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

## Current Status — Phase 3

Phase 1 (terrain, biomes, basic AI, god tools) and Phase 2 (villages, buildings, save/load) are complete. Phase 3 adds tribes and conflict:

- **Leaders** — villages elect a leader (healthiest member); re-elected on death
- **Territory** — village borders drawn on map; trespass builds grudges
- **Relations** — pairwise trust/grudge graph between villages (`data/social.json`)
- **Raiding** — hungry villages with bad relations send raiders to steal food
- **Emergent founding** — unaffiliated human clusters form new villages
- **Inspect** — entity panel shows village name, leader, and relations

See `AGENT_CONTEXT.md` for full vision, architecture, and development roadmap.

## License

MIT
