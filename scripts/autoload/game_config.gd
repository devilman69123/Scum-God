extends Node

# World dimensions
const WORLD_WIDTH: int = 256
const WORLD_HEIGHT: int = 256
const CHUNK_SIZE: int = 32
const TILE_SIZE: int = 8

# Terrain
const SEA_LEVEL: float = 0.42
const LATITUDE: float = 0.5

# Simulation rates
const SIM_TICK_RATE: float = 10.0
const AI_TICK_RATE: float = 5.0

# Brush defaults
const DEFAULT_BRUSH_RADIUS: float = 8.0
const DEFAULT_BRUSH_STRENGTH: float = 0.1

# Entity limits
const MAX_ENTITIES: int = 2000
const MAX_FULL_AI: int = 500

# Needs
const HUNGER_DEATH_THRESHOLD: float = 1.0
const THIRST_DEATH_THRESHOLD: float = 1.0
const COLD_DEATH_THRESHOLD: float = 1.0

# Time
const SECONDS_PER_DAY: float = 60.0
const DAYS_PER_SEASON: int = 30

# Save
const SAVE_PATH: String = "user://saves/"
const SAVE_SLOT_DEFAULT: String = "slot_1"
const SAVE_VERSION: String = "0.5.0"

# Farming
const FARM_COOLDOWN: float = 8.0
const FARM_STOCKPILE_YIELD: int = 1
const BASE_FOOD_STORAGE: int = 10

# Resources
const TREE_WOOD_YIELD: int = 2
const STARTER_WOOD: int = 4

# Cleanup
const DEAD_CLEANUP_INTERVAL: float = 30.0

# Input
const TOUCH_DRAG_THRESHOLD: float = 12.0
const TOUCH_LONG_PRESS: float = 0.5

# Sim speed multipliers
const SIM_SPEEDS: Array = [0.0, 1.0, 3.0, 10.0]

func get_chunk_count_x() -> int:
	return ceili(float(WORLD_WIDTH) / CHUNK_SIZE)

func get_chunk_count_y() -> int:
	return ceili(float(WORLD_HEIGHT) / CHUNK_SIZE)

func world_to_chunk(world_x: int, world_y: int) -> Vector2i:
	return Vector2i(world_x / CHUNK_SIZE, world_y / CHUNK_SIZE)

func world_to_local(world_x: int, world_y: int) -> Vector2i:
	return Vector2i(world_x % CHUNK_SIZE, world_y % CHUNK_SIZE)

func clamp_world(pos: Vector2i) -> Vector2i:
	return Vector2i(
		clampi(pos.x, 0, WORLD_WIDTH - 1),
		clampi(pos.y, 0, WORLD_HEIGHT - 1)
	)
