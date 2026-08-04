# Scum God — Agent Context

Full project handoff document for Cloud Agents and contributors working on **Scum God**.

## What is Scum God?

**Scum God** is an **Android-first god simulation game** built in **Godot 4**. The player acts as a deity over a **pixel-realistic section of a globe** — not a flat map, but a curved patch of planet with latitude-driven climate.

**Core fantasy:** Terraform land, spawn life, watch societies emerge with freewill, intervene at any level, inspect everything.

**Inspirations:** WorldBox, Dwarf Fortress, RimWorld, Civilization.

## Design Pillars

| Pillar | Meaning |
|--------|---------|
| God agency | Player can intervene at tile, entity, faction, or world-rule level |
| Emergent stories | Wars, alliances, schisms from systems interacting — not scripted quests |
| Inspectable causality | Every outcome has a traceable chain |
| Maximum controllability | Data-driven rules editable live |
| Mobile-first UX | Touch radial menus, pinch zoom, sim speed controls |

## Architecture

```
┌─────────────────────────────────────────┐
│  God Layer (GodToolManager, brushes)    │
├─────────────────────────────────────────┤
│  Society Layer (SimEntity, VillageManager)│
├─────────────────────────────────────────┤
│  World Layer (WorldData, chunks, climate)│
└─────────────────────────────────────────┘
         EventBus (signals) + GameConfig (constants)
```

**Scene tree (`scenes/main.tscn`):**
```
Main
├── WorldManager
├── SpawnManager
├── GodToolManager
├── VillageManager
├── GameCamera
└── HUD
```

## Key Constants (GameConfig)

- WORLD: 256×256, CHUNK: 32, TILE: 8px
- SEA_LEVEL: 0.42, SIM_TICK_RATE: 10, AI_TICK_RATE: 5
- SIM_SPEEDS: [0, 1×, 3×, 10×]

## Development Phases

### Phase 1 — DONE
256×256 world, 9 biomes, procedural generation, god tools, basic hunger AI, camera, HUD, inspect panel.

### Phase 2 — DONE
- [x] Save/load
- [x] Human names + chronicle log stub
- [x] Shelter + thirst/warmth needs
- [x] Village stockpile + farm job
- [x] Sim speed controls + mobile radial menu
- [x] Day/night + seasons
- [x] Buildings: hut, farm, granary

### Phase 3 — DONE
- [x] Village leaders (health-based election)
- [x] Territory borders + trespass grudges
- [x] Trust/grudge graph between villages (`SocialManager`)
- [x] Raiding (abstract food theft + casualties)
- [x] Emergent village founding from unaffiliated clusters
- [x] Social state in save/load + inspect panel relations

### Phase 4 — DONE
- [x] Trade between villages (requires Trade Routes tech)
- [x] Religion per village + faith growth
- [x] Village laws (communal stores, open borders, war ban, tithe)
- [x] Tech tree with auto-research (agriculture, storage, trade, diplomacy)
- [x] Diplomacy UI panel (Main tab → handshake button)

### Phase 5 — DONE
- [x] Chronicle categories with color-coded BBCode in History panel
- [x] Dynasties — family lines, succession bias, inspect + save/load
- [x] Disasters — drought, plague, wildfire, blight (`data/disasters.json`)
- [x] Globe curvature shader on terrain chunks
- [x] Procedural SFX via AudioManager (birth, death, disaster, tool, building, trade)

### Phase 6 — Platform (in progress)
- [x] World Editor panel — edit entities, villages, tiles, time, relations, disasters
- [x] Mod loader — override `data/*.json` from `user://mods/data/`
- [x] Scenario save/load + share codes (`SGOD1:` base64)
- [x] Save/load hardening — atomic writes, pause-during-load, migration, referential validation

## What NOT to Do

- LLM per NPC → use Utility AI
- Full tactical combat everywhere → abstract wars
- 10,000 fully simulated humans → LOD + caps
- True 3D planet v1 → curved shader on 2D map
- Hardcoded nations → emergent groups

## File Reference

See README.md for current file structure. All game data is in `data/*.json` for moddability.
