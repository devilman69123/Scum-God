extends Node

# World dimensions
const WORLD_WIDTH: int = 256
const WORLD_HEIGHT: int = 256
const CHUNK_SIZE: int = 32
const TILE_SIZE: int = 8

# Terrain
const SEA_LEVEL: float = 0.42
const LATITUDE: float = 0.5

# Simulation rates (desktop defaults)
const SIM_TICK_RATE: float = 10.0
const AI_TICK_RATE: float = 5.0

# Brush defaults
const DEFAULT_BRUSH_RADIUS: float = 8.0
const DEFAULT_BRUSH_STRENGTH: float = 0.1

# Entity limits (desktop defaults)
const MAX_ENTITIES: int = 2000
const MAX_FULL_AI: int = 500

# Performance tuning
const MAX_SIM_TICKS_PER_FRAME: int = 3
const MAX_AI_TICKS_PER_FRAME: int = 2
const WATER_SEARCH_RADIUS: int = 24
const FULL_AI_RADIUS: float = 96.0
const DRAW_CULL_MARGIN_TILES: float = 6.0
const DRAW_TERRITORY_ARCS: bool = true
const DRAW_NEED_BARS: bool = false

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
const SAVE_VERSION: String = "0.7.0"

# Farming
const FARM_COOLDOWN: float = 8.0
const FARM_STOCKPILE_YIELD: int = 2
const FISH_COOLDOWN: float = 6.0
const FISH_FOOD_YIELD: int = 1
const BASE_FOOD_STORAGE: int = 40

# Paths and roads
const PATH_WEAR_PER_STEP: float = 0.012
const PATH_WEAR_TRADER_MULT: float = 2.2
const PATH_WEAR_CART_MULT: float = 3.0
const PATH_DIRT_THRESHOLD: float = 0.22
const PATH_ROAD_THRESHOLD: float = 0.62
const PATH_SPEED_DIRT_BONUS: float = 0.18
const PATH_SPEED_ROAD_BONUS: float = 0.38
const PATH_CHOICE_BIAS: float = 2.4
const HORSE_SPEED_BONUS: float = 0.45
const CART_SPEED_BONUS: float = 0.25

# Resources
const TREE_WOOD_YIELD: int = 2
const STARTER_WOOD: int = 4
const STARTER_FOOD: int = 12

# Cleanup
const DEAD_CLEANUP_INTERVAL: float = 30.0

# Input
const TOUCH_DRAG_THRESHOLD: float = 12.0
const TOUCH_LONG_PRESS: float = 0.5

# Sim speed multipliers
const SIM_SPEEDS: Array = [0.0, 1.0, 3.0, 10.0]
const SIM_SPEEDS_MOBILE: Array = [0.0, 1.0, 3.0, 5.0]

# Runtime profile (overridden on mobile in _ready)
var entity_cap: int = MAX_ENTITIES
var full_ai_cap: int = MAX_FULL_AI
var sim_tick_rate: float = SIM_TICK_RATE
var ai_tick_rate: float = AI_TICK_RATE
var sim_speeds: Array = SIM_SPEEDS
var water_search_radius: int = WATER_SEARCH_RADIUS
var max_sim_ticks_per_frame: int = MAX_SIM_TICKS_PER_FRAME
var max_ai_ticks_per_frame: int = MAX_AI_TICKS_PER_FRAME
var full_ai_radius: float = FULL_AI_RADIUS
var draw_cull_margin_tiles: float = DRAW_CULL_MARGIN_TILES
var use_globe_shader: bool = false
var draw_territory_arcs: bool = DRAW_TERRITORY_ARCS
var draw_need_bars: bool = DRAW_NEED_BARS
var world_automatic: bool = false
var is_mobile_profile: bool = false

func _ready() -> void:
	if _detect_mobile():
		_apply_mobile_profile()

func _detect_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("Android") or OS.has_feature("iOS")

func _apply_mobile_profile() -> void:
	is_mobile_profile = true
	entity_cap = 1000
	full_ai_cap = 200
	sim_tick_rate = 8.0
	ai_tick_rate = 4.0
	sim_speeds = SIM_SPEEDS_MOBILE
	water_search_radius = 18
	max_sim_ticks_per_frame = 2
	max_ai_ticks_per_frame = 2
	full_ai_radius = 64.0
	draw_cull_margin_tiles = 4.0
	use_globe_shader = false
	draw_territory_arcs = true
	draw_need_bars = false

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
